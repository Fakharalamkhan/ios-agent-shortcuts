import AVFoundation
import Foundation
import Speech

/// Free on-device German (`de-DE`) speech-to-text using SFSpeechRecognizer + AVAudioEngine.
/// All CoreAudio / Speech framework callbacks are strictly `nonisolated` so Swift 6
/// never triggers a `@MainActor` runtime assertion crash on background audio threads.
@MainActor
final class SpeechService: ObservableObject {
    @Published var isListening: Bool = false
    @Published var transcript: String = ""
    @Published var errorMessage: String?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "de-DE")) ?? SFSpeechRecognizer(locale: Locale.current)
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    func toggleListening() {
        if isListening {
            stopListening()
        } else {
            Task { await startListening() }
        }
    }

    func startListening() async {
        errorMessage = nil
        GermanVoiceService.shared.stop()

        guard let recognizer, recognizer.isAvailable else {
            errorMessage = "German speech recognition is currently unavailable on this device."
            return
        }

        let authStatus = await Self.requestSpeechAuthorization()
        guard authStatus == .authorized else {
            errorMessage = "Allow Speech Recognition in iOS Settings to speak German."
            return
        }

        let micGranted = await AVAudioApplication.requestRecordPermission()
        guard micGranted else {
            errorMessage = "Allow Microphone access in iOS Settings to speak German."
            return
        }

        stopListening()
        transcript = ""

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            self.request = req

            let inputNode = audioEngine.inputNode
            inputNode.removeTap(onBus: 0)
            Self.installAudioTap(on: inputNode, request: req)

            audioEngine.prepare()
            try audioEngine.start()
            isListening = true

            recognitionTask = Self.startRecognitionTask(recognizer: recognizer, request: req) { [weak self] text, isFinal, hasError in
                Task { @MainActor in
                    guard let self else { return }
                    if let text {
                        self.transcript = text
                    }
                    if hasError || isFinal {
                        self.stopListening()
                    }
                }
            }
        } catch {
            errorMessage = "Could not start microphone: \(error.localizedDescription)"
            stopListening()
        }
    }

    func stopListening() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        request = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false
    }

    // MARK: - Nonisolated Audio & Speech Helpers

    private nonisolated static func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    private nonisolated static func installAudioTap(
        on inputNode: AVAudioInputNode,
        request: SFSpeechAudioBufferRecognitionRequest
    ) {
        let busFormat = inputNode.outputFormat(forBus: 0)
        let format: AVAudioFormat? = (busFormat.sampleRate > 0 && busFormat.channelCount > 0) ? busFormat : nil
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
    }

    private nonisolated static func startRecognitionTask(
        recognizer: SFSpeechRecognizer,
        request: SFSpeechAudioBufferRecognitionRequest,
        onUpdate: @escaping @Sendable (String?, Bool, Bool) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let hasError = error != nil
            onUpdate(text, isFinal, hasError)
        }
    }
}
