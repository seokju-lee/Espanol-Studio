import SwiftUI
import AVFoundation
import Accelerate
import Speech

struct AcousticReport {
    let duration: Double, voicedFraction: Double, pitchMedian: Double?, pitchRange: Double?, clipping: Double, pauseCount: Int
    let contour: [Double?]
    static func analyze(_ url: URL) throws -> AcousticReport {
        let file = try AVAudioFile(forReading: url)
        let rate = file.processingFormat.sampleRate
        guard file.length > 0, file.length <= AVAudioFramePosition(rate * 65), let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else { throw CocoaError(.fileReadCorruptFile) }
        try file.read(into: buffer)
        guard let data = buffer.floatChannelData?[0] else { throw CocoaError(.fileReadCorruptFile) }
        let n = Int(buffer.frameLength), stride = max(1, Int(rate / 8000)), fs = rate / Double(stride)
        let signal = Swift.stride(from: 0, to: n, by: stride).map { Double(data[$0]) }
        let frame = Int(fs * 0.04), hop = Int(fs * 0.02)
        var pitches: [Double?] = [], energies: [Double] = []
        for i in Swift.stride(from: 0, to: max(0,signal.count-frame), by: hop) {
            let x = Array(signal[i..<i+frame]); let mean=x.reduce(0,+)/Double(frame)
            let a=x.map{$0-mean}; let rms=sqrt(a.reduce(0){$0+$1*$1}/Double(frame)); energies.append(rms)
            guard rms > 0.006 else {pitches.append(nil);continue}
            let lo=max(2,Int(fs/450)), hi=min(frame/2,Int(fs/70))
            guard hi>lo else {pitches.append(nil);continue}
            var corr=[Double](repeating:0,count:hi+1)
            for lag in lo...hi {var xy=0.0, xx=0.0, yy=0.0; for j in 0..<(frame-lag){let u=a[j],v=a[j+lag];xy+=u*v;xx+=u*u;yy+=v*v};corr[lag]=xy/max(1e-12,sqrt(xx*yy))}
            let best=(lo...hi).max{corr[$0]<corr[$1]} ?? lo
            let threshold=max(0.68,corr[best]*0.9)
            let first=(lo+1..<hi).first{corr[$0]>=threshold && corr[$0]>=corr[$0-1] && corr[$0]>=corr[$0+1]}
            pitches.append(corr[best]>=0.68 ? fs/Double(first ?? best) : nil)
        }
        let sorted=pitches.compactMap{$0}.sorted();let peak=energies.max() ?? 0;let quiet=max(0.006,peak*0.08)
        var pauses=0, run=0, heard=false
        for e in energies {if e<quiet{if heard{run+=1}}else{if heard && run>=13{pauses+=1};heard=true;run=0}}
        return AcousticReport(duration:Double(n)/rate,voicedFraction:Double(sorted.count)/Double(max(1,pitches.count)),pitchMedian:sorted.isEmpty ? nil:sorted[sorted.count/2],pitchRange:sorted.count<10 ? nil:12*log2(sorted[sorted.count*9/10]/sorted[sorted.count/10]),clipping:Double(signal.filter{abs($0)>0.98}.count)/Double(max(1,signal.count)),pauseCount:pauses,contour:pitches)
    }
}
@MainActor final class PronunciationRecorder: ObservableObject {
    @Published var recording = false
    @Published var preparing = false
    @Published var analyzing = false
    @Published var status = ""
    @Published var transcript = ""
    @Published var report: AcousticReport?
    @Published var segments: [SFTranscriptionSegment] = []
    private var recorder: AVAudioRecorder?, player: AVAudioPlayer?, task: SFSpeechRecognitionTask?, recognizer:SFSpeechRecognizer?
    private var timer:Task<Void,Never>?
    private var generation=UUID()
    private let owner=UUID()
    private var url=FileManager.default.temporaryDirectory.appendingPathComponent("espanol-practice-\(UUID()).wav")
    func start() {
        guard !recording,!preparing,!analyzing else{return}
        close();preparing=true;report=nil;transcript="";segments=[];status="마이크 준비 중…"
        let token=generation
        url=FileManager.default.temporaryDirectory.appendingPathComponent("espanol-practice-\(UUID()).wav")
        AVAudioApplication.requestRecordPermission { allowed in DispatchQueue.main.async {
            guard self.generation==token else{return};self.preparing=false
            guard allowed else{self.status="마이크 권한이 필요합니다.";return}
            do {
                try MediaAudio.shared.capture(self.owner)
                let r=try AVAudioRecorder(url:self.url,settings:[AVFormatIDKey:kAudioFormatLinearPCM,AVSampleRateKey:16000,AVNumberOfChannelsKey:1,AVLinearPCMBitDepthKey:16])
                self.recorder=r;guard r.record(forDuration:60) else{throw CocoaError(.fileWriteUnknown)}
                self.recording=true;self.status="녹음 중 (최대 60초)"
                self.timer=Task { @MainActor in try? await Task.sleep(for:.seconds(60));if !Task.isCancelled,self.generation==token {self.stop()} }
            }catch{MediaAudio.shared.release(self.owner);self.status=error.localizedDescription}
        }}
    }
    func stop() {
        guard recording else{return};timer?.cancel();timer=nil;recorder?.stop();recording=false;MediaAudio.shared.release(owner);status="분석 중…";analyzing=true
        let path=url, token=generation
        Task { do {
            let value=try await Task.detached{try AcousticReport.analyze(path)}.value
            guard self.generation==token else{return};self.report=value;self.status="음향 분석 완료";self.analyzing=false;self.recognize(token)
        }catch{if self.generation==token{self.status=error.localizedDescription;self.analyzing=false}} }
    }
    private func recognize(_ token:UUID) {
        SFSpeechRecognizer.requestAuthorization{auth in DispatchQueue.main.async{
            guard self.generation==token else{return}
            guard auth == .authorized,let recognizer=SFSpeechRecognizer(locale:Locale(identifier:"es-ES")),recognizer.supportsOnDeviceRecognition,recognizer.isAvailable else{self.status="음향 분석 완료 · 오프라인 음성 인식 사용 불가";return}
            self.recognizer=recognizer
            let request=SFSpeechURLRecognitionRequest(url:self.url);request.requiresOnDeviceRecognition=true;request.shouldReportPartialResults=false
            self.task=recognizer.recognitionTask(with:request){r,e in DispatchQueue.main.async{
                guard self.generation==token else{return};if let r{self.transcript=r.bestTranscription.formattedString;self.segments=r.bestTranscription.segments};if e != nil{self.status="음성 인식 실패 · 음향 결과는 유지"}
            }}
        }}
    }
    func play(){guard !recording,!preparing else{return};do{try MediaAudio.shared.playback();player=try AVAudioPlayer(contentsOf:url);player?.play()}catch{status=error.localizedDescription}}
    func stopPlayback(){player?.stop()}
    func close(){generation=UUID();timer?.cancel();timer=nil;recorder?.stop();recording=false;preparing=false;analyzing=false;player?.stop();task?.cancel();task=nil;recognizer=nil;MediaAudio.shared.release(owner);report=nil;transcript="";segments=[];try? FileManager.default.removeItem(at:url)}
}
struct PronunciationLab:View {
    @EnvironmentObject var store:Store
    @StateObject private var recorder=PronunciationRecorder()
    @StateObject private var voice=Voice()
    @AppStorage("espanol.pronunciationTarget") private var target="El perro corre por el parque."
    @AppStorage("espanol.pronunciationUnit") private var targetUnit=""
    @Environment(\.scenePhase) private var phase
    @State private var saved=false
    let drills=[("pero / perro","혀끝을 윗잇몸 뒤에 대고 짧은 한 번의 접촉과 여러 번의 진동을 구분하세요."),("caro / carro","짧은 R과 굴리는 RR을 구분하세요."),("papa / papá","강세가 첫 음절과 마지막 음절에서 달라집니다."),("público / publico / publicó","세 가지 강세 위치를 구분하세요."),("jardín / gente","목 뒤쪽의 마찰음을 연습하세요."),("casa / caza","지역에 따라 두 단어가 같은 발음일 수 있습니다.")]
    var body:some View {VStack(alignment:.leading,spacing:14){Text("Pronunciation lab").font(.largeTitle.bold());Text("녹음 기반 음높이·휴지·발화 길이 분석").font(.subheadline);if let unit=store.p.currentUnit {Text("현재 단원 · \(unit.title)").font(.headline);ForEach(unit.examples,id:\.spanish){e in Button{voice.stop();target=e.spanish;saved=false;voice.speak(target)}label:{HStack{VStack(alignment:.leading){Text(e.spanish);Text(e.korean).font(.caption).foregroundStyle(.secondary)};Spacer();Image(systemName:"speaker.wave.2")}.panel()}.disabled(recorder.recording || recorder.preparing)}};TextField("연습 문장",text:$target,axis:.vertical).panel();HStack{Button{recorder.stopPlayback();voice.speak(target)}label:{Label("모범 음성",systemImage:"speaker.wave.2")}.disabled(recorder.recording || recorder.preparing);Spacer();Button{voice.stop();saved=false;recorder.start()}label:{Label("녹음",systemImage:"mic.fill")}.disabled(recorder.recording || recorder.preparing || recorder.analyzing);Button("종료"){recorder.stop()}.disabled(!recorder.recording)}.panel();Text(recorder.status).font(.caption);if let r=recorder.report{VStack(alignment:.leading,spacing:12){Text("음향 분석 결과").font(.headline);Text(String(format:"녹음 길이 %.2f초 · 내부 휴지 %d회",r.duration,r.pauseCount));Text(String(format:"유성 프레임 %.0f%% · 클리핑 %.1f%%",r.voicedFraction*100,r.clipping*100));Text(r.pitchMedian.map{String(format:"중앙 음높이 %.0f Hz",$0)} ?? "음높이 추정 불가");Text(r.pitchRange.map{String(format:"음높이 범위 %.1f 반음",$0)} ?? "음높이 범위 추정 불가");Canvas{ctx,size in let valid=r.contour.compactMap{$0};guard let lo=valid.min(),let hi=valid.max() else{return};for i in r.contour.indices{if let p=r.contour[i]{let x=size.width*CGFloat(i)/CGFloat(max(1,r.contour.count-1));let y=size.height*(1-CGFloat((p-lo)/max(1,hi-lo)));ctx.fill(Path(ellipseIn:CGRect(x:x,y:y,width:3,height:3)),with:.color(electric))}}}.frame(height:90);Button("내 녹음 듣기"){voice.stop();recorder.play()};if !recorder.transcript.isEmpty{Text("인식: \(recorder.transcript)");ForEach(Array(recorder.segments.enumerated()),id:\.offset){_,s in Text(String(format:"%@ · %.2fs · %.2fs",s.substring,s.timestamp,s.duration)).font(.caption)};Button("복습 목록에 저장"){let q=Question(level:store.p.level,skill:"말하기",prompt:target,answer:target,options:[],explanation:"발음 연습 — 음성 인식 비교 및 녹음 재생",audio:target);store.record(q,false,review:false);saved=true}.disabled(saved)};Text("음향 측정과 음성 인식은 발음의 보조 지표이며 음소별 정확도나 원어민 점수가 아닙니다.").font(.caption)}.panel()};DisclosureGroup("추가 발음 대비 훈련"){ForEach(drills,id:\.0){d in Button{target=d.0.replacingOccurrences(of:" / ",with:". ");saved=false}label:{VStack(alignment:.leading){Text(d.0).font(.headline);Text(d.1).font(.caption)}.panel()}.buttonStyle(StudioButtonStyle())}}}.onAppear{if let unit=store.p.currentUnit,targetUnit != unit.id {target=unit.examples.first?.spanish ?? target;targetUnit=unit.id;saved=false}}.onChange(of:phase){_,v in if v == .background {recorder.close();voice.stop()}}.onDisappear{recorder.close();voice.stop()}}
}
