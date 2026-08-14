import SwiftUI

enum PracticeInputMode: String, CaseIterable, Identifiable {
    case voice
    case text

    var id: String { rawValue }

    var label: String {
        switch self {
        case .voice: "Voice"
        case .text: "Type"
        }
    }

    var symbol: String {
        switch self {
        case .voice: "waveform"
        case .text: "keyboard"
        }
    }
}

enum VoicePracticePhase: Equatable {
    case idle
    case listening
    case processing
    case speaking

    var title: String {
        switch self {
        case .idle: "Ready"
        case .listening: "Listening"
        case .processing: "Shaping your line"
        case .speaking: "Partner speaking"
        }
    }

    var detail: String {
        switch self {
        case .idle: "Start a short turn"
        case .listening: "Keep it natural"
        case .processing: "Turning speech into practice"
        case .speaking: "Hear the reply"
        }
    }

    var symbol: String {
        switch self {
        case .idle: "mic.fill"
        case .listening: "stop.fill"
        case .processing: "waveform.path"
        case .speaking: "speaker.wave.2.fill"
        }
    }

    var tint: Color {
        switch self {
        case .idle: TicketPalette.mintDeep
        case .listening: TicketPalette.coral
        case .processing: TicketPalette.ink
        case .speaking: TicketPalette.mintDeep
        }
    }

    init(status: VoicePracticeStatus) {
        switch status {
        case .idle, .failed:
            self = .idle
        case .preparing, .transcribing, .sending:
            self = .processing
        case .listening:
            self = .listening
        case .speaking:
            self = .speaking
        }
    }
}
