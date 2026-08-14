import AuthenticationServices
import SwiftUI

struct SignInWithAppleButton: View {
    @ObservedObject var authStore: AuthStore
    let onFinished: () -> Void

    @State private var currentNonce: String?

    var body: some View {
        AuthenticationServices.SignInWithAppleButton(.signIn) { request in
            let nonce = Self.randomNonceString()
            currentNonce = nonce
            request.requestedScopes = [.fullName]
            request.nonce = Crypto.sha256Hex(nonce)
        } onCompletion: { result in
            handle(result)
        }
        .signInWithAppleButtonStyle(.black)
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func handle(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard
                let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                let nonce = currentNonce,
                !credential.user.isEmpty
            else {
                currentNonce = nil
                authStore.lastError = .unknown("Missing Apple sign-in credentials.")
                return
            }
            currentNonce = nil

            let idToken = credential.identityToken
                .flatMap { String(data: $0, encoding: .utf8) }

            let fullName = credential.fullName
            let displayName: String? = {
                guard let fullName else { return nil }
                let joined = [fullName.givenName, fullName.familyName]
                    .compactMap { $0 }
                    .joined(separator: " ")
                return joined.isEmpty ? nil : joined
            }()

            Task {
                await authStore.signInWithApple(
                    userIdentifier: credential.user,
                    idToken: idToken,
                    nonce: nonce,
                    displayName: displayName
                )
                if case .signedIn = authStore.state {
                    onFinished()
                }
            }

        case .failure(let error):
            currentNonce = nil
            if let asError = error as? ASAuthorizationError, asError.code == .canceled {
                return
            }
            authStore.lastError = .unknown(error.localizedDescription)
        }
    }

    private static func randomNonceString(length: Int = 32) -> String {
        let charset: [Character] =
            Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length
        while remaining > 0 {
            var randoms = [UInt8](repeating: 0, count: 16)
            let status = SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms)
            guard status == errSecSuccess else {
                fatalError("Unable to generate nonce: \(status)")
            }
            for random in randoms where remaining > 0 {
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remaining -= 1
                }
            }
        }
        return result
    }

}
