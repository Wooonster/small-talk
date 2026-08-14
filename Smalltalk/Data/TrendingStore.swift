import Foundation

struct TrendingStore {
    static let shared = TrendingStore()

    let all: [TrendingTopic]

    init(bundle: Bundle = .main, now: Date = Date()) {
        do {
            all = try SharedTrendingContent.load(from: bundle, now: now)
        } catch {
            assertionFailure("Unable to load shared trending.json: \(error)")
            all = []
        }
    }

    func recent(limit: Int) -> [TrendingTopic] {
        Array(all.sorted { $0.publishedDate > $1.publishedDate }.prefix(limit))
    }

    func topics(tagged tag: String) -> [TrendingTopic] {
        all.filter { $0.tags.contains(tag) }
    }
}

private enum SharedTrendingContent {
    struct Envelope: Decodable {
        let topics: [Topic]
    }

    struct LocalizedText: Decodable {
        let en: String
        let zhCN: String
    }

    struct PracticeLine: Decodable {
        let text: String
        let translation: String
    }

    struct Topic: Decodable {
        let id: String
        let headline: LocalizedText
        let teaser: LocalizedText
        let tags: [String]
        let sourceLabel: String
        let ageDays: Int
        let suggestedOpener: PracticeLine
    }

    static func load(from bundle: Bundle, now: Date) throws -> [TrendingTopic] {
        guard let url = bundle.url(forResource: "trending", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: "trending.json"])
        }

        let envelope = try JSONDecoder().decode(Envelope.self, from: Data(contentsOf: url))
        return envelope.topics.map { topic in
            TrendingTopic(
                id: topic.id,
                headline: topic.headline.en,
                teaser: topic.teaser.en,
                tags: topic.tags,
                sourceLabel: topic.sourceLabel,
                publishedDate: Calendar.current.date(byAdding: .day, value: -topic.ageDays, to: now) ?? now,
                suggestedOpener: topic.suggestedOpener.text
            )
        }
    }
}
