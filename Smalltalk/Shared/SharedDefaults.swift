import Foundation

enum SharedDefaults {
    static func loadCards() -> [TopicCard] {
        CardStore.shared.all
    }
}
