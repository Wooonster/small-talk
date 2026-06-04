#if canImport(WhisperKit) && canImport(TTSKit)
import AVFoundation
import Foundation
import Speech
import TTSKit
import WhisperKit

private enum ModelScopeWhisperDownloader {
    typealias ProgressHandler = (Int) async -> Void

    private static let endpoint = URL(string: "https://www.modelscope.cn")!
    private static let coreMLRepo = "argmaxinc/whisperkit-coreml"
    private static let tokenizerRepo = "openai-mirror/whisper-tiny.en"
    private static let revision = "master"
    private static let maxDownloadAttempts = 2
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 300
        configuration.waitsForConnectivity = true
        return URLSession(configuration: configuration)
    }()
    private static let tokenizerFiles = [
        "added_tokens.json",
        "merges.txt",
        "normalizer.json",
        "preprocessor_config.json",
        "special_tokens_map.json",
        "tokenizer.json",
        "tokenizer_config.json",
        "vocab.json"
    ]

    static func preparedModelFolder(
        named model: String,
        progress: ProgressHandler? = nil
    ) async throws -> URL {
        if let bundledFolder = bundledModelFolder(named: model), isUsableModelFolder(bundledFolder) {
            await progress?(100)
            return bundledFolder
        }

        let root = try modelRepositoryRoot()
        let modelFolder = root.appendingPathComponent(model, isDirectory: true)

        if isUsableModelFolder(modelFolder) {
            await progress?(100)
            return modelFolder
        }

        await progress?(0)

        let modelFiles = try await fetchFiles(from: coreMLRepo, recursive: true)
            .filter { file in
                file.type == "blob" && isNeededCoreMLFile(file.path, model: model)
            }
        guard modelFiles.isEmpty == false else {
            throw ModelScopeDownloadError.noFiles(repo: coreMLRepo, prefix: model)
        }

        let tokenizerFiles = try await fetchFiles(from: tokenizerRepo, recursive: false)
            .filter { file in
                file.type == "blob" && Self.tokenizerFiles.contains(file.path)
            }
        guard tokenizerFiles.isEmpty == false else {
            throw ModelScopeDownloadError.noFiles(repo: tokenizerRepo, prefix: "tokenizer")
        }

        let totalBytes = max(1, (modelFiles + tokenizerFiles).reduce(Int64(0)) { total, file in
            total + max(file.size ?? 0, 1)
        })
        var completedBytes: Int64 = 0

        func reportProgress(_ bytes: Int64) async {
            let percent = Int((Double(bytes) / Double(totalBytes) * 100).rounded())
            await progress?(min(99, max(0, percent)))
        }

        for file in modelFiles {
            completedBytes += try await download(file: file, from: coreMLRepo, into: root)
            await reportProgress(completedBytes)
        }

        for file in tokenizerFiles {
            completedBytes += try await download(file: file, from: tokenizerRepo, into: modelFolder)
            await reportProgress(completedBytes)
        }

        guard isUsableModelFolder(modelFolder) else {
            throw ModelScopeDownloadError.incompleteModel(model)
        }
        await progress?(100)
        return modelFolder
    }

    private static func bundledModelFolder(named model: String) -> URL? {
        Bundle.main.resourceURL?
            .appendingPathComponent("VoiceModels", isDirectory: true)
            .appendingPathComponent(model, isDirectory: true)
    }

    private static func isNeededCoreMLFile(_ path: String, model: String) -> Bool {
        let prefix = "\(model)/"
        guard path.hasPrefix(prefix) else { return false }

        let relative = String(path.dropFirst(prefix.count))
        if relative == "config.json" || relative == "generation_config.json" {
            return true
        }

        return [
            "AudioEncoder.mlmodelc/",
            "MelSpectrogram.mlmodelc/",
            "TextDecoder.mlmodelc/"
        ].contains { relative.hasPrefix($0) }
    }

    private static func isUsableModelFolder(_ folder: URL) -> Bool {
        let requiredFiles = [
            "config.json",
            "generation_config.json",
            "tokenizer.json",
            "tokenizer_config.json",
            "AudioEncoder.mlmodelc/coremldata.bin",
            "AudioEncoder.mlmodelc/weights/weight.bin",
            "MelSpectrogram.mlmodelc/coremldata.bin",
            "MelSpectrogram.mlmodelc/weights/weight.bin",
            "TextDecoder.mlmodelc/coremldata.bin",
            "TextDecoder.mlmodelc/weights/weight.bin"
        ]

        guard requiredFiles.allSatisfy({ relativePath in
            FileManager.default.fileExists(atPath: folder.appendingRelativePath(relativePath).path)
        }) else {
            return false
        }

        return ["AudioEncoder", "MelSpectrogram", "TextDecoder"].allSatisfy { component in
            let compiledFolder = "\(component).mlmodelc"
            return FileManager.default.fileExists(atPath: folder.appendingRelativePath(compiledFolder).path)
                && hasAnyModelDefinition(in: folder.appendingRelativePath(compiledFolder))
        }
    }

    private static func hasAnyModelDefinition(in compiledModelFolder: URL) -> Bool {
        ["model.mlmodel", "model.mil"].contains { filename in
            FileManager.default.fileExists(atPath: compiledModelFolder.appendingPathComponent(filename).path)
        }
    }

    private static func fetchFiles(from repo: String, recursive: Bool) async throws -> [ModelScopeFile] {
        let url = try filesAPIURL(repo: repo, recursive: recursive)
        let (data, response) = try await session.data(from: url)
        try validateHTTPResponse(response, url: url)

        let list = try JSONDecoder().decode(ModelScopeFileListResponse.self, from: data)
        guard list.code == 200, list.success != false else {
            throw ModelScopeDownloadError.catalogRejected(repo: repo, message: list.message)
        }
        return list.data?.files ?? []
    }

    private static func download(file: ModelScopeFile, from repo: String, into root: URL) async throws -> Int64 {
        let destination = root.appendingRelativePath(file.path)
        if isDownloadedFileUsable(at: destination, expectedSize: file.size) {
            return downloadedFileSize(at: destination) ?? max(file.size ?? 0, 1)
        }

        var lastError: Error?
        for attempt in 1...maxDownloadAttempts {
            do {
                return try await performDownload(file: file, from: repo, to: destination)
            } catch {
                lastError = error
                try? FileManager.default.removeItem(at: destination.appendingPathExtension("download"))
                if attempt < maxDownloadAttempts {
                    continue
                }
            }
        }

        throw lastError ?? ModelScopeDownloadError.incompleteFile(path: file.path, expectedSize: file.size, actualSize: nil)
    }

    private static func performDownload(file: ModelScopeFile, from repo: String, to destination: URL) async throws -> Int64 {
        let source = downloadURL(repo: repo, path: file.path)
        let (temporaryURL, response) = try await session.download(from: source)
        try validateHTTPResponse(response, url: source)

        try FileManager.default.createDirectory(
            at: destination.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let partialURL = destination.appendingPathExtension("download")
        try? FileManager.default.removeItem(at: partialURL)
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.moveItem(at: temporaryURL, to: partialURL)
        try FileManager.default.moveItem(at: partialURL, to: destination)

        let actualSize = downloadedFileSize(at: destination)
        guard isDownloadedFileUsable(at: destination, expectedSize: file.size) else {
            throw ModelScopeDownloadError.incompleteFile(
                path: file.path,
                expectedSize: file.size,
                actualSize: actualSize
            )
        }

        return actualSize ?? max(file.size ?? 0, 1)
    }

    private static func isDownloadedFileUsable(at url: URL, expectedSize: Int64?) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path) else { return false }
        guard let expectedSize, expectedSize > 0 else { return true }
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let fileSize = attributes[.size] as? NSNumber else {
            return false
        }
        return fileSize.int64Value == expectedSize
    }

    private static func downloadedFileSize(at url: URL) -> Int64? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let fileSize = attributes[.size] as? NSNumber else {
            return nil
        }
        return fileSize.int64Value
    }

    private static func filesAPIURL(repo: String, recursive: Bool) throws -> URL {
        let url = endpoint
            .appendingPathComponent("api")
            .appendingPathComponent("v1")
            .appendingPathComponent("models")
            .appendingRepoPath(repo)
            .appendingPathComponent("repo")
            .appendingPathComponent("files")

        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "Revision", value: revision),
            URLQueryItem(name: "Recursive", value: recursive ? "true" : "false")
        ]

        guard let resolvedURL = components?.url else {
            throw ModelScopeDownloadError.invalidURL(url.absoluteString)
        }
        return resolvedURL
    }

    private static func downloadURL(repo: String, path: String) -> URL {
        endpoint
            .appendingPathComponent("models")
            .appendingRepoPath(repo)
            .appendingPathComponent("resolve")
            .appendingPathComponent(revision)
            .appendingRelativePath(path)
    }

    private static func modelRepositoryRoot() throws -> URL {
        let applicationSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let root = applicationSupport
            .appendingPathComponent("ModelScope", isDirectory: true)
            .appendingRepoPath(coreMLRepo)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    private static func validateHTTPResponse(_ response: URLResponse, url: URL) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ModelScopeDownloadError.invalidResponse(url)
        }
        guard 200..<300 ~= httpResponse.statusCode else {
            throw ModelScopeDownloadError.httpStatus(httpResponse.statusCode, url)
        }
    }
}

