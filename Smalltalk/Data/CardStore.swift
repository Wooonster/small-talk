import Foundation

protocol CardStoreProtocol {
    var all: [TopicCard] { get }
    func card(id: String) -> TopicCard?
    func cards(for scene: SceneType) -> [TopicCard]
    func dailyCard(for date: Date) -> TopicCard
}

struct CardStore: CardStoreProtocol {
    static let shared = CardStore()

    let all: [TopicCard]

    init(bundle: Bundle = .main) {
        do {
            all = try SharedCardContent.load(from: bundle)
        } catch {
            assertionFailure("Unable to load shared cards.json: \(error)")
            all = [SharedCardContent.fallbackCard]
        }
    }

    func card(id: String) -> TopicCard? {
        all.first(where: { $0.id == id })
    }

    func cards(for scene: SceneType) -> [TopicCard] {
        all.filter { $0.scene == scene }
    }

    func dailyCard(for date: Date) -> TopicCard {
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let index = (dayOfYear - 1) % all.count
        return all[index]
    }
}

private enum SharedCardContent {
    struct Envelope: Decodable {
        let cards: [Card]
    }

    struct LocalizedText: Decodable {
        let en: String
        let zhCN: String
    }

    struct PracticeLine: Decodable {
        let text: String
        let translation: String
    }

    struct Variant: Decodable {
        let tone: ToneStyle
        let opener: PracticeLine
        let followUp: PracticeLine
    }

    struct Dialogue: Decodable {
        let speaker: DialogueSpeaker
        let text: String
        let translation: String
        let intentLabel: LocalizedText
    }

    struct Rescue: Decodable {
        let id: String
        let situation: LocalizedText
        let suggestedReply: PracticeLine
    }

    struct Card: Decodable {
        let id: String
        let title: LocalizedText
        let hookLine: LocalizedText
        let scene: SceneType
        let toneVariants: [Variant]
        let dialogues: [Dialogue]
        let rescuePrompts: [Rescue]
        let difficulty: DifficultyLevel
        let languageMode: LanguageMode

        var model: TopicCard {
            TopicCard(
                id: id,
                title: title.en,
                hookLine: hookLine.en,
                scene: scene,
                toneVariants: toneVariants.map {
                    ToneVariant(tone: $0.tone, opener: $0.opener.text, followUp: $0.followUp.text)
                },
                dialogues: dialogues.map {
                    DialogueTurn(
                        speaker: $0.speaker,
                        text: $0.text,
                        translation: $0.translation,
                        intentLabel: $0.intentLabel.en
                    )
                },
                rescuePrompts: rescuePrompts.map {
                    RescuePrompt(
                        id: $0.id,
                        situation: $0.situation.en,
                        suggestedReply: $0.suggestedReply.text
                    )
                },
                difficulty: difficulty,
                languageMode: languageMode
            )
        }
    }

    static func load(from bundle: Bundle) throws -> [TopicCard] {
        guard let url = bundle.url(forResource: "cards", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: "cards.json"])
        }

        let envelope = try JSONDecoder().decode(Envelope.self, from: Data(contentsOf: url))
        guard !envelope.cards.isEmpty else {
            throw CocoaError(.fileReadCorruptFile, userInfo: [NSLocalizedDescriptionKey: "cards.json contains no cards"])
        }
        return envelope.cards.map(\.model)
    }

    static let fallbackCard = TopicCard(
        id: "office-release",
        title: "How's the week treating you?",
        hookLine: "A gentle opener for an everyday conversation.",
        scene: .office,
        toneVariants: ToneStyle.allCases.map {
            ToneVariant(
                tone: $0,
                opener: "How's the week treating you so far?",
                followUp: "Anything surprisingly smooth?"
            )
        },
        dialogues: [
            DialogueTurn(speaker: .you, text: "How's the week treating you so far?", translation: "这周过得怎么样？")
        ],
        rescuePrompts: [
            RescuePrompt(
                id: "office-release-r1",
                situation: "If they only say 'busy'",
                suggestedReply: "Busy in a good way, or the spreadsheet kind of way?"
            )
        ],
        difficulty: .easy,
        languageMode: .bilingual
    )
}
