import SwiftUI

struct TodayView: View {
    @ObservedObject var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isFlipped = false
    @State private var cardOffset: CGFloat = 0
    @State private var introVisible = false
    @State private var shareContext: ShareStudioContext?
    @State private var shareSheetDetent: PresentationDetent = .fraction(0.78)

    private var activeIndex: Int {
        store.cards.firstIndex(where: { $0.id == store.activeCardID }) ?? 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            todayHeader

            if let card = store.activeCard {
                cardShowcase(card)
                    .frame(maxHeight: .infinity)

                toneRail
                bottomActions(for: card)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background { TicketBackdrop().ignoresSafeArea() }
        .sheet(item: $shareContext) { context in
            ShareStudioSheet(context: context, sheetDetent: $shareSheetDetent)
                .presentationDetents([.fraction(0.78), .large], selection: $shareSheetDetent)
                .presentationContentInteraction(.resizes)
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.65, dampingFraction: 0.82)) {
                introVisible = true
            }
        }
    }

    private var todayHeader: some View {
        HStack(alignment: .top, spacing: 14) {
            TicketSectionTitle(
                eyebrow: store.todayEyebrow,
                title: "One conversation, less pressure.",
                bodyText: ""
            )
            .layoutPriority(1)

            if let card = store.activeCard {
                shareTicketButton(for: card)
                    .padding(.top, 4)
            }
        }
    }

    private func cardShowcase(_ card: TopicCard) -> some View {
        VStack(spacing: 10) {
            TicketCardView(card: card, tone: store.selectedTone, isFlipped: isFlipped)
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
                .scaleEffect(introVisible ? 1 : 0.96)
                .opacity(introVisible ? 1 : 0.25)
                .offset(x: cardOffset, y: introVisible ? 0 : 28)

            CardPagerScrubber(
                currentIndex: activeIndex,
                totalCount: store.cards.count,
                onSelect: selectCard(at:)
            )
        }
    }

    private func shareTicketButton(for card: TopicCard) -> some View {
        Button {
            shareSheetDetent = .fraction(0.78)
            shareContext = ShareStudioContext(
                card: card,
                tone: store.selectedTone,
                practiceRecap: nil,
                initialContentType: .card
            )
        } label: {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(TicketPalette.paper)
                .frame(width: 48, height: 48)
                .background(
                    Circle()
                        .fill(TicketPalette.mintDeep)
                        .shadow(color: TicketPalette.mintDeep.opacity(0.24), radius: 16, x: 0, y: 8)
                )
                .overlay(
                    Circle()
                        .strokeBorder(TicketPalette.paper.opacity(0.7), lineWidth: 1.5)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Share card")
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

    private func selectCard(at index: Int) {
        guard store.cards.indices.contains(index) else { return }

        withAnimation(reduceMotion ? .easeInOut(duration: 0.12) : .spring(response: 0.36, dampingFraction: 0.84)) {
            store.focus(on: store.cards[index])
            isFlipped = false
            cardOffset = 0
        }
    }
}

private struct CardPagerScrubber: View {
    let currentIndex: Int
    let totalCount: Int
    let onSelect: (Int) -> Void

    @State private var isScrubbing = false

    var body: some View {
        HStack(spacing: 8) {
            Text("Card \(currentIndex + 1) of \(totalCount)")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(TicketPalette.ink.opacity(0.64))
                .fixedSize()
                .layoutPriority(1)

            DotScrubRail(
                currentIndex: currentIndex,
                totalCount: totalCount,
                isScrubbing: isScrubbing,
                onScrubChanged: { index in
                    if index != currentIndex {
                        onSelect(index)
                    }
                },
                onScrubStateChanged: { isScrubbing = $0 }
            )
            .frame(height: isScrubbing ? 24 : 18)
            .animation(.spring(response: 0.28, dampingFraction: 0.86), value: isScrubbing)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Card \(currentIndex + 1) of \(totalCount)")
        .accessibilityHint("Long press the dots, then slide left or right to choose a card.")
    }
}

private struct DotScrubRail: View {
    let currentIndex: Int
    let totalCount: Int
    let isScrubbing: Bool
    let onScrubChanged: (Int) -> Void
    let onScrubStateChanged: (Bool) -> Void

    @State private var scrubIndex: Int?
    @State private var scrubX: CGFloat?

    var body: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let height = max(proxy.size.height, 1)
            let visibleDotCount = visibleDotCount(for: width)
            let displayIndex = scrubIndex ?? currentIndex
            let displayX = scrubX ?? activeX(index: displayIndex, width: width)

            ZStack(alignment: .leading) {
                ForEach(0..<visibleDotCount, id: \.self) { dotIndex in
                    let x = dotX(localIndex: dotIndex, visibleDotCount: visibleDotCount, width: width)
                    let influence = dockInfluence(dotX: x, activeX: displayX, width: width)
                    let size = dotSize(influence: influence)

                    Circle()
                        .fill(TicketPalette.mintDeep.opacity(dotOpacity(at: x, width: width, influence: influence)))
                        .frame(width: size, height: size)
                        .position(x: x, y: height / 2 - yLift(influence: influence))
                }

                Capsule(style: .continuous)
                    .fill(TicketPalette.mintDeep)
                    .frame(width: isScrubbing ? 28 : 22, height: isScrubbing ? 9 : 7)
                    .position(x: displayX, y: height / 2 - (isScrubbing ? 2 : 0))
            }
            .frame(width: width, height: height)
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black.opacity(0.2), location: 0.08),
                        .init(color: .black.opacity(0.72), location: 0.2),
                        .init(color: .black, location: 0.34),
                        .init(color: .black, location: 1)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .contentShape(Rectangle())
            .gesture(scrubGesture(width: width))
            .clipped()
            .onChange(of: currentIndex) { _, newValue in
                guard isScrubbing == false else { return }
                scrubIndex = nil
                scrubX = nil
            }
        }
    }

    private func visibleDotCount(for width: CGFloat) -> Int {
        guard totalCount > 0 else { return 0 }
        let capacity = max(8, Int(width / 12))
        return min(totalCount, capacity)
    }

    private func activeX(index: Int, width: CGFloat) -> CGFloat {
        let bounds = visibleBounds(width: width)
        guard totalCount > 1 else { return (bounds.lowerBound + bounds.upperBound) / 2 }
        let progress = CGFloat(index) / CGFloat(totalCount - 1)
        return bounds.lowerBound + progress * max(bounds.upperBound - bounds.lowerBound, 1)
    }

    private func dotX(localIndex: Int, visibleDotCount: Int, width: CGFloat) -> CGFloat {
        guard visibleDotCount > 1 else { return width / 2 }
        let progress = CGFloat(localIndex) / CGFloat(visibleDotCount - 1)
        return 4 + progress * max(width - 8, 1)
    }

    private func dockInfluence(dotX: CGFloat, activeX: CGFloat, width: CGFloat) -> CGFloat {
        guard isScrubbing else { return 0 }
        let radius = max(width * 0.14, 30)
        let distance = abs(dotX - activeX)
        let linear = max(0, 1 - distance / radius)
        return linear * linear * (3 - 2 * linear)
    }

    private func dotSize(influence: CGFloat) -> CGFloat {
        7 + influence * 4
    }

    private func yLift(influence: CGFloat) -> CGFloat {
        influence * 3
    }

    private func dotOpacity(at x: CGFloat, width: CGFloat, influence: CGFloat) -> Double {
        let fadeWidth = visibleBounds(width: width).lowerBound
        let fadeProgress = min(max(x / max(fadeWidth, 1), 0), 1)
        let baseOpacity = isScrubbing ? 0.26 : 0.17
        return min(baseOpacity + Double(influence) * 0.18, 0.46) * Double(fadeProgress)
    }

    private func visibleBounds(width: CGFloat) -> ClosedRange<CGFloat> {
        let activeHalfWidth: CGFloat = isScrubbing ? 14 : 11
        let leftBound = max(min(width * 0.28, 58), activeHalfWidth + 4)
        let rightBound = max(leftBound, width - activeHalfWidth - 4)
        return leftBound...rightBound
    }

    private func scrubGesture(width: CGFloat) -> some Gesture {
        LongPressGesture(minimumDuration: 0.18)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .local))
            .onChanged { value in
                switch value {
                case .first(true):
                    onScrubStateChanged(true)
                    scrubIndex = currentIndex
                    scrubX = activeX(index: currentIndex, width: width)
                case .second(true, let drag):
                    onScrubStateChanged(true)
                    if let drag {
                        updateScrubPosition(x: drag.location.x, width: width)
                    }
                default:
                    break
                }
            }
            .onEnded { value in
                defer {
                    onScrubStateChanged(false)
                    scrubIndex = nil
                    scrubX = nil
                }

                if case .second(true, let drag) = value, let drag {
                    updateScrubPosition(x: drag.location.x, width: width)
                }
            }
    }

    private func updateScrubPosition(x: CGFloat, width: CGFloat) {
        let resolvedX = clampedVisibleX(x, width: width)
        let resolvedIndex = index(for: resolvedX, width: width)
        scrubIndex = resolvedIndex
        scrubX = resolvedX
        onScrubChanged(resolvedIndex)
    }

    private func index(for x: CGFloat, width: CGFloat) -> Int {
        guard totalCount > 1 else { return 0 }
        let bounds = visibleBounds(width: width)
        let clampedX = clampedVisibleX(x, width: width)
        let progress = (clampedX - bounds.lowerBound) / max(bounds.upperBound - bounds.lowerBound, 1)
        return min(max(Int((progress * CGFloat(totalCount - 1)).rounded()), 0), totalCount - 1)
    }

    private func clampedVisibleX(_ x: CGFloat, width: CGFloat) -> CGFloat {
        let bounds = visibleBounds(width: width)
        return min(max(x, bounds.lowerBound), bounds.upperBound)
    }
}
