import SwiftUI

struct PracticeDock: View {
    @ObservedObject var store: AppStore
    @ObservedObject var voiceCoordinator: VoicePracticeCoordinator
    @Binding var draft: String
    @Binding var inputMode: PracticeInputMode
    @FocusState.Binding var isInputFocused: Bool
    let voicePrompt: String?
    let onSend: (String) -> Void

    private var voicePhase: VoicePracticePhase {
        VoicePracticePhase(status: voiceCoordinator.status)
    }

    var body: some View {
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
                let outgoing = draft
                draft = ""
                onSend(outgoing)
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
}
