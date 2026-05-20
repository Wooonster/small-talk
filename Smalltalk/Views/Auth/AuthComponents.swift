import SwiftUI

struct AuthErrorBanner: View {
    let error: AuthError

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(TicketPalette.coral)
                .font(.system(size: 16, weight: .semibold))

            Text(error.errorDescription ?? "Something went wrong.")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(TicketPalette.ink)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(TicketPalette.paper)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(TicketPalette.mintDeep.opacity(0.2), lineWidth: 1)
        )
    }
}

struct AuthLoadingOverlay: View {
    var body: some View {
        ZStack {
            TicketPalette.paper.opacity(0.6)
                .ignoresSafeArea()

            ProgressView()
                .progressViewStyle(.circular)
                .tint(TicketPalette.mintDeep)
                .padding(22)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(TicketPalette.paper)
                        .shadow(color: TicketPalette.paperShadow, radius: 18, y: 8)
                )
        }
    }
}
