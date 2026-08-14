import SwiftUI

struct PracticeVoiceStage: View {
    @ObservedObject var store: AppStore
    @ObservedObject var voiceCoordinator: VoicePracticeCoordinator
    @Binding var inputMode: PracticeInputMode
    @FocusState.Binding var isInputFocused: Bool
    @Binding var isVoicePulseActive: Bool
    @Binding var isDebugModelSettingsPresented: Bool
    var reduceMotion: Bool

    private var voicePhase: VoicePracticePhase {
        VoicePracticePhase(status: voiceCoordinator.status)
    }

    private var latestAssistantMessage: PracticeMessage? {
        store.currentPracticeMessages.last(where: { $0.role == .assistant })
    }

    var body: some View {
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
        case .failed:
            return "Model off"
        }
    }

    private var voiceModelBadgeTint: Color {
        guard voiceCoordinator.usesOnDeviceModels else {
            if voiceCoordinator.engineName.localizedCaseInsensitiveContains("U2-ASR") {
                switch voiceCoordinator.modelStatus {
                case .failed:
                    return TicketPalette.coral
                default:
                    return TicketPalette.mintDeep
                }
            }
            return TicketPalette.coral
        }

        switch voiceCoordinator.modelStatus {
        case .failed:
            return TicketPalette.coral
        case .loading, .downloading:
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
        .scaleEffect(voicePhase == .idle || reduceMotion ? 1 : (isVoicePulseActive ? 1.02 : 0.98))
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
}
