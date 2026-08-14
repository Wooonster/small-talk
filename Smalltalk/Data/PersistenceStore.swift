import Foundation

enum PersistenceLimits {
    static let maxPracticeSessions = 40
    static let maxMessagesPerSession = 80
    static let maxRecentPracticeIDs = 8
    static let maxRecentCardIDs = 12

    static func trim(_ envelope: PersistedEnvelope) -> PersistedEnvelope {
        var next = envelope
        next.schemaVersion = PersistenceSchema.currentVersion
        next.practiceSessions = trimmedSessions(envelope.practiceSessions)
        let validIDs = Set(next.practiceSessions.map(\.id))
        next.savedState.recentCardIDs = Array(next.savedState.recentCardIDs.prefix(maxRecentCardIDs))
        next.savedState.recentPracticeIDs = next.savedState.recentPracticeIDs.filter(validIDs.contains)
        next.savedState.recentPracticeIDs = Array(next.savedState.recentPracticeIDs.prefix(maxRecentPracticeIDs))
        if let currentID = next.currentPracticeSessionID, validIDs.contains(currentID) == false {
            next.currentPracticeSessionID = nil
        }
        return next
    }

    static func trimmedSessions(_ sessions: [PracticeSession]) -> [PracticeSession] {
        sessions
            .sorted { $0.updatedAt > $1.updatedAt }
            .prefix(maxPracticeSessions)
            .map { session in
                var copy = session
                if copy.history.count > maxMessagesPerSession {
                    copy.history = Array(copy.history.suffix(maxMessagesPerSession))
                }
                return copy
            }
    }
}

enum PersistenceCodec {
    static func encoder() -> JSONEncoder {
        JSONEncoder()
    }

    static func decoder() -> JSONDecoder {
        JSONDecoder()
    }

    static func exportEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

struct PersistenceStore {
    let defaults: UserDefaults
    let userID: String?

    init(defaults: UserDefaults = .standard, userID: String? = nil) {
        self.defaults = defaults
        self.userID = userID
    }

    var persistenceKey: String {
        PersistenceSchema.persistenceKey(for: userID)
    }

    func load() -> PersistedEnvelope {
        Self.migrateLegacyIfNeeded(defaults: defaults, userID: userID)

        if let data = defaults.data(forKey: persistenceKey),
           let decoded = decodeEnvelope(from: data) {
            return PersistenceLimits.trim(decoded)
        }

        return PersistenceLimits.trim(PersistedEnvelope())
    }

    func save(_ envelope: PersistedEnvelope) {
        let trimmed = PersistenceLimits.trim(envelope)
        guard let data = try? PersistenceCodec.encoder().encode(trimmed) else { return }
        defaults.set(data, forKey: persistenceKey)
    }

    func exportJSON(sessions: [PracticeSession]) throws -> Data {
        let document = PracticeSessionExportDocument(
            schemaVersion: PersistenceSchema.currentVersion,
            exportedAt: Date(),
            sessions: PersistenceLimits.trimmedSessions(sessions)
        )
        return try PersistenceCodec.exportEncoder().encode(document)
    }

    static func migrateLegacyIfNeeded(defaults: UserDefaults = .standard, userID: String? = nil) {
        migrateUnscopedV1IfNeeded(defaults: defaults)

        let currentKey = PersistenceSchema.persistenceKey(for: userID)
        if defaults.data(forKey: currentKey) != nil { return }

        let candidates = [
            PersistenceSchema.legacyScopedKey(for: userID),
            userID == nil ? PersistenceSchema.legacyUnscopedKey : nil
        ].compactMap { $0 }

        for key in candidates {
            guard let data = defaults.data(forKey: key) else { continue }
            if let envelope = PersistenceStore(defaults: defaults, userID: userID).decodeEnvelope(from: data) {
                let migrated = PersistenceLimits.trim(envelope)
                if let encoded = try? PersistenceCodec.encoder().encode(migrated) {
                    defaults.set(encoded, forKey: currentKey)
                }
            } else {
                defaults.set(data, forKey: currentKey)
            }
            break
        }
    }

    private static func migrateUnscopedV1IfNeeded(defaults: UserDefaults) {
        guard defaults.bool(forKey: PersistenceSchema.legacyV1MigrationKey) == false else { return }

        let legacyKey = PersistenceSchema.legacyUnscopedKey
        let guestKey = PersistenceSchema.legacyGuestKey
        if let legacyData = defaults.data(forKey: legacyKey) {
            if defaults.data(forKey: guestKey) == nil {
                defaults.set(legacyData, forKey: guestKey)
            }
            defaults.removeObject(forKey: legacyKey)
        }
        defaults.set(true, forKey: PersistenceSchema.legacyV1MigrationKey)
    }

    func decodeEnvelope(from data: Data) -> PersistedEnvelope? {
        guard let decoded = try? PersistenceCodec.decoder().decode(PersistedEnvelope.self, from: data) else {
            return nil
        }
        return migrateEnvelope(decoded)
    }

    func migrateEnvelope(_ envelope: PersistedEnvelope) -> PersistedEnvelope {
        var next = envelope
        if next.schemaVersion < PersistenceSchema.currentVersion {
            next.schemaVersion = PersistenceSchema.currentVersion
        }
        return PersistenceLimits.trim(next)
    }
}
