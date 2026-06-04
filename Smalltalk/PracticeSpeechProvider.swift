import AVFoundation
import Foundation
import Speech

enum PracticeSpeechError: LocalizedError {
    case microphoneDenied
    case speechDenied
    case recognizerUnavailable
    case recorderUnavailable
    case emptyTranscript
    case modelPreparing

    var errorDescription: String? {
        switch self {
        case .microphoneDenied:
            return "Microphone access is needed for voice practice."
        case .speechDenied:
            return "Speech recognition access is needed for voice practice."
        case .recognizerUnavailable:
            return "Speech recognition is not available right now."
        case .recorderUnavailable:
            return "Could not start recording."
        case .emptyTranscript:
            return "I could not catch that. Try one short line again."
        case .modelPreparing:
            return "Voice model is still loading. You can type while it finishes."
        }
    }
}

enum VoiceModelPreparationStatus: Equatable {
    case unavailable
    case idle
    case downloading(Int)
    case loading
    case ready
    case failed(String)
}

@MainActor
protocol PracticeSpeechProvider: AnyObject {
    var engineName: String { get }
    var usesOnDeviceModels: Bool { get }
    var modelStatus: VoiceModelPreparationStatus { get }

    func requestPermissions() async throws
    func startPreparingModels(statusHandler: @escaping @MainActor (VoiceModelPreparationStatus) -> Void)
    func startListening(prompt: String?) async throws
    func stopListeningAndTranscribe(prompt: String?) async throws -> String
    func speak(_ text: String) async throws
    func cancel()
}

@MainActor
enum PracticeSpeechProviderFactory {
    static func make() -> PracticeSpeechProvider {
        let configuration = ModelServiceConfiguration.current()
        #if DEBUG
        print("Smalltalk speech configuration: \(configuration.diagnosticSummary)")
        #endif

        switch configuration.speechBackend {
        case .unisound:
            return UnisoundPracticeSpeechProvider(configuration: configuration)
        case .system:
            return SystemPracticeSpeechProvider()
        case .onDevice:
            #if canImport(WhisperKit) && canImport(TTSKit) && !targetEnvironment(simulator)
            return ArgmaxPracticeSpeechProvider()
            #else
            return SystemPracticeSpeechProvider()
            #endif
        case .automatic:
            if configuration.hasAPIKey {
                return UnisoundPracticeSpeechProvider(configuration: configuration)
            }
        }

        #if canImport(WhisperKit) && canImport(TTSKit) && !targetEnvironment(simulator)
        return ArgmaxPracticeSpeechProvider()
        #else
        return SystemPracticeSpeechProvider()
        #endif
    }
}

@MainActor
final class SystemPracticeSpeechProvider: NSObject, PracticeSpeechProvider, AVSpeechSynthesizerDelegate {
    let engineName = "Apple Speech"
    let usesOnDeviceModels = false
    let modelStatus: VoiceModelPreparationStatus = .unavailable

    private var recorder: AVAudioRecorder?
    private var recordingURL: URL?
    private let synthesizer = AVSpeechSynthesizer()
    private var speechContinuation: CheckedContinuation<Void, Error>?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func requestPermissions() async throws {
        let microphoneAllowed = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { allowed in
                continuation.resume(returning: allowed)
            }
        }
        guard microphoneAllowed else {
            throw PracticeSpeechError.microphoneDenied
        }

        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else {
            throw PracticeSpeechError.speechDenied
        }
    }

    func startPreparingModels(statusHandler: @escaping @MainActor (VoiceModelPreparationStatus) -> Void) {
        statusHandler(.unavailable)
    }

    func startListening(prompt: String?) async throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.allowBluetoothHFP, .defaultToSpeaker])
        try session.setActive(true)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("smalltalk-practice-\(UUID().uuidString)")
            .appendingPathExtension("m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.isMeteringEnabled = true
        guard recorder.record() else {
            throw PracticeSpeechError.recorderUnavailable
        }

        self.recorder = recorder
        recordingURL = url
    }

    func stopListeningAndTranscribe(prompt: String?) async throws -> String {
        recorder?.stop()
        recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        guard let recordingURL else {
            throw PracticeSpeechError.recorderUnavailable
        }
        self.recordingURL = nil

        guard await hasMinimumAudioDuration(recordingURL) else {
            try? FileManager.default.removeItem(at: recordingURL)
            throw PracticeSpeechError.emptyTranscript
        }

        let transcript = try await transcribe(url: recordingURL, prompt: prompt)
        try? FileManager.default.removeItem(at: recordingURL)

        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            throw PracticeSpeechError.emptyTranscript
        }
        return trimmed
    }

    func speak(_ text: String) async throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            speechContinuation = continuation
            let utterance = AVSpeechUtterance(string: trimmed)
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.94
            utterance.pitchMultiplier = 1.02
            synthesizer.speak(utterance)
        }
    }

    func cancel() {
        recorder?.stop()
        recorder = nil
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        finishSpeaking(error: CancellationError())
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.finishSpeaking(error: nil)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.finishSpeaking(error: CancellationError())
        }
    }

    private func finishSpeaking(error: Error?) {
        guard let speechContinuation else { return }
        self.speechContinuation = nil

        if let error {
            speechContinuation.resume(throwing: error)
        } else {
            speechContinuation.resume()
        }
    }

    private func hasMinimumAudioDuration(_ url: URL) async -> Bool {
        let asset = AVURLAsset(url: url)
        guard let duration = try? await asset.load(.duration).seconds else {
            return true
        }
        return duration >= 0.7
    }

    private func transcribe(url: URL, prompt: String?) async throws -> String {
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en_US")) else {
            throw PracticeSpeechError.recognizerUnavailable
        }
        guard recognizer.isAvailable else {
            throw PracticeSpeechError.recognizerUnavailable
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false
        request.taskHint = .dictation
        if let prompt, prompt.isEmpty == false {
            request.contextualStrings = [prompt]
        }

        return try await withCheckedThrowingContinuation { continuation in
            var didResume = false
            var bestTranscript = ""
            var recognitionTask: SFSpeechRecognitionTask?
            var timeoutTask: Task<Void, Never>?

            func resumeOnce(_ result: Result<String, Error>) {
                guard didResume == false else { return }
                didResume = true
                timeoutTask?.cancel()
                recognitionTask?.cancel()
                switch result {
                case .success(let text):
                    continuation.resume(returning: text)
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }

            recognitionTask = recognizer.recognitionTask(with: request) { result, error in
                if let error {
                    resumeOnce(.failure(error))
                    return
                }

                if let text = result?.bestTranscription.formattedString,
                   text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                    bestTranscript = text
                }

                if let result, result.isFinal {
                    resumeOnce(.success(result.bestTranscription.formattedString))
                }
            }

            timeoutTask = Task {
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                let trimmed = bestTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    resumeOnce(.failure(PracticeSpeechError.emptyTranscript))
                } else {
                    resumeOnce(.success(trimmed))
                }
            }
        }
    }
}