private struct ModelScopeFileListResponse: Decodable {
    let code: Int
    let data: ModelScopeFileListData?
    let message: String?
    let success: Bool?

    private enum CodingKeys: String, CodingKey {
        case code = "Code"
        case data = "Data"
        case message = "Message"
        case success = "Success"
    }
}

private struct ModelScopeFileListData: Decodable {
    let files: [ModelScopeFile]?

    private enum CodingKeys: String, CodingKey {
        case files = "Files"
    }
}

private struct ModelScopeFile: Decodable {
    let path: String
    let type: String
    let size: Int64?

    private enum CodingKeys: String, CodingKey {
        case path = "Path"
        case type = "Type"
        case size = "Size"
    }
}

private enum ModelScopeDownloadError: LocalizedError {
    case catalogRejected(repo: String, message: String?)
    case incompleteFile(path: String, expectedSize: Int64?, actualSize: Int64?)
    case incompleteModel(String)
    case invalidResponse(URL)
    case invalidURL(String)
    case httpStatus(Int, URL)
    case modelStillPreparing(String)
    case noFiles(repo: String, prefix: String)

    var errorDescription: String? {
        switch self {
        case .catalogRejected(let repo, let message):
            return "ModelScope catalog request for \(repo) was rejected: \(message ?? "unknown error")"
        case .incompleteFile(let path, let expectedSize, let actualSize):
            let expected = expectedSize.map(String.init) ?? "unknown"
            let actual = actualSize.map(String.init) ?? "missing"
            return "ModelScope file \(path) is incomplete. Expected \(expected) bytes, got \(actual)."
        case .incompleteModel(let model):
            return "ModelScope model \(model) did not download all required files."
        case .invalidResponse(let url):
            return "ModelScope returned a non-HTTP response for \(url.absoluteString)."
        case .invalidURL(let value):
            return "Invalid ModelScope URL: \(value)"
        case .httpStatus(let status, let url):
            return "ModelScope returned HTTP \(status) for \(url.absoluteString)."
        case .modelStillPreparing(let model):
            return "ModelScope model \(model) is still preparing."
        case .noFiles(let repo, let prefix):
            return "ModelScope returned no files for \(repo) matching \(prefix)."
        }
    }
}

