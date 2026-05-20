import SwiftUI

struct UsernameSignUpView: View {
    @ObservedObject var authStore: AuthStore
    let onFinished: () -> Void

    @State private var username: String = ""
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var displayName: String = ""
    @State private var didSubmitOnce: Bool = false

    private var usernameError: String? {
        let trimmed = username.trimmingCharacters(in: .whitespaces)
        if trimmed.count < 3 { return "Username must be at least 3 characters." }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")
        if trimmed.unicodeScalars.contains(where: { !allowed.contains($0) }) {
            return "Use only letters, numbers, and underscores."
        }
        return nil
    }

    private var passwordError: String? {
        password.count < 8 ? "Password must be at least 8 characters." : nil
    }

    private var confirmError: String? {
        confirmPassword != password ? "Passwords don't match." : nil
    }

    private var canSubmit: Bool {
        usernameError == nil && passwordError == nil && confirmError == nil
    }

    var body: some View {
        ZStack {
            TicketBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    TicketSectionTitle(
                        eyebrow: "Create account",
                        title: "Make it yours.",
                        bodyText: "Pick a handle — everything else is optional."
                    )

                    VStack(spacing: 12) {
                        AuthField(title: "Username", text: $username)
                            .textContentType(.username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        validationLine(usernameError)

                        AuthSecureField(title: "Password", text: $password)
                            .textContentType(.newPassword)
                        validationLine(passwordError)

                        AuthSecureField(title: "Confirm password", text: $confirmPassword)
                            .textContentType(.newPassword)
                        validationLine(confirmError)

                        AuthField(title: "Display name (optional)", text: $displayName)
                            .textContentType(.name)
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
                                Text("Create account")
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
                    .disabled(authStore.isBusy)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Create account")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func validationLine(_ message: String?) -> some View {
        if didSubmitOnce, let message {
            Text(message)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(TicketPalette.coral)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func submit() {
        didSubmitOnce = true
        guard canSubmit else { return }
        let finalDisplayName = displayName.trimmingCharacters(in: .whitespaces).isEmpty ? nil : displayName
        Task {
            await authStore.signUp(
                username: username.trimmingCharacters(in: .whitespaces),
                password: password,
                displayName: finalDisplayName
            )
            if case .signedIn = authStore.state {
                onFinished()
            }
        }
    }
}
