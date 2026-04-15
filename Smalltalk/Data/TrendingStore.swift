import Foundation

struct TrendingStore {
    static let shared = TrendingStore()

    let all: [TrendingTopic] = seedTopics

    func recent(limit: Int) -> [TrendingTopic] {
        Array(all.sorted { $0.publishedDate > $1.publishedDate }.prefix(limit))
    }

    func topics(tagged tag: String) -> [TrendingTopic] {
        all.filter { $0.tags.contains(tag) }
    }
}

// MARK: - Seed Data

private let seedTopics: [TrendingTopic] = {
    let cal = Calendar.current
    let now = Date()
    func daysAgo(_ n: Int) -> Date {
        cal.date(byAdding: .day, value: -n, to: now) ?? now
    }

    return [
        TrendingTopic(
            id: "trend-4day-week",
            headline: "The 4-day work week debate",
            teaser: "Companies trialing shorter weeks are seeing productivity hold steady — or even rise.",
            tags: ["Work", "Lifestyle"],
            sourceLabel: "Curated",
            publishedDate: daysAgo(1),
            suggestedOpener: "Would you take a pay cut for a 4-day week, or does it only work if nothing changes?"
        ),
        TrendingTopic(
            id: "trend-ai-daily",
            headline: "AI in everyday life",
            teaser: "People are quietly integrating AI into their routines — meal planning, emails, budgeting.",
            tags: ["Tech", "Lifestyle"],
            sourceLabel: "Curated",
            publishedDate: daysAgo(2),
            suggestedOpener: "Has AI actually changed how you do something day-to-day, or is it still mostly a novelty?"
        ),
        TrendingTopic(
            id: "trend-third-places",
            headline: "The death of third places",
            teaser: "Cafes, libraries, and parks as social hubs are disappearing — and people feel it.",
            tags: ["Culture", "Lifestyle"],
            sourceLabel: "Curated",
            publishedDate: daysAgo(3),
            suggestedOpener: "Do you have a go-to third place — somewhere that's not home or work where you actually spend time?"
        ),
        TrendingTopic(
            id: "trend-slow-travel",
            headline: "Slow travel over quick trips",
            teaser: "More travelers are spending weeks in one city rather than hopping between five in a weekend.",
            tags: ["Travel", "Lifestyle"],
            sourceLabel: "Curated",
            publishedDate: daysAgo(4),
            suggestedOpener: "Do you prefer getting deep into one place or covering as much ground as possible when you travel?"
        ),
        TrendingTopic(
            id: "trend-quiet-quitting",
            headline: "Quiet quitting vs. quiet thriving",
            teaser: "The conversation has shifted from doing the bare minimum to finding meaning without burning out.",
            tags: ["Work", "Culture"],
            sourceLabel: "Curated",
            publishedDate: daysAgo(5),
            suggestedOpener: "Do you think there's a version of setting limits at work that doesn't feel like giving up?"
        ),
        TrendingTopic(
            id: "trend-bookclubs",
            headline: "Book clubs are back",
            teaser: "After years of streaming dominance, reading groups — especially IRL ones — are having a moment.",
            tags: ["Culture", "Lifestyle"],
            sourceLabel: "Curated",
            publishedDate: daysAgo(7),
            suggestedOpener: "Have you ever done a book club? Was the reading or the discussion the actual point?"
        ),
        TrendingTopic(
            id: "trend-remote-work",
            headline: "Return-to-office friction",
            teaser: "RTO mandates are still sparking debates about trust, productivity, and who work is really for.",
            tags: ["Work", "Tech"],
            sourceLabel: "Curated",
            publishedDate: daysAgo(9),
            suggestedOpener: "Does being in the office actually change how you work, or is it mostly about optics?"
        ),
        TrendingTopic(
            id: "trend-social-media-break",
            headline: "The quiet social media detox",
            teaser: "More people are logging off not in protest, but just because the habit stopped feeling worth it.",
            tags: ["Tech", "Culture"],
            sourceLabel: "Curated",
            publishedDate: daysAgo(11),
            suggestedOpener: "Is there an app you opened less this year without really deciding to? What changed?"
        )
    ]
}()
