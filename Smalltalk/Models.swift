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

    var id: String { rawValue }

    var title: String {
        switch self {
        case .office: "Office"
        case .cafe: "Cafe"
        case .party: "Party"
        case .firstMeet: "First Meet"
        case .dating: "Date"
        case .travel: "Travel"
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

struct PersistedEnvelope: Codable {
    var savedState: SavedState
    var practiceSessions: [PracticeSession]
    var dailyCardID: String?
    var dailyCardDate: String?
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
