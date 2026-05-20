import Combine
import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class AppStore: ObservableObject {
    @Published var cards: [TopicCard] = CardStore.shared.all
    @Published var savedState = SavedState()
    @Published var practiceSessions: [PracticeSession] = []
    @Published var selectedTab: AppTab = .today
    @Published var activeCardID: String
    @Published var selectedTone: ToneStyle = .natural
    @Published var currentPracticeSessionID: UUID?
    @Published var currentPracticeMessages: [PracticeMessage] = []
    @Published var isPracticeLoading = false
    @Published var dailyCardDate: String = ""

    private static let legacyDefaultsKey = "Smalltalk.PersistedEnvelope.v1"
    private static let legacyMigrationKey = "Smalltalk.PersistedEnvelope.v1.legacyMigrated"

    private var currentUserID: String?
    private var cancellables = Set<AnyCancellable>()
    private var isAuthBound = false
    private let provider: PracticeProvider

    init(provider: PracticeProvider = MockPracticeProvider()) {
        self.provider = provider
        self.activeCardID = CardStore.shared.all.first?.id ?? ""
        Self.migrateLegacyIfNeeded()
        load()

        if activeCardID.isEmpty {
            activeCardID = cards.first?.id ?? ""
        }

        if savedState.recentCardIDs.isEmpty, let first = cards.first?.id {
            savedState.recentCardIDs = [first]
            persist()
        }
    }

    static func persistenceKey(for userID: String?) -> String {
        "\(legacyDefaultsKey).\(userID ?? "guest")"
    }

    static func migrateLegacyIfNeeded(defaults: UserDefaults = .standard) {
        guard defaults.bool(forKey: legacyMigrationKey) == false else { return }

        let legacyKey = legacyDefaultsKey
        let guestKey = persistenceKey(for: nil)

        if let legacyData = defaults.data(forKey: legacyKey) {
            if defaults.data(forKey: guestKey) == nil {
                defaults.set(legacyData, forKey: guestKey)
            }
            defaults.removeObject(forKey: legacyKey)
        }

        defaults.set(true, forKey: legacyMigrationKey)
    }

    func bind(to authStore: AuthStore) {
        guard !isAuthBound else { return }
        isAuthBound = true

        authStore.userIDChanged
            .sink { [weak self] userID in
                Task { @MainActor in
                    self?.rebind(to: userID)
                }
            }
            .store(in: &cancellables)
    }

    private func resolveDailyCard() -> String {
        CardStore.shared.dailyCard(for: Date()).id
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
        CardStore.shared.cards(for: scene)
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

    func rebind(to userID: String?) {
        guard currentUserID != userID else { return }

        persist()
        currentUserID = userID
        load()

        selectedTab = .today
        activeCardID = resolveDailyCard()
        resetPracticeContext()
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

    private func load() {
        let key = Self.persistenceKey(for: currentUserID)
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let decoded = try? JSONDecoder().decode(PersistedEnvelope.self, from: data)
        else {
            savedState = SavedState()
            practiceSessions = []
            let resolved = resolveDailyCard()
            activeCardID = resolved
            dailyCardDate = {
                let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
                return f.string(from: Date())
            }()
            resetPracticeContext()
            persist()
            return
        }

        savedState = decoded.savedState
        practiceSessions = decoded.practiceSessions

        let resolvedDaily = resolveDailyCard()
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
        UserDefaults.standard.set(data, forKey: Self.persistenceKey(for: currentUserID))

        // Share card catalogue with the widget extension via App Group
        if let sharedDefaults = UserDefaults(suiteName: SharedDefaults.suiteName),
           let cardsData = try? JSONEncoder().encode(cards) {
            sharedDefaults.set(cardsData, forKey: SharedDefaults.cardsKey)
        }

        WidgetCenter.shared.reloadAllTimelines()
    }
}