private extension URL {
    func appendingRepoPath(_ repo: String) -> URL {
        appendingRelativePath(repo)
    }

    func appendingRelativePath(_ path: String) -> URL {
        path.split(separator: "/", omittingEmptySubsequences: false).reduce(self) { url, component in
            url.appendingPathComponent(String(component))
        }
    }
}

@MainActor
final class ArgmaxPracticeSpeechProvider: NSObject, PracticeSpeechProvider, AVSpeechSynthesizerDelegate {
    let engineName = "WhisperKit + Apple Voice"
    let usesOnDeviceModels = true
    private(set) var modelStatus: VoiceModelPreparationStatus = .idle

    private static let whisperModel = "openai_whisper-tiny.en"
    private static let useModelTTSKey = "SmalltalkUseModelTTS"

    private var recorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var whisperKit: WhisperKit?
    private var ttsKit: TTSKit?
    private let synthesizer = AVSpeechSynthesizer()
    private var speechContinuation: CheckedContinuation<Void, Error>?
    private var transcriberPreparationTask: Task<Void, Never>?
    private var modelStatusHandler: (@MainActor (VoiceModelPreparationStatus) -> Void)?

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

        _ = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    func startPreparingModels(statusHandler: @escaping @MainActor (VoiceModelPreparationStatus) -> Void) {
        modelStatusHandler = statusHandler
        statusHandler(modelStatus)
        prepareTranscriberInBackground()
    }

