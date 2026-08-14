import Foundation

private actor MockAuthStorage {
    struct StoredUser {
        var account: UserAccount
        var password: String?
    }

    private(set) var users: [StoredUser] = []
    private(set) var challenges: [String: PhoneChallenge] = [:]

    init() {
        let demo = UserAccount(
            id: "mock-demo",
            username: "demo",
            phone: nil,
            appleUserID: nil,
            displayName: "Demo User",
            createdAt: Date()
        )
        users.append(StoredUser(account: demo, password: "password"))
    }

    func findByUsername(_ username: String) -> StoredUser? {
        users.first { $0.account.username == username }
    }

    func findByPhone(_ phone: String) -> StoredUser? {
        users.first { $0.account.phone == phone }
    }

    func findByApple(_ appleUserID: String) -> StoredUser? {
        users.first { $0.account.appleUserID == appleUserID }
    }

    func add(_ user: StoredUser) {
        users.append(user)
    }

    func addChallenge(_ challenge: PhoneChallenge) {
        challenges[challenge.id] = challenge
    }

    func challenge(id: String) -> PhoneChallenge? {
        challenges[id]
    }

    func removeChallenge(id: String) {
        challenges.removeValue(forKey: id)
    }
}

final class MockAuthProvider: AuthProvider {
    private let storage = MockAuthStorage()
    private static let delay: Duration = .milliseconds(300)

    func currentSession() async -> AuthSession? { nil }

    func signUp(
        username: String,
        password: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession) {
        try? await Task.sleep(for: Self.delay)
        if await storage.findByUsername(username) != nil {
            throw AuthError.usernameTaken
        }
        let account = UserAccount(
            id: UUID().uuidString,
            username: username,
            phone: nil,
            appleUserID: nil,
            displayName: displayName,
            createdAt: Date()
        )
        await storage.add(.init(account: account, password: password))
        return (account, Self.makeSession(userID: account.id))
    }

    func signIn(
        username: String,
        password: String
    ) async throws -> (UserAccount, AuthSession) {
        try? await Task.sleep(for: Self.delay)
        guard
            let user = await storage.findByUsername(username),
            user.password == password
        else {
            throw AuthError.invalidCredentials
        }
        return (user.account, Self.makeSession(userID: user.account.id))
    }

    func signInWithApple(
        userIdentifier: String,
        idToken: String?,
        nonce: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession) {
        try? await Task.sleep(for: Self.delay)
        let appleID = userIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !appleID.isEmpty else { throw AuthError.invalidCredentials }
        if let existing = await storage.findByApple(appleID) {
            return (existing.account, Self.makeSession(userID: existing.account.id))
        }
        let account = UserAccount(
            id: UUID().uuidString,
            username: nil,
            phone: nil,
            appleUserID: appleID,
            displayName: displayName ?? "Apple user",
            createdAt: Date()
        )
        await storage.add(.init(account: account, password: nil))
        return (account, Self.makeSession(userID: account.id))
    }

    func startPhoneChallenge(phone: String) async throws -> PhoneChallenge {
        try? await Task.sleep(for: Self.delay)
        let challenge = PhoneChallenge(
            id: "mock-challenge",
            phone: phone,
            expiresAt: Date().addingTimeInterval(5 * 60)
        )
        await storage.addChallenge(challenge)
        return challenge
    }

    func verifyPhoneCode(
        challengeID: String,
        code: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession) {
        try? await Task.sleep(for: Self.delay)
        guard let challenge = await storage.challenge(id: challengeID) else {
            throw AuthError.codeExpired
        }
        if challenge.expiresAt < Date() {
            await storage.removeChallenge(id: challengeID)
            throw AuthError.codeExpired
        }
        guard code == "000000" else { throw AuthError.codeIncorrect }
        await storage.removeChallenge(id: challengeID)

        if let existing = await storage.findByPhone(challenge.phone) {
            return (existing.account, Self.makeSession(userID: existing.account.id))
        }

        let account = UserAccount(
            id: UUID().uuidString,
            username: nil,
            phone: challenge.phone,
            appleUserID: nil,
            displayName: displayName,
            createdAt: Date()
        )
        await storage.add(.init(account: account, password: nil))
        return (account, Self.makeSession(userID: account.id))
    }

    func refresh(_ session: AuthSession) async throws -> AuthSession {
        try? await Task.sleep(for: Self.delay)
        return AuthSession(
            userID: session.userID,
            accessToken: UUID().uuidString,
            refreshToken: session.refreshToken,
            expiresAt: Date().addingTimeInterval(60 * 60)
        )
    }

    func signOut(_ session: AuthSession) async throws {
        try? await Task.sleep(for: Self.delay)
    }

    private static func makeSession(userID: String) -> AuthSession {
        AuthSession(
            userID: userID,
            accessToken: UUID().uuidString,
            refreshToken: UUID().uuidString,
            expiresAt: Date().addingTimeInterval(60 * 60)
        )
    }
}
