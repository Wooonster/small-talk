import Foundation

protocol AuthProvider {
    func currentSession() async -> AuthSession?

    func signUp(
        username: String,
        password: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession)

    func signIn(
        username: String,
        password: String
    ) async throws -> (UserAccount, AuthSession)

    func signInWithApple(
        userIdentifier: String,
        idToken: String?,
        nonce: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession)

    func startPhoneChallenge(phone: String) async throws -> PhoneChallenge

    func verifyPhoneCode(
        challengeID: String,
        code: String,
        displayName: String?
    ) async throws -> (UserAccount, AuthSession)

    func refresh(_ session: AuthSession) async throws -> AuthSession

    func signOut(_ session: AuthSession) async throws
}
