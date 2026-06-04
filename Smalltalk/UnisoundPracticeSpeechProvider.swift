import AVFoundation
import Foundation

@MainActor
final class UnisoundPracticeSpeechProvider: NSObject, PracticeSpeechProvider, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    let engineName: String
    let usesOnDeviceModels = false
    private(set) var modelStatus: VoiceModelPreparationStatus = .idle

    private let configuration: ModelServiceConfiguration
    private let recognizer: RealtimeSpeechRecognizer
    private let ttsClient: UnisoundAsyncTTSClient?
    private let synthesizer = AVSpeechSynthesizer()
    private let audioEngine = AVAudioEngine()
    private var audioPlayer: AVAudioPlayer?
    private var recognitionSession: RealtimeSpeechRecognitionSession?
    private var audioFramePump: RealtimeAudioFramePump?
    private var speechContinuation: CheckedContinuation<Void, Error>?
    private var audioPlaybackContinuation: CheckedContinuation<Void, Error>?
    private var recordingStartedAt: Date?

    init(configuration: ModelServiceConfiguration = .current()) {
        self.configuration = configuration
        self.recognizer = UnisoundRealtimeASRClient(
            webSocketURL: configuration.asrWebSocketURL,
            model: configuration.asrModel,
            apiKey: configuration.apiKey ?? ""
        )
        if Self.shouldUseUnisoundTTS(configuration) {
            self.ttsClient = UnisoundAsyncTTSClient(configuration: configuration)
            self.engineName = "Unisound U2-ASR + U2-TTS"
        } else {
            self.ttsClient = nil
            self.engineName = "Unisound U2-ASR + Apple Voice"
        }
        super.init()
        synthesizer.delegate = self
    }

    fileprivate init(
        configuration: ModelServiceConfiguration,
        recognizer: RealtimeSpeechRecognizer,
        engineName: String,
        ttsClient: UnisoundAsyncTTSClient? = nil
    ) {
        self.configuration = configuration
        self.recognizer = recognizer
        self.ttsClient = ttsClient
        self.engineName = ttsClient == nil ? "\(engineName) + Apple Voice" : "\(engineName) + U2-TTS"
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
    }

    func startPreparingModels(statusHandler: @escaping @MainActor (VoiceModelPreparationStatus) -> Void) {
        modelStatus = configuration.hasAPIKey ? .ready : .failed("U2 API key is missing")
        statusHandler(modelStatus)
    }

    func startListening(prompt: String?) async throws {
        guard configuration.hasAPIKey else {
            throw RealtimeSpeechRecognitionError.missingAPIKey(provider: "Unisound U2-ASR")
        }

        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.allowBluetoothHFP, .defaultToSpeaker])
        try session.setActive(true)

        do {
            let recognitionSession = try await recognizer.startRecognition(options: RealtimeSpeechRecognitionOptions(
                context: prompt,
                hotwords: configuration.asrHotwords,
                wantsInterimResults: true,
                punctuation: true,
                postProcessing: true,
                maxStartSilenceMilliseconds: 1_500,
                maxEndSilenceMilliseconds: configuration.asrMaxEndSilenceMilliseconds
            ))
            self.recognitionSession = recognitionSession

            let inputNode = audioEngine.inputNode
            let converter = PCM16AudioConverterBox()
            let audioFramePump = RealtimeAudioFramePump(session: recognitionSession)
            self.audioFramePump = audioFramePump

            inputNode.installTap(onBus: 0, bufferSize: 1_024, format: nil) { buffer, _ in
                guard let data = converter.convert(buffer), data.isEmpty == false else { return }
                audioFramePump.enqueue(data)
            }

            audioEngine.prepare()
            try audioEngine.start()
            recordingStartedAt = Date()
        } catch {
            let session = recognitionSession
            recognitionSession = nil
            audioFramePump = nil
            audioEngine.inputNode.removeTap(onBus: 0)
            audioEngine.stop()
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            await session?.cancel()
            throw error
        }
    }

    func stopListeningAndTranscribe(prompt: String?) async throws -> String {
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        guard let recognitionSession else {
            throw PracticeSpeechError.recorderUnavailable
        }
        self.recognitionSession = nil
        let audioFramePump = audioFramePump
        self.audioFramePump = nil

        if let recordingStartedAt,
           Date().timeIntervalSince(recordingStartedAt) < 0.35 {
            audioFramePump?.cancel()
            await recognitionSession.cancel()
            self.recordingStartedAt = nil
            throw PracticeSpeechError.emptyTranscript
        }
        self.recordingStartedAt = nil

        try await audioFramePump?.finish()
        let result = try await recognitionSession.finish()
        let trimmed = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            throw PracticeSpeechError.emptyTranscript
        }
        return trimmed
    }

    func speak(_ text: String) async throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return }

        if let ttsClient {
            do {
                let audio = try await ttsClient.synthesize(text: trimmed)
                try await playDownloadedAudio(audio)
                return
            } catch {
                #if DEBUG
                print("U2-TTS fallback to Apple Voice: \(error.localizedDescription)")
                #endif
            }
        }

        try await speakWithSystemVoice(trimmed)
    }

    private func speakWithSystemVoice(_ text: String) async throws {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            speechContinuation = continuation
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.94
            utterance.pitchMultiplier = 1.02
            synthesizer.speak(utterance)
        }
    }

    private func playDownloadedAudio(_ data: Data) async throws {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        if let audioPlayer, audioPlayer.isPlaying {
            audioPlayer.stop()
        }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try session.setActive(true)

        let player = try AVAudioPlayer(data: data)
        player.delegate = self
        player.prepareToPlay()
        audioPlayer = player

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            audioPlaybackContinuation = continuation
            guard player.play() else {
                audioPlaybackContinuation = nil
                audioPlayer = nil
                continuation.resume(throwing: UnisoundAsyncTTSError.playbackFailed)
                return
            }
        }
    }

    func cancel() {
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        audioFramePump?.cancel()
        audioFramePump = nil
        let session = recognitionSession
        recognitionSession = nil
        recordingStartedAt = nil
        Task {
            await session?.cancel()
        }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        if let audioPlayer {
            audioPlayer.stop()
            self.audioPlayer = nil
        }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        finishSpeaking(error: CancellationError())
        finishAudioPlayback(error: CancellationError())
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

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.finishAudioPlayback(error: flag ? nil : UnisoundAsyncTTSError.playbackFailed)
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        Task { @MainActor in
            self.finishAudioPlayback(error: error ?? UnisoundAsyncTTSError.playbackFailed)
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

    private func finishAudioPlayback(error: Error?) {
        guard let audioPlaybackContinuation else { return }
        self.audioPlaybackContinuation = nil
        audioPlayer = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        if let error {
            audioPlaybackContinuation.resume(throwing: error)
        } else {
            audioPlaybackContinuation.resume()
        }
    }

    private static func shouldUseUnisoundTTS(_ configuration: ModelServiceConfiguration) -> Bool {
        switch configuration.ttsBackend {
        case .system:
            return false
        case .unisound:
            return true
        case .automatic:
            return configuration.hasAPIKey
        }
    }
}

private struct UnisoundAsyncTTSClient {
    let baseURL: URL
    let apiKey: String
    let model: String
    let voiceID: String
    let speed: Int
    let volume: Int
    let pitch: Int
    let bright: Int
    let emotion: String?
    let sampleRate: Int
    let format: String
    let timeout: TimeInterval
    let session: URLSession

    init(configuration: ModelServiceConfiguration, session: URLSession = .shared) {
        self.baseURL = configuration.ttsBaseURL
        self.apiKey = configuration.apiKey ?? ""
        self.model = configuration.ttsModel
        self.voiceID = configuration.ttsVoiceID
        self.speed = configuration.ttsSpeed
        self.volume = configuration.ttsVolume
        self.pitch = configuration.ttsPitch
        self.bright = configuration.ttsBright
        self.emotion = configuration.ttsEmotion?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        self.sampleRate = configuration.ttsAudioSampleRate
        self.format = configuration.ttsAudioFormat
        self.timeout = configuration.ttsTimeout
        self.session = session
    }

    func synthesize(text: String) async throws -> Data {
        guard apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else {
            throw UnisoundAsyncTTSError.missingAPIKey
        }

        let createResponse = try await createTask(text: text)
        let fileID = try await waitForFile(taskID: createResponse.taskID)
        return try await downloadAudio(fileID: fileID)
    }

    private func createTask(text: String) async throws -> CreateTaskResponse {
        var request = URLRequest(url: speechTasksEndpoint())
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json;charset=UTF-8", forHTTPHeaderField: "Content-Type")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Trace-Id")
        request.httpBody = try JSONEncoder().encode(CreateTaskRequest(
            model: model,
            text: text,
            voiceSetting: VoiceSetting(
                voiceID: voiceID,
                speed: speed,
                volume: volume,
                pitch: pitch,
                bright: bright,
                emotion: emotion
            ),
            audioSetting: AudioSetting(
                sampleRate: sampleRate,
                format: format,
                channel: 1
            )
        ))

        let (data, response) = try await session.data(for: request)
        try validateHTTPResponse(response, data: data)
        let decoded = try JSONDecoder().decode(CreateTaskResponse.self, from: data)
        try decoded.baseResponse.validate()
        guard decoded.taskID.isEmpty == false else {
            throw UnisoundAsyncTTSError.invalidResponse
        }
        return decoded
    }

    private func waitForFile(taskID: String) async throws -> Int64 {
        let deadline = Date().addingTimeInterval(timeout)
        var lastStatus = "Waiting"

        while Date() < deadline {
            let response = try await queryTask(taskID: taskID)
            try response.baseResponse.validate()
            lastStatus = response.status

            switch response.status.lowercased() {
            case "success":
                guard let fileID = response.fileID else {
                    throw UnisoundAsyncTTSError.invalidResponse
                }
                return fileID
            case "failed":
                throw UnisoundAsyncTTSError.taskFailed(response.baseResponse.statusMessage ?? "failed")
            default:
                try await Task.sleep(nanoseconds: 750_000_000)
            }
        }

        throw UnisoundAsyncTTSError.timedOut(lastStatus)
    }

    private func queryTask(taskID: String) async throws -> QueryTaskResponse {
        var request = URLRequest(url: try queryEndpoint(taskID: taskID))
        request.timeoutInterval = timeout
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Trace-Id")

        let (data, response) = try await session.data(for: request)
        try validateHTTPResponse(response, data: data)
        return try JSONDecoder().decode(QueryTaskResponse.self, from: data)
    }

    private func downloadAudio(fileID: Int64) async throws -> Data {
        var request = URLRequest(url: try downloadEndpoint(fileID: fileID))
        request.timeoutInterval = timeout
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "Trace-Id")

        let (data, response) = try await session.data(for: request)
        try validateHTTPResponse(response, data: data)
        guard data.isEmpty == false else {
            throw UnisoundAsyncTTSError.emptyAudio
        }
        return data
    }

    private func speechTasksEndpoint() -> URL {
        baseURL.appendingPathComponent("audio").appendingPathComponent("speech").appendingPathComponent("tasks")
    }

    private func queryEndpoint(taskID: String) throws -> URL {
        var components = URLComponents(url: speechTasksEndpoint(), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "task_id", value: taskID)]
        guard let url = components?.url else {
            throw UnisoundAsyncTTSError.invalidEndpoint
        }
        return url
    }

    private func downloadEndpoint(fileID: Int64) throws -> URL {
        let endpoint = baseURL.appendingPathComponent("files").appendingPathComponent("retrieve_content")
        var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "file_id", value: String(fileID))]
        guard let url = components?.url else {
            throw UnisoundAsyncTTSError.invalidEndpoint
        }
        return url
    }

    private func validateHTTPResponse(_ response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw UnisoundAsyncTTSError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "unknown error"
            throw UnisoundAsyncTTSError.httpStatus(httpResponse.statusCode, message)
        }
    }
}

