import SwiftUI

struct UsernameSignInView: View {
    @ObservedObject var authStore: AuthStore
    let onFinished: () -> Void

    @State private var username: String = ""
    @State private var password: String = ""
    @State private var showSignUp: Bool = false

    private var canSubmit: Bool {
        !username.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
    }

    var body: some View {
        ZStack {
            TicketBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    TicketSectionTitle(
                        eyebrow: "Sign in",
                        title: "Welcome back.",
                        bodyText: "Pick up where you left off."
                    )

                    VStack(spacing: 12) {
                        AuthField(title: "Username", text: $username)
                            .textContentType(.username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        AuthSecureField(title: "Password", text: $password)
                            .textContentType(.password)
                    }

                    if let error = authStore.lastError {
                        AuthErrorBanner(error: error)
                    }

                    Button(action: submit) {
                        HStack {
                            if authStore.isBusy {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(TicketPalette.paper)
                            } else {
                                Text("Sign in")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .foregroundStyle(TicketPalette.paper)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(canSubmit ? TicketPalette.mintDeep : TicketPalette.mintDeep.opacity(0.4))
                        )
                    }
                    .disabled(!canSubmit || authStore.isBusy)

                    Button {
                        showSignUp = true
                    } label: {
                        Text("No account? Create one.")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(TicketPalette.mintDeep)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Sign in")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showSignUp) {
            UsernameSignUpView(authStore: authStore, onFinished: onFinished)
        }
    }

    private func submit() {
        Task {
            await authStore.signIn(username: username, password: password)
            if case .signedIn = authStore.state {
                onFinished()
            }
        }
    }
}

struct AuthField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        TextField(title, text: $text)
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(.secondarySystemBackground))
            )
    }
}

struct AuthSecureField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        SecureField(title, text: $text)
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(.secondarySystemBackground))
            )
    }
}
