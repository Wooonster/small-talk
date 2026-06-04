import Foundation

struct RealtimeSpeechRecognitionOptions: Hashable {
    var context: String?
    var hotwords: [String]
    var wantsInterimResults: Bool
    var punctuation: Bool
    var postProcessing: Bool
    var maxStartSilenceMilliseconds: Int?
    var maxEndSilenceMilliseconds: Int

    init(
        context: String? = nil,
        hotwords: [String] = [],
        wantsInterimResults: Bool = true,
        punctuation: Bool = true,
        postProcessing: Bool = true,
        maxStartSilenceMilliseconds: Int? = nil,
        maxEndSilenceMilliseconds: Int = 650
    ) {
        self.context = context
        self.hotwords = hotwords
        self.wantsInterimResults = wantsInterimResults
        self.punctuation = punctuation
        self.postProcessing = postProcessing
        self.maxStartSilenceMilliseconds = maxStartSilenceMilliseconds
        self.maxEndSilenceMilliseconds = maxEndSilenceMilliseconds
    }
}

struct RealtimeSpeechRecognitionResult: Hashable {
    let text: String
    let traceID: String
}

protocol RealtimeSpeechRecognitionSession: AnyObject {
    func sendAudio(_ data: Data) async throws
    func finish() async throws -> RealtimeSpeechRecognitionResult
    func cancel() async
}

protocol RealtimeSpeechRecognizer {
    var engineName: String { get }
    func startRecognition(options: RealtimeSpeechRecognitionOptions) async throws -> RealtimeSpeechRecognitionSession
}

enum RealtimeSpeechRecognitionError: LocalizedError {
    case missingAPIKey(provider: String)
    case invalidEndpoint(URL)
    case invalidStartFrame
    case invalidServerMessage
    case server(code: Int, message: String)
    case timeout(bestTranscript: String)
    case emptyTranscript
    case cancelled

    var errorDescription: String? {
        switch self {
        case .missingAPIKey(let provider):
            return "\(provider) API key is not configured."
        case .invalidEndpoint(let url):
            return "Invalid speech endpoint: \(url.absoluteString)"
        case .invalidStartFrame:
            return "Could not start speech recognition."
        case .invalidServerMessage:
            return "Speech recognition returned an invalid response."
        case .server(_, let message):
            return message.isEmpty ? "Speech recognition failed." : message
        case .timeout(let bestTranscript):
            if bestTranscript.isEmpty {
                return "Speech recognition timed out."
            }
            return "Speech recognition timed out after hearing: \(bestTranscript)"
        case .emptyTranscript:
            return "I could not catch that. Try one short line again."
        case .cancelled:
            return "Speech recognition was cancelled."
        }
    }
}

struct UnisoundRealtimeASRClient: RealtimeSpeechRecognizer {
    let engineName = "Unisound U2-ASR"
    let webSocketURL: URL
    let model: String
    let apiKey: String
    let session: URLSession

    init(
        webSocketURL: URL,
        model: String,
        apiKey: String,
        session: URLSession = .shared
    ) {
        self.webSocketURL = webSocketURL
        self.model = model
        self.apiKey = apiKey
        self.session = session
    }

