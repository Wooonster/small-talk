import Foundation
import SQLite3

final class LocalSQLiteAuthProvider: AuthProvider {
    private let db: SQLite
    private let smsSender: SMSCodeSender
    private let queue = DispatchQueue(label: "com.smalltalk.auth.sqlite")

    init(dbURL: URL, smsSender: SMSCodeSender = DevSMSCodeSender()) throws {
        self.db = try SQLite(url: dbURL)
        self.smsSender = smsSender
        try AuthSchema.migrate(db)
    }

    func currentSession() async -> AuthSession? {
        nil
    }

    func signUp(
        username: String,
        password: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession) {
        try await withDB {
            let normalized = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let salt = Crypto.randomBytes(16)
            let hash = try Crypto.pbkdf2(password: password, salt: salt)
            let account = UserAccount(
                id: UUID().uuidString,
                username: normalized,
                phone: nil,
                appleUserID: nil,
                displayName: displayName,
                createdAt: Date()
            )

            do {
                try self.db.transaction {
                    let statement = try self.db.prepare(
                        """
                        INSERT INTO users (id, username, phone, apple_sub, display_name, pw_hash, pw_salt, created_at)
                        VALUES (?, ?, NULL, NULL, ?, ?, ?, ?)
                        """
                    )
                    defer { statement.finalize() }
                    try statement.bind(account.id, at: 1)
                    try statement.bind(normalized, at: 2)
                    try statement.bind(displayName, at: 3)
                    try statement.bind(hash, at: 4)
                    try statement.bind(salt, at: 5)
                    try statement.bind(account.createdAt.timeIntervalSince1970, at: 6)
                    _ = try statement.step()
                }
            } catch let error as SQLiteError {
                if error.isConstraintFailure { throw AuthError.usernameTaken }
                throw AuthError.storage(error.localizedDescription)
            }

            return (account, Self.makeSession(userID: account.id))
        }
    }

    func signIn(
        username: String,
        password: String
    ) async throws -> (UserAccount, AuthSession) {
        try await withDB {
            let normalized = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let statement = try self.db.prepare(
                """
                SELECT id, username, phone, apple_sub, display_name, pw_hash, pw_salt, created_at
                FROM users
                WHERE username = ?
                LIMIT 1
                """
            )
            defer { statement.finalize() }
            try statement.bind(normalized, at: 1)

            guard try statement.step(),
                  let hash = statement.data(5),
                  let salt = statement.data(6)
            else {
                throw AuthError.invalidCredentials
            }

            let candidate = try Crypto.pbkdf2(password: password, salt: salt)
            guard Crypto.constantTimeEquals(candidate, hash) else {
                throw AuthError.invalidCredentials
            }

            let account = try Self.account(from: statement)
            return (account, Self.makeSession(userID: account.id))
        }
    }

    func signInWithApple(
        userIdentifier: String,
        idToken: String?,
        nonce: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession) {
        try await withDB {
            let subject = try Self.appleSubject(
                userIdentifier: userIdentifier,
                idToken: idToken,
                nonce: nonce
            )

            if let existing = try self.findUser(where: "apple_sub = ?", value: subject) {
                let account = try self.backfillDisplayNameIfNeeded(existing, displayName: displayName)
                return (account, Self.makeSession(userID: account.id))
            }

            let account = UserAccount(
                id: UUID().uuidString,
                username: nil,
                phone: nil,
                appleUserID: subject,
                displayName: displayName,
                createdAt: Date()
            )

            try self.db.transaction {
                let statement = try self.db.prepare(
                    """
                    INSERT INTO users (id, username, phone, apple_sub, display_name, pw_hash, pw_salt, created_at)
                    VALUES (?, NULL, NULL, ?, ?, NULL, NULL, ?)
                    """
                )
                defer { statement.finalize() }
                try statement.bind(account.id, at: 1)
                try statement.bind(subject, at: 2)
                try statement.bind(displayName, at: 3)
                try statement.bind(account.createdAt.timeIntervalSince1970, at: 4)
                _ = try statement.step()
            }

            return (account, Self.makeSession(userID: account.id))
        }
    }

