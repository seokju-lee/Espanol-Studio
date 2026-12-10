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
struct PronunciationLab:View {
    @EnvironmentObject var store:Store
    @StateObject private var voice=Voice()
    @AppStorage("espanol.pronunciationTarget") private var target="El perro corre por el parque."
    @AppStorage("espanol.pronunciationUnit") private var targetUnit=""
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var report:AcousticReport?
    @State private var analysisError=""
    @State private var saved=false
    @State private var settings=false
    @State private var custom=false
    @State private var customText=""
    @State private var hintStage=0
    @State private var attemptFinished=false
    @State private var pendingIndependent=false
    var practiceQuestion:Question {Question(level:store.p.level,skill:"말하기",prompt:target,answer:target,options:[],explanation:"발음 연습",audio:target)}
    var examples:[String]{store.p.currentUnit?.examples.map(\.spanish) ?? ["Hola. ¿Cómo estás?","Me llamo Lucía.","Muchas gracias.","El perro corre por el parque."]}
    var meaning:String{store.p.currentUnit?.examples.first(where:{$0.spanish==target})?.korean ?? ""}
    var matches:Bool{spokenSentenceMatches(voice.transcript,target:target)}
    var body:some View {
        VStack(alignment:.leading,spacing:18){
            HStack{VStack(alignment:.leading,spacing:5){Text("따라 말하기").font(.largeTitle.bold());Text(store.p.currentUnit?.title ?? "기초 발음").font(.subheadline).foregroundStyle(.secondary)};Spacer();Button{voice.stop();settings=true}label:{Image(systemName:"ellipsis").font(.title2).frame(width:44,height:44).background(.white,in:Circle())}.accessibilityLabel("발음 연습 옵션")}
            VStack(alignment:.center,spacing:14){
                Text("LISTEN & SPEAK").font(.caption.monospaced().bold()).tracking(2).foregroundStyle(electric)
                Text(target).font(.system(size:30,weight:.bold,design:.rounded)).multilineTextAlignment(.center).textSelection(.enabled)
                if !meaning.isEmpty{Text(meaning).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)}
                Button{voice.speak(target)}label:{Label("다시 듣기",systemImage:"speaker.wave.2.fill").font(.subheadline.bold()).padding(.horizontal,18).padding(.vertical,12).background(electric.opacity(0.10),in:Capsule()).foregroundStyle(electric)}.disabled(voice.capturing)
                if voice.recording{VoiceMeter(level:voice.inputLevel,active:true);if !voice.liveText.isEmpty{Text(voice.liveText).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center).lineLimit(3)}}
                Button{if voice.recording{voice.finish()}else{reset();voice.start(autoEnd:true,expectedSentence:target)}}label:{VoiceOrb(recording:voice.recording,speaking:voice.speaking,busy:voice.preparing || voice.finishing)}.disabled(voice.preparing || voice.finishing || target.isEmpty).accessibilityLabel(voice.recording ? "녹음 종료":"따라 말하기")
                Text(voice.recording ? "듣고 있어요 · 잠시 쉬면 자동 인식":voice.finishing ? "발화를 확인하는 중…":voice.preparing ? "준비 중…":voice.speaking ? "모범 발음을 듣고 있어요":voice.transcript.isEmpty ? "마이크를 눌러 따라 말하세요":"다시 말해 볼까요?").font(.subheadline.weight(.medium)).multilineTextAlignment(.center)
            }.frame(maxWidth:.infinity).panel()
            FixedPracticeHints(question:practiceQuestion,stage:$hintStage,disabled:voice.capturing || (attemptFinished && matches && !pendingIndependent),replay:{voice.speak(target)})
            FixedPracticeFavorite(question:practiceQuestion)
            if !voice.transcript.isEmpty {
                VStack(alignment:.leading,spacing:10){Label(matches ? "문장이 일치해요":"다시 비교해 보세요",systemImage:matches ? "checkmark.circle.fill":"waveform").font(.headline).foregroundStyle(matches ? Color.green:electric);Text("내가 말한 문장").font(.caption).foregroundStyle(.secondary);Text(voice.transcript).font(.title3.bold());Text(matches ? "발화에 목표 문장 전체가 포함되어 있습니다.":"목표 문장을 다시 듣고 다르게 인식된 단어를 천천히 연습하세요.").font(.subheadline);Text("음성 인식 일치 결과이며 발음 정확도 점수는 아닙니다.").font(.caption).foregroundStyle(.secondary);if voice.hasClip{Button{voice.playClip()}label:{Label("내 녹음 듣기",systemImage:"play.circle").font(.subheadline.bold())}}}.panel().transition(.opacity.combined(with:.offset(y:reduceMotion ? 0:10)))
            }else if !voice.status.isEmpty && !voice.capturing && !voice.speaking{Text(voice.status).font(.caption).foregroundStyle(.secondary)}
            if voice.hasClip && !voice.capturing && voice.transcript.isEmpty{Menu("음성 인식 문제 해결"){Button("내 녹음 듣기"){voice.playClip()};Button("다시 인식"){voice.retryRecognition()};Button("마이크 점검"){settings=true}}.font(.subheadline)}
            if pendingIndependent || store.p.needsIndependent(practiceQuestion) {
                Text("이 문장은 힌트를 사용하지 않고 맞힐 때까지 연습해요.").font(.caption.bold()).foregroundStyle(electric)
                Button{reset();voice.start(autoEnd:true,expectedSentence:target)}label:{Label("다시 말하기",systemImage:"mic.fill").cta()}.disabled(voice.capturing)
            } else {Button{nextExample()}label:{Label("다음 문장",systemImage:"arrow.right").cta()}.disabled(voice.capturing || examples.isEmpty)}
        }.fontDesign(.rounded).animation(reduceMotion ? nil:.spring(response:0.38,dampingFraction:0.88),value:voice.transcript)
        .onAppear{if let unit=store.p.currentUnit,targetUnit != unit.id{target=unit.examples.first?.spanish ?? target;targetUnit=unit.id}}
        .task(id:target){try? await Task.sleep(for:.milliseconds(250));if !Task.isCancelled && !voice.capturing{voice.speak(target)}}
         .onChange(of:voice.completedRecording){_,_ in
            guard !voice.transcript.isEmpty,!attemptFinished else{return}
            let ok=matches;var p=store.p;p.recordFixedPractice(practiceQuestion,correct:ok,stage:hintStage);store.p=p
            pendingIndependent=p.needsIndependent(practiceQuestion);hintStage=0;attemptFinished=true;saved=true;MediaAudio.shared.feedback(ok)
        }
        .onChange(of:target){_,_ in saved=false;report=nil;hintStage=0;attemptFinished=false;pendingIndependent=store.p.needsIndependent(practiceQuestion)}
        .onChange(of:phase){_,v in if v == .background{voice.discardClip()}}
        .onDisappear{voice.discardClip()}
        .sheet(isPresented:$settings){NavigationStack{ScrollView{VStack(alignment:.leading,spacing:18){
            Text("연습 문장").font(.headline)
            ForEach(examples,id:\.self){e in Button{reset();target=e;settings=false}label:{HStack{Text(e);Spacer();if target==e{Image(systemName:"checkmark").foregroundStyle(electric)}}.panel()}}
            Button("직접 입력"){customText=target;custom=true}
            if voice.hasClip{Button("내 녹음 듣기"){voice.playClip()};Button("다시 인식"){voice.retryRecognition()};if !voice.transcript.isEmpty && !saved && !matches{Button("복습 목록에 저장"){store.record(Question(level:store.p.level,skill:"말하기",prompt:target,answer:target,options:[],explanation:"발음 연습",audio:target),false,review:false);saved=true}}
                DisclosureGroup("상세 음향 분석"){Button("분석하기"){if let url=voice.clipURL{do{report=try AcousticReport.analyze(url);analysisError=""}catch{analysisError=error.localizedDescription}}};if !analysisError.isEmpty{Text(analysisError).font(.caption)};if let r=report{Text(String(format:"녹음 %.2f초 · 내부 휴지 %d회",r.duration,r.pauseCount));Text(String(format:"유성 프레임 %.0f%% · 클리핑 %.1f%%",r.voicedFraction*100,r.clipping*100));Text(r.pitchMedian.map{String(format:"중앙 음높이 %.0f Hz",$0)} ?? "음높이 추정 불가");Text("음향 지표는 음소별 발음 정확도가 아닙니다.").font(.caption)}}.panel()}
            DisclosureGroup("마이크와 음성 인식 점검"){VoiceDiagnostics(voice:voice)}.panel()
            DisclosureGroup("발음 대비 훈련"){ForEach(["pero / perro","caro / carro","papa / papá","público / publico / publicó","jardín / gente"],id:\.self){d in Button{reset();target=d.replacingOccurrences(of:" / ",with:". ");settings=false}label:{Text(d).panel()}}}.panel()
        }.padding(20)}.background(StudioBackdrop()).navigationTitle("발음 설정").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.confirmationAction){Button("완료"){settings=false}}}.alert("연습 문장",isPresented:$custom){TextField("스페인어",text:$customText);Button("저장"){let cleaned=customText.trimmingCharacters(in:.whitespacesAndNewlines);if !cleaned.isEmpty{reset();target=cleaned;settings=false}};Button("취소",role:.cancel){}}}}
    }
    func nextExample(){guard !examples.isEmpty else{return};reset();if let i=examples.firstIndex(of:target){target=examples[(i+1)%examples.count]}else{target=examples[0]}}
    func reset(){voice.discardClip();report=nil;analysisError="";saved=false;attemptFinished=false}
}
