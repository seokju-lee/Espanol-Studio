import SwiftUI
import UIKit
import AVFoundation
import Speech

// Speech and effects share the media audio session. Do not switch to playback
// while a microphone capture is active.
@MainActor final class MediaAudio {
    static let shared = MediaAudio()
    private var players: [String: AVAudioPlayer] = [:]
    private(set) var microphoneOwner: UUID?
    func playback() throws {
        guard microphoneOwner == nil else { throw CocoaError(.userCancelled) }
        let session = AVAudioSession.sharedInstance()
        if session.category != .playback || session.mode != .default {
            try session.setCategory(.playback, mode: .default, options: [])
        }
        try session.setActive(true)
    }
    func capture(_ owner: UUID) throws {
        guard microphoneOwner == nil || microphoneOwner == owner else { throw CocoaError(.userCancelled) }
        players.values.forEach { $0.stop() }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
        try session.setActive(true)
        microphoneOwner = owner
    }
    func release(_ owner: UUID) {
        guard microphoneOwner == owner else { return }
        microphoneOwner = nil
        try? playback()
    }
    func effect(_ name: String) {
        guard UserDefaults.standard.object(forKey: "espanol.effects") as? Bool ?? true,
              microphoneOwner == nil else { return }
        do {
            try playback()
            if players[name] == nil, let url = Bundle.main.url(forResource: name, withExtension: "wav") {
                let p = try AVAudioPlayer(contentsOf: url); p.volume = 0.55; p.prepareToPlay(); players[name] = p
            }
            players[name]?.currentTime = 0; players[name]?.play()
        } catch { /* Speech controls surface their own audio errors. */ }
    }
    func feedback(_ correct: Bool) {
        UINotificationFeedbackGenerator().notificationOccurred(correct ? .success : .error)
        players["tap"]?.stop()
        effect(correct ? "correct" : "incorrect")
    }
}
struct StudioButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1)
            .overlay { RoundedRectangle(cornerRadius:16).strokeBorder(electric.opacity(configuration.isPressed && enabled ? 0.52 : 0),lineWidth:2).allowsHitTesting(false) }
            .opacity(configuration.isPressed ? 0.74 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.23, dampingFraction: 0.72), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed && enabled {
                    UISelectionFeedbackGenerator().selectionChanged()
                    MediaAudio.shared.effect("tap")
                }
            }
    }
}
@MainActor final class Voice: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    private let synth = AVSpeechSynthesizer()
    private let engine = AVAudioEngine()
    private let owner = UUID()
    private var task: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var tap = false
    private var generation = UUID()
    private var timeout: Task<Void, Never>?
    private var activeUtterance: AVSpeechUtterance?
    private var speechCompletion: (() -> Void)?
    @Published var transcript = ""
    @Published var status = ""
    @Published private(set) var recording = false
    @Published private(set) var preparing = false
    @Published private(set) var finishing = false
    @Published private(set) var speaking = false
    @Published private(set) var completedRecording = 0
    var capturing: Bool { recording || preparing || finishing }
    override init() { super.init(); synth.delegate = self; synth.usesApplicationAudioSession = true }
    func speak(_ text: String, onFinished: (() -> Void)? = nil) {
        stop()
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        do { try MediaAudio.shared.playback() } catch { status = "음성 재생 오류: \(error.localizedDescription)"; return }
        guard let voice = AVSpeechSynthesisVoice(language: "es-ES") ?? AVSpeechSynthesisVoice(language: "es-MX") else {
            status = "스페인어 음성을 설정 → 손쉬운 사용 → 읽기 및 말하기에서 다운로드하세요."; return
        }
        let u = AVSpeechUtterance(string: clean); u.voice = voice; u.rate = 0.43; u.volume = 1
        activeUtterance = u; speechCompletion = onFinished; speaking = true; status = ""; synth.speak(u)
    }
    // Delegate callbacks are forwarded to the main actor; stale callbacks from a
    // cancelled utterance cannot complete a newer one.
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.ended(utterance, success: true) }
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.ended(utterance, success: false) }
    }
    private func ended(_ utterance: AVSpeechUtterance, success: Bool) {
        guard activeUtterance === utterance else { return }
        activeUtterance = nil; speaking = false; let completion = speechCompletion; speechCompletion = nil
        if success { completion?() }
    }
    private func haltInput() {
        if engine.isRunning { engine.stop() }
        if tap { engine.inputNode.removeTap(onBus: 0); tap = false }
    }
    func stop() {
        generation = UUID(); timeout?.cancel(); timeout = nil
        haltInput(); request?.endAudio(); task?.cancel(); task = nil; request = nil; recognizer = nil
        recording = false; preparing = false; finishing = false
        speechCompletion = nil; activeUtterance = nil; speaking = false; synth.stopSpeaking(at: .immediate)
        MediaAudio.shared.release(owner)
    }
    // Finish is not cancel: wait for the recognizer's final result (or the last
    // available partial result on timeout) before notifying the caller.
    func finish() {
        guard recording else { return }
        haltInput(); recording = false; finishing = true; status = "음성 인식 마무리 중…"; request?.endAudio()
        let token = generation
        timeout?.cancel()
        timeout = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, self.generation == token else { return }
            self.complete(token)
        }
    }
    private func complete(_ token: UUID) {
        guard generation == token else { return }
        let hasText = !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        stop(); status = hasText ? "인식 완료" : "인식된 음성이 없습니다. 다시 말해 주세요."
        if hasText { completedRecording += 1 }
    }
    func start() {
        stop(); transcript = ""; status = "마이크 준비 중…"; preparing = true
        let token = generation
        SFSpeechRecognizer.requestAuthorization { auth in
            DispatchQueue.main.async {
                guard self.generation == token else { return }
                guard auth == .authorized else { self.stop(); self.status = "음성 인식 권한이 필요합니다."; return }
                AVAudioApplication.requestRecordPermission { allowed in
                    DispatchQueue.main.async {
                        guard self.generation == token else { return }
                        if allowed { self.begin(token) } else { self.stop(); self.status = "마이크 권한이 필요합니다." }
                    }
                }
            }
        }
    }
    private func begin(_ token: UUID) {
        do {
            guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "es-ES")), recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
                stop(); status = "오프라인 스페인어 음성 인식을 사용할 수 없습니다."; return
            }
            self.recognizer = recognizer
            try MediaAudio.shared.capture(owner)
            let r = SFSpeechAudioBufferRecognitionRequest(); r.requiresOnDeviceRecognition = true; r.shouldReportPartialResults = true; request = r
            let node = engine.inputNode; let format = node.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { stop(); status = "마이크를 사용할 수 없습니다."; return }
            node.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in r.append(buffer) }; tap = true
            engine.prepare(); try engine.start(); recording = true; preparing = false; status = "듣고 있습니다…"
            task = recognizer.recognitionTask(with: r) { result, error in
                DispatchQueue.main.async {
                    guard self.generation == token else { return }
                    if let result { self.transcript = result.bestTranscription.formattedString }
                    if result?.isFinal == true { self.complete(token) }
                    else if let error {
                        if self.finishing && !self.transcript.isEmpty { self.complete(token) }
                        else { self.stop(); self.status = "음성 인식 오류: \(error.localizedDescription)" }
                    }
                }
            }
        } catch { stop(); status = "마이크 오류: \(error.localizedDescription)" }
    }
}