    func startRecognition(options: RealtimeSpeechRecognitionOptions) async throws -> RealtimeSpeechRecognitionSession {
        guard apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else {
            throw RealtimeSpeechRecognitionError.missingAPIKey(provider: engineName)
        }

        let traceID = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        guard var components = URLComponents(url: webSocketURL, resolvingAgainstBaseURL: false) else {
            throw RealtimeSpeechRecognitionError.invalidEndpoint(webSocketURL)
        }
        var queryItems = components.queryItems ?? []
        queryItems.removeAll { $0.name == "model" || $0.name == "trace_id" }
        queryItems.append(URLQueryItem(name: "model", value: model))
        queryItems.append(URLQueryItem(name: "trace_id", value: traceID))
        components.queryItems = queryItems

        guard let url = components.url else {
            throw RealtimeSpeechRecognitionError.invalidEndpoint(webSocketURL)
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 12

        let task = session.webSocketTask(with: request)
        let recognitionSession = UnisoundRealtimeASRSession(
            webSocket: task,
            traceID: traceID,
            options: options
        )
        task.resume()
        try await recognitionSession.start()
        return recognitionSession
    }
}

private actor UnisoundRealtimeASRSession: RealtimeSpeechRecognitionSession {
    private let webSocket: URLSessionWebSocketTask
    private let traceID: String
    private let options: RealtimeSpeechRecognitionOptions
    private var receiveTask: Task<Void, Never>?
    private var didSendEnd = false
    private var didComplete = false
    private var fixedSegments: [String] = []
    private var variableText = ""
    private var completionResult: Result<RealtimeSpeechRecognitionResult, Error>?
    private var waiters: [CheckedContinuation<RealtimeSpeechRecognitionResult, Error>] = []

    init(
        webSocket: URLSessionWebSocketTask,
        traceID: String,
        options: RealtimeSpeechRecognitionOptions
    ) {
        self.webSocket = webSocket
        self.traceID = traceID
        self.options = options
    }

    func start() async throws {
        let frame = UnisoundRealtimeStartFrame(options: options)
        guard let data = try? JSONEncoder().encode(frame),
              let text = String(data: data, encoding: .utf8) else {
            throw RealtimeSpeechRecognitionError.invalidStartFrame
        }
        try await webSocket.send(.string(text))
        receiveTask = Task { [weak self] in
            guard let self else { return }
            await self.receiveLoop()
        }
    }

    func sendAudio(_ data: Data) async throws {
        guard didComplete == false, didSendEnd == false, data.isEmpty == false else { return }
        try await webSocket.send(.data(data))
    }

    func finish() async throws -> RealtimeSpeechRecognitionResult {
        guard didComplete == false else {
            return try resolvedResult()
        }

        if didSendEnd == false {
            didSendEnd = true
            try await webSocket.send(.string("{\"type\":\"end\"}"))
        }

        do {
            return try await waitForResult(timeoutNanoseconds: 8_000_000_000)
        } catch RealtimeSpeechRecognitionError.timeout {
            let fallback = bestTranscript()
            if fallback.isEmpty {
                throw RealtimeSpeechRecognitionError.emptyTranscript
            }
            complete(.success(RealtimeSpeechRecognitionResult(text: fallback, traceID: traceID)))
            return RealtimeSpeechRecognitionResult(text: fallback, traceID: traceID)
        }
    }

    func cancel() async {
        receiveTask?.cancel()
        receiveTask = nil
        didComplete = true
        webSocket.cancel(with: .goingAway, reason: nil)
        complete(.failure(CancellationError()))
    }

    private func receiveLoop() async {
        while Task.isCancelled == false && didComplete == false {
            do {
                let message = try await webSocket.receive()
                try handle(message)
            } catch {
                if didComplete == false {
                    complete(.failure(error))
                }
                return
            }
        }
    }

    private func handle(_ message: URLSessionWebSocketTask.Message) throws {
        let data: Data
        switch message {
        case .string(let text):
            guard let decoded = text.data(using: .utf8) else {
                throw RealtimeSpeechRecognitionError.invalidServerMessage
            }
            data = decoded
        case .data(let binary):
            data = binary
        @unknown default:
            throw RealtimeSpeechRecognitionError.invalidServerMessage
        }

        let response = try JSONDecoder().decode(UnisoundRealtimeASRResponse.self, from: data)
        guard response.code == 0 else {
            complete(.failure(RealtimeSpeechRecognitionError.server(code: response.code, message: response.msg)))
            return
        }

        let text = response.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if response.type == "fixed", text.isEmpty == false {
            if fixedSegments.last != text {
                fixedSegments.append(text)
            }
            variableText = ""
        } else if response.type == "variable", text.isEmpty == false {
            variableText = text
        }

        if response.end {
            let transcript = bestTranscript()
            if transcript.isEmpty {
                complete(.failure(RealtimeSpeechRecognitionError.emptyTranscript))
            } else {
                complete(.success(RealtimeSpeechRecognitionResult(text: transcript, traceID: traceID)))
            }
        }
    }

    private func waitForResult(timeoutNanoseconds: UInt64) async throws -> RealtimeSpeechRecognitionResult {
        try await withThrowingTaskGroup(of: RealtimeSpeechRecognitionResult.self) { group in
            group.addTask {
                try await self.waitForCompletion()
            }
            group.addTask {
                try await Task.sleep(nanoseconds: timeoutNanoseconds)
                throw RealtimeSpeechRecognitionError.timeout(bestTranscript: await self.bestTranscript())
            }
            guard let result = try await group.next() else {
                throw RealtimeSpeechRecognitionError.emptyTranscript
            }
            group.cancelAll()
            return result
        }
    }

    private func waitForCompletion() async throws -> RealtimeSpeechRecognitionResult {
        if let completionResult {
            return try completionResult.get()
        }

        return try await withCheckedThrowingContinuation { continuation in
            waiters.append(continuation)
        }
    }

    private func resolvedResult() throws -> RealtimeSpeechRecognitionResult {
        if let completionResult {
            return try completionResult.get()
        }
        let transcript = bestTranscript()
        guard transcript.isEmpty == false else {
            throw RealtimeSpeechRecognitionError.emptyTranscript
        }
        return RealtimeSpeechRecognitionResult(text: transcript, traceID: traceID)
    }

    private func complete(_ result: Result<RealtimeSpeechRecognitionResult, Error>) {
        guard completionResult == nil else { return }
        completionResult = result
        didComplete = true
        receiveTask?.cancel()
        receiveTask = nil

        let continuations = waiters
        waiters.removeAll()
        for continuation in continuations {
            switch result {
            case .success(let value):
                continuation.resume(returning: value)
            case .failure(let error):
                continuation.resume(throwing: error)
            }
        }
    }

    private func bestTranscript() -> String {
        let fixed = fixedSegments
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if fixed.isEmpty == false {
            return fixed
        }
        return variableText.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct UnisoundRealtimeStartFrame: Encodable {
    let type = "start"
    let data: DataPayload

    init(options: RealtimeSpeechRecognitionOptions) {
        data = DataPayload(options: options)
    }

    struct DataPayload: Encodable {
        let format = "pcm"
        let sample = "16k"
        let variable: String
        let punctuation: String
        let postProcessing: String
        let maxStartSilence: String?
        let maxEndSilence: String
        let context: String?
        let hotwords: [String]?
        let speakerSeparate = "false"

        private enum CodingKeys: String, CodingKey {
            case format
            case sample
            case variable
            case punctuation
            case postProcessing = "post_proc"
            case maxStartSilence = "max_start_silence"
            case maxEndSilence = "max_end_silence"
            case context
            case hotwords
            case speakerSeparate = "speaker_separate"
        }

        init(options: RealtimeSpeechRecognitionOptions) {
            variable = options.wantsInterimResults ? "true" : "false"
            punctuation = options.punctuation ? "true" : "false"
            postProcessing = options.postProcessing ? "true" : "false"
            maxStartSilence = options.maxStartSilenceMilliseconds.map(String.init)
            maxEndSilence = String(options.maxEndSilenceMilliseconds.clamped(to: 200...2_000))
            context = options.context.map { String($0.prefix(500)) }
            hotwords = options.hotwords.isEmpty ? nil : options.hotwords.prefix(200).map { String($0.prefix(5)) }
        }
    }
}

private struct UnisoundRealtimeASRResponse: Decodable {
    let code: Int
    let msg: String
    let sid: String?
    let type: String?
    let text: String
    let end: Bool

    private enum CodingKeys: String, CodingKey {
        case code
        case msg
        case sid
        case type
        case text
        case end
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        code = try container.decode(Int.self, forKey: .code)
        msg = (try? container.decode(String.self, forKey: .msg)) ?? ""
        sid = try? container.decode(String.self, forKey: .sid)
        type = try? container.decode(String.self, forKey: .type)
        text = (try? container.decode(String.self, forKey: .text)) ?? ""
        end = (try? container.decode(Bool.self, forKey: .end)) ?? false
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
