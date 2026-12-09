import SwiftUI
import FoundationModels
import UniformTypeIdentifiers

enum StudioMode: String, CaseIterable, Identifiable {
    case chat = "AI 자유 회화", writing = "작문 클리닉", pronunciation = "발음 연습", lesson = "맞춤형 AI 수업"
    var id: String { rawValue }
    var icon: String { switch self {case .chat: "waveform";case .writing: "pencil.line";case .pronunciation: "mic";case .lesson: "book.pages"} }
    var detail: String { switch self {case .chat: "Lucía와 스페인어 대화";case .writing: "문맥과 자연스러운 표현 첨삭";case .pronunciation: "따라 말하기 및 인식 비교";case .lesson: "수준별 문법·읽기·어휘"} }
}
struct Turn: Identifiable { let id = UUID(); let user: Bool; let text: String }
struct Studio: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @StateObject private var voice = Voice()
    let mode: StudioMode
    @State private var text = ""
    @State private var turns: [Turn] = []
    @State private var busy = false
    @State private var error = ""
    @State private var topic = "일상 대화"
    @State private var target = "Me gustaría aprender a hablar español con fluidez."
    @State private var result: String = ""
    let topics = ["일상 대화", "여행", "식당", "친구", "면접", "학술 토론", "스페인 문화"]
    var available: Bool { if case .available = SystemLanguageModel.default.availability { return true }; return false }
    var body: some View {
        NavigationStack {
            ScrollView { VStack(alignment: .leading, spacing: 18) {
                HStack { Image(systemName: mode.icon).font(.system(size: 32)); Spacer(); Text(store.p.level).font(.headline.monospaced()) }.foregroundStyle(.white)
                    .padding(24).background(LinearGradient(colors:[electric,ink],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:24))
                if mode != .pronunciation && !available { Text("Apple Intelligence 모델이 준비되지 않았습니다. 설정에서 활성화하고 모델 다운로드를 완료한 후 다시 열어 주세요.").panel() }
                if mode == .chat || mode == .lesson { Picker("주제",selection:$topic){ForEach(topics,id:\.self){Text($0)}}.pickerStyle(.menu) }
                if mode == .pronunciation { PronunciationLab().environmentObject(store) }
                if false {
                    Text("문장을 듣고 따라 말하세요.").font(.headline)
                    TextField("연습 문장",text:$target,axis:.vertical).panel()
                    Button {voice.speak(target)} label:{Label("모범 음성",systemImage:"speaker.wave.2").cta()}
                    Text("인식된 단어와 목표 문장을 비교합니다. 음소·억양에 대한 정밀 발음 점수가 아닙니다.").font(.caption)
                }
                ForEach(turns){ t in VStack(alignment:.leading,spacing:8){Text(t.user ? "YOU" : "LUCÍA").font(.caption.bold()).foregroundStyle(electric);Text(t.text).textSelection(.enabled);if !t.user {Button{voice.speak(t.text)}label:{Label("읽어주기",systemImage:"speaker.wave.2")}.font(.caption)}}.panel() }
                if mode != .lesson && mode != .pronunciation { TextField(mode == .writing ? "스페인어 작문을 입력하세요" : "스페인어로 입력하거나 말하세요",text:$text,axis:.vertical).lineLimit(3...10).panel() }
                if mode == .chat { Button{voice.recording ? voice.stop() : voice.start()}label:{Label(voice.recording ? "녹음 종료" : "마이크",systemImage:"mic.fill").cta()};Text(voice.status).font(.caption) }
                if false { Button("인식 결과 비교"){result = comparison(target,text); let q=Question(level:store.p.level,skill:"말하기",prompt:target,answer:target,options:[],explanation:"인식 결과와 목표 문장을 비교하세요.",audio:target);store.record(q,normalize(target)==normalize(text),review:false)}.buttonStyle(.borderedProminent).disabled(text.isEmpty || target.isEmpty || voice.recording); if !result.isEmpty {Text(result).panel()} }
                else if mode != .pronunciation { Button{Task{await send()}}label:{Text(busy ? "생성 중…" : mode == .lesson ? "새로운 수업 생성" : mode == .writing ? "첨삭하기" : "보내기").cta()}.disabled(busy || !available || (mode != .lesson && text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)) }
                if busy {ProgressView()}; if !error.isEmpty {Text(error).foregroundStyle(.red).font(.caption)}
                Button("대화 초기화"){turns=[];text="";result="";error=""}.disabled(busy)
                Text("AI 설명은 오류가 있을 수 있으며 공인 CEFR 평가가 아닙니다.").font(.caption).foregroundStyle(.secondary)
            }.padding(22) }.background(cream).foregroundStyle(ink).navigationTitle(mode.rawValue).navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.cancellationAction){Button("닫기"){dismiss()}}}
        }.onChange(of:voice.transcript){_,v in text=v}.onDisappear{voice.stop()}
    }
    @MainActor func send() async {
        guard !busy,available else{return};busy=true;error="";voice.stop();defer{busy=false}
        let input = String(text.prefix(1200)); let history = turns.suffix(4).map{($0.user ? "Alumno: " : "Tutor: ")+String($0.text.prefix(350))}.joined(separator:"\n")
        let instruction = "You are Lucía, a careful Spanish teacher for a Korean learner at CEFR \(store.p.level). Use accurate Spanish and concise Korean explanations. Respect regional variants. Never invent scores or claim certified assessment."
        let prompt: String
        switch mode {
        case .chat: prompt="Topic: \(topic). Continue a natural Spanish conversation at the learner level. Briefly explain genuine errors in Korean, then ask one Spanish question. Previous turns:\n\(history)\nAlumno: \(input)"
        case .writing: prompt="Review the following learner writing in context. Give corrected Spanish, explain each genuine error in Korean, distinguish optional style improvements and valid regional variants. Text: \(input)"
        case .lesson: prompt="Create one short original lesson at the stated level on \(topic). Include vocabulary, grammar explanation in Korean, a Spanish reading passage, three exercises and solutions separated clearly. Avoid presenting unverified facts."
        case .pronunciation: return
        }
        if mode != .lesson {turns.append(Turn(user:true,text:input));text=""}
        do {let session=LanguageModelSession(instructions:instruction);let response=try await session.respond(to:prompt);turns.append(Turn(user:false,text:response.content));store.p.xp += 10;store.p.coins += 2;store.p.days[store.day,default:0] += 10} catch {self.error="AI 응답 실패: \(error.localizedDescription)";if mode != .lesson {text=input;_ = turns.popLast()}}
    }
    func comparison(_ a:String,_ b:String)->String {
        let x=normalize(a).split(separator:" ").map(String.init), y=normalize(b).split(separator:" ").map(String.init)
        var d=Array(0...y.count)
        for (i,w) in x.enumerated(){var n=[i+1];for (j,v) in y.enumerated(){n.append(min(d[j+1]+1,n[j]+1,d[j]+(w==v ? 0:1)))};d=n}
        let edits=d.last ?? 0
        return "목표: \(a)\n인식: \(b)\n단어 편집 거리: \(edits) / 목표 \(x.count)단어\n음성 인식 오류가 포함될 수 있습니다. 발음 정확도와 동일하지 않습니다."
    }
}
struct BackupDocument: FileDocument {
    static var readableContentTypes:[UTType] { [.json] }
    var data:Data
    init(data:Data){self.data=data}
    init(configuration:ReadConfiguration)throws{guard let d=configuration.file.regularFileContents else{throw CocoaError(.fileReadCorruptFile)};data=d}
    func fileWrapper(configuration:WriteConfiguration)throws->FileWrapper{FileWrapper(regularFileWithContents:data)}
}
struct BackupControls:View {
    @EnvironmentObject var store:Store
    @State private var exporting = false
    @State private var importing = false
    @State private var document=BackupDocument(data:Data())
    @State private var message=""
    @State private var pending:Progress?
    @State private var confirm=false
    var body:some View {VStack(alignment:.leading){Button("학습 기록 백업"){do{document=BackupDocument(data:try JSONEncoder().encode(store.p));exporting=true}catch{message=error.localizedDescription}};Button("백업 복원"){importing=true};Text(message).font(.caption)}.panel().fileExporter(isPresented:$exporting,document:document,contentType:.json,defaultFilename:"espanol-backup"){r in message = (try? r.get()) != nil ? "백업 내보내기 완료" : "백업 실패"}.fileImporter(isPresented:$importing,allowedContentTypes:[.json]){r in do{let u=try r.get();let access=u.startAccessingSecurityScopedResource();defer{if access{u.stopAccessingSecurityScopedResource()}};let p=try JSONDecoder().decode(Progress.self,from:Data(contentsOf:u));guard levels.contains(p.level),p.xp>=0,p.coins>=0 else{throw CocoaError(.fileReadCorruptFile)};pending=p;confirm=true}catch{message="복원 실패: \(error.localizedDescription)"}}.confirmationDialog("현재 기록을 백업으로 교체할까요?",isPresented:$confirm){Button("복원",role:.destructive){if let p=pending{store.p=p;message="복원 완료"};pending=nil};Button("취소",role:.cancel){pending=nil}}}
}
