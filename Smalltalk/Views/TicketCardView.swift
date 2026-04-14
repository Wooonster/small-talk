import SwiftUI

struct TicketCardView: View {
    let card: TopicCard
    let tone: ToneStyle
    let isFlipped: Bool

    private var variant: ToneVariant {
        card.variant(for: tone)
    }

    var body: some View {
        ZStack(alignment: .top) {
            hangingStub

            ZStack {
                TicketCardFront(card: card, variant: variant, tone: tone)
                    .opacity(isFlipped ? 0 : 1)

                TicketCardBack(card: card, variant: variant, tone: tone)
                    .opacity(isFlipped ? 1 : 0)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            }
            .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.75)
            .padding(.top, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var hangingStub: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(TicketPalette.mintDeep.opacity(0.28))
                .frame(width: 150, height: 38)
                .overlay(
                    HStack(spacing: 48) {
                        Circle().fill(TicketPalette.paper.opacity(0.92)).frame(width: 10, height: 10)
                        Circle().fill(TicketPalette.paper.opacity(0.92)).frame(width: 10, height: 10)
                    }
                )

            Capsule(style: .continuous)
                .fill(TicketPalette.mint.opacity(0.45))
                .frame(width: 2, height: 22)
        }
    }
}

private struct TicketCardFront: View {
    let card: TopicCard
    let variant: ToneVariant
    let tone: ToneStyle

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [TicketPalette.mint, TicketPalette.mintDeep],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(TicketPalette.paper)
                .padding(12)

            VStack(alignment: .leading, spacing: 8) {
                topHeader

                VStack(alignment: .leading, spacing: 14) {
                    Text(card.title)
                        .font(.system(size: 30, weight: .bold, design: .serif))
                        .foregroundStyle(TicketPalette.ink)
                        .minimumScaleFactor(0.75)
                        .lineLimit(3)

                    Text(card.hookLine)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(TicketPalette.ink.opacity(0.74))
                        .lineSpacing(2)
                        .lineLimit(2)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Suggested opener")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(TicketPalette.mintDeep.opacity(0.75))

                    Text("\"\(variant.opener)\"")
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(TicketPalette.ink)
                        .lineLimit(2)
                }

                if let rescue = card.rescuePrompts.first {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("IF STUCK")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(TicketPalette.coral.opacity(0.85))

                        Text(rescue.suggestedReply)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(TicketPalette.ink.opacity(0.72))
                            .lineLimit(1)
                    }
                }

                Divider()
                    .overlay(TicketPalette.mintDeep.opacity(0.2))

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(card.scene.title.uppercased())
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .tracking(1.5)
                        Text(card.scene.subtitle)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(TicketPalette.ink.opacity(0.62))
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(tone.label.uppercased())
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(1.5)
                        Text("Tap to flip")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(TicketPalette.ink.opacity(0.58))
                    }
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        .shadow(color: TicketPalette.mintDeep.opacity(0.18), radius: 30, x: 0, y: 22)
    }

    private var topHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("TICKET TO TALK")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(TicketPalette.paper)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        Capsule(style: .continuous)
                            .fill(TicketPalette.mintDeep.opacity(0.96))
                    )

                Text("Route \(card.scene.routeCode)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(TicketPalette.mintDeep.opacity(0.65))
            }

            Spacer()

            Circle()
                .strokeBorder(TicketPalette.mintDeep.opacity(0.22), lineWidth: 1.5)
                .background(Circle().fill(TicketPalette.paperShadow.opacity(0.6)))
                .frame(width: 42, height: 42)
                .overlay(
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(TicketPalette.mintDeep)
                )
        }
    }
}

private struct TicketCardBack: View {
    let card: TopicCard
    let variant: ToneVariant
    let tone: ToneStyle

    @State private var showTranslations = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [TicketPalette.ink, TicketPalette.mintDeep],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(TicketPalette.paper.opacity(0.98))
                .padding(12)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(card.scene.title.uppercased())
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .tracking(1.5)
                            .foregroundStyle(TicketPalette.mintDeep.opacity(0.76))

                        Text("Sample conversation")
                            .font(.system(size: 26, weight: .bold, design: .serif))
                            .foregroundStyle(TicketPalette.ink)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 8) {
                        TicketChip(text: tone.label, isActive: true)

                        if card.dialogues.contains(where: { $0.translation != nil }) {
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    showTranslations.toggle()
                                }
                            } label: {
                                Text("ZH / EN")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .tracking(1.1)
                                    .foregroundStyle(showTranslations ? TicketPalette.paper : TicketPalette.mintDeep)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(showTranslations ? TicketPalette.mintDeep : TicketPalette.mintDeep.opacity(0.12))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(spacing: 12) {
                    ForEach(Array(card.dialogues.prefix(4))) { turn in
                        dialogueRow(turn, showTranslation: showTranslations)
                    }
                }

                Divider()
                    .overlay(TicketPalette.mintDeep.opacity(0.2))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Cold moment rescue")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(TicketPalette.mintDeep.opacity(0.78))

                    ForEach(card.rescuePrompts.prefix(2)) { prompt in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(prompt.situation)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(TicketPalette.ink.opacity(0.56))
                            Text("\"\(prompt.suggestedReply)\"")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(TicketPalette.ink)
                        }
                    }
                }

                Text("Follow-up line: \(variant.followUp)")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(TicketPalette.ink.opacity(0.7))
                    .lineLimit(2)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        .shadow(color: TicketPalette.ink.opacity(0.18), radius: 30, x: 0, y: 22)
    }

    private func dialogueRow(_ turn: DialogueTurn, showTranslation: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(turn.speaker == .you ? "YOU" : "THEM")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(1.3)
                .foregroundStyle(turn.speaker == .you ? TicketPalette.coral : TicketPalette.mintDeep)
                .frame(width: 48, alignment: .leading)

            VStack(alignment: .leading, spacing: 3) {
                Text(turn.text)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink)

                if showTranslation, let translation = turn.translation {
                    Text(translation)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(TicketPalette.ink.opacity(0.56))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct TicketSnippetCard: View {
    let card: TopicCard
    let isSaved: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [TicketPalette.paper, TicketPalette.paperShadow.opacity(0.78)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(TicketPalette.mintDeep.opacity(0.15), lineWidth: 1)

            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ROUTE \(card.scene.routeCode)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(TicketPalette.mintDeep.opacity(0.72))
                        Text(card.title)
                            .font(.system(size: 22, weight: .bold, design: .serif))
                            .foregroundStyle(TicketPalette.ink)
                            .lineLimit(2)
                    }

                    Spacer()

                    Image(systemName: isSaved ? "bookmark.fill" : "arrow.up.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(isSaved ? TicketPalette.coral : TicketPalette.mintDeep)
                        .padding(10)
                        .background(Circle().fill(TicketPalette.paper))
                }

                Text(card.hookLine)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(TicketPalette.ink.opacity(0.68))
                    .lineLimit(2)

                HStack {
                    TicketChip(text: card.scene.title, isActive: true)
                    Spacer()
                    Text("\(card.rescuePrompts.count) rescue lines")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(TicketPalette.ink.opacity(0.56))
                }
            }
            .padding(22)
        }
    }
}
