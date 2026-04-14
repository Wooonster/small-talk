import Foundation

protocol PracticeProvider {
    func startSession(card: TopicCard, tone: ToneStyle) async -> PracticeSession
    func send(message: String, session: PracticeSession, card: TopicCard, tone: ToneStyle) async -> PracticeResponse
}

struct MockPracticeProvider: PracticeProvider {
    func startSession(card: TopicCard, tone: ToneStyle) async -> PracticeSession {
        try? await Task.sleep(for: .milliseconds(240))

        let opening = PracticeMessage(
            role: .assistant,
            text: "Scene: \(card.scene.title). I'll play the other person. Open with one short line and keep it easy.",
            feedbackHint: "Aim for warm and specific, not clever."
        )

        return PracticeSession(
            id: UUID(),
            cardId: card.id,
            scene: card.scene,
            tone: tone,
            history: [opening],
            feedbackSummary: opening.feedbackHint
        )
    }

    func send(message: String, session: PracticeSession, card: TopicCard, tone: ToneStyle) async -> PracticeResponse {
        try? await Task.sleep(for: .milliseconds(360))

        let reply = PracticeMessage(
            role: .assistant,
            text: responseText(for: card, userMessage: message, tone: tone, turn: session.history.count),
            feedbackHint: feedbackHint(for: message)
        )

        return PracticeResponse(reply: reply, feedbackHint: reply.feedbackHint)
    }

    private func responseText(for card: TopicCard, userMessage: String, tone: ToneStyle, turn: Int) -> String {
        let scripts: [SceneType: [String]] = [
            .office: [
                "It's been a little packed, but manageable. I'm trying to stay ahead of it.",
                "Mostly meetings, honestly. The work itself is fine.",
                "That part actually went better than I expected, which helped."
            ],
            .cafe: [
                "Yeah, I've had it before. It's one of the few things here I reorder.",
                "It looks stronger than it is, which I like.",
                "I came here mostly for a quiet corner, to be honest."
            ],
            .party: [
                "We know each other through the host, so I'm using that as my social shortcut tonight.",
                "I'm still deciding if I'm here for the conversation or the snacks.",
                "This room definitely has a few different energies going on."
            ],
            .firstMeet: [
                "Not everyone gets it right the first time, so bonus points for that.",
                "I moved here not that long ago, so I'm still forming opinions.",
                "It's nice when the first question doesn't sound like a form."
            ],
            .dating: [
                "That sounds like a better question than 'what do you do for fun?'",
                "A really good weekend usually includes enough space to slow down.",
                "Tiny joys are very revealing, honestly."
            ],
            .travel: [
                "At this point we're all part of the same delay support group.",
                "The trip is worth it, so I'm trying not to complain too much.",
                "I usually pick the window. It makes the whole thing feel less cramped."
            ]
        ]

        let sceneReplies = scripts[card.scene] ?? scripts[.cafe]!
        let choice = sceneReplies[min(turn - 1, sceneReplies.count - 1)]

        if userMessage.contains("?") {
            return choice
        }

        return tone == .humorous ? "\(choice) You seem easy to talk to, which helps." : choice
    }

    private func feedbackHint(for userMessage: String) -> String {
        let trimmed = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.count < 12 {
            return "Try adding one concrete detail so the other person has more to work with."
        }

        if userMessage.contains("?") == false {
            return "A soft question usually keeps the other person talking longer."
        }

        return "Nice. You left room for the other person to answer naturally."
    }
}