private enum UnisoundAsyncTTSError: LocalizedError {
    case missingAPIKey
    case invalidEndpoint
    case invalidResponse
    case httpStatus(Int, String)
    case apiStatus(Int, String)
    case taskFailed(String)
    case timedOut(String)
    case emptyAudio
    case playbackFailed

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "U2-TTS API key is missing."
        case .invalidEndpoint:
            return "U2-TTS endpoint is invalid."
        case .invalidResponse:
            return "U2-TTS returned an invalid response."
        case .httpStatus(let status, let message):
            return "U2-TTS returned HTTP \(status): \(message)"
        case .apiStatus(let status, let message):
            return "U2-TTS returned status \(status): \(message)"
        case .taskFailed(let message):
            return "U2-TTS task failed: \(message)"
        case .timedOut(let status):
            return "U2-TTS timed out while task was \(status)."
        case .emptyAudio:
            return "U2-TTS returned empty audio."
        case .playbackFailed:
            return "U2-TTS audio playback failed."
        }
    }
}

private struct CreateTaskRequest: Encodable {
    let model: String
    let text: String
    let voiceSetting: VoiceSetting
    let audioSetting: AudioSetting

    private enum CodingKeys: String, CodingKey {
        case model
        case text
        case voiceSetting = "voice_setting"
        case audioSetting = "audio_setting"
    }
}

