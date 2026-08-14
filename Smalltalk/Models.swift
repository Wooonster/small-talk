import Foundation

enum AppTab: String, CaseIterable, Hashable {
    case today
    case scenes
    case practice
    case trending
    case saved
}

enum SceneType: String, CaseIterable, Codable, Hashable, Identifiable {
    case office
    case cafe
    case party
    case firstMeet
    case dating
    case travel
    case commute
    case gym
    case neighborhood
    case family
    case classroom
    case conference
    case online
    case gaming
    case shopping
    case wellness
    case sports
    case music
    case pets
    case weekend

    var id: String { rawValue }

    var title: String {
        switch self {
        case .office: "Office"
        case .cafe: "Cafe"
        case .party: "Party"
        case .firstMeet: "First Meet"
        case .dating: "Date"
        case .travel: "Travel"
        case .commute: "Commute"
        case .gym: "Gym"
        case .neighborhood: "Neighborhood"
        case .family: "Family"
        case .classroom: "Classroom"
        case .conference: "Conference"
        case .online: "Online"
        case .gaming: "Gaming"
        case .shopping: "Shopping"
        case .wellness: "Wellness"
        case .sports: "Sports"
        case .music: "Music"
        case .pets: "Pets"
        case .weekend: "Weekend"
        }
    }

    var subtitle: String {
        switch self {
        case .office: "Low-pressure desk and hallway talk"
        case .cafe: "Warm, casual, low-stakes openings"
        case .party: "Light energy for mingling rooms"
        case .firstMeet: "Natural intros without interview vibes"
        case .dating: "Curious but not over-eager"
        case .travel: "Shared moment conversation starters"
        case .commute: "Tiny openings for trains, elevators, and rides"
        case .gym: "Friendly energy without interrupting the workout"
        case .neighborhood: "Easy talk with people you keep seeing"
        case .family: "Warm prompts for meals and reunions"
        case .classroom: "Study-side talk that feels collaborative"
        case .conference: "Professional openings that avoid pitch mode"
        case .online: "DM and group-chat starters with low friction"
        case .gaming: "Lobby, stream, and co-op conversation hooks"
        case .shopping: "Casual opinions while browsing or waiting"
        case .wellness: "Gentle talk around routines and mood"
        case .sports: "Game-day and casual fan openings"
        case .music: "Concert, playlist, and fandom starters"
        case .pets: "Easy warmth around companion animals"
        case .weekend: "Plans, errands, and small joys"
        }
    }

    var routeCode: String {
        switch self {
        case .office: "OF1"
        case .cafe: "CF2"
        case .party: "PT3"
        case .firstMeet: "FM4"
        case .dating: "DT5"
        case .travel: "TR6"
        case .commute: "CM7"
        case .gym: "GY8"
        case .neighborhood: "NB9"
        case .family: "FA10"
        case .classroom: "CL11"
        case .conference: "CN12"
        case .online: "ON13"
        case .gaming: "GM14"
        case .shopping: "SH15"
        case .wellness: "WL16"
        case .sports: "SP17"
        case .music: "MU18"
        case .pets: "PE19"
        case .weekend: "WE20"
        }
    }

    var symbol: String {
        switch self {
        case .office: "briefcase.fill"
        case .cafe: "cup.and.saucer.fill"
        case .party: "party.popper.fill"
        case .firstMeet: "person.2.fill"
        case .dating: "heart.fill"
        case .travel: "airplane"
        case .commute: "tram.fill"
        case .gym: "figure.strengthtraining.traditional"
        case .neighborhood: "house.and.flag.fill"
        case .family: "person.3.fill"
        case .classroom: "book.closed.fill"
        case .conference: "lanyardcard.fill"
        case .online: "bubble.left.and.bubble.right.fill"
        case .gaming: "gamecontroller.fill"
        case .shopping: "bag.fill"
        case .wellness: "leaf.fill"
        case .sports: "sportscourt.fill"
        case .music: "music.mic"
        case .pets: "pawprint.fill"
        case .weekend: "sun.max.fill"
        }
    }
}

