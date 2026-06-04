import SwiftUI

private enum PracticeInputMode: String, CaseIterable, Identifiable {
    case voice
    case text

    var id: String { rawValue }

    var label: String {
        switch self {
        case .voice: "Voice"
        case .text: "Type"
        }
    }

    var symbol: String {
        switch self {
        case .voice: "waveform"
        case .text: "keyboard"
        }
    }
}

private enum VoicePracticePhase: Equatable {
    case idle
    case listening
    case processing
    case speaking

    var title: String {
        switch self {
        case .idle: "Ready"
        case .listening: "Listening"
        case .processing: "Shaping your line"
        case .speaking: "Partner speaking"
        }
    }

    var detail: String {
        switch self {
        case .idle: "Start a short turn"
        case .listening: "Keep it natural"
        case .processing: "Turning speech into practice"
        case .speaking: "Hear the reply"
        }
    }

    var symbol: String {
        switch self {
        case .idle: "mic.fill"
        case .listening: "stop.fill"
        case .processing: "waveform.path"
        case .speaking: "speaker.wave.2.fill"
        }
    }

    var tint: Color {
        switch self {
        case .idle: TicketPalette.mintDeep
        case .listening: TicketPalette.coral
        case .processing: TicketPalette.ink
        case .speaking: TicketPalette.mintDeep
        }
    }

