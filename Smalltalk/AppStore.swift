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

    private var persistence: PersistenceStore
    private var provider: PracticeProvider
    private var currentUserID: String?
    private var cancellables = Set<AnyCancellable>()
    private var isAuthBound = false

    init(
        provider: PracticeProvider = PracticeProviderFactory.make(),
        defaults: UserDefaults = .standard,
        userID: String? = nil
    ) {
        self.provider = provider
        self.persistence = PersistenceStore(defaults: defaults, userID: userID)
        self.activeCardID = CardStore.shared.all.first?.id ?? ""
        load()

        if activeCardID.isEmpty {
            activeCardID = cards.first?.id ?? ""
        }

        if savedState.recentCardIDs.isEmpty, let first = cards.first?.id {
            savedState.recentCardIDs = [first]
            persist()
        }
    }

    static func migrateLegacyIfNeeded(defaults: UserDefaults = .standard) {
        PersistenceStore.migrateLegacyIfNeeded(defaults: defaults, userID: nil)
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

    func rebind(to userID: String?) {
        guard currentUserID != userID else { return }

        persist()
        currentUserID = userID
        persistence = PersistenceStore(defaults: persistence.defaults, userID: userID)
        PersistenceStore.migrateLegacyIfNeeded(defaults: persistence.defaults, userID: userID)
        load()
        selectedTab = .today
        activeCardID = resolveDailyCard()
        resetPracticeContext()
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

    #if DEBUG
    func reloadPracticeProvider() {
        provider = PracticeProviderFactory.make()
        resetPracticeContext()
    }
    #endif

    var currentFeedbackSummary: String? {
        currentPracticeSession?.feedbackSummary
    }

    func sessionCard(for session: PracticeSession) -> TopicCard? {
        cards.first(where: { $0.id == session.cardId })
    }

    func resume(_ session: PracticeSession) {
        guard let card = sessionCard(for: session) else { return }
        activeCardID = card.id
        rememberCard(card.id)
        selectedTone = session.tone
        currentPracticeSessionID = session.id
        currentPracticeMessages = session.history
        selectedTab = .practice
        persist()
    }

    func deletePracticeSession(_ id: UUID) {
        practiceSessions.removeAll { $0.id == id }
        savedState.recentPracticeIDs.removeAll { $0 == id }
        if currentPracticeSessionID == id {
            resetPracticeContext()
        }
        persist()
    }

    func exportPracticeSessions(_ sessions: [PracticeSession]? = nil) throws -> Data {
        let payload = sessions ?? practiceSessions
        return try persistence.exportJSON(sessions: payload)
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

        if let existing = mostRecentSession(cardId: card.id, tone: selectedTone),
           existing.history.isEmpty == false
        {
            currentPracticeSessionID = existing.id
            currentPracticeMessages = existing.history
            persist()
            return
        }

        await startPractice(for: card)
    }

    func startFreshPractice() async {
        guard let card = activeCard else { return }
        resetPracticeContext()
        await startPractice(for: card)
    }

    @discardableResult
    func sendPracticeMessage(_ text: String) async -> PracticeMessage? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false, let card = activeCard else { return nil }

        var liveSession = currentPracticeSession

        if liveSession == nil || liveSession?.cardId != card.id || liveSession?.tone != selectedTone {
            await startPractice(for: card)
            liveSession = currentPracticeSession
        }

        guard var session = liveSession else { return nil }

        let userMessage = PracticeMessage(role: .user, text: trimmed)
        session.history.append(userMessage)
        setSession(session, markRecent: false)

        isPracticeLoading = true
        let response = await provider.send(message: trimmed, session: session, card: card, tone: selectedTone)
        isPracticeLoading = false

        session.history.append(response.reply)
        session.feedbackSummary = response.feedbackHint
        setSession(session, markRecent: true)
        return response.reply
    }

    private var currentPracticeSession: PracticeSession? {
        guard let currentPracticeSessionID else { return nil }
        return practiceSessions.first(where: { $0.id == currentPracticeSessionID })
    }

    private func mostRecentSession(cardId: String, tone: ToneStyle) -> PracticeSession? {
        practiceSessions
            .filter { $0.cardId == cardId && $0.tone == tone }
            .sorted { $0.updatedAt > $1.updatedAt }
            .first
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
        var session = session
        session.updatedAt = Date()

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
        }

        persist()
    }

    private func rememberCard(_ id: String) {
        savedState.recentCardIDs.removeAll(where: { $0 == id })
        savedState.recentCardIDs.insert(id, at: 0)
        persist()
    }

    private func load() {
        let envelope = persistence.load()
        savedState = envelope.savedState
        practiceSessions = envelope.practiceSessions
        currentPracticeSessionID = envelope.currentPracticeSessionID
        currentPracticeMessages = currentPracticeSession?.history ?? []

        let resolvedDaily = resolveDailyCard()
        activeCardID = resolvedDaily
        dailyCardDate = {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.string(from: Date())
        }()
    }

    private func persist() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())
        let envelope = PersistedEnvelope(
            schemaVersion: PersistenceSchema.currentVersion,
            savedState: savedState,
            practiceSessions: practiceSessions,
            dailyCardID: activeCardID,
            dailyCardDate: today,
            currentPracticeSessionID: currentPracticeSessionID
        )
        persistence.save(envelope)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
