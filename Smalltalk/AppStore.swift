import Foundation
import SwiftUI

@MainActor
final class AppStore: ObservableObject {
    @Published var cards: [TopicCard] = SeedContent.cards
    @Published var savedState = SavedState()
    @Published var practiceSessions: [PracticeSession] = []
    @Published var selectedTab: AppTab = .today
    @Published var activeCardID: String
    @Published var selectedTone: ToneStyle = .natural
    @Published var currentPracticeSessionID: UUID?
    @Published var currentPracticeMessages: [PracticeMessage] = []
    @Published var isPracticeLoading = false
    @Published var dailyCardDate: String = ""

    private let defaultsKey = "Smalltalk.PersistedEnvelope.v1"
    private let provider: PracticeProvider

    init(provider: PracticeProvider = MockPracticeProvider()) {
        self.provider = provider
        self.activeCardID = SeedContent.cards.first?.id ?? ""
        hydrate()

        if activeCardID.isEmpty {
            activeCardID = cards.first?.id ?? ""
        }

        if savedState.recentCardIDs.isEmpty, let first = cards.first?.id {
            savedState.recentCardIDs = [first]
            persist()
        }
    }

    private func resolveDailyCard(storedID: String?, storedDate: String?) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())

        if let id = storedID, let date = storedDate, date == today {
            return id
        }

        // Pick deterministically by day-of-year
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let index = (dayOfYear - 1) % max(cards.count, 1)
        return cards[index].id
    }

    var todayEyebrow: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: Date()).uppercased()
    }

    var activeCard: TopicCard? {
        cards.first(where: { $0.id == activeCardID })
    }

    var savedCards: [TopicCard] {
        savedState.savedCardIDs.compactMap { id in
            cards.first(where: { $0.id == id })
        }
    }

    var recentCards: [TopicCard] {
        savedState.recentCardIDs.compactMap { id in
            cards.first(where: { $0.id == id })
        }
    }

    var recentPracticeSessions: [PracticeSession] {
        savedState.recentPracticeIDs.compactMap { id in
            practiceSessions.first(where: { $0.id == id })
        }
    }

    func cards(for scene: SceneType) -> [TopicCard] {
        cards.filter { $0.scene == scene }
    }

    func focus(on card: TopicCard, tab: AppTab? = nil) {
        activeCardID = card.id
        rememberCard(card.id)
        resetPracticeContext()

        if let tab {
            selectedTab = tab
        }
    }

    func goToNextCard() {
        guard let currentIndex = cards.firstIndex(where: { $0.id == activeCardID }) else { return }
        let nextIndex = cards.index(after: currentIndex)
        let resolved = nextIndex == cards.endIndex ? cards.startIndex : nextIndex
        activeCardID = cards[resolved].id
        rememberCard(cards[resolved].id)
        resetPracticeContext()
    }

    func goToPreviousCard() {
        guard let currentIndex = cards.firstIndex(where: { $0.id == activeCardID }) else { return }
        let resolved = currentIndex == cards.startIndex ? cards.index(before: cards.endIndex) : cards.index(before: currentIndex)
        activeCardID = cards[resolved].id
        rememberCard(cards[resolved].id)
        resetPracticeContext()
    }

    func isSaved(_ card: TopicCard) -> Bool {
        savedState.savedCardIDs.contains(card.id)
    }

    func toggleSaved(for card: TopicCard) {
        if let index = savedState.savedCardIDs.firstIndex(of: card.id) {
            savedState.savedCardIDs.remove(at: index)
        } else {
            savedState.savedCardIDs.insert(card.id, at: 0)
        }
        persist()
    }

    func selectTone(_ tone: ToneStyle) {
        guard tone != selectedTone else { return }
        selectedTone = tone
        resetPracticeContext()
    }

    func cycleTone() {
        guard let currentIndex = ToneStyle.allCases.firstIndex(of: selectedTone) else { return }
        let nextIndex = ToneStyle.allCases.index(after: currentIndex)
        let resolved = nextIndex == ToneStyle.allCases.endIndex ? ToneStyle.allCases.startIndex : nextIndex
        selectTone(ToneStyle.allCases[resolved])
    }

    var currentFeedbackSummary: String? {
        currentPracticeSession?.feedbackSummary
    }

    func sessionCard(for session: PracticeSession) -> TopicCard? {
        cards.first(where: { $0.id == session.cardId })
    }

    func preparePractice() async {
        guard let card = activeCard else { return }

        if let session = currentPracticeSession,
           session.cardId == card.id,
           session.tone == selectedTone,
           session.history.isEmpty == false
        {
            currentPracticeMessages = session.history
            return
        }

        await startPractice(for: card)
    }

    func sendPracticeMessage(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false, let card = activeCard else { return }

        var liveSession = currentPracticeSession

        if liveSession == nil || liveSession?.cardId != card.id || liveSession?.tone != selectedTone {
            await startPractice(for: card)
            liveSession = currentPracticeSession
        }

        guard var session = liveSession else { return }

        let userMessage = PracticeMessage(role: .user, text: trimmed)
        session.history.append(userMessage)
        setSession(session, markRecent: false)

        isPracticeLoading = true
        let response = await provider.send(message: trimmed, session: session, card: card, tone: selectedTone)
        isPracticeLoading = false

        session.history.append(response.reply)
        session.feedbackSummary = response.feedbackHint
        setSession(session, markRecent: true)
    }

    private var currentPracticeSession: PracticeSession? {
        guard let currentPracticeSessionID else { return nil }
        return practiceSessions.first(where: { $0.id == currentPracticeSessionID })
    }

    private func startPractice(for card: TopicCard) async {
        isPracticeLoading = true
        let session = await provider.startSession(card: card, tone: selectedTone)
        isPracticeLoading = false
        setSession(session, markRecent: true)
    }

    private func resetPracticeContext() {
        currentPracticeSessionID = nil
        currentPracticeMessages = []
    }

    private func setSession(_ session: PracticeSession, markRecent: Bool) {
        if let index = practiceSessions.firstIndex(where: { $0.id == session.id }) {
            practiceSessions[index] = session
        } else {
            practiceSessions.insert(session, at: 0)
        }

        currentPracticeSessionID = session.id
        currentPracticeMessages = session.history

        if markRecent {
            savedState.recentPracticeIDs.removeAll(where: { $0 == session.id })
            savedState.recentPracticeIDs.insert(session.id, at: 0)
            savedState.recentPracticeIDs = Array(savedState.recentPracticeIDs.prefix(8))
        }

        persist()
    }

    private func rememberCard(_ id: String) {
        savedState.recentCardIDs.removeAll(where: { $0 == id })
        savedState.recentCardIDs.insert(id, at: 0)
        savedState.recentCardIDs = Array(savedState.recentCardIDs.prefix(12))
        persist()
    }

    private func hydrate() {
        guard
            let data = UserDefaults.standard.data(forKey: defaultsKey),
            let decoded = try? JSONDecoder().decode(PersistedEnvelope.self, from: data)
        else {
            let resolved = resolveDailyCard(storedID: nil, storedDate: nil)
            activeCardID = resolved
            dailyCardDate = {
                let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
                return f.string(from: Date())
            }()
            persist()
            return
        }

        savedState = decoded.savedState
        practiceSessions = decoded.practiceSessions

        let resolvedDaily = resolveDailyCard(storedID: decoded.dailyCardID, storedDate: decoded.dailyCardDate)
        activeCardID = resolvedDaily
        dailyCardDate = {
            let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
            return f.string(from: Date())
        }()
    }

    private func persist() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())
        let envelope = PersistedEnvelope(
            savedState: savedState,
            practiceSessions: practiceSessions,
            dailyCardID: activeCardID,
            dailyCardDate: today
        )
        guard let data = try? JSONEncoder().encode(envelope) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }
}
