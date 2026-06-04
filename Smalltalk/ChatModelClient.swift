import Foundation

enum ChatModelRole: String, Codable {
    case system
    case user
    case assistant
}

struct ChatModelMessage: Codable, Hashable {
    let role: ChatModelRole
    let content: String
}

struct ChatModelRequest: Hashable {
    let model: String
    let messages: [ChatModelMessage]
    let maxTokens: Int
    let temperature: Double
    let topP: Double
}

struct ChatModelUsage: Decodable, Hashable {
    let promptTokens: Int?
    let completionTokens: Int?
    let totalTokens: Int?

    private enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case totalTokens = "total_tokens"
    }
}

struct ChatModelResponse: Hashable {
    let content: String
    let reasoningContent: String?
    let finishReason: String?
    let model: String?
    let usage: ChatModelUsage?
}

protocol ChatModelClient {
    var providerName: String { get }
    func complete(_ request: ChatModelRequest) async throws -> ChatModelResponse
}

enum ChatModelError: LocalizedError {
    case missingAPIKey(provider: String)
    case invalidEndpoint(URL)
    case invalidResponse
    case httpStatus(Int, String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .missingAPIKey(let provider):
            return "\(provider) API key is not configured."
        case .invalidEndpoint(let url):
            return "Invalid chat endpoint: \(url.absoluteString)"
        case .invalidResponse:
            return "The chat service returned an invalid response."
        case .httpStatus(let status, let message):
            return "The chat service returned HTTP \(status): \(message)"
        case .emptyResponse:
            return "The chat service returned an empty reply."
        }
    }
}

struct OpenAICompatibleChatClient: ChatModelClient {
    let providerName: String
    let baseURL: URL
    let apiKey: String
    let timeout: TimeInterval
    let session: URLSession

    init(
        providerName: String,
        baseURL: URL,
        apiKey: String,
        timeout: TimeInterval = 18,
        session: URLSession = .shared
    ) {
        self.providerName = providerName
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.timeout = timeout
        self.session = session
    }

    func complete(_ request: ChatModelRequest) async throws -> ChatModelResponse {
        try await complete(request, emptyContentRetries: 1)
    }

    private func complete(_ request: ChatModelRequest, emptyContentRetries: Int) async throws -> ChatModelResponse {
        guard apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else {
            throw ChatModelError.missingAPIKey(provider: providerName)
        }

        let endpoint = Self.chatCompletionsEndpoint(from: baseURL)
        guard endpoint.scheme?.isEmpty == false else {
            throw ChatModelError.invalidEndpoint(endpoint)
        }

        var urlRequest = URLRequest(url: endpoint)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = timeout
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue(UUID().uuidString, forHTTPHeaderField: "Trace-Id")
        urlRequest.httpBody = try JSONEncoder().encode(OpenAICompatibleChatRequestBody(
            model: request.model,
            messages: request.messages,
            stream: false,
            maxTokens: request.maxTokens,
            temperature: request.temperature,
            topP: request.topP
        ))

        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ChatModelError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw ChatModelError.httpStatus(httpResponse.statusCode, Self.errorMessage(from: data))
        }

        let decoded = try JSONDecoder().decode(OpenAICompatibleChatResponseBody.self, from: data)
        guard let choice = decoded.choices.first else {
            throw ChatModelError.emptyResponse
        }

        let content = choice.message.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard content.isEmpty == false else {
            if emptyContentRetries > 0,
               Self.shouldRetryEmptyContent(choice: choice, request: request) {
                return try await complete(
                    request.withMaxTokens(min(max(request.maxTokens * 2, 900), 1_200)),
                    emptyContentRetries: emptyContentRetries - 1
                )
            }
            throw ChatModelError.emptyResponse
        }

        return ChatModelResponse(
            content: content,
            reasoningContent: choice.message.reasoningContent,
            finishReason: choice.finishReason,
            model: decoded.model,
            usage: decoded.usage
        )
    }

    private static func shouldRetryEmptyContent(choice: OpenAICompatibleChatResponseBody.Choice, request: ChatModelRequest) -> Bool {
        guard request.maxTokens < 1_200 else { return false }
        if choice.finishReason == "length" {
            return true
        }
        return choice.message.reasoningContent?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    private static func errorMessage(from data: Data) -> String {
        if let envelope = try? JSONDecoder().decode(APIErrorEnvelope.self, from: data) {
            if let message = envelope.error?.message, message.isEmpty == false {
                return message
            }
            if let message = envelope.baseResponse?.statusMessage, message.isEmpty == false {
                return message
            }
        }

        return String(data: data, encoding: .utf8) ?? "unknown error"
    }

    private static func chatCompletionsEndpoint(from baseURL: URL) -> URL {
        let path = baseURL.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard path.hasSuffix("chat/completions") == false else {
            return baseURL
        }
        return baseURL.appendingPathComponent("chat/completions")
    }
}

private extension ChatModelRequest {
    func withMaxTokens(_ maxTokens: Int) -> ChatModelRequest {
        ChatModelRequest(
            model: model,
            messages: messages,
            maxTokens: maxTokens,
            temperature: temperature,
            topP: topP
        )
    }
}

private struct OpenAICompatibleChatRequestBody: Encodable {
    let model: String
    let messages: [ChatModelMessage]
    let stream: Bool
    let maxTokens: Int
    let temperature: Double
    let topP: Double

    private enum CodingKeys: String, CodingKey {
        case model
        case messages
        case stream
        case maxTokens = "max_tokens"
        case temperature
        case topP = "top_p"
    }
}

private struct OpenAICompatibleChatResponseBody: Decodable {
    let choices: [Choice]
    let model: String?
    let usage: ChatModelUsage?

    struct Choice: Decodable {
        let finishReason: String?
        let message: Message

        private enum CodingKeys: String, CodingKey {
            case finishReason = "finish_reason"
            case message
        }
    }

    struct Message: Decodable {
        let content: String
        let reasoningContent: String?

        private enum CodingKeys: String, CodingKey {
            case content
            case reasoningContent = "reasoning_content"
        }
    }
}

private struct APIErrorEnvelope: Decodable {
    let error: APIErrorObject?
    let baseResponse: BaseResponse?

    private enum CodingKeys: String, CodingKey {
        case error
        case baseResponse = "base_resp"
    }

    struct APIErrorObject: Decodable {
        let message: String?
    }

    struct BaseResponse: Decodable {
        let statusMessage: String?

        private enum CodingKeys: String, CodingKey {
            case statusMessage = "status_msg"
        }
    }
}
