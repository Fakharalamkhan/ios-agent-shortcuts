import AVFoundation
import Foundation

enum CoachVoiceOption: String, CaseIterable, Identifiable {
    case aoede = "Aoede"
    case kore = "Kore"
    case puck = "Puck"
    case charon = "Charon"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .aoede: return "Aoede (Warm Female)"
        case .kore: return "Kore (Clear Female)"
        case .puck: return "Puck (Friendly Male)"
        case .charon: return "Charon (Calm Male)"
        }
    }
}

/// Speaks German text using **Gemini 2.5 Flash Neural TTS** (human-like 24kHz audio via AVAudioPlayer)
/// with automatic fallback to Apple's highest-quality installed `de-DE` voice (Premium -> Enhanced -> Default).
@MainActor
final class GermanVoiceService: NSObject, ObservableObject {
    static let shared = GermanVoiceService()

    @Published var isSpeaking: Bool = false
    @Published var isLoadingAudio: Bool = false
    @Published var currentText: String = ""

    private let synthesizer = AVSpeechSynthesizer()
    private var audioPlayer: AVAudioPlayer?
    private var activeTask: Task<Void, Never>?
    private var wavCache: [String: Data] = [:]

    private override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, slow: Bool = false) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        stop()
        currentText = trimmed

        let ud = UserDefaults.standard
        let apiKey = (ud.string(forKey: "german.geminiAPIKey") ?? ud.string(forKey: "shortcutsai.geminiAPIKey") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let useNeural = ud.bool(forKey: "german.useNeuralVoice")
        let voiceName = ud.string(forKey: "german.coachVoiceName") ?? CoachVoiceOption.aoede.rawValue

        if useNeural && !apiKey.isEmpty {
            let cacheKey = "\(voiceName)|\(trimmed)"
            if let cachedWav = wavCache[cacheKey] {
                playWavData(cachedWav, slow: slow)
                return
            }

            isLoadingAudio = true
            activeTask = Task { [weak self] in
                guard let self else { return }
                let wav = await Self.fetchGeminiTTSWav(text: trimmed, voiceName: voiceName, apiKey: apiKey)
                guard !Task.isCancelled else { return }
                self.isLoadingAudio = false
                if let wav {
                    if self.wavCache.count > 30 { self.wavCache.removeAll() }
                    self.wavCache[cacheKey] = wav
                    self.playWavData(wav, slow: slow)
                } else {
                    self.speakWithAppleVoice(trimmed, slow: slow)
                }
            }
        } else {
            speakWithAppleVoice(trimmed, slow: slow)
        }
    }

    func stop() {
        activeTask?.cancel()
        activeTask = nil
        isLoadingAudio = false
        if let player = audioPlayer, player.isPlaying {
            player.stop()
        }
        audioPlayer = nil
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
        currentText = ""
    }

    private func playWavData(_ data: Data, slow: Bool) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)

            let player = try AVAudioPlayer(data: data)
            player.delegate = self
            player.enableRate = true
            player.rate = slow ? 0.78 : 1.0
            player.prepareToPlay()
            self.audioPlayer = player
            self.isSpeaking = true
            player.play()
        } catch {
            speakWithAppleVoice(currentText, slow: slow)
        }
    }

    private func speakWithAppleVoice(_ text: String, slow: Bool) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
        } catch {}

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = bestAppleGermanVoice()
        utterance.rate = slow ? 0.36 : 0.48
        utterance.pitchMultiplier = 1.0
        utterance.preUtteranceDelay = 0.04

        isSpeaking = true
        synthesizer.speak(utterance)
    }

    /// All installed Apple German (`de-*`) voices, sorted highest quality first (Premium -> Enhanced -> Standard).
    func availableGermanVoices() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.lowercased().hasPrefix("de") }
            .sorted { a, b in
                if a.quality.rawValue != b.quality.rawValue {
                    return a.quality.rawValue > b.quality.rawValue
                }
                if a.language != b.language {
                    return a.language == "de-DE"
                }
                return a.name < b.name
            }
    }

    static func qualityLabel(for quality: AVSpeechSynthesisVoiceQuality) -> String {
        switch quality {
        case .premium: return "Premium"
        case .enhanced: return "Enhanced"
        default: return "Standard"
        }
    }

    /// Picks the user's selected Apple German voice, or auto-selects highest quality (Premium -> Enhanced -> Default).
    private func bestAppleGermanVoice() -> AVSpeechSynthesisVoice? {
        let savedId = UserDefaults.standard.string(forKey: "german.selectedAppleVoiceId") ?? ""
        if !savedId.isEmpty, let chosen = AVSpeechSynthesisVoice(identifier: savedId) {
            return chosen
        }
        let germanVoices = availableGermanVoices()
        if let top = germanVoices.first { return top }
        return AVSpeechSynthesisVoice(language: "de-DE")
    }

    // MARK: - Gemini 2.5 Flash Neural TTS (24kHz 16-bit Mono PCM -> Playable WAV)

    private nonisolated static func fetchGeminiTTSWav(text: String, voiceName: String, apiKey: String) async -> Data? {
        guard let url = URL(
            string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent?key=\(apiKey)"
        ) else { return nil }

        let payload: [String: Any] = [
            "contents": [
                ["parts": [["text": "Speak naturally and warmly in clear German: \(text)"]]]
            ],
            "generationConfig": [
                "responseModalities": ["AUDIO"],
                "speechConfig": [
                    "voiceConfig": [
                        "prebuiltVoiceConfig": [
                            "voiceName": voiceName
                        ]
                    ]
                ]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        request.httpBody = body

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let candidates = root["candidates"] as? [[String: Any]],
                  let content = candidates.first?["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let inline = parts.first?["inlineData"] as? [String: Any],
                  let b64 = inline["data"] as? String,
                  let pcmData = Data(base64Encoded: b64), !pcmData.isEmpty else {
                return nil
            }
            return wrapPCMAsWAV(pcmData: pcmData, sampleRate: 24000, channels: 1, bitsPerSample: 16)
        } catch {
            return nil
        }
    }

    private nonisolated static func wrapPCMAsWAV(
        pcmData: Data,
        sampleRate: UInt32,
        channels: UInt16,
        bitsPerSample: UInt16
    ) -> Data {
        let byteRate = sampleRate * UInt32(channels) * UInt32(bitsPerSample / 8)
        let blockAlign = channels * (bitsPerSample / 8)
        let dataSize = UInt32(pcmData.count)
        let chunkSize = 36 + dataSize

        var wav = Data(capacity: 44 + pcmData.count)
        wav.append(contentsOf: "RIFF".utf8)
        wav.append(contentsOf: withUnsafeBytes(of: chunkSize.littleEndian) { Array($0) })
        wav.append(contentsOf: "WAVE".utf8)
        wav.append(contentsOf: "fmt ".utf8)
        wav.append(contentsOf: withUnsafeBytes(of: UInt32(16).littleEndian) { Array($0) })
        wav.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) }) // PCM
        wav.append(contentsOf: withUnsafeBytes(of: channels.littleEndian) { Array($0) })
        wav.append(contentsOf: withUnsafeBytes(of: sampleRate.littleEndian) { Array($0) })
        wav.append(contentsOf: withUnsafeBytes(of: byteRate.littleEndian) { Array($0) })
        wav.append(contentsOf: withUnsafeBytes(of: blockAlign.littleEndian) { Array($0) })
        wav.append(contentsOf: withUnsafeBytes(of: bitsPerSample.littleEndian) { Array($0) })
        wav.append(contentsOf: "data".utf8)
        wav.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Array($0) })
        wav.append(pcmData)
        return wav
    }
}

extension GermanVoiceService: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isSpeaking = false
            self.currentText = ""
            self.audioPlayer = nil
        }
    }
}

extension GermanVoiceService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.currentText = ""
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.currentText = ""
        }
    }
}
