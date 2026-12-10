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
    private var liveEngine: AVAudioEngine?
    private var liveCapture: LiveAudioCapture?
    private var liveInput: AsyncStream<AnalyzerInput>.Continuation?
    private var liveResults: Task<Void,Never>?
    private var liveFinish: Task<Void,Never>?
    private var liveFinal = ""
    private var liveFailed = false
    private var expectedSentence: String?
    private var cachedLocale: Locale?
    @Published private(set) var liveText = ""
    private func closeLiveInput() {
        if let engine = liveEngine { engine.stop(); engine.inputNode.removeTap(onBus:0) }
        liveEngine=nil; liveCapture?.close();liveCapture=nil;liveInput?.finish();liveInput=nil
    }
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
        generation=UUID();closeLiveInput();liveResults?.cancel();liveResults=nil;liveFinish?.cancel();liveFinish=nil;liveText="";liveFinal="";liveFailed=false;timer?.cancel();timer=nil;work?.cancel();work=nil;analysisTimeout?.cancel();analysisTimeout=nil;fallbackTimeout?.cancel();fallbackTimeout=nil;fallbackTask?.cancel();fallbackTask=nil;fallbackRecognizer=nil
        if let analyzer {Task {await analyzer.cancelAndFinishNow()}};analyzer=nil
        recorder?.stop();recorder=nil;player?.stop();player=nil
        recording=false;preparing=false;finishing=false;inputLevel=0
        speechCompletion=nil;activeUtterance=nil;speaking=false;synth.stopSpeaking(at:.immediate);MediaAudio.shared.release(owner)
    }
    func discardClip(){stop();if let clip {try? FileManager.default.removeItem(at:clip)};clip=nil;hasClip=false;transcript="";status="";seconds=0}
    func start(autoEnd:Bool=false,expectedSentence:String?=nil) {
        discardClip();self.expectedSentence=expectedSentence;status="마이크 준비 중…";preparing=true;let token=generation
        AVAudioApplication.requestRecordPermission {allowed in DispatchQueue.main.async {
            guard self.generation==token else{return};guard allowed else{self.stop();self.status="마이크 권한 거부 · 설정에서 Espanol 마이크를 허용하세요.";return}
            self.work=Task { @MainActor in
                do {try await self.startLive(token:token,autoEnd:autoEnd)}
                catch {guard !Task.isCancelled,self.generation==token else{return};self.closeLiveInput();self.liveResults?.cancel();self.liveResults=nil;if let a=self.analyzer {await a.cancelAndFinishNow()};guard self.generation==token else{return};self.analyzer=nil;if let clip=self.clip{try? FileManager.default.removeItem(at:clip);self.clip=nil};self.startRecorded(token:token,autoEnd:autoEnd)}
            }
        }}
    }
    private func startLive(token:UUID,autoEnd:Bool) async throws {
        let module=try await transcriber(progressive:true)
        guard let format=await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith:[module]) else{throw SpeechFailure.unsupported}
        let a=SpeechAnalyzer(modules:[module],options:.init(priority:.userInitiated,modelRetention:.lingering));analyzer=a
        try await a.prepareToAnalyze(in:format)
        try Task.checkCancellation();guard generation==token else{throw CancellationError()}
        let pair=AsyncStream<AnalyzerInput>.makeStream();liveInput=pair.continuation
        liveResults=Task { @MainActor in
            do {
                for try await result in module.results {
                    guard !Task.isCancelled,generation==token else{return}
                    let value=String(result.text.characters)
                    if result.isFinal {liveFinal=joinedSpeech(liveFinal,value);liveText=liveFinal}
                    else {liveText=joinedSpeech(liveFinal,value)}
                }
            }catch{if generation==token && !Task.isCancelled {liveFailed=true}}
        }
        try await a.start(inputSequence:pair.stream)
        try Task.checkCancellation();guard generation==token else{throw CancellationError()}
        try MediaAudio.shared.capture(owner)
        let engine=AVAudioEngine(),node=engine.inputNode,source=node.outputFormat(forBus:0)
        guard source.sampleRate>0,source.channelCount>0 else{throw SpeechFailure.unsupported}
        let url=FileManager.default.temporaryDirectory.appendingPathComponent("espanol-voice-\(UUID()).caf")
        clip=url
        let capture=try LiveAudioCapture(source:source,target:format,url:url,continuation:pair.continuation)
        liveCapture=capture
        node.installTap(onBus:0,bufferSize:1024,format:source){buffer,_ in capture.accept(buffer)}
        liveEngine=engine;engine.prepare();try engine.start()
        recording=true;preparing=false;status="실시간 스페인어 인식 중";work=nil
        monitor(token:token,autoEnd:autoEnd,level:{capture.level})
    }
    private func startRecorded(token:UUID,autoEnd:Bool) {
        do {
            try MediaAudio.shared.capture(owner)
            let url=FileManager.default.temporaryDirectory.appendingPathComponent("espanol-voice-\(UUID()).wav")
            clip=url
            let rec=try AVAudioRecorder(url:url,settings:[AVFormatIDKey:kAudioFormatLinearPCM,AVSampleRateKey:16000,AVNumberOfChannelsKey:1,AVLinearPCMBitDepthKey:16])
            rec.isMeteringEnabled=true;recorder=rec
            guard rec.prepareToRecord(),rec.record() else{throw CocoaError(.fileWriteUnknown)}
            recording=true;preparing=false;work=nil;status="듣고 있어요 · 녹음 후 인식 모드"
            monitor(token:token,autoEnd:autoEnd,level:{rec.updateMeters();return Double(rec.averagePower(forChannel:0))})
        }catch{stop();status="녹음 실패: \(error.localizedDescription)"}
    }
    private func monitor(token:UUID,autoEnd:Bool,level:@escaping ()->Double) {
        timer=Task { @MainActor in
            var endpoint=VoiceEndpoint()
            let began=ProcessInfo.processInfo.systemUptime
            while !Task.isCancelled,generation==token,recording {
                try? await Task.sleep(for:.milliseconds(100));guard !Task.isCancelled,generation==token,recording else{return}
                let db=level(),elapsed=ProcessInfo.processInfo.systemUptime-began;seconds=elapsed;inputLevel=max(0,min(1,(db+60)/60))
                let pause=practiceSilencePause(target:expectedSentence,partial:liveText)
                switch endpoint.update(db:db,elapsed:elapsed,partial:liveText,autoEnd:autoEnd,pause:pause){
                case .keepListening:break
                case .noSpeech:stop();status="음성이 감지되지 않았어요. 마이크를 눌러 다시 말해 주세요.";return
                case .finish:finish();return
                }
            }
        }
    }
    func finish(){
        guard recording else{return};timer?.cancel();timer=nil
        let live=liveEngine != nil
        recorder?.stop();recorder=nil;closeLiveInput();recording=false;inputLevel=0;MediaAudio.shared.release(owner);hasClip=clip != nil
        guard live,let a=analyzer else{retryRecognition();return}
        finishing=true;status="문장 마무리 중…";let token=generation
        // A finalized ASR segment already contains the complete answer. Do not
        // wait for another recognition pass. Provisional text is never graded.
        if !liveFailed,let target=expectedSentence,spokenSentenceMatches(liveFinal,target:target) {
            let verified=liveFinal
            liveResults?.cancel();liveResults=nil
            Task {await a.cancelAndFinishNow()}
            completeLive(token,output:verified);return
        }
        liveFinish=Task { @MainActor in
            do {try await a.finalizeAndFinishThroughEndOfInput();await liveResults?.value
                guard !Task.isCancelled,generation==token,finishing else{return}
                if liveFailed || liveFinal.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {finishLiveFallback(token);return}
                completeLive(token,output:liveFinal)
            }catch{guard !Task.isCancelled,generation==token,finishing else{return};finishLiveFallback(token)}
        }
        analysisTimeout=Task { @MainActor in
            try? await Task.sleep(for:.seconds(4));guard !Task.isCancelled,generation==token,finishing else{return}
            // Never auto-send a provisional phrase: recover from the saved recording.
            finishLiveFallback(token)
        }
    }
    private func finishLiveFallback(_ token:UUID){
        guard generation==token,finishing else{return};finishing=false;retryRecognition()
    }
    private func completeLive(_ token:UUID,output:String){
        guard generation==token,finishing else{return};analysisTimeout?.cancel();analysisTimeout=nil;liveResults=nil;liveFinish=nil;analyzer=nil
        transcript=output.trimmingCharacters(in:.whitespacesAndNewlines);liveText="";finishing=false;status="인식 완료";completedRecording+=1
    }
    func playClip(){guard !capturing,let clip,hasClip else{return};stop();do{try MediaAudio.shared.playback();player=try AVAudioPlayer(contentsOf:clip);player?.play()}catch{status="녹음 재생 실패: \(error.localizedDescription)"}}
    private func transcriber(progressive:Bool=false) async throws -> SpeechTranscriber {
        guard SpeechTranscriber.isAvailable else{throw SpeechFailure.unsupported}
        let locale:Locale
        if let cachedLocale {locale=cachedLocale} else {
            let spain=await SpeechTranscriber.supportedLocale(equivalentTo:Locale(identifier:"es-ES"))
            let mexico=await SpeechTranscriber.supportedLocale(equivalentTo:Locale(identifier:"es-MX"))
            guard let found=spain ?? mexico else{throw SpeechFailure.unsupported};locale=found
        }
        let module=SpeechTranscriber(locale:locale,preset:progressive ? .progressiveTranscription:.transcription)
        if cachedLocale==nil,let download=try await AssetInventory.assetInstallationRequest(supporting:[module]) {status="스페인어 음성 모델 다운로드 중 · Wi-Fi 필요";try await download.downloadAndInstall()}
        cachedLocale=locale
        try Task.checkCancellation();return module
    }
    func prepareRecognition(){
        guard !capturing else{return};stop();preparing=true;status="스페인어 음성 모델 확인 중…";let token=generation
        work=Task { @MainActor in
            do {
                let module=try await transcriber(progressive:true)
                guard !Task.isCancelled,generation==token else{return}
                let a=SpeechAnalyzer(modules:[module],options:.init(priority:.userInitiated,modelRetention:.lingering));analyzer=a
                let format=await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith:[module]);try await a.prepareToAnalyze(in:format);await a.cancelAndFinishNow()
                guard !Task.isCancelled,generation==token else{return};analyzer=nil;preparing=false;work=nil;status="스페인어 음성 인식 준비 완료"
            }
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
                    try? await Task.sleep(for:.seconds(12))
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
            try? await Task.sleep(for:.seconds(12))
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

// Audio tap owns its converter and file. Only the meter crosses threads.
private final class LiveAudioCapture: @unchecked Sendable {
    private var file:AVAudioFile?
    private let converter:AVAudioConverter?
    private let target:AVAudioFormat
    private let continuation:AsyncStream<AnalyzerInput>.Continuation
    private let lock=NSLock();private var db = -70.0
    var level:Double {lock.lock();defer{lock.unlock()};return db}
    init(source:AVAudioFormat,target:AVAudioFormat,url:URL,continuation:AsyncStream<AnalyzerInput>.Continuation)throws {
        self.target=target;self.continuation=continuation
        file=try AVAudioFile(forWriting:url,settings:source.settings,commonFormat:source.commonFormat,interleaved:source.isInterleaved)
        converter=source==target ? nil:AVAudioConverter(from:source,to:target)
        if source != target && converter==nil {throw SpeechFailure.unsupported}
    }
    func close(){lock.lock();file=nil;lock.unlock()}
    func accept(_ buffer:AVAudioPCMBuffer){
        lock.lock();try? file?.write(from:buffer);lock.unlock()
        if let samples=buffer.floatChannelData?[0],buffer.frameLength>0 {
            var sum:Double=0;for i in 0..<Int(buffer.frameLength){let v=Double(samples[i]);sum+=v*v}
            let power=10*log10(max(1e-12,sum/Double(buffer.frameLength)));lock.lock();db=power;lock.unlock()
        }
        // Always copy; the audio engine may reuse its buffer after the tap returns.
        let count=AVAudioFrameCount(ceil(Double(buffer.frameLength)*target.sampleRate/buffer.format.sampleRate))+64
        guard let out=AVAudioPCMBuffer(pcmFormat:target,frameCapacity:count) else{return}
        if let converter {
            var supplied=false;var error:NSError?
            let result=converter.convert(to:out,error:&error){_,status in
                if supplied {status.pointee = .noDataNow;return nil};supplied=true;status.pointee = .haveData;return buffer
            }
            guard result != .error,error==nil,out.frameLength>0 else{return}
        }else{
            out.frameLength=buffer.frameLength
            let src=UnsafeMutableAudioBufferListPointer(buffer.mutableAudioBufferList),dst=UnsafeMutableAudioBufferListPointer(out.mutableAudioBufferList)
            for i in 0..<min(src.count,dst.count){if let a=src[i].mData,let b=dst[i].mData{memcpy(b,a,Int(min(src[i].mDataByteSize,dst[i].mDataByteSize)))}}
        }
        continuation.yield(AnalyzerInput(buffer:out))
    }
}

private func joinedSpeech(_ a:String,_ b:String)->String {
    [a,b].map{$0.trimmingCharacters(in:.whitespacesAndNewlines)}.filter{!$0.isEmpty}.joined(separator:" ")
}
