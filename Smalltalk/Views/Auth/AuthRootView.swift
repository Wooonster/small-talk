import SwiftUI

struct AuthRootView: View {
    @ObservedObject var authStore: AuthStore
    let onFinished: () -> Void

    @State private var showUsername: Bool = false
    @State private var showPhone: Bool = false

    var body: some View {
        ZStack {
            TicketBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header

                    VStack(spacing: 12) {
                        SignInWithAppleButton(
                            authStore: authStore,
                            onFinished: onFinished
                        )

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
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                    }

                    if let error = authStore.lastError {
                        AuthErrorBanner(error: error)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 40)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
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

            Text("Ticket to Talk")
                .font(.system(size: 34, weight: .bold, design: .serif))
                .foregroundStyle(TicketPalette.ink)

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
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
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
