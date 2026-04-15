import WidgetKit
import SwiftUI

struct SmalltalkEntry: TimelineEntry {
    let date: Date
    let card: TopicCard
    let tone: ToneStyle
}

struct SmalltalkTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> SmalltalkEntry {
        let card = SharedDefaults.loadCards().first ?? CardStore.shared.all[0]
        return SmalltalkEntry(date: Date(), card: card, tone: .natural)
    }

    func getSnapshot(in context: Context, completion: @escaping (SmalltalkEntry) -> Void) {
        completion(entry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SmalltalkEntry>) -> Void) {
        var entries: [SmalltalkEntry] = []
        let now = Date()

        for hour in 0..<8 {
            let entryDate = Calendar.current.date(byAdding: .hour, value: hour * 3, to: now) ?? now
            entries.append(entry(for: entryDate))
        }

        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func entry(for date: Date) -> SmalltalkEntry {
        let cards = SharedDefaults.loadCards()
        let bucket = Int(date.timeIntervalSince1970 / (3 * 3600))
        let index = bucket % max(cards.count, 1)
        let card = cards[index]
        return SmalltalkEntry(date: date, card: card, tone: .natural)
    }
}