private struct VoiceSetting: Encodable {
    let voiceID: String
    let speed: Int
    let volume: Int
    let pitch: Int
    let bright: Int
    let emotion: String?

    private enum CodingKeys: String, CodingKey {
        case voiceID = "voice_id"
        case speed
        case volume
        case pitch
        case bright
        case emotion
    }
}

private struct AudioSetting: Encodable {
    let sampleRate: Int
    let format: String
    let channel: Int

    private enum CodingKeys: String, CodingKey {
        case sampleRate = "audio_sample_rate"
        case format
        case channel
    }
}

private struct CreateTaskResponse: Decodable {
    let taskID: String
    let fileID: Int64?
    let usageCharacters: Int?
    let baseResponse: UnisoundTTSBaseResponse

    private enum CodingKeys: String, CodingKey {
        case taskID = "task_id"
        case fileID = "file_id"
        case usageCharacters = "usage_characters"
        case baseResponse = "base_resp"
    }
}

private struct QueryTaskResponse: Decodable {
    let taskID: String
    let status: String
    let fileID: Int64?
    let baseResponse: UnisoundTTSBaseResponse

    private enum CodingKeys: String, CodingKey {
        case taskID = "task_id"
        case status
        case fileID = "file_id"
        case baseResponse = "base_resp"
    }
}

