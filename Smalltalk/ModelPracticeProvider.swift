import Foundation

enum PracticeProviderFactory {
    static func make(configuration: ModelServiceConfiguration = .current()) -> PracticeProvider {
        #if DEBUG
        print("Smalltalk model configuration: \(configuration.diagnosticSummary)")
        #endif

        switch configuration.practiceBackend {
        case .mock:
            return MockPracticeProvider()
        case .automatic:
            guard configuration.hasAPIKey else {
                return MockPracticeProvider()
            }
            return makeModelProvider(configuration: configuration)
        case .openAICompatible, .unisound:
            guard configuration.hasAPIKey else {
                return UnavailablePracticeProvider(providerName: configuration.chatModel)
            }
            return makeModelProvider(configuration: configuration)
        }
    }

    private static func makeModelProvider(configuration: ModelServiceConfiguration) -> PracticeProvider {
        let client = OpenAICompatibleChatClient(
            providerName: configuration.chatModel == "u2" ? "Unisound U2" : configuration.chatModel,
            baseURL: configuration.chatBaseURL,
            apiKey: configuration.apiKey ?? "",
            timeout: configuration.chatTimeout
        )
        return ModelPracticeProvider(
            client: client,
            model: configuration.chatModel,
            builder: PracticePromptBuilder()
        )
    }
}

struct ModelPracticeProvider: PracticeProvider {
    let client: ChatModelClient
    let model: String
    let builder: PracticePromptBuilder

    func startSession(card: TopicCard, tone: ToneStyle) async -> PracticeSession {
        let opening = await generateOpening(card: card, tone: tone)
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
        do {
            let response = try await client.complete(ChatModelRequest(
                model: model,
                messages: builder.messages(for: session, card: card, tone: tone),
                maxTokens: 600,
                temperature: builder.temperature(for: tone),
                topP: 0.88
            ))
            let payload = PracticeModelPayload.parse(response.content)
            let reply = PracticeMessage(
                role: .assistant,
                text: payload.reply,
                feedbackHint: payload.feedbackHint
            )
            return PracticeResponse(reply: reply, feedbackHint: payload.feedbackHint)
        } catch {
            let fallback = PracticeMessage(
                role: .assistant,
                text: "I had trouble hearing the scene partner just now. Try one simple line again?",
                feedbackHint: Self.message(for: error)
            )
            return PracticeResponse(reply: fallback, feedbackHint: fallback.feedbackHint)
        }
    }

    private func generateOpening(card: TopicCard, tone: ToneStyle) async -> PracticeMessage {
        do {
            let response = try await client.complete(ChatModelRequest(
                model: model,
                messages: builder.openingMessages(card: card, tone: tone),
                maxTokens: 600,
                temperature: builder.temperature(for: tone),
                topP: 0.88
            ))
            let payload = PracticeModelPayload.parse(response.content)
            return PracticeMessage(
                role: .assistant,
                text: payload.reply,
                feedbackHint: payload.feedbackHint
            )
        } catch {
            return PracticeMessage(
                role: .assistant,
                text: "Scene: \(card.scene.title). I'll play the other person. Start with one short, natural line.",
                feedbackHint: Self.message(for: error)
            )
        }
    }

    private static func message(for error: Error) -> String {
        if let localized = error as? LocalizedError,
           let description = localized.errorDescription,
           description.isEmpty == false {
            return description
        }
        return error.localizedDescription
    }
}

struct PracticePromptBuilder {
    private let recentMessageLimit = 10

    func openingMessages(card: TopicCard, tone: ToneStyle) -> [ChatModelMessage] {
        [
            ChatModelMessage(role: .system, content: systemPrompt(card: card, tone: tone)),
            ChatModelMessage(
                role: .user,
                content: "Start the role-play as the other person. Give me a short opening line in strict JSON."
            )
        ]
    }

    func messages(for session: PracticeSession, card: TopicCard, tone: ToneStyle) -> [ChatModelMessage] {
        let recentHistory = Array(session.history.suffix(recentMessageLimit))
        return [ChatModelMessage(role: .system, content: systemPrompt(card: card, tone: tone))]
            + recentHistory.map { message in
                ChatModelMessage(
                    role: message.role == .assistant ? .assistant : .user,
                    content: message.text
                )
            }
    }

    func temperature(for tone: ToneStyle) -> Double {
        switch tone {
        case .natural:
            return 0.7
        case .humorous:
            return 0.82
        case .polite:
            return 0.62
        case .breezy:
            return 0.76
        }
    }

    private func systemPrompt(card: TopicCard, tone: ToneStyle) -> String {
        let variant = card.variant(for: tone)
        let examples = card.dialogues.prefix(4).map { turn in
            let speaker = turn.speaker == .you ? "Learner" : "Partner"
            return "\(speaker): \(turn.text)"
        }.joined(separator: "\n")

        return """
        You are the conversation partner inside Smalltalk, an English practice app.
        Scene: \(card.scene.title) / \(card.title)
        Situation: \(card.hookLine)
        Tone: \(tone.label)
        Learner's target opener: \(variant.opener)
        Useful follow-up: \(variant.followUp)

        Stay inside the role-play. Reply as the other person, not as a tutor.
        Keep replies short: one or two natural spoken sentences.
        Leave room for the learner to answer. Ask a gentle follow-up when useful.
        Do not correct grammar inline. Put one tiny coaching note in feedbackHint.
        feedbackHint must be under 18 words, specific, and encouraging.
        The learner's latest line is the final user message. Continue from that line.
        Do not analyze, reason step by step, use markdown, or include code fences.

        Return strict JSON only:
        {"reply":"...","feedbackHint":"..."}

        Example flavor:
        \(examples)
        """
    }
}

private struct PracticeModelPayload: Decodable {
    let reply: String
    let feedbackHint: String?

    static func parse(_ content: String) -> PracticeModelPayload {
        let cleaned = content
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if let payload = decode(cleaned) {
            return payload.normalized
        }

        if let start = cleaned.firstIndex(of: "{"),
           let end = cleaned.lastIndex(of: "}"),
           start <= end {
            let json = String(cleaned[start...end])
            if let payload = decode(json) {
                return payload.normalized
            }
        }

        return PracticeModelPayload(
            reply: cleaned.isEmpty ? "Tell me a little more about that." : cleaned,
            feedbackHint: "Good turn. Keep it short and easy to answer."
        )
    }

    private static func decode(_ text: String) -> PracticeModelPayload? {
        guard let data = text.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(PracticeModelPayload.self, from: data)
    }

    private var normalized: PracticeModelPayload {
        PracticeModelPayload(
            reply: reply.trimmingCharacters(in: .whitespacesAndNewlines),
            feedbackHint: feedbackHint?.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}

private struct UnavailablePracticeProvider: PracticeProvider {
    let providerName: String

    func startSession(card: TopicCard, tone: ToneStyle) async -> PracticeSession {
        let opening = PracticeMessage(
            role: .assistant,
            text: "Scene: \(card.scene.title). I can practice with you once the model key is configured.",
            feedbackHint: "\(providerName) API key is missing."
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
        let reply = PracticeMessage(
            role: .assistant,
            text: "Model practice is not configured yet. You can set UNISOUND_API_KEY and try again.",
            feedbackHint: "Keep the API key out of source files."
        )
        return PracticeResponse(reply: reply, feedbackHint: reply.feedbackHint)
    }
}