    func startPhoneChallenge(phone: String) async throws -> PhoneChallenge {
        let code = Self.sixDigitCode()
        let challenge = try await withDB {
            let now = Date().timeIntervalSince1970
            let expiresAt = now + 5 * 60
            let challenge = PhoneChallenge(
                id: UUID().uuidString,
                phone: phone,
                expiresAt: Date(timeIntervalSince1970: expiresAt)
            )
            let codeHash = Crypto.sha256(Data(code.utf8))

            try self.db.transaction {
                let purge = try self.db.prepare(
                    "DELETE FROM phone_challenges WHERE phone = ? AND expires_at <= ?"
                )
                defer { purge.finalize() }
                try purge.bind(phone, at: 1)
                try purge.bind(now, at: 2)
                _ = try purge.step()

                let insert = try self.db.prepare(
                    """
                    INSERT INTO phone_challenges (id, phone, code_hash, expires_at, attempts)
                    VALUES (?, ?, ?, ?, 0)
                    """
                )
                defer { insert.finalize() }
                try insert.bind(challenge.id, at: 1)
                try insert.bind(phone, at: 2)
                try insert.bind(codeHash, at: 3)
                try insert.bind(expiresAt, at: 4)
                _ = try insert.step()
            }

            return challenge
        }

        try await smsSender.send(code: code, to: phone)
        return challenge
    }

    func verifyPhoneCode(
        challengeID: String,
        code: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession) {
        try await withDB {
            let challenge = try self.loadChallenge(id: challengeID)
            let now = Date().timeIntervalSince1970

            guard challenge.expiresAt >= now else {
                try self.db.transaction {
                    try self.deleteChallenge(id: challengeID)
                }
                throw AuthError.codeExpired
            }

            guard challenge.attempts < 5 else {
                try self.db.transaction {
                    try self.deleteChallenge(id: challengeID)
                }
                throw AuthError.codeExpired
            }

            let candidate = Crypto.sha256(Data(code.utf8))
            guard Crypto.constantTimeEquals(candidate, challenge.codeHash) else {
                try self.incrementChallengeAttempts(id: challengeID)
                throw AuthError.codeIncorrect
            }

            let account = try self.db.transaction {
                try self.deleteChallenge(id: challengeID)
                if let existing = try self.findUser(where: "phone = ?", value: challenge.phone) {
                    return existing
                }

                let created = UserAccount(
                    id: UUID().uuidString,
                    username: nil,
                    phone: challenge.phone,
                    appleUserID: nil,
                    displayName: displayName,
                    createdAt: Date()
                )

                let insert = try self.db.prepare(
                    """
                    INSERT INTO users (id, username, phone, apple_sub, display_name, pw_hash, pw_salt, created_at)
                    VALUES (?, NULL, ?, NULL, ?, NULL, NULL, ?)
                    """
                )
                defer { insert.finalize() }
                try insert.bind(created.id, at: 1)
                try insert.bind(challenge.phone, at: 2)
                try insert.bind(displayName, at: 3)
                try insert.bind(created.createdAt.timeIntervalSince1970, at: 4)
                _ = try insert.step()
                return created
            }

            return (account, Self.makeSession(userID: account.id))
        }
    }

    func refresh(_ session: AuthSession) async throws -> AuthSession {
        Self.makeSession(userID: session.userID, refreshToken: session.refreshToken)
    }

    func signOut(_ session: AuthSession) async throws {}

