import SwiftUI
import Speech
import AVFoundation

/// Listens and transcribes (on the iPhone when it can). Stops by itself after a short pause.
@MainActor
@Observable
final class Dictation {
    var text = ""
    var listening = false
    var level: Double = 0          // 0…1, for the little meter
    var problem: String?
    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var request: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var task: SFSpeechRecognitionTask?
    @ObservationIgnored private var quiet: Task<Void, Never>?
    @ObservationIgnored var onFinish: ((String) -> Void)?

    static func authorize() async -> Bool {
        let speech = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) }
        }
        guard speech else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }

    func start() async {
        guard !listening else { return }
        problem = nil; text = ""
        guard await Self.authorize() else { problem = "Allow the microphone and speech recognition for Pocket Money in Settings."; return }
        guard let recognizer = SFSpeechRecognizer(locale: Locale.current) ?? SFSpeechRecognizer(), recognizer.isAvailable else {
            problem = "Speech recognition isn't available right now."; return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            req.addsPunctuation = true
            if recognizer.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
            request = req
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                req.append(buffer)
                guard let ch = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return }
                var sum: Float = 0
                for i in 0..<Int(buffer.frameLength) { sum += ch[i] * ch[i] }
                let rms = sqrt(sum / Float(buffer.frameLength))
                let v = Double(min(1, max(0, (20 * log10(max(rms, 1e-6)) + 50) / 50)))
                Task { @MainActor in self?.level = v }
            }
            engine.prepare()
            try engine.start()
            listening = true
            waitForPause(first: true)
            task = recognizer.recognitionTask(with: req) { [weak self] result, error in
                let said = result?.bestTranscription.formattedString
                let final = result?.isFinal ?? false
                Task { @MainActor in
                    guard let self, self.listening else { return }
                    if let said, !said.isEmpty { self.text = said; self.waitForPause(first: false) }
                    if final || (error != nil && result == nil && !self.text.isEmpty) { self.finish() }
                    else if error != nil && self.text.isEmpty { self.problem = "I didn't hear anything."; self.stop() }
                }
            }
        } catch {
            problem = "Couldn't start the microphone: \(error.localizedDescription)"
            stop()
        }
    }

    /// Finish 1.8 s after you stop talking (8 s if you haven't started), or after a minute in any case.
    private func waitForPause(first: Bool) {
        quiet?.cancel()
        quiet = Task { [weak self] in
            try? await Task.sleep(for: .seconds(first ? 8 : 1.8))
            guard !Task.isCancelled else { return }
            self?.finish()
        }
    }

    /// Stops listening and hands over what was said.
    func finish() {
        guard listening else { return }
        let said = text.trimmingCharacters(in: .whitespacesAndNewlines)
        stop()
        if said.isEmpty { problem = "I didn't hear anything." } else { onFinish?(said) }
    }

    func stop() {
        quiet?.cancel()
        listening = false; level = 0
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio(); request = nil
        task?.cancel(); task = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