    init(status: VoicePracticeStatus) {
        switch status {
        case .idle, .failed:
            self = .idle
        case .preparing, .transcribing, .sending:
            self = .processing
        case .listening:
            self = .listening
        case .speaking:
            self = .speaking
        }
    }
}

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
    #if DEBUG
    @State private var isDebugModelSettingsPresented = false
    #endif

    private var practiceKey: String {
        "\(store.activeCardID)-\(store.selectedTone.rawValue)"
    }

    private var voicePhase: VoicePracticePhase {
        VoicePracticePhase(status: voiceCoordinator.status)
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
                                voiceStage(card: card)
                                rescueRail(card: card)
                                transcriptTimeline(card: card)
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

                    practiceDock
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

    private func voiceStage(card: TopicCard) -> some View {
        VStack(spacing: 18) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("VOICE CHAT")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.3)
                        .foregroundStyle(TicketPalette.mintDeep.opacity(0.7))

                    Text(voicePhase.title)
                        .font(.system(size: 23, weight: .bold, design: .serif))
                        .foregroundStyle(TicketPalette.ink)
                }

                Spacer()

                #if DEBUG
                debugModelSettingsButton
                #endif
                voiceEngineBadge
                modeToggle
            }

            voiceStatusDisplay
            waveformStrip

            if let latestAssistant = latestAssistantMessage {
                voiceCaption(title: "Partner", text: latestAssistant.text, symbol: "speaker.wave.2.fill")
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(TicketPalette.paper.opacity(0.9))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(TicketPalette.mintDeep.opacity(0.12), lineWidth: 1)
        )
    }

    private var voiceModelBadgeText: String {
        guard voiceCoordinator.usesOnDeviceModels else {
            if voiceCoordinator.engineName.localizedCaseInsensitiveContains("U2-ASR") {
                return voiceCoordinator.engineName.localizedCaseInsensitiveContains("U2-TTS") ? "U2 Voice" : "U2 ASR"
            }
            return "Fallback"
        }

        switch voiceCoordinator.modelStatus {
        case .unavailable, .idle:
            return "Model"
        case .downloading(let percent):
            return "Model \(percent)%"
        case .loading:
            return "Loading"
        case .ready:
            return "Ready"
        case .failed(_):
            return "Model off"
        }
    }

    private var voiceModelBadgeTint: Color {
        guard voiceCoordinator.usesOnDeviceModels else {
            if voiceCoordinator.engineName.localizedCaseInsensitiveContains("U2-ASR") {
                switch voiceCoordinator.modelStatus {
                case .failed(_):
                    return TicketPalette.coral
                default:
                    return TicketPalette.mintDeep
                }
            }
            return TicketPalette.coral
        }

        switch voiceCoordinator.modelStatus {
        case .failed(_):
            return TicketPalette.coral
        case .loading, .downloading(_):
            return TicketPalette.ink
        case .ready:
            return TicketPalette.mintDeep
        case .unavailable, .idle:
            return TicketPalette.mintDeep.opacity(0.72)
        }
    }

    private var voiceModelDetailText: String? {
        guard voiceCoordinator.usesOnDeviceModels else {
            if voiceCoordinator.engineName.localizedCaseInsensitiveContains("U2-ASR") {
                switch voiceCoordinator.modelStatus {
                case .failed(let message):
                    return "U2 setup failed: \(message)"
                default:
                    return voiceCoordinator.engineName.localizedCaseInsensitiveContains("U2-TTS")
                        ? "U2-ASR + U2-TTS ready"
                        : "U2-ASR ready"
                }
            }
            return nil
        }

        switch voiceCoordinator.modelStatus {
        case .unavailable, .idle:
            return nil
        case .downloading(let percent):
            if percent <= 0 {
                return "Downloading voice model"
            }
            return "Downloading voice model \(percent)%"
        case .loading:
            return "Loading voice model"
        case .ready:
            return "Voice model ready"
        case .failed(let message):
            return "Model setup failed: \(message)"
        }
    }

    private var voiceEngineBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(voiceModelBadgeTint)
                .frame(width: 7, height: 7)

            Text(voiceModelBadgeText)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(TicketPalette.ink.opacity(0.58))
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background(
            Capsule(style: .continuous)
                .fill(TicketPalette.mist.opacity(0.7))
        )
        .accessibilityLabel("Voice engine \(voiceCoordinator.engineName)")
    }

    #if DEBUG
    private var debugModelSettingsButton: some View {
        Button {
            isDebugModelSettingsPresented = true
        } label: {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(TicketPalette.mintDeep)
                .frame(width: 34, height: 34)
                .background(Circle().fill(TicketPalette.mist.opacity(0.78)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Model settings")
    }
    #endif

    private var voiceDetailText: String {
        switch voiceCoordinator.status {
        case .idle:
            if let lastTranscript = voiceCoordinator.lastTranscript {
                return "Last heard: \(lastTranscript)"
            }
            if let voiceModelDetailText {
                return voiceModelDetailText
            }
            return voicePhase.detail
        case .preparing:
            return voiceModelDetailText ?? "Preparing \(voiceCoordinator.engineName)"
        case .listening:
            return voicePhase.detail
        case .transcribing:
            return "Transcribing your line"
        case .sending:
            return "Sending it to your partner"
        case .speaking:
            return "Playing the reply"
        case .failed(let message):
            return message
        }
    }

    private var voiceStatusDisplay: some View {
        HStack(spacing: 11) {
            Image(systemName: voicePhase.symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(voicePhase.tint)
                .frame(width: 32, height: 32)
                .background(Circle().fill(TicketPalette.mist.opacity(0.78)))

            Text(voiceDetailText)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(TicketPalette.ink.opacity(0.68))
                .lineLimit(2)
                .minimumScaleFactor(0.86)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 54)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(TicketPalette.mist.opacity(0.48))
        )
        .accessibilityElement(children: .combine)
    }

    private var modeToggle: some View {
        HStack(spacing: 4) {
            ForEach(PracticeInputMode.allCases) { mode in
                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                        if mode == .text {
                            voiceCoordinator.cancel()
                        }
                        inputMode = mode
                        isInputFocused = mode == .text
                    }
                } label: {
                    Label(mode.label, systemImage: mode.symbol)
                        .labelStyle(.iconOnly)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(inputMode == mode ? TicketPalette.paper : TicketPalette.ink.opacity(0.62))
                        .frame(width: 36, height: 34)
                        .background(
                            Capsule(style: .continuous)
                                .fill(inputMode == mode ? TicketPalette.mintDeep : Color.clear)
                        )
                }
                .buttonStyle(.plain)
                .contentShape(Capsule(style: .continuous))
                .accessibilityLabel(mode.label)
            }
        }
        .padding(4)
        .background(
            Capsule(style: .continuous)
                .fill(TicketPalette.mist.opacity(0.78))
        )
    }

    private func voicePulseRing(size: CGFloat, opacity: Double, offset: Double) -> some View {
        Circle()
            .strokeBorder(voicePhase.tint.opacity(voicePhase == .idle ? opacity * 0.55 : opacity), lineWidth: 2)
            .frame(width: size, height: size)
            .scaleEffect(voicePhase == .idle || reduceMotion ? 1 : (isVoicePulseActive ? 1.08 : 0.94))
            .animation(
                reduceMotion || voicePhase == .idle
                ? .easeOut(duration: 0.2)
                : .easeInOut(duration: 1.2).repeatForever(autoreverses: true).delay(offset),
                value: isVoicePulseActive
            )
    }

    private var waveformStrip: some View {
        HStack(spacing: 6) {
            ForEach(0..<9, id: \.self) { index in
                Capsule(style: .continuous)
                    .fill(voicePhase.tint.opacity(barOpacity(for: index)))
                    .frame(width: 5, height: barHeight(for: index))
                    .animation(.easeInOut(duration: 0.25), value: voicePhase)
            }
        }
        .frame(height: 30)
    }

    private func barHeight(for index: Int) -> CGFloat {
        let base: [CGFloat] = [10, 16, 22, 13, 28, 18, 24, 14, 20]
        let height = base[index % base.count]

        switch voicePhase {
        case .idle:
            return max(8, height * 0.45)
        case .listening:
            return height
        case .processing:
            return index.isMultiple(of: 2) ? height * 0.8 : height * 0.42
        case .speaking:
            return index.isMultiple(of: 2) ? height * 0.58 : height
        }
    }

    private func barOpacity(for index: Int) -> Double {
        switch voicePhase {
        case .idle:
            return 0.24
        case .listening:
            return index.isMultiple(of: 2) ? 0.9 : 0.52
        case .processing:
            return 0.58
        case .speaking:
            return index.isMultiple(of: 2) ? 0.5 : 0.88
        }
    }

    private func voiceCaption(title: String, text: String, symbol: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(TicketPalette.mintDeep)
                .frame(width: 28, height: 28)
                .background(Circle().fill(TicketPalette.mist.opacity(0.78)))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(TicketPalette.mintDeep.opacity(0.72))

                Text(text)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink.opacity(0.82))
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(TicketPalette.mist.opacity(0.5))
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
                            inputMode = .text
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

    private func transcriptTimeline(card: TopicCard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Transcript")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink)

                Spacer()

                if store.currentPracticeMessages.count >= 3 {
                    sharePracticeRecapButton(card: card)
                }
            }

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
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(TicketPalette.mintDeep)
                .frame(width: 36, height: 36)
            .background(
                Circle()
                    .fill(TicketPalette.paper.opacity(0.9))
            )
            .overlay(
                Circle()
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

    private var latestAssistantMessage: PracticeMessage? {
        store.currentPracticeMessages.last(where: { $0.role == .assistant })
    }

    private var practiceDock: some View {
        VStack(spacing: 12) {
            if inputMode == .text {
                inputBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                HStack {
                    voiceDockGroup
                    Spacer()
                }
                .padding(.horizontal, 20)
            }
        }
        .padding(.top, inputMode == .text ? 10 : 12)
        .padding(.bottom, inputMode == .text ? 12 : 16)
        .background(
            Rectangle()
                .fill(Color(.systemBackground).opacity(0.95))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var voiceControlButton: some View {
        Button {
            handleVoiceButtonTap()
        } label: {
            Image(systemName: voicePhase.symbol)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(TicketPalette.paper)
                .frame(width: 42, height: 42)
                .background(
                    Circle()
                        .fill(voicePhase.tint)
                )
                .overlay(
                    Circle()
                        .strokeBorder(TicketPalette.paper.opacity(0.5), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(voiceControlTitle)
    }

    private var voiceDockGroup: some View {
        HStack(spacing: 7) {
            voiceControlButton

            Capsule(style: .continuous)
                .fill(TicketPalette.ink.opacity(0.1))
                .frame(width: 1, height: 22)

            Button {
                withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                    voiceCoordinator.cancel()
                    inputMode = .text
                    isInputFocused = true
                }
            } label: {
                Label("Type instead", systemImage: "keyboard")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink)
                    .padding(.leading, 2)
                    .padding(.trailing, 12)
                    .frame(height: 42)
            }
            .buttonStyle(.plain)
            .contentShape(Capsule(style: .continuous))
        }
        .padding(4)
        .background(
            Capsule(style: .continuous)
                .fill(TicketPalette.paper.opacity(0.94))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(TicketPalette.mintDeep.opacity(0.12), lineWidth: 1)
        )
    }

    private var voiceControlTitle: String {
        switch voiceCoordinator.status {
        case .idle, .failed:
            return "Speak"
        case .preparing:
            return "Preparing"
        case .listening:
            return "Stop"
        case .transcribing:
            return "Transcribing"
        case .sending:
            return "Sending"
        case .speaking:
            return "Stop audio"
        }
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                    inputMode = .voice
                    isInputFocused = false
                    voiceCoordinator.startModelPreparation()
                }
            } label: {
                Image(systemName: "waveform")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(TicketPalette.mintDeep)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(TicketPalette.mist.opacity(0.86)))
            }
            .buttonStyle(.plain)

            TextField("Type your next line...", text: $draft, axis: .vertical)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .lineLimit(1...4)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
                .focused($isInputFocused)

            Button {
                sendDraft()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(TicketPalette.paper)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(TicketPalette.mintDeep))
            }
            .buttonStyle(.plain)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 20)
    }

    private func handleVoiceButtonTap() {
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            inputMode = .voice
        }
        voiceCoordinator.startModelPreparation()
        voiceCoordinator.handleVoiceButton(prompt: voicePrompt) { text in
            await store.sendPracticeMessage(text)
        }
    }

    private func sendDraft() {
        let outgoing = draft
        draft = ""
        Task {
            await store.sendPracticeMessage(outgoing)
        }
    }

    private var voicePrompt: String? {
        guard let card = store.activeCard else { return nil }
        let opener = card.variant(for: store.selectedTone).opener
        return "\(card.title). \(opener)"
    }
}

