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
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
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
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.965 : 1)
            .overlay { RoundedRectangle(cornerRadius:16).strokeBorder(electric.opacity(configuration.isPressed && enabled ? 0.52 : 0),lineWidth:2).allowsHitTesting(false) }
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.76), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed && enabled {
                    UIImpactFeedbackGenerator(style:.soft).impactOccurred(intensity:0.65)
                    MediaAudio.shared.effect("tap")
                }
            }
    }
}
// A recorded clip is independent of the recognizer and language model.
@MainActor final class Voice: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    private let synth = AVSpeechSynthesizer()
    private let owner = UUID()
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var timer: Task<Void,Never>?
    private var work: Task<Void,Never>?
    private var analyzer: SpeechAnalyzer?
    private var fallbackTask: SFSpeechRecognitionTask?
    private var fallbackRecognizer: SFSpeechRecognizer?
    private var fallbackTimeout: Task<Void,Never>?
    private var analysisTimeout: Task<Void,Never>?
    private var generation = UUID()
    private var activeUtterance: AVSpeechUtterance?
    private var speechCompletion: (() -> Void)?
    private var clip: URL?
    @Published var transcript = ""
    @Published var status = ""
    @Published private(set) var recording = false
    @Published private(set) var preparing = false
    @Published private(set) var finishing = false
    @Published private(set) var speaking = false
    @Published private(set) var completedRecording = 0
    @Published private(set) var inputLevel: Double = 0
    @Published private(set) var seconds: Double = 0
    @Published private(set) var hasClip = false
    var capturing: Bool { recording || preparing || finishing }
    var clipURL:URL? {hasClip ? clip:nil}
    override init() { super.init(); synth.delegate = self; synth.usesApplicationAudioSession = true }
    func speak(_ text: String, onFinished: (() -> Void)? = nil) {
        stop()
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        do { try MediaAudio.shared.playback() } catch { status = "음성 재생 오류: \(error.localizedDescription)"; return }
        guard let voice = AVSpeechSynthesisVoice(language: "es-ES") ?? AVSpeechSynthesisVoice(language: "es-MX") else {status = "음성 재생 실패 · 설정 → 손쉬운 사용 → 읽기 및 말하기에서 스페인어 음성을 확인하세요."; return}
        let u = AVSpeechUtterance(string: clean); u.voice = voice; u.rate = 0.43; u.volume = 1
        activeUtterance = u; speechCompletion = onFinished; speaking = true; status = ""; synth.speak(u)
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {Task { @MainActor in self.ended(utterance, success: true) }}
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {Task { @MainActor in self.ended(utterance, success: false) }}
    private func ended(_ utterance: AVSpeechUtterance, success: Bool) {
        guard activeUtterance === utterance else {return};activeUtterance=nil;speaking=false;let completion=speechCompletion;speechCompletion=nil;if success {completion?()}else{status="음성 재생 중단 · 다시 시작해 주세요."}
    }
    func stop() {
        generation=UUID();timer?.cancel();timer=nil;work?.cancel();work=nil;analysisTimeout?.cancel();analysisTimeout=nil;fallbackTimeout?.cancel();fallbackTimeout=nil;fallbackTask?.cancel();fallbackTask=nil;fallbackRecognizer=nil
        if let analyzer {Task {await analyzer.cancelAndFinishNow()}};analyzer=nil
        recorder?.stop();recorder=nil;player?.stop();player=nil
        recording=false;preparing=false;finishing=false;inputLevel=0
        speechCompletion=nil;activeUtterance=nil;speaking=false;synth.stopSpeaking(at:.immediate);MediaAudio.shared.release(owner)
    }
    func discardClip(){stop();if let clip {try? FileManager.default.removeItem(at:clip)};clip=nil;hasClip=false;transcript="";status="";seconds=0}
    func start(autoEnd:Bool=false) {
        discardClip();status="마이크 준비 중…";preparing=true;let token=generation
        AVAudioApplication.requestRecordPermission {allowed in DispatchQueue.main.async {
            guard self.generation==token else{return};guard allowed else{self.stop();self.status="마이크 권한 거부 · 설정에서 Espanol 마이크를 허용하세요.";return}
            do {
                try MediaAudio.shared.capture(self.owner)
                let url=FileManager.default.temporaryDirectory.appendingPathComponent("espanol-voice-\(UUID()).wav")
                self.clip=url
                let rec=try AVAudioRecorder(url:url,settings:[AVFormatIDKey:kAudioFormatLinearPCM,AVSampleRateKey:16000,AVNumberOfChannelsKey:1,AVLinearPCMBitDepthKey:16])
                rec.isMeteringEnabled=true;self.recorder=rec
                guard rec.prepareToRecord(),rec.record() else{throw CocoaError(.fileWriteUnknown)}
                self.recording=true;self.preparing=false;self.status="듣고 있습니다. 스페인어로 말하세요."
                self.timer=Task { @MainActor in
                    var heard=false;var lastSound=0.0;var elapsed=0.0;var consecutive=0;var floor = -60.0
                    while !Task.isCancelled,self.generation==token,self.recording {
                        try? await Task.sleep(for:.milliseconds(100));guard !Task.isCancelled,self.generation==token,self.recording else{return}
                        rec.updateMeters();let db=Double(rec.averagePower(forChannel:0));elapsed+=0.1;self.seconds=elapsed;self.inputLevel=max(0,min(1,(db+60)/60))
                        // Estimate the noise floor conservatively; require multiple speech-like frames.
                        if !heard && db < -35 {floor=max(-65,min(-42,0.90*floor+0.10*db))}
                        let threshold=max(-49,min(-32,floor+12))
                        if db>threshold {consecutive+=1;if consecutive>=2{heard=true;lastSound=elapsed}}else{consecutive=0}
                        if autoEnd && !heard && elapsed>=12 {self.stop();self.status="음성이 감지되지 않았어요. 마이크를 눌러 다시 말해 주세요.";return}
                        if elapsed>=45 || (autoEnd && heard && elapsed>1.0 && elapsed-lastSound>=1.8) {self.finish();return}
                    }
                }
            }catch{self.stop();self.status="녹음 실패: \(error.localizedDescription)"}
        }}
    }
    func finish(){guard recording else{return};timer?.cancel();timer=nil;recorder?.stop();recorder=nil;recording=false;inputLevel=0;MediaAudio.shared.release(owner);hasClip=clip != nil;retryRecognition()}
    func playClip(){guard !capturing,let clip,hasClip else{return};stop();do{try MediaAudio.shared.playback();player=try AVAudioPlayer(contentsOf:clip);player?.play()}catch{status="녹음 재생 실패: \(error.localizedDescription)"}}
    private func transcriber() async throws -> SpeechTranscriber {
        guard SpeechTranscriber.isAvailable else{throw SpeechFailure.unsupported}
        let spain=await SpeechTranscriber.supportedLocale(equivalentTo:Locale(identifier:"es-ES"))
        let mexico=await SpeechTranscriber.supportedLocale(equivalentTo:Locale(identifier:"es-MX"))
        guard let locale=spain ?? mexico else{throw SpeechFailure.unsupported}
        let module=SpeechTranscriber(locale:locale,preset:.transcription)
        if let download=try await AssetInventory.assetInstallationRequest(supporting:[module]) {status="스페인어 음성 모델 다운로드 중 · Wi-Fi 필요";try await download.downloadAndInstall()}
        try Task.checkCancellation();return module
    }
    func prepareRecognition(){
        guard !capturing else{return};stop();preparing=true;status="스페인어 음성 모델 확인 중…";let token=generation
        work=Task { @MainActor in
            do {_ = try await transcriber();guard generation==token else{return};preparing=false;work=nil;status="스페인어 음성 인식 준비 완료"}
            catch {guard generation==token else{return};preparing=false;work=nil;status="음성 모델 준비 실패: \(error.localizedDescription)"}
        }
    }
    func retryRecognition(){guard !capturing,let clip,hasClip else{return};stop();finishing=true;transcript="";status="스페인어 음성 모델 확인 중…";let token=generation
        work=Task { @MainActor in
            do {
                let transcriber=try await self.transcriber()
                guard !Task.isCancelled,self.generation==token else{return}
                self.status="녹음된 음성 인식 중…"
                let file=try AVAudioFile(forReading:clip);guard file.length>0 else{throw SpeechFailure.empty}
                let analyzer=SpeechAnalyzer(modules:[transcriber]);self.analyzer=analyzer
                self.analysisTimeout=Task { @MainActor in
                    try? await Task.sleep(for:.seconds(30))
                    guard !Task.isCancelled,self.generation==token,self.finishing else{return}
                    self.stop();self.finishing=true
                    self.legacyRecognition(clip,token:self.generation,reason:"기본 음성 인식 시간 초과")
                }
                async let result=transcriber.results.reduce(AttributedString()) { text, item in text + item.text }
                do {if let last=try await analyzer.analyzeSequence(from:file){try await analyzer.finalizeAndFinish(through:last)}else{await analyzer.cancelAndFinishNow()}}catch{await analyzer.cancelAndFinishNow();throw error}
                let combined=try await result
                let output=String(combined.characters).trimmingCharacters(in:.whitespacesAndNewlines)
                guard !Task.isCancelled,self.generation==token else{return}
                self.analysisTimeout?.cancel();self.analysisTimeout=nil;self.analyzer=nil;self.work=nil
                if output.isEmpty {self.legacyRecognition(clip,token:token,reason:"인식된 문장이 없습니다.");return}
                self.finishing=false;self.transcript=output;self.status="인식 완료";self.completedRecording+=1
            }catch{guard !Task.isCancelled,self.generation==token else{return};self.analysisTimeout?.cancel();self.analysisTimeout=nil;self.analyzer=nil;self.work=nil;self.legacyRecognition(clip, token:token, reason:error.localizedDescription)}
        }
    }
    // The legacy recognizer is an independent, strictly on-device fallback.
    // Never silently switch to a network speech service.
    private func legacyRecognition(_ url:URL, token:UUID, reason:String) {
        status="기본 음성 인식 실패 · 대체 오프라인 인식 확인 중…"
        fallbackTimeout=Task { @MainActor in
            try? await Task.sleep(for:.seconds(30))
            guard !Task.isCancelled,generation==token,finishing else{return}
            stop();status="음성 인식 시간 초과 · 내 녹음 듣기 또는 다시 인식"
        }
        SFSpeechRecognizer.requestAuthorization { authorization in
            DispatchQueue.main.async {
                guard self.generation==token,self.finishing else{return}
                guard authorization == .authorized,let recognizer=["es-ES","es-MX"].compactMap({SFSpeechRecognizer(locale:Locale(identifier:$0))}).first(where:{$0.isAvailable && $0.supportsOnDeviceRecognition}) else {
                    self.completeFallback(token,output:"",failure:"대체 오프라인 인식 사용 불가. \(reason)");return
                }
                self.fallbackRecognizer=recognizer
                let request=SFSpeechURLRecognitionRequest(url:url);request.requiresOnDeviceRecognition=true;request.shouldReportPartialResults=false
                self.fallbackTask=recognizer.recognitionTask(with:request){result,error in
                    DispatchQueue.main.async {
                        guard self.generation==token,self.finishing else{return}
                        if let result,result.isFinal {self.completeFallback(token,output:result.bestTranscription.formattedString,failure:nil)}
                        else if let error {self.completeFallback(token,output:"",failure:error.localizedDescription)}
                    }
                }
            }
        }
    }
    private func completeFallback(_ token:UUID,output:String,failure:String?) {
        guard generation==token,finishing else{return};finishing=false
        fallbackTimeout?.cancel();fallbackTimeout=nil;fallbackTask?.cancel();fallbackTask=nil;fallbackRecognizer=nil
        transcript=output.trimmingCharacters(in:.whitespacesAndNewlines)
        status=transcript.isEmpty ? "음성 인식 실패: \(failure ?? "인식된 문장 없음") · 녹음 듣기 또는 다시 인식 가능":"인식 완료"
        if !transcript.isEmpty{completedRecording+=1}
    }

}
private enum SpeechFailure: LocalizedError {case unsupported,empty;var errorDescription:String?{switch self{case .unsupported:return "지원되는 스페인어 음성 모델이 없습니다.";case .empty:return "녹음 파일이 비어 있습니다."}}}
