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
    @State private var report:AcousticReport?
    @State private var analysisError=""
    @State private var saved=false
    let drills=[("pero / perro","혀끝을 윗잇몸 뒤에 대고 짧은 한 번의 접촉과 여러 번의 진동을 구분하세요."),("caro / carro","짧은 R과 굴리는 RR을 구분하세요."),("papa / papá","강세 위치를 구분하세요."),("público / publico / publicó","세 가지 강세 위치를 구분하세요."),("jardín / gente","목 뒤쪽의 마찰음을 연습하세요.")]
    var body:some View {
        VStack(alignment:.leading,spacing:14){
            Text("발음 연습").font(.largeTitle.bold())
            Text("모범 발음을 듣고 따라 말한 뒤, 실제 녹음과 인식 결과를 비교하세요.").font(.subheadline)
            if let unit=store.p.currentUnit {Text("현재 단원 · \(unit.title)").font(.headline);ForEach(unit.examples,id:\.spanish){e in Button{reset();target=e.spanish;voice.speak(target)}label:{HStack{VStack(alignment:.leading){Text(e.spanish);Text(e.korean).font(.caption).foregroundStyle(.secondary)};Spacer();Image(systemName:"speaker.wave.2")}.panel()}.disabled(voice.capturing)}}
            TextField("연습 문장",text:$target,axis:.vertical).panel().disabled(voice.capturing)
            HStack{Button{voice.speak(target)}label:{Label("모범 음성",systemImage:"speaker.wave.2")}.disabled(voice.capturing);Spacer();Button{if voice.recording{voice.finish()}else{reset();voice.start()}}label:{Label(voice.recording ? "녹음 종료":"따라 말하기",systemImage:voice.recording ? "stop.fill":"mic.fill")}.disabled(voice.preparing || voice.finishing || target.isEmpty)}.panel()
            if voice.recording{ProgressView(value:voice.inputLevel).tint(.red);Text(String(format:"녹음 %.1f초",voice.seconds)).font(.caption)}
            Text(voice.status).font(.caption)
            if voice.capturing {Button("취소"){voice.stop()}}
            if voice.hasClip && !voice.capturing {
                HStack{Button("내 녹음 듣기"){voice.playClip()};Spacer();Button("다시 인식"){voice.retryRecognition()}}.panel()
                if !voice.transcript.isEmpty {VStack(alignment:.leading,spacing:8){Text("목표: \(target)");Text("인식: \(voice.transcript)");Text(normalize(target)==normalize(voice.transcript) ? "인식된 문장이 목표와 일치합니다.":"두 문장을 비교하고 다르게 인식된 단어를 다시 연습하세요.").font(.subheadline);Button("복습 목록에 저장"){store.record(Question(level:store.p.level,skill:"말하기",prompt:target,answer:target,options:[],explanation:"발음 연습",audio:target),false,review:false);saved=true}.disabled(saved)}.panel()}
                Button("녹음 음향 분석"){if let url=voice.clipURL{do{report=try AcousticReport.analyze(url);analysisError=""}catch{analysisError=error.localizedDescription}}}
                if !analysisError.isEmpty{Text(analysisError).font(.caption)}
                if let r=report {VStack(alignment:.leading,spacing:8){Text("음향 분석").font(.headline);Text(String(format:"녹음 %.2f초 · 내부 휴지 %d회",r.duration,r.pauseCount));Text(String(format:"유성 프레임 %.0f%% · 클리핑 %.1f%%",r.voicedFraction*100,r.clipping*100));Text(r.pitchMedian.map{String(format:"중앙 음높이 %.0f Hz",$0)} ?? "음높이 추정 불가");Text("인식 결과와 음향 지표는 음소별 발음 정확도나 원어민 점수가 아닙니다.").font(.caption)}.panel()}
            }
            DisclosureGroup("마이크와 음성 인식 점검"){VoiceDiagnostics(voice:voice)}.panel()
            DisclosureGroup("추가 발음 대비 훈련"){ForEach(drills,id:\.0){d in Button{reset();target=d.0.replacingOccurrences(of:" / ",with:". ");voice.speak(target)}label:{VStack(alignment:.leading){Text(d.0).font(.headline);Text(d.1).font(.caption)}.panel()}.disabled(voice.capturing)}}
        }.onAppear{if let unit=store.p.currentUnit,targetUnit != unit.id{target=unit.examples.first?.spanish ?? target;targetUnit=unit.id}}
        .onChange(of:target){_,_ in saved=false;report=nil}
        .onChange(of:phase){_,v in if v == .background{voice.discardClip()}}
        .onDisappear{voice.discardClip()}
    }
    func reset(){voice.discardClip();report=nil;analysisError="";saved=false}
}
