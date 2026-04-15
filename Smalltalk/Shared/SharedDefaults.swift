import Foundation

enum SharedDefaults {
    static let suiteName = "group.com.smalltalk.shared"
    static let cardsKey = "Smalltalk.Cards.v1"

    /// Load the card catalogue from the shared App Group UserDefaults.
    /// Falls back to `CardStore.shared.all` if the key is missing or decode fails
    /// (e.g. on first launch before the main app has ever written the data).
    static func loadCards() -> [TopicCard] {
        guard
            let defaults = UserDefaults(suiteName: suiteName),
            let data = defaults.data(forKey: cardsKey),
            let cards = try? JSONDecoder().decode([TopicCard].self, from: data)
        else {
            return CardStore.shared.all
        }
        return cards
    }
}