private struct UnisoundTTSBaseResponse: Decodable {
    let statusCode: Int
    let statusMessage: String?

    private enum CodingKeys: String, CodingKey {
        case statusCode = "status_code"
        case statusMessage = "status_msg"
    }

    func validate() throws {
        guard statusCode == 0 else {
            throw UnisoundAsyncTTSError.apiStatus(statusCode, statusMessage ?? "unknown error")
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}

private final class RealtimeAudioFramePump: @unchecked Sendable {
    private let queue = DispatchQueue(label: "smalltalk.u2-asr.audio-frame-pump")
    private let session: RealtimeSpeechRecognitionSession
    private var tailTask: Task<Void, Error>?
    private var isAcceptingFrames = true

    init(session: RealtimeSpeechRecognitionSession) {
        self.session = session
    }

    func enqueue(_ data: Data) {
        queue.async { [weak self] in
            guard let self, self.isAcceptingFrames, data.isEmpty == false else { return }
            let previousTask = self.tailTask
            self.tailTask = Task {
                if let previousTask {
                    try await previousTask.value
                }
                try await self.session.sendAudio(data)
            }
        }
    }

    func finish() async throws {
        let task = await withCheckedContinuation { continuation in
            queue.async { [weak self] in
                guard let self else {
                    continuation.resume(returning: nil as Task<Void, Error>?)
                    return
                }
                self.isAcceptingFrames = false
                continuation.resume(returning: self.tailTask)
            }
        }
        try await task?.value
    }

    func cancel() {
        queue.async { [weak self] in
            self?.isAcceptingFrames = false
            self?.tailTask?.cancel()
            self?.tailTask = nil
        }
    }
}

private final class PCM16AudioConverterBox: @unchecked Sendable {
    private var converter: PCM16AudioConverter?

    func convert(_ buffer: AVAudioPCMBuffer) -> Data? {
        if converter == nil {
            converter = PCM16AudioConverter(inputFormat: buffer.format)
        }
        return converter?.convert(buffer)
    }
}

private final class PCM16AudioConverter {
    private let inputFormat: AVAudioFormat
    private let outputFormat: AVAudioFormat
    private let converter: AVAudioConverter

    init?(inputFormat: AVAudioFormat) {
        guard let outputFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16_000,
            channels: 1,
            interleaved: true
        ),
        let converter = AVAudioConverter(from: inputFormat, to: outputFormat) else {
            return nil
        }

        self.inputFormat = inputFormat
        self.outputFormat = outputFormat
        self.converter = converter
    }

    func convert(_ buffer: AVAudioPCMBuffer) -> Data? {
        let ratio = outputFormat.sampleRate / inputFormat.sampleRate
        let capacity = AVAudioFrameCount(max(1, Double(buffer.frameLength) * ratio + 32))
        guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else {
            return nil
        }

        var conversionError: NSError?
        var didProvideInput = false
        let status = converter.convert(to: outputBuffer, error: &conversionError) { _, outStatus in
            if didProvideInput {
                outStatus.pointee = .noDataNow
                return nil
            }
            didProvideInput = true
            outStatus.pointee = .haveData
            return buffer
        }

        guard status != .error, conversionError == nil, outputBuffer.frameLength > 0 else {
            return nil
        }

        guard let channelData = outputBuffer.int16ChannelData else {
            return nil
        }

        return Data(
            bytes: channelData[0],
            count: Int(outputBuffer.frameLength) * MemoryLayout<Int16>.size
        )
    }
}