    func startListening(prompt: String?) async throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.allowBluetoothHFP, .defaultToSpeaker])
        try session.setActive(true)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("smalltalk-practice-model-\(UUID().uuidString)")
            .appendingPathExtension("m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: url, settings: settings)
        guard recorder.record() else {
            throw PracticeSpeechError.recorderUnavailable
        }

        self.recorder = recorder
        recordingURL = url
        prepareTranscriberInBackground()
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

        let transcript: String
        do {
            transcript = try await transcribeWithWhisper(url: recordingURL)
        } catch {
            transcript = try await transcribeWithSystemSpeech(url: recordingURL, prompt: prompt, modelError: error)
        }
        try? FileManager.default.removeItem(at: recordingURL)

        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            throw PracticeSpeechError.emptyTranscript
        }
        return trimmed
    }

    private func hasMinimumAudioDuration(_ url: URL) async -> Bool {
        let asset = AVURLAsset(url: url)
        guard let duration = try? await asset.load(.duration).seconds else {
            return true
        }
        return duration >= 0.7
    }

    func speak(_ text: String) async throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return }

        if UserDefaults.standard.bool(forKey: Self.useModelTTSKey) {
            do {
                try await prepareTTSIfNeeded()
                _ = try await ttsKit?.play(text: trimmed, playbackStrategy: .stream)
                return
            } catch {
                do {
                    try await speakWithSystemVoice(trimmed)
                    return
                } catch {
                    throw error
                }
            }
        }

        try await speakWithSystemVoice(trimmed)
    }

    func cancel() {
        // Keep the model preparation task alive so a failed first turn does not restart the download.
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

    private func prepareTranscriberInBackground() {
        guard whisperKit == nil, transcriberPreparationTask == nil else { return }
        transcriberPreparationTask = Task { @MainActor in
            do {
                try await prepareTranscriberIfNeeded()
            } catch {
                reportModelStatus(.failed(Self.message(for: error)))
                #if DEBUG
                print("Smalltalk voice model preparation failed: \(error.localizedDescription)")
                #endif
            }
            self.transcriberPreparationTask = nil
        }
    }

    private func transcribeWithWhisper(url: URL) async throws -> String {
        guard whisperKit != nil else {
            prepareTranscriberInBackground()
            throw ModelScopeDownloadError.modelStillPreparing(Self.whisperModel)
        }

        let results = try await whisperKit?.transcribe(audioPath: url.path)
        return (results ?? [])
            .map(\.text)
            .joined(separator: " ")
    }

    private func transcribeWithSystemSpeech(url: URL, prompt: String?, modelError: Error) async throws -> String {
        guard await requestSystemSpeechPermissionIfNeeded() else {
            throw PracticeSpeechError.speechDenied
        }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en_US")),
              recognizer.isAvailable else {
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
                case .failure:
                    continuation.resume(throwing: Self.fallbackError(for: modelError))
                }
            }

            recognitionTask = recognizer.recognitionTask(with: request) { result, error in
                if error != nil {
                    resumeOnce(.failure(modelError))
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

    nonisolated private static func fallbackError(for modelError: Error) -> Error {
        if let modelScopeError = modelError as? ModelScopeDownloadError {
            switch modelScopeError {
            case .modelStillPreparing:
                return PracticeSpeechError.modelPreparing
            case .catalogRejected, .incompleteFile, .incompleteModel, .invalidResponse, .invalidURL, .httpStatus, .noFiles:
                break
            }
        }
        return modelError
    }

    private func requestSystemSpeechPermissionIfNeeded() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            return true
        case .notDetermined:
            let status = await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { status in
                    continuation.resume(returning: status)
                }
            }
            return status == .authorized
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }

    private func reportModelDownloadProgress(_ percent: Int) {
        reportModelStatus(.downloading(percent))
    }

    private func reportModelStatus(_ status: VoiceModelPreparationStatus) {
        modelStatus = status
        modelStatusHandler?(status)

        #if DEBUG
        print("Smalltalk voice model status: \(Self.message(for: status))")
        writeModelStatusSnapshot(status)
        #endif
    }

    #if DEBUG
    private func writeModelStatusSnapshot(_ status: VoiceModelPreparationStatus) {
        guard let applicationSupport = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) else {
            return
        }

        let snapshot = "\(Date()) \(Self.message(for: status))\n"
        let destination = applicationSupport.appendingPathComponent("VoiceModelStatus.txt")
        try? snapshot.write(to: destination, atomically: true, encoding: .utf8)
    }
    #endif

    private static func message(for status: VoiceModelPreparationStatus) -> String {
        switch status {
        case .unavailable:
            return "unavailable"
        case .idle:
            return "idle"
        case .downloading(let percent):
            return "downloading \(percent)%"
        case .loading:
            return "loading"
        case .ready:
            return "ready"
        case .failed(let message):
            return "failed: \(message)"
        }
    }

    private static func message(for error: Error) -> String {
        if let localized = error as? LocalizedError,
           let description = localized.errorDescription,
           description.isEmpty == false {
            return description
        }

        return error.localizedDescription
    }

    private func prepareTranscriberIfNeeded() async throws {
        if whisperKit == nil {
            let modelFolder = try await ModelScopeWhisperDownloader.preparedModelFolder(named: Self.whisperModel) { [weak self] percent in
                self?.reportModelDownloadProgress(percent)
            }
            reportModelStatus(.loading)
            let config = WhisperKitConfig(
                model: Self.whisperModel,
                modelFolder: modelFolder.path,
                tokenizerFolder: modelFolder,
                verbose: false,
                prewarm: false,
                load: true,
                download: false,
                useBackgroundDownloadSession: false
            )
            whisperKit = try await WhisperKit(config)
            reportModelStatus(.ready)
        }
    }

    private func prepareTTSIfNeeded() async throws {
        if ttsKit == nil {
            let config = TTSKitConfig(
                model: .qwen3TTS_0_6b,
                verbose: false,
                useBackgroundDownloadSession: true,
                prewarm: false
            )
            ttsKit = try await TTSKit(config)
        }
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

    private func finishSpeaking(error: Error?) {
        guard let speechContinuation else { return }
        self.speechContinuation = nil

        if let error {
            speechContinuation.resume(throwing: error)
        } else {
            speechContinuation.resume()
        }
    }
}
#endif
