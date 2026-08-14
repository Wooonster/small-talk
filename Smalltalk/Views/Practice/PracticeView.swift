import SwiftUI

struct PracticeView: View {
    @ObservedObject var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isInputFocused: Bool
    @StateObject private var voiceCoordinator = VoicePracticeCoordinator()
    @State private var draft = ""
    @State private var inputMode: PracticeInputMode = .voice
    @State private var isVoicePulseActive = false
    @State private var shareContext: ShareStudioContext?
    @State private var shareSheetDetent: PresentationDetent = .fraction(0.78)
    @State private var isDebugModelSettingsPresented = false

    private var practiceKey: String {
        "\(store.activeCardID)-\(store.selectedTone.rawValue)"
    }

    private var voicePrompt: String? {
        guard let card = store.activeCard else { return nil }
        let opener = card.variant(for: store.selectedTone).opener
        return "\(card.title). \(opener)"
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
                                    title: "Talk it through.",
                                    bodyText: "Short turns, warm timing, one scene at a time."
                                )

                                compactPracticeHeader(card: card)
                                toneRail
                                PracticeVoiceStage(
                                    store: store,
                                    voiceCoordinator: voiceCoordinator,
                                    inputMode: $inputMode,
                                    isInputFocused: $isInputFocused,
                                    isVoicePulseActive: $isVoicePulseActive,
                                    isDebugModelSettingsPresented: $isDebugModelSettingsPresented,
                                    reduceMotion: reduceMotion
                                )
                                PracticeRescueRail(
                                    card: card,
                                    draft: $draft,
                                    inputMode: $inputMode,
                                    isInputFocused: $isInputFocused
                                )
                                PracticeTranscriptTimeline(
                                    store: store,
                                    onShare: { sharePracticeRecap(card: card) },
                                    onNewSession: {
                                        voiceCoordinator.cancel()
                                        Task { await store.startFreshPractice() }
                                    }
                                )
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 12)
                            .padding(.bottom, inputMode == .text ? 112 : 28)
                        }
                        .onChange(of: store.currentPracticeMessages.count) { oldCount, newCount in
                            guard newCount > 1, newCount > oldCount else { return }
                            if let last = store.currentPracticeMessages.last {
                                withAnimation(.easeOut(duration: 0.22)) {
                                    proxy.scrollTo(last.id, anchor: .bottom)
                                }
                            }
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .simultaneousGesture(TapGesture().onEnded { isInputFocused = false })
                    }

                    PracticeDock(
                        store: store,
                        voiceCoordinator: voiceCoordinator,
                        draft: $draft,
                        inputMode: $inputMode,
                        isInputFocused: $isInputFocused,
                        voicePrompt: voicePrompt,
                        onSend: { text in
                            Task { await store.sendPracticeMessage(text) }
                        }
                    )
                }
                .task(id: practiceKey) {
                    voiceCoordinator.cancel()
                    voiceCoordinator.startModelPreparation()
                    await store.preparePractice()
                }
                .onAppear {
                    isVoicePulseActive = true
                }
                .onChange(of: inputMode) { _, newMode in
                    if newMode == .voice {
                        isInputFocused = false
                        voiceCoordinator.startModelPreparation()
                    } else {
                        voiceCoordinator.cancel()
                    }
                }
                .onDisappear {
                    voiceCoordinator.cancel()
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
        #if DEBUG
        .sheet(isPresented: $isDebugModelSettingsPresented) {
            PracticeModelDebugSettingsSheet {
                store.reloadPracticeProvider()
                voiceCoordinator.reloadSpeechProvider()
                voiceCoordinator.startModelPreparation()
                Task {
                    await store.preparePractice()
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        #endif
    }

    private func compactPracticeHeader(card: TopicCard) -> some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: card.scene.symbol)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(TicketPalette.paper)
                .frame(width: 44, height: 44)
                .background(Circle().fill(TicketPalette.mintDeep))

            VStack(alignment: .leading, spacing: 4) {
                Text(card.scene.title.uppercased())
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(1.3)
                    .foregroundStyle(TicketPalette.mintDeep.opacity(0.72))

                Text(card.title)
                    .font(.system(size: 21, weight: .bold, design: .serif))
                    .foregroundStyle(TicketPalette.ink)
                    .lineLimit(2)
            }
            .layoutPriority(1)

            Button {
                store.selectedTab = .today
            } label: {
                Image(systemName: "ticket.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(TicketPalette.mintDeep)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(TicketPalette.paper.opacity(0.92)))
                    .overlay(
                        Circle()
                            .strokeBorder(TicketPalette.mintDeep.opacity(0.14), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open today's card")
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(TicketPalette.paper.opacity(0.88))
        )
    }

    private var toneRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(ToneStyle.allCases) { tone in
                    Button {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                            store.selectTone(tone)
                            voiceCoordinator.cancel()
                        }
                    } label: {
                        TicketChip(text: tone.label, isActive: store.selectedTone == tone)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func sharePracticeRecap(card: TopicCard) {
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
    }
}
