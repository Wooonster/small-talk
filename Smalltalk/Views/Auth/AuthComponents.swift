import SwiftUI
import UIKit

struct AuthScreen<Content: View>: View {
    var topPadding: CGFloat = 24
    var compactTopPadding: CGFloat? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            TicketBackdrop()

            GeometryReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    content()
                        .frame(width: contentWidth(for: proxy.size.width), alignment: .leading)
                        .padding(.top, resolvedTopPadding(for: proxy.size.height))
                        .padding(.bottom, resolvedBottomPadding(for: proxy.size.height))
                        .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
    }

    private func contentWidth(for availableWidth: CGFloat) -> CGFloat {
        let visibleWidth = min(availableWidth, UIScreen.main.bounds.width)
        let sidePadding = horizontalPadding(for: visibleWidth)
        return min(max(visibleWidth - sidePadding * 2, 0), 420)
    }

    private func horizontalPadding(for visibleWidth: CGFloat) -> CGFloat {
        if visibleWidth < 340 { return 16 }
        if visibleWidth < 390 { return 20 }
        return 24
    }

    private func resolvedTopPadding(for availableHeight: CGFloat) -> CGFloat {
        let visibleHeight = min(availableHeight, UIScreen.main.bounds.height)
        let compactPadding = compactTopPadding ?? min(topPadding, 24)
        if visibleHeight < 650 { return min(compactPadding, 18) }
        if visibleHeight < 760 { return compactPadding }
        return topPadding
    }

    private func resolvedBottomPadding(for availableHeight: CGFloat) -> CGFloat {
        let visibleHeight = min(availableHeight, UIScreen.main.bounds.height)
        return visibleHeight < 700 ? 28 : 40
    }
}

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
