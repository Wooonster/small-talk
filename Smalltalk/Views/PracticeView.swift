import SwiftUI

struct PracticeView: View {
    @ObservedObject var store: AppStore
    @FocusState private var isInputFocused: Bool
    @State private var draft = ""
    @State private var shareContext: ShareStudioContext?
    @State private var shareSheetDetent: PresentationDetent = .fraction(0.78)

    private var practiceKey: String {
        "\(store.activeCardID)-\(store.selectedTone.rawValue)"
    }

    var body: some View {
        Group {
            if let card = store.activeCard {
                VStack(spacing: 0) {
                    ScrollViewReader { proxy in
                        ScrollView(showsIndicators: false) {
                            VStack(alignment: .leading, spacing: 18) {
                                TicketSectionTitle(
                                    eyebrow: "Practice",
                                    title: "Rehearse the next two turns.",
                                    bodyText: "The mock partner stays inside the selected scene. Keep it short, curious, and easy to answer."
                                )

                                practiceHeader(card: card)
                                rescueRail(card: card)
                                messageList(card: card)
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 12)
                            .padding(.bottom, 100)
                        }
                        .onChange(of: store.currentPracticeMessages.count) { _, _ in
                            if let last = store.currentPracticeMessages.last {
                                withAnimation(.easeOut(duration: 0.22)) {
                                    proxy.scrollTo(last.id, anchor: .bottom)
                                }
                            }
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .simultaneousGesture(TapGesture().onEnded { isInputFocused = false })
                    }

                    inputBar
                }
                .task(id: practiceKey) {
                    await store.preparePractice()
                }
            } else {
                ContentUnavailableView("No Card Selected", systemImage: "ticket", description: Text("Pick a topic from Today or Scenes to begin."))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { TicketBackdrop().ignoresSafeArea() }
        .sheet(item: $shareContext) { context in
            ShareStudioSheet(context: context, sheetDetent: $shareSheetDetent)
                .presentationDetents([.fraction(0.78), .large], selection: $shareSheetDetent)
                .presentationContentInteraction(.resizes)
                .presentationDragIndicator(.visible)
        }
    }

    private func practiceHeader(card: TopicCard) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(card.scene.title.uppercased())
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(TicketPalette.mintDeep.opacity(0.74))

                    Text(card.title)
                        .font(.system(size: 28, weight: .bold, design: .serif))
                        .foregroundStyle(TicketPalette.ink)
                }

                Spacer()

                Button {
                    store.selectedTab = .today
                } label: {
                    Image(systemName: "ticket.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(TicketPalette.paper)
                        .padding(12)
                        .background(Circle().fill(TicketPalette.mintDeep))
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ToneStyle.allCases) { tone in
                        Button {
                            store.selectTone(tone)
                        } label: {
                            TicketChip(text: tone.label, isActive: store.selectedTone == tone)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(TicketPalette.paper.opacity(0.88))
        )
    }

    private func rescueRail(card: TopicCard) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick rescue lines")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(TicketPalette.ink)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(card.rescuePrompts) { prompt in
                        Button {
                            draft = prompt.suggestedReply
                            isInputFocused = true
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(prompt.situation)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(TicketPalette.mintDeep.opacity(0.7))
                                Text(prompt.suggestedReply)
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(TicketPalette.ink)
                                    .lineLimit(3)
                            }
                            .padding(14)
                            .frame(width: 230, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .fill(TicketPalette.paper.opacity(0.92))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func messageList(card: TopicCard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(store.currentPracticeMessages) { message in
                HStack {
                    if message.role == .assistant {
                        messageBubble(message, tint: TicketPalette.paper, alignment: .leading)
                        Spacer(minLength: 40)
                    } else {
                        Spacer(minLength: 40)
                        messageBubble(message, tint: TicketPalette.mint.opacity(0.9), alignment: .trailing)
                    }
                }
                .id(message.id)
            }

            if store.isPracticeLoading {
                HStack {
                    ProgressView()
                        .tint(TicketPalette.mintDeep)
                    Text("Partner is thinking...")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(TicketPalette.ink.opacity(0.6))
                }
                .padding(.horizontal, 6)
            }

            if store.currentPracticeMessages.count >= 5 {
                feedbackSummaryCard
            }

            if store.currentPracticeMessages.count >= 3 {
                sharePracticeRecapButton(card: card)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sharePracticeRecapButton(card: TopicCard) -> some View {
        Button {
            let recap = PracticeShareRecap(
                card: card,
                tone: store.selectedTone,
                messages: store.currentPracticeMessages,
                feedbackSummary: store.currentFeedbackSummary
            )
            shareSheetDetent = .fraction(0.78)
            shareContext = ShareStudioContext(
                card: card,
                tone: store.selectedTone,
                practiceRecap: recap,
                initialContentType: .practiceRecap
            )
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.and.arrow.up.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(TicketPalette.paper)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(TicketPalette.mintDeep))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Share recap")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(TicketPalette.ink)
                    Text("\(store.currentPracticeMessages.count) turns · dialogue stays hidden by default")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(TicketPalette.ink.opacity(0.56))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(TicketPalette.mintDeep.opacity(0.72))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(TicketPalette.paper.opacity(0.9))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(TicketPalette.mintDeep.opacity(0.14), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Share practice recap")
    }

    private var feedbackSummaryCard: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(TicketPalette.coral)
                .frame(width: 4)
                .clipShape(
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 6) {
                Text("Session note")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(TicketPalette.coral)

                Text(store.currentFeedbackSummary ?? "Keep going — the more you practice, the more natural it gets.")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(TicketPalette.ink.opacity(0.82))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TicketPalette.paper.opacity(0.92))
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(TicketPalette.coral.opacity(0.18), lineWidth: 1)
        )
    }

    private func messageBubble(_ message: PracticeMessage, tint: Color, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 6) {
            Text(message.text)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(TicketPalette.ink)
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(tint)
                )

            if let feedbackHint = message.feedbackHint, message.role == .assistant {
                Text(feedbackHint)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink.opacity(0.52))
                    .padding(.horizontal, 6)
            }
        }
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 12) {
            TextField("Type your next line...", text: $draft, axis: .vertical)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
                .focused($isInputFocused)

            Button {
                let outgoing = draft
                draft = ""
                Task {
                    await store.sendPracticeMessage(outgoing)
                }
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(TicketPalette.paper)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(TicketPalette.mintDeep))
            }
            .buttonStyle(.plain)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 18)
        .background(
            Rectangle()
                .fill(Color(.systemBackground).opacity(0.96))
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
