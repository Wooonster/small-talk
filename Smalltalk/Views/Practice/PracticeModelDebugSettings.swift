import SwiftUI

#if DEBUG
struct PracticeModelDebugSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var apiKey: String
    @State private var ttsEnabled: Bool
    @State private var ttsVoiceID: String
    @State private var ttsSpeed: Int
    @State private var ttsVolume: Int
    @State private var ttsPitch: Int
    @State private var ttsBright: Int
    @State private var ttsEmotion: String
    @State private var ttsSampleRate: Int
    @State private var statusText: String

    let onConfigurationChanged: () -> Void
    private static let emotionOptions = ["", "neutral", "happy", "angry", "depressed", "whisper", "loudly"]
    private static let sampleRateOptions = [16_000, 24_000, 32_000]

    init(onConfigurationChanged: @escaping () -> Void) {
        let defaults = UserDefaults.standard
        let storedKey = DebugModelSecrets.readUnisoundAPIKey() ?? ""
        let storedTTSProvider = defaults.string(forKey: "SmalltalkTTSProvider")?.lowercased()
        self.onConfigurationChanged = onConfigurationChanged
        _apiKey = State(initialValue: storedKey)
        _ttsEnabled = State(initialValue: storedTTSProvider != "system")
        _ttsVoiceID = State(initialValue: defaults.string(forKey: "SmalltalkTTSVoiceID") ?? "cn_male_chenyu")
        _ttsSpeed = State(initialValue: defaults.object(forKey: "SmalltalkTTSSpeed") as? Int ?? 50)
        _ttsVolume = State(initialValue: defaults.object(forKey: "SmalltalkTTSVolume") as? Int ?? 50)
        _ttsPitch = State(initialValue: defaults.object(forKey: "SmalltalkTTSPitch") as? Int ?? 50)
        _ttsBright = State(initialValue: defaults.object(forKey: "SmalltalkTTSBright") as? Int ?? 50)
        _ttsEmotion = State(initialValue: defaults.string(forKey: "SmalltalkTTSEmotion") ?? "")
        _ttsSampleRate = State(initialValue: defaults.object(forKey: "SmalltalkTTSSampleRate") as? Int ?? 24_000)
        _statusText = State(initialValue: storedKey.isEmpty ? "No U2 key saved" : "U2 key saved")
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("U2 Setup")
                            .font(.system(size: 24, weight: .bold, design: .serif))
                            .foregroundStyle(TicketPalette.ink)

                        Text(statusText)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(statusText.localizedCaseInsensitiveContains("failed") ? TicketPalette.coral : TicketPalette.mintDeep)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        settingsSectionLabel("API Key")

                        SecureField("sk- or tp-", text: $apiKey)
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 14)
                            .frame(height: 48)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(TicketPalette.mist.opacity(0.66))
                            )
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        settingsSectionLabel("Speech Output")

                        Toggle(isOn: $ttsEnabled) {
                            Label("Use U2-TTS", systemImage: "waveform.circle.fill")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(TicketPalette.ink)
                        }
                        .tint(TicketPalette.mintDeep)
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(TicketPalette.paper.opacity(0.9))
                        )

                        if ttsEnabled {
                            VStack(spacing: 10) {
                                TextField("cn_male_chenyu", text: $ttsVoiceID)
                                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding(.horizontal, 14)
                                    .frame(height: 46)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(TicketPalette.mist.opacity(0.66))
                                    )
                                    .accessibilityLabel("U2-TTS voice ID")

                                Picker("Emotion", selection: $ttsEmotion) {
                                    ForEach(Self.emotionOptions, id: \.self) { emotion in
                                        Text(emotion.isEmpty ? "Auto" : emotion.capitalized).tag(emotion)
                                    }
                                }
                                .pickerStyle(.menu)
                                .font(.system(size: 14, weight: .bold, design: .rounded))

                                Picker("Sample", selection: $ttsSampleRate) {
                                    ForEach(Self.sampleRateOptions, id: \.self) { sampleRate in
                                        Text("\(sampleRate / 1000) kHz").tag(sampleRate)
                                    }
                                }
                                .pickerStyle(.segmented)

                                settingsStepper("Speed", value: $ttsSpeed)
                                settingsStepper("Volume", value: $ttsVolume)
                                settingsStepper("Pitch", value: $ttsPitch)
                                settingsStepper("Bright", value: $ttsBright)
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(TicketPalette.paper.opacity(0.78))
                            )
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            save()
                        } label: {
                            Label("Save", systemImage: "checkmark")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(TicketPalette.paper)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(TicketPalette.mintDeep)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        Button {
                            clear()
                        } label: {
                            Label("Clear", systemImage: "trash")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(TicketPalette.ink)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(TicketPalette.paper.opacity(0.92))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .background(TicketBackdrop().ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                }
            }
        }
    }

    private func settingsSectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy, design: .rounded))
            .tracking(1.1)
            .foregroundStyle(TicketPalette.mintDeep.opacity(0.75))
    }

    private func settingsStepper(_ title: String, value: Binding<Int>) -> some View {
        Stepper(value: value, in: 0...100, step: 5) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink)
                Spacer()
                Text("\(value.wrappedValue)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(TicketPalette.mintDeep)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 2)
    }

    private func save() {
        do {
            try DebugModelSecrets.saveUnisoundAPIKey(apiKey)
            DebugModelConfigurationStore.applyUnisoundDefaults(useU2TTS: ttsEnabled)
            saveTTSSettings()
            statusText = ttsEnabled ? "U2 key saved with U2-TTS" : "U2 key saved with Apple Voice"
            onConfigurationChanged()
        } catch {
            statusText = "Save failed: \(error.localizedDescription)"
        }
    }

    private func clear() {
        do {
            try DebugModelSecrets.deleteUnisoundAPIKey()
            DebugModelConfigurationStore.reset()
            apiKey = ""
            ttsEnabled = true
            ttsVoiceID = "cn_male_chenyu"
            ttsSpeed = 50
            ttsVolume = 50
            ttsPitch = 50
            ttsBright = 50
            ttsEmotion = ""
            ttsSampleRate = 24_000
            statusText = "U2 key cleared"
            onConfigurationChanged()
        } catch {
            statusText = "Clear failed: \(error.localizedDescription)"
        }
    }

    private func saveTTSSettings(defaults: UserDefaults = .standard) {
        if ttsEnabled {
            defaults.set(ttsVoiceID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "cn_male_chenyu" : ttsVoiceID, forKey: "SmalltalkTTSVoiceID")
            defaults.set(ttsSpeed, forKey: "SmalltalkTTSSpeed")
            defaults.set(ttsVolume, forKey: "SmalltalkTTSVolume")
            defaults.set(ttsPitch, forKey: "SmalltalkTTSPitch")
            defaults.set(ttsBright, forKey: "SmalltalkTTSBright")
            defaults.set(ttsSampleRate, forKey: "SmalltalkTTSSampleRate")
            defaults.set("mp3", forKey: "SmalltalkTTSAudioFormat")
            if ttsEmotion.isEmpty {
                defaults.removeObject(forKey: "SmalltalkTTSEmotion")
            } else {
                defaults.set(ttsEmotion, forKey: "SmalltalkTTSEmotion")
            }
        } else {
            defaults.set("system", forKey: "SmalltalkTTSProvider")
        }
    }
}
#endif
