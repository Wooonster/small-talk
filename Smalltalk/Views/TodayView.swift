import SwiftUI

struct TodayView: View {
    @ObservedObject var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isFlipped = false
    @State private var cardOffset: CGFloat = 0
    @State private var introVisible = false

    private var activeIndex: Int {
        store.cards.firstIndex(where: { $0.id == store.activeCardID }) ?? 0
    }

    var body: some View {
        ZStack {
            TicketBackdrop()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    TicketSectionTitle(
                        eyebrow: store.todayEyebrow,
                        title: "One conversation, less pressure.",
                        bodyText: "Flip the ticket for a sample dialogue, slide sideways for the next topic, then jump into practice when one feels right."
                    )

                    if let card = store.activeCard {
                        cardShowcase(card)
                        toneRail
                        bottomActions(for: card)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.65, dampingFraction: 0.82)) {
                introVisible = true
            }
        }
    }

    private func cardShowcase(_ card: TopicCard) -> some View {
        VStack(spacing: 18) {
            TicketCardView(card: card, tone: store.selectedTone, isFlipped: isFlipped)
                .scaleEffect(introVisible ? 1 : 0.96)
                .opacity(introVisible ? 1 : 0.25)
                .offset(x: cardOffset, y: introVisible ? 0 : 28)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(reduceMotion ? .easeInOut(duration: 0.16) : .spring(response: 0.55, dampingFraction: 0.82)) {
                        isFlipped.toggle()
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 14)
                        .onChanged { value in
                            cardOffset = value.translation.width
                        }
                        .onEnded { value in
                            handleDragEnd(value)
                        }
                )

            HStack(spacing: 10) {
                Text("Card \(activeIndex + 1) of \(store.cards.count)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink.opacity(0.64))

                Spacer()

                HStack(spacing: 8) {
                    ForEach(store.cards.indices, id: \.self) { index in
                        Capsule(style: .continuous)
                            .fill(index == activeIndex ? TicketPalette.mintDeep : TicketPalette.mintDeep.opacity(0.18))
                            .frame(width: index == activeIndex ? 24 : 8, height: 8)
                    }
                }
                .frame(maxWidth: 140, alignment: .trailing)
            }
        }
    }

    private var toneRail: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Say it in a different tone")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(TicketPalette.ink)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ToneStyle.allCases) { tone in
                        Button {
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
                                store.selectTone(tone)
                                isFlipped = false
                            }
                        } label: {
                            TicketChip(text: tone.label, isActive: store.selectedTone == tone)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func bottomActions(for card: TopicCard) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                actionButton(
                    title: store.isSaved(card) ? "Saved" : "Save",
                    symbol: store.isSaved(card) ? "bookmark.fill" : "bookmark"
                ) {
                    store.toggleSaved(for: card)
                }

                actionButton(title: "Change tone", symbol: "arrow.triangle.2.circlepath") {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
                        store.cycleTone()
                        isFlipped = false
                    }
                }

                actionButton(title: "Practice", symbol: "bubble.left.and.text.bubble.right.fill") {
                    store.selectedTab = .practice
                }
            }

            if isFlipped {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Keep it going")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(TicketPalette.ink)

                    ForEach(card.rescuePrompts.prefix(2)) { prompt in
                        Text("• \(prompt.suggestedReply)")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(TicketPalette.ink.opacity(0.72))
                    }
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(TicketPalette.paper.opacity(0.88))
                )
            }
        }
    }

    private func actionButton(title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .bold))
                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            }
            .foregroundStyle(TicketPalette.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(TicketPalette.paper.opacity(0.88))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(TicketPalette.mintDeep.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func handleDragEnd(_ value: DragGesture.Value) {
        let threshold: CGFloat = 110
        let translation = value.translation.width

        guard abs(translation) > threshold else {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
                cardOffset = 0
            }
            return
        }

        let moveLeft = translation < 0

        withAnimation(.easeIn(duration: 0.16)) {
            cardOffset = moveLeft ? -520 : 520
            isFlipped = false
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            if moveLeft {
                store.goToNextCard()
            } else {
                store.goToPreviousCard()
            }

            cardOffset = moveLeft ? 180 : -180

            withAnimation(.spring(response: 0.56, dampingFraction: 0.82)) {
                cardOffset = 0
            }
        }
    }
}
