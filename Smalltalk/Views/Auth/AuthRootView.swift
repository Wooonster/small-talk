import SwiftUI

struct AuthRootView: View {
    @ObservedObject var authStore: AuthStore
    let onFinished: () -> Void

    @State private var showUsername: Bool = false
    @State private var showPhone: Bool = false

    var body: some View {
        AuthScreen(topPadding: 54, compactTopPadding: 30) {
            VStack(alignment: .leading, spacing: 28) {
                header

                VStack(spacing: 12) {
                    SignInWithAppleButton(
                        authStore: authStore,
                        onFinished: onFinished
                    )
                    .frame(maxWidth: .infinity)

                    secondaryButton(title: "Continue with Username") {
                        showUsername = true
                    }

                    secondaryButton(title: "Continue with Phone") {
                        showPhone = true
                    }

                    Button {
                        authStore.continueAsGuest()
                        onFinished()
                    } label: {
                        Text("Continue as Guest")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(TicketPalette.ink.opacity(0.66))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)

                if let error = authStore.lastError {
                    AuthErrorBanner(error: error)
                }
            }
        }
        .navigationDestination(isPresented: $showUsername) {
            UsernameSignInView(authStore: authStore, onFinished: onFinished)
        }
        .navigationDestination(isPresented: $showPhone) {
            PhoneSignInView(authStore: authStore, onFinished: onFinished)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TICKET TO TALK")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(2)
                .foregroundStyle(TicketPalette.mintDeep.opacity(0.75))
                .lineLimit(1)

            Text("Ticket to Talk")
                .font(.system(size: 34, weight: .bold, design: .serif))
                .foregroundStyle(TicketPalette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Text("One line at a time.")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(TicketPalette.ink.opacity(0.72))
        }
    }

    private func secondaryButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(TicketPalette.mintDeep)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(TicketPalette.paper)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(TicketPalette.mintDeep.opacity(0.4), lineWidth: 1.5)
                )
        }
    }
}
