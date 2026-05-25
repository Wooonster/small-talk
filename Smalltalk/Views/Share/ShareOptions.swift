import Foundation
import SwiftUI

enum ShareContentType: String, CaseIterable, Identifiable {
    case card
    case practiceRecap

    var id: String { rawValue }

    var label: String {
        switch self {
        case .card: "Card"
        case .practiceRecap: "Practice"
        }
    }
}

enum SharePosterTemplate: String, CaseIterable, Identifiable {
    case ticket
    case quiet
    case bold

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ticket: "Ticket"
        case .quiet: "Quiet"
        case .bold: "Bold"
        }
    }
}

enum SharePosterAspect: String, CaseIterable, Identifiable {
    case feed
    case story

    var id: String { rawValue }

    var label: String {
        switch self {
        case .feed: "4:5"
        case .story: "9:16"
        }
    }

    var pointSize: CGSize {
        switch self {
        case .feed:
            CGSize(width: 360, height: 450)
        case .story:
            CGSize(width: 360, height: 640)
        }
    }

    var exportScale: CGFloat {
        3
    }

    var exportPixelLabel: String {
        switch self {
        case .feed: "1080 x 1350"
        case .story: "1080 x 1920"
        }
    }
}

enum PlatformShareDestination: String, CaseIterable, Identifiable {
    case system
    case saveToPhotos
    case copyText

    var id: String { rawValue }
}

enum ShareDestinationFeatureFlags {
    static let enabledDestinations: Set<PlatformShareDestination> = [.system, .saveToPhotos, .copyText]
}

struct ShareOptions: Hashable {
    var contentType: ShareContentType
    var template: SharePosterTemplate
    var aspect: SharePosterAspect
    var tone: ToneStyle
    var showTranslation: Bool
    var showFollowUp: Bool
    var showRescue: Bool
    var showBrand: Bool
    var showDialogueSummary: Bool

    init(
        contentType: ShareContentType = .card,
        template: SharePosterTemplate = .ticket,
        aspect: SharePosterAspect = .feed,
        tone: ToneStyle = .natural,
        showTranslation: Bool = false,
        showFollowUp: Bool = true,
        showRescue: Bool = true,
        showBrand: Bool = true,
        showDialogueSummary: Bool = false
    ) {
        self.contentType = contentType
        self.template = template
        self.aspect = aspect
        self.tone = tone
        self.showTranslation = showTranslation
        self.showFollowUp = showFollowUp
        self.showRescue = showRescue
        self.showBrand = showBrand
        self.showDialogueSummary = showDialogueSummary
    }
}

struct PracticeShareRecap: Hashable {
    let card: TopicCard
    let tone: ToneStyle
    let messages: [PracticeMessage]
    let feedbackSummary: String?

    var turnCount: Int {
        messages.count
    }

    var sessionNote: String {
        feedbackSummary ?? "A steady, low-pressure practice run."
    }

    var nextLine: String {
        card.variant(for: tone).followUp
    }

    var recentDialogue: [PracticeMessage] {
        Array(messages.suffix(4))
    }
}

struct ShareStudioContext: Identifiable {
    let id = UUID()
    let card: TopicCard
    let tone: ToneStyle
    let practiceRecap: PracticeShareRecap?
    let initialContentType: ShareContentType
}