enum ToneStyle: String, CaseIterable, Codable, Hashable, Identifiable {
    case natural
    case humorous
    case polite
    case breezy

    var id: String { rawValue }

    var label: String {
        switch self {
        case .natural: "Natural"
        case .humorous: "Humorous"
        case .polite: "Polite"
        case .breezy: "Breezy"
        }
    }
}

enum DifficultyLevel: String, Codable, Hashable {
    case easy
    case medium
}

enum LanguageMode: String, Codable, Hashable {
    case bilingual
}

enum DialogueSpeaker: String, Codable, Hashable {
    case you
    case them
}

enum PracticeRole: String, Codable, Hashable {
    case assistant
    case user
}

struct DialogueTurn: Identifiable, Codable, Hashable {
    let id: UUID
    let speaker: DialogueSpeaker
    let text: String
    let translation: String?
    let intentLabel: String?

    init(
        id: UUID = UUID(),
        speaker: DialogueSpeaker,
        text: String,
        translation: String? = nil,
        intentLabel: String? = nil
    ) {
        self.id = id
        self.speaker = speaker
        self.text = text
        self.translation = translation
        self.intentLabel = intentLabel
    }
}

struct RescuePrompt: Identifiable, Codable, Hashable {
    let id: String
    let situation: String
    let suggestedReply: String
}

struct ToneVariant: Identifiable, Codable, Hashable {
    var id: ToneStyle { tone }
    let tone: ToneStyle
    let opener: String
    let followUp: String
}

struct TopicCard: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let hookLine: String
    let scene: SceneType
    let toneVariants: [ToneVariant]
    let dialogues: [DialogueTurn]
    let rescuePrompts: [RescuePrompt]
    let difficulty: DifficultyLevel
    let languageMode: LanguageMode

    func variant(for tone: ToneStyle) -> ToneVariant {
        toneVariants.first(where: { $0.tone == tone }) ?? toneVariants[0]
    }
}

struct PracticeMessage: Identifiable, Codable, Hashable {
    let id: UUID
    let role: PracticeRole
    let text: String
    let timestamp: Date
    let feedbackHint: String?

    init(
        id: UUID = UUID(),
        role: PracticeRole,
        text: String,
        timestamp: Date = Date(),
        feedbackHint: String? = nil
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.timestamp = timestamp
        self.feedbackHint = feedbackHint
    }
}

struct PracticeSession: Identifiable, Codable, Hashable {
    let id: UUID
    let cardId: String
    let scene: SceneType
    let tone: ToneStyle
    var history: [PracticeMessage]
    var feedbackSummary: String?
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, cardId, scene, tone, history, feedbackSummary, updatedAt
    }

    init(
        id: UUID = UUID(),
        cardId: String,
        scene: SceneType,
        tone: ToneStyle,
        history: [PracticeMessage] = [],
        feedbackSummary: String? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.cardId = cardId
        self.scene = scene
        self.tone = tone
        self.history = history
        self.feedbackSummary = feedbackSummary
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        cardId = try container.decode(String.self, forKey: .cardId)
        scene = try container.decode(SceneType.self, forKey: .scene)
        tone = try container.decode(ToneStyle.self, forKey: .tone)
        history = try container.decode([PracticeMessage].self, forKey: .history)
        feedbackSummary = try container.decodeIfPresent(String.self, forKey: .feedbackSummary)
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? .distantPast
    }
}

struct SavedState: Codable, Hashable {
    var savedCardIDs: [String] = []
    var recentCardIDs: [String] = []
    var recentPracticeIDs: [UUID] = []
}

struct PracticeResponse: Hashable {
    let reply: PracticeMessage
    let feedbackHint: String?
}

