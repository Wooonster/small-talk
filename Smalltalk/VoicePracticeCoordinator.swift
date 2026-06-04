import Foundation

enum VoicePracticeStatus: Equatable {
    case idle
    case preparing
    case listening
    case transcribing
    case sending
    case speaking
    case failed(String)

    var isBusy: Bool {
        switch self {
        case .preparing, .transcribing, .sending, .speaking:
            return true
        case .idle, .listening, .failed:
            return false
        }
    }
}

@MainActor
final class VoicePracticeCoordinator: ObservableObject {
    @Published private(set) var status: VoicePracticeStatus = .idle
    @Published private(set) var lastTranscript: String?
    @Published private(set) var engineName: String
    @Published private(set) var usesOnDeviceModels: Bool
    @Published private(set) var modelStatus: VoiceModelPreparationStatus

    private var speechProvider: PracticeSpeechProvider
    private var activeTask: Task<Void, Never>?

    init() {
        let speechProvider = PracticeSpeechProviderFactory.make()
        self.speechProvider = speechProvider
        self.engineName = speechProvider.engineName
        self.usesOnDeviceModels = speechProvider.usesOnDeviceModels
        self.modelStatus = speechProvider.modelStatus
    }

    init(speechProvider: PracticeSpeechProvider) {
        self.speechProvider = speechProvider
        self.engineName = speechProvider.engineName
        self.usesOnDeviceModels = speechProvider.usesOnDeviceModels
        self.modelStatus = speechProvider.modelStatus
    }

    func handleVoiceButton(
        prompt: String?,
        sendMessage: @escaping (String) async -> PracticeMessage?
    ) {
        switch status {
        case .idle, .failed:
            beginListening(prompt: prompt)
        case .listening:
            finishTurn(prompt: prompt, sendMessage: sendMessage)
        case .speaking:
            cancel()
        case .preparing, .transcribing, .sending:
            break
        }
    }

    func startModelPreparation() {
        speechProvider.startPreparingModels { [weak self] status in
            self?.modelStatus = status
        }
    }

    #if DEBUG
    func reloadSpeechProvider() {
        cancel()
        let speechProvider = PracticeSpeechProviderFactory.make()
        self.speechProvider = speechProvider
        engineName = speechProvider.engineName
        usesOnDeviceModels = speechProvider.usesOnDeviceModels
        modelStatus = speechProvider.modelStatus
    }
    #endif

    func cancel() {
        activeTask?.cancel()
        activeTask = nil
        speechProvider.cancel()
        status = .idle
    }

    private func beginListening(prompt: String?) {
        activeTask?.cancel()
        activeTask = Task {
            do {
                status = .preparing
                try await speechProvider.requestPermissions()
                try Task.checkCancellation()
                try await speechProvider.startListening(prompt: prompt)
                try Task.checkCancellation()
                status = .listening
            } catch is CancellationError {
                status = .idle
            } catch {
                speechProvider.cancel()
                status = .failed(Self.message(for: error))
                clearFailureAfterDelay(status)
            }
        }
    }

    private func finishTurn(
        prompt: String?,
        sendMessage: @escaping (String) async -> PracticeMessage?
    ) {
        activeTask?.cancel()
        activeTask = Task {
            do {
                status = .transcribing
                let transcript = try await speechProvider.stopListeningAndTranscribe(prompt: prompt)
                try Task.checkCancellation()
                lastTranscript = transcript

                status = .sending
                guard let reply = await sendMessage(transcript) else {
                    status = .idle
                    return
                }
                try Task.checkCancellation()

                status = .speaking
                try await speechProvider.speak(reply.text)
                try Task.checkCancellation()
                status = .idle
            } catch is CancellationError {
                status = .idle
            } catch {
                speechProvider.cancel()
                status = .failed(Self.message(for: error))
                clearFailureAfterDelay(status)
            }
        }
    }

    private func clearFailureAfterDelay(_ failedStatus: VoicePracticeStatus) {
        Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard status == failedStatus else { return }
            status = .idle
        }
    }

    private static func message(for error: Error) -> String {
        let nsError = error as NSError
        if nsError.domain == "com.apple.coreaudio.avfaudio" {
            return "Microphone input is unavailable here. Type instead, or test voice on a device."
        }

        if let localized = error as? LocalizedError,
           let description = localized.errorDescription,
           description.isEmpty == false {
            return description
        }

        return error.localizedDescription
    }
}
