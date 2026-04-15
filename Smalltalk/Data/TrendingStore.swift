import Foundation

struct TrendingStore {
    static let shared = TrendingStore()

    var all: [TrendingTopic] = []

    func recent(limit: Int) -> [TrendingTopic] {
        Array(all.sorted { $0.publishedDate > $1.publishedDate }.prefix(limit))
    }

    func topics(tagged tag: String) -> [TrendingTopic] {
        all.filter { $0.tags.contains(tag) }
    }
}
