import Foundation
import Security
import SwiftUI

// A personal-device API key is never stored in source, backups, or request URLs.
// The user must use a free-tier project with billing disabled to avoid charges.
enum GeminiKey {
    private static var query:[String:Any] {[kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"com.personal.espanol.gemini",kSecAttrAccount as String:"api-key"]}
    static func read()->String {var q=query;q[kSecReturnData as String]=true;q[kSecMatchLimit as String]=kSecMatchLimitOne;var item:CFTypeRef?;guard SecItemCopyMatching(q as CFDictionary,&item)==errSecSuccess,let data=item as? Data else{return ""};return String(data:data,encoding:.utf8) ?? ""}
    static func save(_ value:String)->Bool {let key=value.trimmingCharacters(in:.whitespacesAndNewlines);if key.isEmpty {let status=SecItemDelete(query as CFDictionary);return status==errSecSuccess || status==errSecItemNotFound};let data=Data(key.utf8);let status=SecItemUpdate(query as CFDictionary,[kSecValueData as String:data] as CFDictionary);if status==errSecSuccess{return true};guard status==errSecItemNotFound else{return false};var q=query;q[kSecValueData as String]=data;q[kSecAttrAccessible as String]=kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;return SecItemAdd(q as CFDictionary,nil)==errSecSuccess}
}
struct GeminiFailure:LocalizedError {let message:String;var errorDescription:String?{message}}
struct GeminiChatOutput:Decodable {
    let reply:String
    var translations:[String]? = nil
    var replyKorean:String? = nil
    var learnerKorean:String? = nil
    var correctedSpanish:String? = nil
    var feedbackKorean:String? = nil
    var suggestedAnswer:String? = nil
    var suggestedKorean:String? = nil
    var hintKorean:String? = nil
}
struct GeminiHint:Decodable {let spanish:String;let korean:String;let idea:String}
enum GeminiClient {
    struct Part:Decodable{var text:String?;var thought:Bool?};struct Content:Decodable{var parts:[Part]?};struct Candidate:Decodable{var content:Content?};struct Envelope:Decodable{var candidates:[Candidate]?}
    static let defaultModel="gemini-3.5-flash"
    static let fastModel="gemini-3.5-flash-lite"
    static func json<T:Decodable>(_ type:T.Type,model:String,instructions:String,history:[Turn]=[],prompt:String,key:String,maxTokens:Int=1536) async throws -> T {
        guard !key.isEmpty else{throw GeminiFailure(message:"Gemini API 키를 먼저 저장하세요.")}
        guard model.hasPrefix("gemini-"),model.allSatisfy({$0.isASCII && ($0.isLetter || $0.isNumber || $0=="-" || $0==".")}),let url=URL(string:"https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent") else{throw GeminiFailure(message:"모델 ID를 확인하세요.")}
        var contents:[[String:Any]]=[]
        // Use real model/user roles, not a flat imitation transcript. Historical
        // model turns contain only the actual Spanish spoken by the tutor.
        for turn in history.suffix(16) {let role=turn.user ? "user":"model";let value=String(turn.text.prefix(1200));if !value.isEmpty {contents.append(["role":role,"parts":[["text":value]]])}}
        if contents.first?["role"] as? String == "model" {contents.insert(["role":"user","parts":[["text":"Hola, quiero practicar español."]]],at:0)}
        contents.append(["role":"user","parts":[["text":prompt]]])
        var config:[String:Any]=["temperature":0.7,"maxOutputTokens":maxTokens,"responseMimeType":"application/json"]
        if model.hasPrefix("gemini-2.5-flash"){config["thinkingConfig"]=["thinkingBudget":0]}
        else if model.hasPrefix("gemini-3.5-flash"){config["thinkingConfig"]=["thinkingLevel":"MINIMAL"]}
        let body:[String:Any]=["systemInstruction":["parts":[["text":instructions]]],"contents":contents,"generationConfig":config]
        var req=URLRequest(url:url,timeoutInterval:35);req.httpMethod="POST";req.setValue("application/json",forHTTPHeaderField:"Content-Type");req.setValue(key,forHTTPHeaderField:"x-goog-api-key");req.httpBody=try JSONSerialization.data(withJSONObject:body)
        let (data,response)=try await URLSession.shared.data(for:req);try Task.checkCancellation()
        guard let http=response as? HTTPURLResponse else{throw GeminiFailure(message:"Gemini 연결 실패")}
        guard (200..<300).contains(http.statusCode) else {let msg:String;switch http.statusCode{case 429:msg="Gemini 요청 한도에 도달했어요. 무료 한도를 확인하세요.";case 400:msg="Gemini 요청을 처리할 수 없어요. API 키와 모델 ID를 확인하세요.";case 401,403:msg="Gemini 인증 실패 (HTTP \(http.statusCode)). AI Studio에서 활성화된 인증 키와 프로젝트 권한을 확인하세요.";case 404:msg="현재 모델을 사용할 수 없어요. AI Studio에서 모델 ID를 확인하세요.";case 503:msg="Gemini 서버가 혼잡해요. 잠시 후 직접 다시 시도하세요.";default:msg="Gemini 요청 실패 (HTTP \(http.statusCode))"};throw GeminiFailure(message:msg)}

        let envelope=try JSONDecoder().decode(Envelope.self,from:data)
        let raw=envelope.candidates?.first?.content?.parts?.filter{$0.thought != true}.compactMap(\.text).joined() ?? ""
        guard !raw.isEmpty else{throw GeminiFailure(message:"Gemini 답변이 비어 있어요.")}
        do{return try JSONDecoder().decode(T.self,from:Data(raw.utf8))}catch{throw GeminiFailure(message:"Gemini 응답 형식을 읽지 못했어요. 다시 시도해 주세요.")}
    }
}
struct GeminiSettingsView:View {
    @AppStorage("espanol.chatEngine") private var engine="gemini"
    @AppStorage("espanol.geminiModel") private var model=GeminiClient.defaultModel
    @State private var key=""
    @State private var hasKey=false
    @State private var status=""
    @State private var testing=false
    @State private var confirmDelete=false
    var body:some View {
        VStack(alignment:.leading,spacing:12){
            Label("AI 회화 모델",systemImage:"sparkles").font(.headline)
            Picker("모델 엔진",selection:$engine){Text("Gemini").tag("gemini");Text("Apple AI").tag("apple")}.pickerStyle(.segmented)
            if engine=="gemini" {
                Text("Gemini에 회화 텍스트만 전송합니다. 음성 인식과 재생은 아이폰에서 처리합니다. 무료 프로젝트(결제 비활성화)를 사용하세요. 무료 서비스 데이터가 모델 개선에 사용될 수 있습니다.").font(.caption).foregroundStyle(.secondary)
                Label(hasKey ? "API 키 저장됨":"API 키 등록 필요",systemImage:hasKey ? "lock.shield.fill":"key").font(.caption.bold()).foregroundStyle(hasKey ? Color.green:Color.secondary)
                SecureField(hasKey ? "새 키로 교체하려면 붙여넣기":"Gemini API 키 붙여넣기",text:$key)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().padding(10).background(electric.opacity(0.06),in:RoundedRectangle(cornerRadius:12))
                HStack{Button("균형 · Flash"){model=GeminiClient.defaultModel;status="모델 변경됨 · 연결 테스트 가능"}.buttonStyle(.bordered).tint(model==GeminiClient.defaultModel ? electric:Color.gray);Button("빠른 회화 · Flash-Lite"){model=GeminiClient.fastModel;status="모델 변경됨 · 연결 테스트 가능"}.buttonStyle(.bordered).tint(model==GeminiClient.fastModel ? electric:Color.gray)}.font(.caption)
                TextField("모델 ID",text:$model).textInputAutocapitalization(.never).autocorrectionDisabled().font(.caption.monospaced()).padding(10).background(electric.opacity(0.06),in:RoundedRectangle(cornerRadius:12))
                Button {saveAndTest()} label:{Label(testing ? "연결 확인 중…":(key.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty ? "연결 테스트":"키 저장 및 연결 테스트"),systemImage:"checkmark.shield").frame(maxWidth:.infinity)}
                    .buttonStyle(.borderedProminent).tint(electric).disabled(testing || (!hasKey && key.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty))
                if !status.isEmpty{Text(status).font(.caption).foregroundStyle(.secondary)}
                Link("API 키 만들기 / 교체",destination:URL(string:"https://aistudio.google.com/apikey")!)
                Link("무료 사용 한도 확인",destination:URL(string:"https://aistudio.google.com/rate-limit")!)
                if hasKey {Button("저장된 키 삭제",role:.destructive){confirmDelete=true}.font(.caption).disabled(testing)}
            }
        }.panel().onAppear{hasKey = !GeminiKey.read().isEmpty}
         .alert("저장된 API 키를 삭제할까요?",isPresented:$confirmDelete){Button("삭제",role:.destructive){if GeminiKey.save(""){hasKey=false;key="";status="키 삭제 완료"}else{status="키 삭제 실패"}};Button("취소",role:.cancel){}} message:{Text("아이폰에 저장된 키만 삭제됩니다. Google 프로젝트의 키는 AI Studio에서 별도로 폐기하세요.")}
    }
    @MainActor private func saveAndTest(){
        let candidate=key.trimmingCharacters(in:.whitespacesAndNewlines)
        if !candidate.isEmpty {
            guard GeminiKey.save(candidate) else{status="키 저장 실패";return}
            key="";hasKey=true
        }
        let selectedModel=model.trimmingCharacters(in:.whitespacesAndNewlines)
        model=selectedModel.isEmpty ? GeminiClient.defaultModel:selectedModel
        let modelID=model
        testing=true;status="연결 확인 중…"
        Task{@MainActor in
            defer{testing=false}
            do{let result=try await GeminiClient.json(GeminiHint.self,model:modelID,instructions:"Return JSON only with spanish, korean, idea strings.",prompt:"Say hola and translate it into Korean.",key:GeminiKey.read());status=result.spanish.isEmpty ? "빈 응답":"연결 성공 · 회화를 시작할 수 있어요."}
            catch{status=error.localizedDescription}
        }
    }
}
