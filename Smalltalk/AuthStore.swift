import Combine
import Foundation

@MainActor
final class AuthStore: ObservableObject {
    @Published private(set) var state: AuthState = .unknown
    @Published private(set) var isBusy: Bool = false
    @Published var lastError: AuthError?

    let userIDChanged = PassthroughSubject<String?, Never>()

    private let provider: AuthProvider

    init(provider: AuthProvider) {
        self.provider = provider
    }

    func bootstrap() async {
        if let session = SessionStore.load() {
            let account = SessionStore.loadAccount() ?? UserAccount(
                id: session.userID,
                username: nil,
                phone: nil,
                appleUserID: nil,
                displayName: nil,
                createdAt: Date()
            )
            state = .signedIn(account)
            userIDChanged.send(account.id)
        } else {
            state = .guest
            userIDChanged.send(nil)
        }
    }

    func signIn(username: String, password: String) async {
        await perform {
            let (account, session) = try await self.provider.signIn(
                username: username,
                password: password
            )
            try SessionStore.save(session)
            try SessionStore.saveAccount(account)
            self.state = .signedIn(account)
            self.userIDChanged.send(account.id)
        }
    }

    func signUp(username: String, password: String, displayName: String?) async {
        await perform {
            let (account, session) = try await self.provider.signUp(
                username: username,
                password: password,
                displayName: displayName
            )
            try SessionStore.save(session)
            try SessionStore.saveAccount(account)
            self.state = .signedIn(account)
            self.userIDChanged.send(account.id)
        }
    }

    func signInWithApple(
        userIdentifier: String,
        idToken: String?,
        nonce: String,
        displayName: String?
    ) async {
        await perform {
            let (account, session) = try await self.provider.signInWithApple(
                userIdentifier: userIdentifier,
                idToken: idToken,
                nonce: nonce,
                displayName: displayName
            )
            try SessionStore.save(session)
            try SessionStore.saveAccount(account)
            self.state = .signedIn(account)
            self.userIDChanged.send(account.id)
        }
    }

    func startPhoneChallenge(phone: String) async -> PhoneChallenge? {
        isBusy = true
        defer { isBusy = false }
        do {
            let challenge = try await provider.startPhoneChallenge(phone: phone)
            lastError = nil
            return challenge
        } catch let authError as AuthError {
            lastError = authError
        } catch {
            lastError = .unknown(error.localizedDescription)
        }
        return nil
    }

    func verifyPhoneCode(challengeID: String, code: String, displayName: String?) async {
        await perform {
            let (account, session) = try await self.provider.verifyPhoneCode(
                challengeID: challengeID,
                code: code,
                displayName: displayName
            )
            try SessionStore.save(session)
            try SessionStore.saveAccount(account)
            self.state = .signedIn(account)
            self.userIDChanged.send(account.id)
        }
    }

    func continueAsGuest() {
        state = .guest
        userIDChanged.send(nil)
    }

    func signOut() async {
        isBusy = true
        defer { isBusy = false }
        if let session = SessionStore.load() {
            try? await provider.signOut(session)
        }
        try? SessionStore.clear()
        state = .guest
        userIDChanged.send(nil)
    }

    private func perform(_ block: () async throws -> Void) async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await block()
            lastError = nil
        } catch let authError as AuthError {
            lastError = authError
        } catch {
            lastError = .unknown(error.localizedDescription)
        }
    }
}
