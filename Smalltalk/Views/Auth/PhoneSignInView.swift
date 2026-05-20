import SwiftUI

struct PhoneSignInView: View {
    @ObservedObject var authStore: AuthStore
    let onFinished: () -> Void

    @State private var phone: String = ""
    @State private var code: String = ""
    @State private var challenge: PhoneChallenge?

    private var canSendCode: Bool {
        phone.trimmingCharacters(in: .whitespaces).count >= 6
    }

    private var canVerify: Bool {
        code.count == 6 && challenge != nil
    }

    var body: some View {
        ZStack {
            TicketBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    TicketSectionTitle(
                        eyebrow: challenge == nil ? "Phone sign-in" : "Enter code",
                        title: challenge == nil ? "What's your number?" : "Check your messages.",
                        bodyText: challenge == nil
                            ? "We'll text you a 6-digit code."
                            : "Enter the 6-digit code sent to \(phone)."
                    )

                    if challenge == nil {
                        phoneStep
                    } else {
                        codeStep
                    }

                    if let error = authStore.lastError {
                        AuthErrorBanner(error: error)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Phone sign-in")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var phoneStep: some View {
        VStack(spacing: 14) {
            TextField("Phone number", text: $phone)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )

            Button(action: sendCode) {
                HStack {
                    if authStore.isBusy {
                        ProgressView().progressViewStyle(.circular).tint(TicketPalette.paper)
                    } else {
                        Text("Send code")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(TicketPalette.paper)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(canSendCode ? TicketPalette.mintDeep : TicketPalette.mintDeep.opacity(0.4))
                )
            }
            .disabled(!canSendCode || authStore.isBusy)
        }
    }

    private var codeStep: some View {
        VStack(spacing: 14) {
            TextField("000000", text: $code)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .multilineTextAlignment(.center)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
                .onChange(of: code) { _, newValue in
                    if newValue.count > 6 {
                        code = String(newValue.prefix(6))
                    }
                }

            Button(action: verify) {
                HStack {
                    if authStore.isBusy {
                        ProgressView().progressViewStyle(.circular).tint(TicketPalette.paper)
                    } else {
                        Text("Verify")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(TicketPalette.paper)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(canVerify ? TicketPalette.mintDeep : TicketPalette.mintDeep.opacity(0.4))
                )
            }
            .disabled(!canVerify || authStore.isBusy)

            HStack {
                Button("Resend code") {
                    sendCode()
                }
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(TicketPalette.mintDeep)

                Spacer()

                Button("Change number") {
                    challenge = nil
                    code = ""
                }
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(TicketPalette.mintDeep)
            }
            .padding(.top, 6)
        }
    }

    private func sendCode() {
        Task {
            if let result = await authStore.startPhoneChallenge(phone: phone) {
                challenge = result
            }
        }
    }

    private func verify() {
        guard let challenge else { return }
        Task {
            await authStore.verifyPhoneCode(
                challengeID: challenge.id,
                code: code,
                displayName: nil
            )
            if case .signedIn = authStore.state {
                onFinished()
            }
        }
    }
}