#if DEBUG
private struct PracticeModelDebugSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var apiKey: String
    @State private var ttsEnabled: Bool
    @State private var ttsVoiceID: String
    @State private var ttsSpeed: Int
    @State private var ttsVolume: Int
    @State private var ttsPitch: Int
    @State private var ttsBright: Int
    @State private var ttsEmotion: String
    @State private var ttsSampleRate: Int
    @State private var statusText: String

    let onConfigurationChanged: () -> Void
    private static let emotionOptions = ["", "neutral", "happy", "angry", "depressed", "whisper", "loudly"]
    private static let sampleRateOptions = [16_000, 24_000, 32_000]

    init(onConfigurationChanged: @escaping () -> Void) {
        let defaults = UserDefaults.standard
        let storedKey = DebugModelSecrets.readUnisoundAPIKey() ?? ""
        let storedTTSProvider = defaults.string(forKey: "SmalltalkTTSProvider")?.lowercased()
        self.onConfigurationChanged = onConfigurationChanged
        _apiKey = State(initialValue: storedKey)
        _ttsEnabled = State(initialValue: storedTTSProvider != "system")
        _ttsVoiceID = State(initialValue: defaults.string(forKey: "SmalltalkTTSVoiceID") ?? "cn_male_chenyu")
        _ttsSpeed = State(initialValue: defaults.object(forKey: "SmalltalkTTSSpeed") as? Int ?? 50)
        _ttsVolume = State(initialValue: defaults.object(forKey: "SmalltalkTTSVolume") as? Int ?? 50)
        _ttsPitch = State(initialValue: defaults.object(forKey: "SmalltalkTTSPitch") as? Int ?? 50)
        _ttsBright = State(initialValue: defaults.object(forKey: "SmalltalkTTSBright") as? Int ?? 50)
        _ttsEmotion = State(initialValue: defaults.string(forKey: "SmalltalkTTSEmotion") ?? "")
        _ttsSampleRate = State(initialValue: defaults.object(forKey: "SmalltalkTTSSampleRate") as? Int ?? 24_000)
        _statusText = State(initialValue: storedKey.isEmpty ? "No U2 key saved" : "U2 key saved")
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("U2 Setup")
                            .font(.system(size: 24, weight: .bold, design: .serif))
                            .foregroundStyle(TicketPalette.ink)

                        Text(statusText)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(statusText.localizedCaseInsensitiveContains("failed") ? TicketPalette.coral : TicketPalette.mintDeep)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        settingsSectionLabel("API Key")

                        SecureField("sk- or tp-", text: $apiKey)
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 14)
                            .frame(height: 48)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(TicketPalette.mist.opacity(0.66))
                            )
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        settingsSectionLabel("Speech Output")

                        Toggle(isOn: $ttsEnabled) {
                            Label("Use U2-TTS", systemImage: "waveform.circle.fill")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(TicketPalette.ink)
                        }
                        .tint(TicketPalette.mintDeep)
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(TicketPalette.paper.opacity(0.9))
                        )

                        if ttsEnabled {
                            VStack(spacing: 10) {
                                TextField("cn_male_chenyu", text: $ttsVoiceID)
                                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding(.horizontal, 14)
                                    .frame(height: 46)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(TicketPalette.mist.opacity(0.66))
                                    )
                                    .accessibilityLabel("U2-TTS voice ID")

                                Picker("Emotion", selection: $ttsEmotion) {
                                    ForEach(Self.emotionOptions, id: \.self) { emotion in
                                        Text(emotion.isEmpty ? "Auto" : emotion.capitalized).tag(emotion)
                                    }
                                }
                                .pickerStyle(.menu)
                                .font(.system(size: 14, weight: .bold, design: .rounded))

                                Picker("Sample", selection: $ttsSampleRate) {
                                    ForEach(Self.sampleRateOptions, id: \.self) { sampleRate in
                                        Text("\(sampleRate / 1000) kHz").tag(sampleRate)
                                    }
                                }
                                .pickerStyle(.segmented)

                                settingsStepper("Speed", value: $ttsSpeed)
                                settingsStepper("Volume", value: $ttsVolume)
                                settingsStepper("Pitch", value: $ttsPitch)
                                settingsStepper("Bright", value: $ttsBright)
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(TicketPalette.paper.opacity(0.78))
                            )
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            save()
                        } label: {
                            Label("Save", systemImage: "checkmark")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(TicketPalette.paper)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(TicketPalette.mintDeep)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        Button {
                            clear()
                        } label: {
                            Label("Clear", systemImage: "trash")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(TicketPalette.ink)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(TicketPalette.paper.opacity(0.92))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .background(TicketBackdrop().ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                }
            }
        }
    }

    private func settingsSectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy, design: .rounded))
            .tracking(1.1)
            .foregroundStyle(TicketPalette.mintDeep.opacity(0.75))
    }

    private func settingsStepper(_ title: String, value: Binding<Int>) -> some View {
        Stepper(value: value, in: 0...100, step: 5) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink)
                Spacer()
                Text("\(value.wrappedValue)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(TicketPalette.mintDeep)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 2)
    }

    private func save() {
        do {
            try DebugModelSecrets.saveUnisoundAPIKey(apiKey)
            DebugModelConfigurationStore.applyUnisoundDefaults(useU2TTS: ttsEnabled)
            saveTTSSettings()
            statusText = ttsEnabled ? "U2 key saved with U2-TTS" : "U2 key saved with Apple Voice"
            onConfigurationChanged()
        } catch {
            statusText = "Save failed: \(error.localizedDescription)"
        }
    }

    private func clear() {
        do {
            try DebugModelSecrets.deleteUnisoundAPIKey()
            DebugModelConfigurationStore.reset()
            apiKey = ""
            ttsEnabled = true
            ttsVoiceID = "cn_male_chenyu"
            ttsSpeed = 50
            ttsVolume = 50
            ttsPitch = 50
            ttsBright = 50
            ttsEmotion = ""
            ttsSampleRate = 24_000
            statusText = "U2 key cleared"
            onConfigurationChanged()
        } catch {
            statusText = "Clear failed: \(error.localizedDescription)"
        }
    }

    private func saveTTSSettings(defaults: UserDefaults = .standard) {
        if ttsEnabled {
            defaults.set(ttsVoiceID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "cn_male_chenyu" : ttsVoiceID, forKey: "SmalltalkTTSVoiceID")
            defaults.set(ttsSpeed, forKey: "SmalltalkTTSSpeed")
            defaults.set(ttsVolume, forKey: "SmalltalkTTSVolume")
            defaults.set(ttsPitch, forKey: "SmalltalkTTSPitch")
            defaults.set(ttsBright, forKey: "SmalltalkTTSBright")
            defaults.set(ttsSampleRate, forKey: "SmalltalkTTSSampleRate")
            defaults.set("mp3", forKey: "SmalltalkTTSAudioFormat")
            if ttsEmotion.isEmpty {
                defaults.removeObject(forKey: "SmalltalkTTSEmotion")
            } else {
                defaults.set(ttsEmotion, forKey: "SmalltalkTTSEmotion")
            }
        } else {
            defaults.set("system", forKey: "SmalltalkTTSProvider")
        }
    }
}
#endif