    private func withDB<T>(_ block: @escaping () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                do {
                    continuation.resume(returning: try block())
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func findUser(where clause: String, value: String) throws -> UserAccount? {
        let statement = try db.prepare(
            """
            SELECT id, username, phone, apple_sub, display_name, pw_hash, pw_salt, created_at
            FROM users
            WHERE \(clause)
            LIMIT 1
            """
        )
        defer { statement.finalize() }
        try statement.bind(value, at: 1)
        return try statement.step() ? try Self.account(from: statement) : nil
    }

    private func loadChallenge(id: String) throws -> StoredChallenge {
        let statement = try db.prepare(
            """
            SELECT id, phone, code_hash, expires_at, attempts
            FROM phone_challenges
            WHERE id = ?
            LIMIT 1
            """
        )
        defer { statement.finalize() }
        try statement.bind(id, at: 1)

        guard try statement.step(),
              let id = statement.string(0),
              let phone = statement.string(1),
              let codeHash = statement.data(2)
        else {
            throw AuthError.codeExpired
        }

        return StoredChallenge(
            id: id,
            phone: phone,
            codeHash: codeHash,
            expiresAt: statement.double(3),
            attempts: Int(statement.int(4))
        )
    }

    private func deleteChallenge(id: String) throws {
        let statement = try db.prepare("DELETE FROM phone_challenges WHERE id = ?")
        defer { statement.finalize() }
        try statement.bind(id, at: 1)
        _ = try statement.step()
    }

    private func backfillDisplayNameIfNeeded(
        _ account: UserAccount,
        displayName: String?
    ) throws -> UserAccount {
        guard
            account.displayName?.isEmpty != false,
            let displayName,
            !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            return account
        }

        let statement = try db.prepare("UPDATE users SET display_name = ? WHERE id = ?")
        defer { statement.finalize() }
        try statement.bind(displayName, at: 1)
        try statement.bind(account.id, at: 2)
        _ = try statement.step()

        return UserAccount(
            id: account.id,
            username: account.username,
            phone: account.phone,
            appleUserID: account.appleUserID,
            displayName: displayName,
            createdAt: account.createdAt
        )
    }

    private func incrementChallengeAttempts(id: String) throws {
        let statement = try db.prepare("UPDATE phone_challenges SET attempts = attempts + 1 WHERE id = ?")
        defer { statement.finalize() }
        try statement.bind(id, at: 1)
        _ = try statement.step()
    }

    private static func account(from statement: Statement) throws -> UserAccount {
        guard let id = statement.string(0) else {
            throw AuthError.storage("Missing user id.")
        }
        return UserAccount(
            id: id,
            username: statement.string(1),
            phone: statement.string(2),
            appleUserID: statement.string(3),
            displayName: statement.string(4),
            createdAt: Date(timeIntervalSince1970: statement.double(7))
        )
    }

    private static func makeSession(userID: String, refreshToken: String? = nil) -> AuthSession {
        let resolvedRefreshToken: String
        if let refreshToken {
            resolvedRefreshToken = refreshToken
        } else {
            resolvedRefreshToken = Crypto.randomBytes(32).base64EncodedString()
        }

        return AuthSession(
            userID: userID,
            accessToken: Crypto.randomBytes(32).base64EncodedString(),
            refreshToken: resolvedRefreshToken,
            expiresAt: Date().addingTimeInterval(30 * 24 * 60 * 60)
        )
    }

    private static func sixDigitCode() -> String {
        let random = Crypto.randomBytes(4).reduce(UInt32(0)) { partial, byte in
            (partial << 8) | UInt32(byte)
        }
        return String(format: "%06d", Int(random % 1_000_000))
    }

    private static func appleSubject(
        userIdentifier: String,
        idToken: String?,
        nonce: String
    ) throws -> String {
        let credentialSubject = userIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = try idToken.flatMap { token in
            token.isEmpty ? nil : try applePayload(from: token)
        }

        if let tokenSubject = payload?["sub"] as? String, !tokenSubject.isEmpty {
            if !credentialSubject.isEmpty, tokenSubject != credentialSubject {
                throw AuthError.invalidCredentials
            }
        }

        if
            let audience = payload?["aud"] as? String,
            let bundleID = Bundle.main.bundleIdentifier,
            audience != bundleID
        {
            throw AuthError.invalidCredentials
        }

        if
            let tokenNonce = payload?["nonce"] as? String,
            !nonce.isEmpty
        {
            let expectedNonce = Crypto.sha256Hex(nonce)
            guard tokenNonce == expectedNonce || tokenNonce == nonce else {
                throw AuthError.invalidCredentials
            }
        }

        if !credentialSubject.isEmpty {
            return credentialSubject
        }

        if let tokenSubject = payload?["sub"] as? String, !tokenSubject.isEmpty {
            return tokenSubject
        }

        throw AuthError.invalidCredentials
    }

    private static func applePayload(from idToken: String) throws -> [String: Any] {
        let parts = idToken.split(separator: ".")
        guard parts.count >= 2 else { throw AuthError.invalidCredentials }

        var payload = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = payload.count % 4
        if remainder > 0 {
            payload += String(repeating: "=", count: 4 - remainder)
        }

        guard
            let data = Data(base64Encoded: payload),
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            !json.isEmpty
        else {
            throw AuthError.invalidCredentials
        }
        return json
    }
}

private struct StoredChallenge {
    let id: String
    let phone: String
    let codeHash: Data
    let expiresAt: Double
    let attempts: Int
}

private extension SQLiteError {
    var isConstraintFailure: Bool {
        switch self {
        case .failure(let code, _):
            return code == SQLITE_CONSTRAINT
        }
    }
}
