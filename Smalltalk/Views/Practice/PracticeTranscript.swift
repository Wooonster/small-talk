import SwiftUI

struct PracticeRescueRail: View {
    let card: TopicCard
    @Binding var draft: String
    @Binding var inputMode: PracticeInputMode
    @FocusState.Binding var isInputFocused: Bool

    var body: some View {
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
}

struct PracticeTranscriptTimeline: View {
    @ObservedObject var store: AppStore
    let onShare: () -> Void
    let onNewSession: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Transcript")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink)

                Spacer()

                Button {
                    onNewSession()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(TicketPalette.mintDeep)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(TicketPalette.paper.opacity(0.9)))
                        .overlay(
                            Circle()
                                .strokeBorder(TicketPalette.mintDeep.opacity(0.14), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Start a new practice")

                if store.currentPracticeMessages.count >= 3 {
                    Button {
                        onShare()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(TicketPalette.mintDeep)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(TicketPalette.paper.opacity(0.9)))
                            .overlay(
                                Circle()
                                    .strokeBorder(TicketPalette.mintDeep.opacity(0.14), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Share practice recap")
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
}
