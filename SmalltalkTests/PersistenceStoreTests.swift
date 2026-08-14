import Foundation
import XCTest

final class PersistenceStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "smalltalk.persistence.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testEmptyStoreLoadsCurrentSchema() {
        let store = PersistenceStore(defaults: defaults)
        let envelope = store.load()

        XCTAssertEqual(envelope.schemaVersion, PersistenceSchema.currentVersion)
        XCTAssertTrue(envelope.practiceSessions.isEmpty)
        XCTAssertNil(envelope.currentPracticeSessionID)
    }

    func testMigratesUnscopedV1KeyToGuestThenCurrent() {
        let legacyEnvelope = makeLegacyEnvelope(sessionCount: 2)
        let data = try! PersistenceCodec.encoder().encode(legacyEnvelope)
        defaults.set(data, forKey: PersistenceSchema.legacyUnscopedKey)

        PersistenceStore.migrateLegacyIfNeeded(defaults: defaults, userID: nil)
        let store = PersistenceStore(defaults: defaults)
        let loaded = store.load()

        XCTAssertNil(defaults.data(forKey: PersistenceSchema.legacyUnscopedKey))
        XCTAssertEqual(loaded.schemaVersion, PersistenceSchema.currentVersion)
        XCTAssertEqual(loaded.practiceSessions.count, 2)
        XCTAssertNotNil(defaults.data(forKey: PersistenceSchema.persistenceKey(for: nil)))
    }

    func testMigratesV1GuestPayloadWithoutSchemaVersion() throws {
        let session = makeSession(id: UUID(), updatedAt: Date())
        var sessionPayload = try sessionDictionary(session)
        sessionPayload.removeValue(forKey: "updatedAt")
        let v1JSON: [String: Any] = [
            "savedState": [
                "savedCardIDs": ["card-1"],
                "recentCardIDs": ["card-1"],
                "recentPracticeIDs": [session.id.uuidString]
            ],
            "practiceSessions": [sessionPayload],
            "dailyCardID": "card-1",
            "dailyCardDate": "2026-08-14"
        ]
        let data = try JSONSerialization.data(withJSONObject: v1JSON)
        defaults.set(data, forKey: PersistenceSchema.legacyGuestKey)

        let loaded = PersistenceStore(defaults: defaults).load()

        XCTAssertEqual(loaded.schemaVersion, PersistenceSchema.currentVersion)
        XCTAssertEqual(loaded.savedState.savedCardIDs, ["card-1"])
        XCTAssertEqual(loaded.practiceSessions.count, 1)
        XCTAssertEqual(loaded.practiceSessions.first?.id, session.id)
        XCTAssertEqual(loaded.practiceSessions.first?.updatedAt, .distantPast)
    }

    func testTrimsSessionsAndMessagesToCaps() {
        var sessions: [PracticeSession] = []
        for index in 0..<50 {
            var session = makeSession(
                id: UUID(),
                updatedAt: Date().addingTimeInterval(TimeInterval(index))
            )
            session.history = (0..<120).map { turn in
                PracticeMessage(role: turn.isMultiple(of: 2) ? .assistant : .user, text: "line \(turn)")
            }
            sessions.append(session)
        }

        let newestID = sessions.last?.id
        var envelope = PersistedEnvelope(
            schemaVersion: 1,
            savedState: SavedState(
                recentCardIDs: (0..<20).map { "card-\($0)" },
                recentPracticeIDs: sessions.map(\.id)
            ),
            practiceSessions: sessions,
            currentPracticeSessionID: UUID()
        )

        envelope = PersistenceLimits.trim(envelope)

        XCTAssertEqual(envelope.schemaVersion, PersistenceSchema.currentVersion)
        XCTAssertEqual(envelope.practiceSessions.count, PersistenceLimits.maxPracticeSessions)
        XCTAssertEqual(envelope.practiceSessions.first?.id, newestID)
        XCTAssertEqual(envelope.practiceSessions.first?.history.count, PersistenceLimits.maxMessagesPerSession)
        XCTAssertEqual(envelope.savedState.recentCardIDs.count, PersistenceLimits.maxRecentCardIDs)
        XCTAssertEqual(envelope.savedState.recentPracticeIDs.count, PersistenceLimits.maxRecentPracticeIDs)
        XCTAssertNil(envelope.currentPracticeSessionID)
    }

    func testRoundTripPersistsCurrentSessionPointer() {
        let session = makeSession(id: UUID(), updatedAt: Date())
        let store = PersistenceStore(defaults: defaults)
        store.save(
            PersistedEnvelope(
                savedState: SavedState(recentPracticeIDs: [session.id]),
                practiceSessions: [session],
                currentPracticeSessionID: session.id
            )
        )

        let loaded = store.load()
        XCTAssertEqual(loaded.schemaVersion, PersistenceSchema.currentVersion)
        XCTAssertEqual(loaded.currentPracticeSessionID, session.id)
        XCTAssertEqual(loaded.practiceSessions.first?.cardId, "office-standup")
    }

    func testExportUsesISO8601AndCurrentSchema() throws {
        let session = makeSession(id: UUID(), updatedAt: Date(timeIntervalSince1970: 1_700_000_000))
        let data = try PersistenceStore(defaults: defaults).exportJSON(sessions: [session])
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

        XCTAssertEqual(json["schemaVersion"] as? Int, PersistenceSchema.currentVersion)
        XCTAssertTrue((json["exportedAt"] as? String)?.contains("T") == true)
        XCTAssertEqual((json["sessions"] as? [[String: Any]])?.count, 1)
    }

    func testUserScopedKeysDoNotOverwriteGuest() {
        let guestSession = makeSession(id: UUID(), updatedAt: Date())
        let userSession = makeSession(id: UUID(), cardId: "cafe-window", updatedAt: Date())

        PersistenceStore(defaults: defaults, userID: nil).save(
            PersistedEnvelope(practiceSessions: [guestSession])
        )
        PersistenceStore(defaults: defaults, userID: "user-42").save(
            PersistedEnvelope(practiceSessions: [userSession])
        )

        let guest = PersistenceStore(defaults: defaults, userID: nil).load()
        let user = PersistenceStore(defaults: defaults, userID: "user-42").load()

        XCTAssertEqual(guest.practiceSessions.first?.id, guestSession.id)
        XCTAssertEqual(user.practiceSessions.first?.cardId, "cafe-window")
        XCTAssertNotEqual(
            PersistenceSchema.persistenceKey(for: nil),
            PersistenceSchema.persistenceKey(for: "user-42")
        )
    }

    private func makeLegacyEnvelope(sessionCount: Int) -> PersistedEnvelope {
        let sessions = (0..<sessionCount).map { index in
            makeSession(id: UUID(), updatedAt: Date().addingTimeInterval(TimeInterval(index)))
        }
        return PersistedEnvelope(
            schemaVersion: 1,
            savedState: SavedState(recentPracticeIDs: sessions.map(\.id)),
            practiceSessions: sessions
        )
    }

    private func makeSession(
        id: UUID,
        cardId: String = "office-standup",
        updatedAt: Date
    ) -> PracticeSession {
        PracticeSession(
            id: id,
            cardId: cardId,
            scene: .office,
            tone: .natural,
            history: [
                PracticeMessage(role: .assistant, text: "How is the morning going?")
            ],
            feedbackSummary: "Keep it specific.",
            updatedAt: updatedAt
        )
    }

    private func sessionDictionary(_ session: PracticeSession) throws -> [String: Any] {
        let data = try PersistenceCodec.encoder().encode(session)
        let object = try JSONSerialization.jsonObject(with: data)
        return object as? [String: Any] ?? [:]
    }
}
