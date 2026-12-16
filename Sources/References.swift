import SwiftUI

extension Question {
    var displayPrompt: String {
        if prompt.hasPrefix("받아쓰기 · #") { return "음성을 듣고 받아쓰세요." }
        if prompt.hasPrefix("한국어 → 스페인어 · #") || prompt.hasPrefix("영어 → 스페인어 · #") { return prompt.components(separatedBy:"\n").dropFirst().joined(separator:"\n") }
        return prompt
    }
    var learningExplanation: String {
        if explanation.hasPrefix("Tatoeba #"), let newline=explanation.firstIndex(of:"\n") {return String(explanation[explanation.index(after:newline)...])}
        if explanation.contains("Wiktionary / Wiktextract") {return "\(prompt) — \(answer)"}
        return explanation
    }
    var feedbackExplanation:String {
        if wordTiles != nil,hasKoreanMeaning(displayPrompt) {return displayPrompt}
        if skill=="쓰기",hasKoreanMeaning(displayPrompt) {
            let meaning=displayPrompt.replacingOccurrences(of:"배운 표현으로 쓰세요.\n",with:"")
            return meaning
        }
        if (skill=="읽기" || skill=="듣기" || skill=="단어"),hasKoreanMeaning(answer) {
            let detail=learningExplanation.trimmingCharacters(in:.whitespacesAndNewlines)
            return detail.isEmpty || detail==answer ? answer : detail
        }
        let detail=learningExplanation.trimmingCharacters(in:.whitespacesAndNewlines)
        return detail.isEmpty ? "이 문항에는 별도 해설이 등록되어 있지 않아요." : detail
    }
    var sourceReference: String? {
        if explanation.hasPrefix("Tatoeba #") {return explanation.components(separatedBy:"\n").first}
        if explanation.contains("Wiktionary / Wiktextract") {return explanation}
        return nil
    }
    var needsKoreanTranslation:Bool { (explanation.contains("Wiktionary / Wiktextract") && !hasKoreanMeaning(answer)) || (explanation.hasPrefix("Tatoeba #") && (sourceReference?.hasSuffix("영어 번역") ?? false)) }
    var sourceURL:URL? {
        if explanation.hasPrefix("Tatoeba #") {
            let tail=explanation.dropFirst("Tatoeba #".count);let id=tail.prefix(while:{$0.isNumber})
            if !id.isEmpty {return URL(string:"https://tatoeba.org/en/sentences/show/\(id)")}
        }
        if explanation.contains("Wiktionary / Wiktextract") {return URL(string:"https://en.wiktionary.org/wiki/"+(prompt.addingPercentEncoding(withAllowedCharacters:.urlPathAllowed) ?? prompt))}
        return nil
    }
    // Only speak actual Spanish, not translations or license notices.
    var answerAudio: String? {
        if let audio, !audio.isEmpty {return audio}
        switch skill {
        case "단어", "읽기": return prompt
        case "문법": return prompt.contains("___") ? prompt.replacingOccurrences(of:"___",with:answer) : answer
        case "쓰기", "말하기": return answer
        default: return nil
        }
    }
    var questionAudio: String? {
        // Do not reveal the answer to a grammar or writing question.
        if skill == "쓰기" || skill == "문법" {return nil}
        return audio ?? ((skill == "단어" || skill == "읽기") ? prompt : nil)
    }
}
struct SoundPreferences:View {
    @AppStorage("espanol.effects") private var effects=true
    @AppStorage("espanol.autoPronounce") private var autoPronounce=true
    @AppStorage("espanol.autoVocabulary") private var autoVocabulary=true
    var body:some View { VStack(alignment:.leading,spacing:14){Text("음성 및 효과").font(.headline);Toggle("버튼 및 정답 효과음",isOn:$effects);Toggle("단어가 나오면 자동 발음",isOn:$autoVocabulary);Toggle("채점 후 발음 자동 재생",isOn:$autoPronounce);Text("음성 및 효과음은 무음 모드와 별개로 미디어 음량을 따릅니다.").font(.caption).foregroundStyle(.secondary)}.panel() }
}
struct CreditsControls: View {
    @State private var showing=false
    var body:some View {Button{showing=true}label:{HStack{Text("References & licenses");Spacer();Image(systemName:"chevron.right")}.panel()}.sheet(isPresented:$showing){NavigationStack{ScrollView{VStack(alignment:.leading,spacing:18){Text("References & licenses").font(.largeTitle.bold());Text("문제별 출처는 채점 결과의 출처 및 라이선스 항목에서 확인할 수 있습니다.");Text("커리큘럼 설계 참고 자료").font(.headline);Text("공식 CEFR A1–C2를 앱 내부에서 세분화했습니다. 참고 교육과정의 주제·학습 목표를 검토해 자체 예문과 문제를 작성했으며, 공식 인증 과정은 아닙니다.");Link("Instituto Cervantes · Plan curricular",destination:URL(string:"https://cvc.cervantes.es/ensenanza/biblioteca_ele/plan_curricular/indice.htm")!);Link("Open University · OpenLearn",destination:URL(string:"https://www.open.edu/openlearn/education-development/university-ready/free-online-spanish-courses")!);Link("UT Austin · Spanish OER",destination:URL(string:"https://coerll.utexas.edu/coerll/materials/language/spanish/")!);Text("Tatoeba").font(.headline);Text("Example sentences and translations by Tatoeba contributors. CC BY 2.0 FR; contributor names and sentence identifiers are preserved in individual exercises and CorpusCredits.json.");Link("Tatoeba",destination:URL(string:"https://tatoeba.org/")!);Link("CC BY 2.0 FR",destination:URL(string:"https://creativecommons.org/licenses/by/2.0/fr/")!);Text("Wiktionary / Wiktextract").font(.headline);Text("Dictionary definitions from English Wiktionary via Kaikki/Wiktextract. CC BY-SA 4.0; individual source URLs are available in exercises. Converted into multiple-choice questions.");Link("Wiktionary",destination:URL(string:"https://en.wiktionary.org/")!);Link("Kaikki",destination:URL(string:"https://kaikki.org/dictionary/Spanish/")!);Link("CC BY-SA 4.0",destination:URL(string:"https://creativecommons.org/licenses/by-sa/4.0/")!);Text("Difficulty labels are estimated, not certified CEFR classifications. AI translations may contain errors.").font(.caption)}.padding(24)}.toolbar{ToolbarItem(placement:.cancellationAction){Button("닫기"){showing=false}}}}} }
}