enum PersistenceSchema {
    static let currentVersion = 2
    static let keyPrefix = "Smalltalk.PersistedEnvelope"
    static let legacyUnscopedKey = "Smalltalk.PersistedEnvelope.v1"
    static let legacyGuestKey = "Smalltalk.PersistedEnvelope.v1.guest"
    static let legacyV1MigrationKey = "Smalltalk.PersistedEnvelope.v1.legacyMigrated"
    static let v2MigrationKey = "Smalltalk.PersistedEnvelope.v2.migrated"

    static func persistenceKey(for userID: String?) -> String {
        "\(keyPrefix).v\(currentVersion).\(userID ?? "guest")"
    }

    static func legacyScopedKey(for userID: String?) -> String {
        "\(legacyUnscopedKey).\(userID ?? "guest")"
    }
}

struct PersistedEnvelope: Codable {
    var schemaVersion: Int
    var savedState: SavedState
    var practiceSessions: [PracticeSession]
    var dailyCardID: String?
    var dailyCardDate: String?
    var currentPracticeSessionID: UUID?

    enum CodingKeys: String, CodingKey {
        case schemaVersion, savedState, practiceSessions, dailyCardID, dailyCardDate, currentPracticeSessionID
    }

    init(
        schemaVersion: Int = PersistenceSchema.currentVersion,
        savedState: SavedState = SavedState(),
        practiceSessions: [PracticeSession] = [],
        dailyCardID: String? = nil,
        dailyCardDate: String? = nil,
        currentPracticeSessionID: UUID? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.savedState = savedState
        self.practiceSessions = practiceSessions
        self.dailyCardID = dailyCardID
        self.dailyCardDate = dailyCardDate
        self.currentPracticeSessionID = currentPracticeSessionID
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        savedState = try container.decode(SavedState.self, forKey: .savedState)
        practiceSessions = try container.decodeIfPresent([PracticeSession].self, forKey: .practiceSessions) ?? []
        dailyCardID = try container.decodeIfPresent(String.self, forKey: .dailyCardID)
        dailyCardDate = try container.decodeIfPresent(String.self, forKey: .dailyCardDate)
        currentPracticeSessionID = try container.decodeIfPresent(UUID.self, forKey: .currentPracticeSessionID)
    }
}

struct PracticeSessionExportDocument: Codable {
    var schemaVersion: Int
    var exportedAt: Date
    var sessions: [PracticeSession]
}

struct TrendingTopic: Identifiable, Codable, Hashable {
    let id: String
    let headline: String
    let teaser: String
    let tags: [String]
    let sourceLabel: String
    let publishedDate: Date
    let suggestedOpener: String?
}

struct UserAccount: Identifiable, Codable, Hashable {
    let id: String
    let username: String?
    let phone: String?
    let appleUserID: String?
    let displayName: String?
    let createdAt: Date
}

struct AuthSession: Codable, Hashable {
    let userID: String
    let accessToken: String
    let refreshToken: String?
    let expiresAt: Date
}

enum AuthState: Equatable {
    case unknown
    case guest
    case signedIn(UserAccount)
}

struct PhoneChallenge: Codable, Hashable {
    let id: String
    let phone: String
    let expiresAt: Date
}

enum AuthError: LocalizedError, Equatable {
    case cancelled
    case invalidCredentials
    case usernameTaken
    case phoneInUse
    case codeExpired
    case codeIncorrect
    case storage(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .cancelled:
            return "Sign-in was cancelled."
        case .invalidCredentials:
            return "That username or password didn't match."
        case .usernameTaken:
            return "That username is already taken."
        case .phoneInUse:
            return "That phone number is already linked to an account."
        case .codeExpired:
            return "That code has expired. Please request a new one."
        case .codeIncorrect:
            return "That code isn't right. Please try again."
        case .storage:
            return "Something went wrong saving your session. Please try again."
        case .unknown:
            return "Something went wrong. Please try again."
        }
    }
}
