import SwiftUI

enum TicketPalette {
    static let mist = Color(red: 0.90, green: 0.97, blue: 0.95)
    static let mint = Color(red: 0.39, green: 0.82, blue: 0.77)
    static let mintDeep = Color(red: 0.11, green: 0.56, blue: 0.52)
    static let paper = Color(red: 0.99, green: 0.98, blue: 0.93)
    static let paperShadow = Color(red: 0.88, green: 0.93, blue: 0.90)
    static let ink = Color(red: 0.10, green: 0.19, blue: 0.18)
    static let fog = Color(red: 0.79, green: 0.87, blue: 0.84)
    static let coral = Color(red: 0.98, green: 0.58, blue: 0.49)
}

struct TicketBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [TicketPalette.mist, TicketPalette.fog.opacity(0.45), TicketPalette.paper],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                ForEach(0..<6, id: \.self) { row in
                    HStack(spacing: 14) {
                        ForEach(0..<5, id: \.self) { column in
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(row.isMultiple(of: 2) ? TicketPalette.mint.opacity(0.17) : TicketPalette.paper.opacity(0.55))
                                .frame(width: CGFloat(76 + (column * 8)), height: 46)
                                .rotationEffect(.degrees(Double((row * 7) - (column * 5))))
                        }
                    }
                    .offset(x: row.isMultiple(of: 2) ? -44 : 52)
                }
            }
            .blur(radius: 0.3)
            .opacity(0.55)
            .padding(.top, -60)
        }
    }
}

struct TicketSectionTitle: View {
    let eyebrow: String
    let title: String
    let bodyText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow.uppercased())
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .tracking(1.5)
                .foregroundStyle(TicketPalette.mintDeep.opacity(0.7))
                .lineLimit(1)

            Text(title)
                .font(.system(size: 24, weight: .bold, design: .serif))
                .foregroundStyle(TicketPalette.ink)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            if !bodyText.isEmpty {
                Text(bodyText)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(TicketPalette.ink.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct TicketChip: View {
    let text: String
    var isActive = false

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(isActive ? TicketPalette.paper : TicketPalette.ink.opacity(0.78))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? TicketPalette.mintDeep : TicketPalette.paper.opacity(0.86))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(TicketPalette.mintDeep.opacity(isActive ? 0 : 0.18), lineWidth: 1)
            )
    }
}
