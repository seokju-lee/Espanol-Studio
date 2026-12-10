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
    static func json<T:Decodable>(_ type:T.Type,model:String,instructions:String,history:[Turn]=[],prompt:String,key:String) async throws -> T {
        guard !key.isEmpty else{throw GeminiFailure(message:"Gemini API 키를 먼저 저장하세요.")}
        guard model.hasPrefix("gemini-"),model.allSatisfy({$0.isASCII && ($0.isLetter || $0.isNumber || $0=="-" || $0==".")}),let url=URL(string:"https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent") else{throw GeminiFailure(message:"모델 ID를 확인하세요.")}
        var contents:[[String:Any]]=[]
        // Use real model/user roles, not a flat imitation transcript. Historical
        // model turns contain only the actual Spanish spoken by the tutor.
        for turn in history.suffix(24) {let role=turn.user ? "user":"model";let value=String(turn.text.prefix(1200));if !value.isEmpty {contents.append(["role":role,"parts":[["text":value]]])}}
        if contents.first?["role"] as? String == "model" {contents.insert(["role":"user","parts":[["text":"Hola, quiero practicar español."]]],at:0)}
        contents.append(["role":"user","parts":[["text":prompt]]])
        var config:[String:Any]=["temperature":0.7,"maxOutputTokens":1536,"responseMimeType":"application/json"]
        if model.hasPrefix("gemini-2.5-flash"){config["thinkingConfig"]=["thinkingBudget":0]}
        else if model.hasPrefix("gemini-3.5-flash"){config["thinkingConfig"]=["thinkingLevel":"MINIMAL"]}
        let body:[String:Any]=["systemInstruction":["parts":[["text":instructions]]],"contents":contents,"generationConfig":config]
        var req=URLRequest(url:url,timeoutInterval:35);req.httpMethod="POST";req.setValue("application/json",forHTTPHeaderField:"Content-Type");req.setValue(key,forHTTPHeaderField:"x-goog-api-key");req.httpBody=try JSONSerialization.data(withJSONObject:body)
        let (data,response)=try await URLSession.shared.data(for:req);try Task.checkCancellation()
        guard let http=response as? HTTPURLResponse else{throw GeminiFailure(message:"Gemini 연결 실패")}
        guard (200..<300).contains(http.statusCode) else {let msg:String;switch http.statusCode{case 429:msg="Gemini 요청 한도에 도달했어요. 무료 한도를 확인하세요.";case 401,403:msg="Gemini API 키 또는 프로젝트 권한을 확인하세요.";case 404:msg="현재 모델을 사용할 수 없어요. AI Studio에서 모델 ID를 확인하세요.";case 503:msg="Gemini 서버가 혼잡해요. 잠시 후 직접 다시 시도하세요.";default:msg="Gemini 요청 실패 (HTTP \(http.statusCode))"};throw GeminiFailure(message:msg)}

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
    @State private var status=""
    @State private var testing=false
    var body:some View {VStack(alignment:.leading,spacing:12){Label("AI 회화 모델",systemImage:"sparkles").font(.headline);Picker("모델 엔진",selection:$engine){Text("Gemini").tag("gemini");Text("Apple AI").tag("apple")}.pickerStyle(.segmented)
        if engine=="gemini" {
            Text("Gemini에 회화 텍스트만 전송합니다. 음성 인식과 재생은 아이폰에서 처리합니다. 무료 프로젝트(결제 비활성화)를 사용하세요. 무료 서비스 데이터가 모델 개선에 사용될 수 있습니다.").font(.caption).foregroundStyle(.secondary)
            SecureField("Gemini API 키",text:$key).textInputAutocapitalization(.never).autocorrectionDisabled().padding(10).background(electric.opacity(0.06),in:RoundedRectangle(cornerRadius:12))
            TextField("모델 ID",text:$model).textInputAutocapitalization(.never).autocorrectionDisabled().font(.caption.monospaced()).padding(10).background(electric.opacity(0.06),in:RoundedRectangle(cornerRadius:12))
            HStack{Button("키 저장"){status=GeminiKey.save(key) ? "키 저장 완료":"키 저장 실패"};Spacer();Button(testing ? "확인 중…":"연결 테스트"){testing=true;Task{@MainActor in defer{testing=false};do{let result=try await GeminiClient.json(GeminiHint.self,model:model,instructions:"Return JSON only with spanish, korean, idea strings.",prompt:"Say hola and translate it into Korean.",key:GeminiKey.read());status=result.spanish.isEmpty ? "빈 응답":"연결 성공"}catch{status=error.localizedDescription}}}.disabled(testing || GeminiKey.read().isEmpty)}.font(.subheadline.bold())
            Link("API 키 만들기",destination:URL(string:"https://aistudio.google.com/apikey")!);Link("무료 사용 한도 확인",destination:URL(string:"https://aistudio.google.com/rate-limit")!)
            if !status.isEmpty{Text(status).font(.caption).foregroundStyle(.secondary)}
        }
    }.panel().onAppear{key=GeminiKey.read()}}
}
