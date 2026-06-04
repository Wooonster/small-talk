import Foundation
import Security

struct ModelServiceConfiguration {
    enum PracticeBackend: String {
        case automatic
        case mock
        case openAICompatible = "openai-compatible"
        case unisound

        init(_ value: String?) {
            switch value?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "mock":
                self = .mock
            case "openai", "openai-compatible", "model":
                self = .openAICompatible
            case "u2", "unisound":
                self = .unisound
            default:
                self = .automatic
            }
        }
    }

    enum SpeechBackend: String {
        case automatic
        case system
        case onDevice = "on-device"
        case unisound

        init(_ value: String?) {
            switch value?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "system", "apple":
                self = .system
            case "on-device", "ondevice", "argmax", "whisper":
                self = .onDevice
            case "u2", "u2-asr", "unisound", "cloud":
                self = .unisound
            default:
                self = .automatic
            }
        }
    }

    enum TTSBackend: String {
        case automatic
        case system
        case unisound

        init(_ value: String?) {
            switch value?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "system", "apple", "apple-voice":
                self = .system
            case "u2", "u2-tts", "unisound", "cloud":
                self = .unisound
            default:
                self = .automatic
            }
        }
    }

    var practiceBackend: PracticeBackend
    var speechBackend: SpeechBackend
    var ttsBackend: TTSBackend
    var apiKey: String?
    var chatBaseURL: URL
    var chatModel: String
    var chatTimeout: TimeInterval
    var asrWebSocketURL: URL
    var asrModel: String
    var asrMaxEndSilenceMilliseconds: Int
    var asrHotwords: [String]
    var ttsBaseURL: URL
    var ttsModel: String
    var ttsVoiceID: String
    var ttsSpeed: Int
    var ttsVolume: Int
    var ttsPitch: Int
    var ttsBright: Int
    var ttsEmotion: String?
    var ttsAudioSampleRate: Int
    var ttsAudioFormat: String
    var ttsTimeout: TimeInterval

    var hasAPIKey: Bool {
        guard let apiKey else { return false }
        return apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    var diagnosticSummary: String {
        let keyStatus = hasAPIKey ? "configured" : "missing"
        return [
            "practice=\(practiceBackend.rawValue)",
            "speech=\(speechBackend.rawValue)",
            "tts=\(ttsBackend.rawValue)",
            "chatModel=\(chatModel)",
            "asrModel=\(asrModel)",
            "ttsModel=\(ttsModel)",
            "ttsVoice=\(ttsVoiceID)",
            "apiKey=\(keyStatus)",
            "chatBaseURL=\(chatBaseURL.absoluteString)",
            "asrWebSocketURL=\(asrWebSocketURL.absoluteString)",
            "ttsBaseURL=\(ttsBaseURL.absoluteString)"
        ].joined(separator: " ")
    }

    static func current(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        defaults: UserDefaults = .standard,
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) -> ModelServiceConfiguration {
        let configuredAPIKey = firstValue(
            names: ["UNISOUND_API_KEY", "SMALLTALK_API_KEY"],
            defaultsKeys: ["SmalltalkAPIKey", "UnisoundAPIKey"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        )
        #if DEBUG
        let apiKey = configuredAPIKey ?? DebugModelSecrets.readUnisoundAPIKey()
        #else
        let apiKey = configuredAPIKey
        #endif

        let chatBaseURLString = firstValue(
            names: ["SMALLTALK_LLM_BASE_URL", "UNISOUND_BASE_URL"],
            defaultsKeys: ["SmalltalkLLMBaseURL", "UnisoundBaseURL"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? "https://maas-api.hivoice.cn/v1"

        let chatModel = firstValue(
            names: ["SMALLTALK_LLM_MODEL", "UNISOUND_LLM_MODEL"],
            defaultsKeys: ["SmalltalkLLMModel", "UnisoundLLMModel"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? "u2"

        let asrWebSocketURLString = firstValue(
            names: ["SMALLTALK_ASR_WS_URL", "UNISOUND_ASR_WS_URL"],
            defaultsKeys: ["SmalltalkASRWebSocketURL", "UnisoundASRWebSocketURL"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? "wss://maas-api.hivoice.cn/v1/audio/asr/realtime"

        let asrModel = firstValue(
            names: ["SMALLTALK_ASR_MODEL", "UNISOUND_ASR_MODEL"],
            defaultsKeys: ["SmalltalkASRModel", "UnisoundASRModel"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? "u2-asr"

        let practiceBackend = PracticeBackend(firstValue(
            names: ["SMALLTALK_PRACTICE_PROVIDER", "SMALLTALK_LLM_PROVIDER"],
            defaultsKeys: ["SmalltalkPracticeProvider", "SmalltalkLLMProvider"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ))

        let speechBackend = SpeechBackend(firstValue(
            names: ["SMALLTALK_SPEECH_PROVIDER", "SMALLTALK_ASR_PROVIDER"],
            defaultsKeys: ["SmalltalkSpeechProvider", "SmalltalkASRProvider"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ))

        let ttsBackend = TTSBackend(firstValue(
            names: ["SMALLTALK_TTS_PROVIDER", "UNISOUND_TTS_PROVIDER"],
            defaultsKeys: ["SmalltalkTTSProvider", "UnisoundTTSProvider"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ))

        let timeout = TimeInterval(intValue(
            names: ["SMALLTALK_LLM_TIMEOUT_SECONDS"],
            defaultsKeys: ["SmalltalkLLMTimeoutSeconds"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? 18)

        let maxEndSilence = intValue(
            names: ["SMALLTALK_ASR_MAX_END_SILENCE_MS"],
            defaultsKeys: ["SmalltalkASRMaxEndSilenceMS"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? 650

        let hotwords = firstValue(
            names: ["SMALLTALK_ASR_HOTWORDS"],
            defaultsKeys: ["SmalltalkASRHotwords"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        )
        .map(Self.parseList) ?? []

        let ttsBaseURLString = firstValue(
            names: ["SMALLTALK_TTS_BASE_URL", "UNISOUND_TTS_BASE_URL"],
            defaultsKeys: ["SmalltalkTTSBaseURL", "UnisoundTTSBaseURL"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? "https://maas-api.hivoice.cn/v1"

        let ttsModel = firstValue(
            names: ["SMALLTALK_TTS_MODEL", "UNISOUND_TTS_MODEL"],
            defaultsKeys: ["SmalltalkTTSModel", "UnisoundTTSModel"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? "u2-tts"

        let ttsVoiceID = firstValue(
            names: ["SMALLTALK_TTS_VOICE_ID", "UNISOUND_TTS_VOICE_ID"],
            defaultsKeys: ["SmalltalkTTSVoiceID", "UnisoundTTSVoiceID"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? "cn_male_chenyu"

        let ttsSpeed = intValue(
            names: ["SMALLTALK_TTS_SPEED", "UNISOUND_TTS_SPEED"],
            defaultsKeys: ["SmalltalkTTSSpeed", "UnisoundTTSSpeed"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? 50

        let ttsVolume = intValue(
            names: ["SMALLTALK_TTS_VOLUME", "UNISOUND_TTS_VOLUME"],
            defaultsKeys: ["SmalltalkTTSVolume", "UnisoundTTSVolume"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? 50

        let ttsPitch = intValue(
            names: ["SMALLTALK_TTS_PITCH", "UNISOUND_TTS_PITCH"],
            defaultsKeys: ["SmalltalkTTSPitch", "UnisoundTTSPitch"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? 50

        let ttsBright = intValue(
            names: ["SMALLTALK_TTS_BRIGHT", "UNISOUND_TTS_BRIGHT"],
            defaultsKeys: ["SmalltalkTTSBright", "UnisoundTTSBright"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? 50

        let ttsEmotion = firstValue(
            names: ["SMALLTALK_TTS_EMOTION", "UNISOUND_TTS_EMOTION"],
            defaultsKeys: ["SmalltalkTTSEmotion", "UnisoundTTSEmotion"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        )

        let ttsAudioSampleRate = intValue(
            names: ["SMALLTALK_TTS_SAMPLE_RATE", "UNISOUND_TTS_SAMPLE_RATE"],
            defaultsKeys: ["SmalltalkTTSSampleRate", "UnisoundTTSSampleRate"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? 24_000

        let ttsAudioFormat = firstValue(
            names: ["SMALLTALK_TTS_AUDIO_FORMAT", "UNISOUND_TTS_AUDIO_FORMAT"],
            defaultsKeys: ["SmalltalkTTSAudioFormat", "UnisoundTTSAudioFormat"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? "mp3"

        let ttsTimeout = TimeInterval(intValue(
            names: ["SMALLTALK_TTS_TIMEOUT_SECONDS", "UNISOUND_TTS_TIMEOUT_SECONDS"],
            defaultsKeys: ["SmalltalkTTSTimeoutSeconds", "UnisoundTTSTimeoutSeconds"],
            environment: environment,
            defaults: defaults,
            arguments: arguments
        ) ?? 24)

        return ModelServiceConfiguration(
            practiceBackend: practiceBackend,
            speechBackend: speechBackend,
            ttsBackend: ttsBackend,
            apiKey: apiKey,
            chatBaseURL: URL(string: chatBaseURLString) ?? URL(string: "https://maas-api.hivoice.cn/v1")!,
            chatModel: chatModel,
            chatTimeout: max(5, timeout),
            asrWebSocketURL: URL(string: asrWebSocketURLString) ?? URL(string: "wss://maas-api.hivoice.cn/v1/audio/asr/realtime")!,
            asrModel: asrModel,
            asrMaxEndSilenceMilliseconds: min(maxEndSilence.clamped(to: 200...2_000), 2_000),
            asrHotwords: hotwords,
            ttsBaseURL: URL(string: ttsBaseURLString) ?? URL(string: "https://maas-api.hivoice.cn/v1")!,
            ttsModel: ttsModel,
            ttsVoiceID: ttsVoiceID,
            ttsSpeed: ttsSpeed.clamped(to: 0...100),
            ttsVolume: ttsVolume.clamped(to: 0...100),
            ttsPitch: ttsPitch.clamped(to: 0...100),
            ttsBright: ttsBright.clamped(to: 0...100),
            ttsEmotion: ttsEmotion,
            ttsAudioSampleRate: Self.validTTSSampleRate(ttsAudioSampleRate),
            ttsAudioFormat: ttsAudioFormat.lowercased() == "pcm" ? "pcm" : "mp3",
            ttsTimeout: max(6, ttsTimeout)
        )
    }

    private static func firstValue(
        names: [String],
        defaultsKeys: [String],
        environment: [String: String],
        defaults: UserDefaults,
        arguments: [String]
    ) -> String? {
        for name in names {
            if let value = environment[name]?.trimmingCharacters(in: .whitespacesAndNewlines),
               value.isEmpty == false {
                return value
            }
        }

        if let value = argumentValue(names: names + defaultsKeys, arguments: arguments) {
            return value
        }

        for key in defaultsKeys {
            if let value = defaults.string(forKey: key)?.trimmingCharacters(in: .whitespacesAndNewlines),
               value.isEmpty == false {
                return value
            }
        }

        return nil
    }

    private static func intValue(
        names: [String],
        defaultsKeys: [String],
        environment: [String: String],
        defaults: UserDefaults,
        arguments: [String]
    ) -> Int? {
        firstValue(
            names: names,
            defaultsKeys: defaultsKeys,
            environment: environment,
            defaults: defaults,
            arguments: arguments
        )
            .flatMap(Int.init)
    }

    private static func argumentValue(names: [String], arguments: [String]) -> String? {
        guard arguments.isEmpty == false else { return nil }
        let acceptedNames = Set(names.flatMap { name -> [String] in
            ["-\(name)", "--\(name)", name]
        })

        for (index, argument) in arguments.enumerated() {
            if let equalIndex = argument.firstIndex(of: "=") {
                let key = String(argument[..<equalIndex])
                let value = String(argument[argument.index(after: equalIndex)...])
                if acceptedNames.contains(key) {
                    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                    return trimmed.isEmpty ? nil : trimmed
                }
            }

            if acceptedNames.contains(argument),
               arguments.indices.contains(index + 1) {
                let value = arguments[index + 1].trimmingCharacters(in: .whitespacesAndNewlines)
                if value.isEmpty == false, value.hasPrefix("-") == false {
                    return value
                }
            }
        }

        return nil
    }

    private static func parseList(_ value: String) -> [String] {
        value
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }
    }

    private static func validTTSSampleRate(_ value: Int) -> Int {
        [8_000, 16_000, 24_000, 32_000].contains(value) ? value : 24_000
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

#if DEBUG
enum DebugModelConfigurationStore {
    static func applyUnisoundDefaults(defaults: UserDefaults = .standard, useU2TTS: Bool = true) {
        defaults.set("unisound", forKey: "SmalltalkPracticeProvider")
        defaults.set("unisound", forKey: "SmalltalkSpeechProvider")
        defaults.set(useU2TTS ? "unisound" : "system", forKey: "SmalltalkTTSProvider")
        defaults.set("https://maas-api.hivoice.cn/v1", forKey: "SmalltalkLLMBaseURL")
        defaults.set("u2", forKey: "SmalltalkLLMModel")
        defaults.set("wss://maas-api.hivoice.cn/v1/audio/asr/realtime", forKey: "SmalltalkASRWebSocketURL")
        defaults.set("u2-asr", forKey: "SmalltalkASRModel")
        defaults.set("https://maas-api.hivoice.cn/v1", forKey: "SmalltalkTTSBaseURL")
        defaults.set("u2-tts", forKey: "SmalltalkTTSModel")
    }

    static func reset(defaults: UserDefaults = .standard) {
        [
            "SmalltalkAPIKey",
            "UnisoundAPIKey",
            "SmalltalkPracticeProvider",
            "SmalltalkLLMProvider",
            "SmalltalkSpeechProvider",
            "SmalltalkASRProvider",
            "SmalltalkLLMBaseURL",
            "UnisoundBaseURL",
            "SmalltalkLLMModel",
            "UnisoundLLMModel",
            "SmalltalkASRWebSocketURL",
            "UnisoundASRWebSocketURL",
            "SmalltalkASRModel",
            "UnisoundASRModel",
            "SmalltalkTTSProvider",
            "UnisoundTTSProvider",
            "SmalltalkTTSBaseURL",
            "UnisoundTTSBaseURL",
            "SmalltalkTTSModel",
            "UnisoundTTSModel",
            "SmalltalkTTSVoiceID",
            "UnisoundTTSVoiceID",
            "SmalltalkTTSSpeed",
            "UnisoundTTSSpeed",
            "SmalltalkTTSVolume",
            "UnisoundTTSVolume",
            "SmalltalkTTSPitch",
            "UnisoundTTSPitch",
            "SmalltalkTTSBright",
            "UnisoundTTSBright",
            "SmalltalkTTSEmotion",
            "UnisoundTTSEmotion",
            "SmalltalkTTSSampleRate",
            "UnisoundTTSSampleRate",
            "SmalltalkTTSAudioFormat",
            "UnisoundTTSAudioFormat",
            "SmalltalkTTSTimeoutSeconds",
            "UnisoundTTSTimeoutSeconds"
        ].forEach(defaults.removeObject)
    }
}

enum DebugModelSecrets {
    private static let service = "com.wonster.smalltalk.debug-model-services"
    private static let unisoundAccount = "unisound-api-key"

    static func readUnisoundAPIKey() -> String? {
        var query = baseQuery(account: unisoundAccount)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8)
        else {
            return nil
        }

        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func saveUnisoundAPIKey(_ apiKey: String) throws {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            try deleteUnisoundAPIKey()
            return
        }

        let data = Data(trimmed.utf8)
        let attributes: [String: Any] = [
            kSecValueData as String: data
        ]

        let updateStatus = SecItemUpdate(
            baseQuery(account: unisoundAccount) as CFDictionary,
            attributes as CFDictionary
        )

        if updateStatus == errSecSuccess {
            return
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery(account: unisoundAccount)
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw DebugModelSecretsError.unhandledStatus(addStatus)
            }
            return
        }

        throw DebugModelSecretsError.unhandledStatus(updateStatus)
    }

    static func deleteUnisoundAPIKey() throws {
        let status = SecItemDelete(baseQuery(account: unisoundAccount) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw DebugModelSecretsError.unhandledStatus(status)
        }
    }

    private static func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}

enum DebugModelSecretsError: LocalizedError {
    case unhandledStatus(OSStatus)

    var errorDescription: String? {
        switch self {
        case .unhandledStatus(let status):
            return "Keychain returned status \(status)."
        }
    }
}
#endif
