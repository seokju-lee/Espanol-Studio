import Foundation

struct CurriculumWord: Codable, Hashable { let spanish: String; let korean: String; var language:String? = nil; var reference:String? = nil; var key:String? = nil
    var meaningLabel:String {language == "en" ? "영어 원뜻 · \(korean)" : korean}
}
struct CurriculumExample: Codable, Hashable { let spanish: String; let korean: String; let blank: String; let answer: String; var language:String? = nil; var reference:String? = nil; var key:String? = nil
    var meaningLabel:String {language == "en" ? "영어 번역 · \(korean)" : korean}
}
struct CurriculumScenario:Codable,Hashable {
    let spanish:String;let korean:String;let readingQuestion:String;let readingOptions:[String];let listeningQuestion:String;let listeningOptions:[String];let task:String
}
struct CurriculumUnit: Codable, Identifiable, Hashable {
    let id: String; let level: String; let title: String; var note: String
    var vocabulary: [CurriculumWord]; var examples: [CurriculumExample]; let stage:Int?;let scenario:CurriculumScenario?; var generated:Bool? = nil
    var stageLabel:String {"\(level).\(stage ?? 1)"}
    var context: String { "\(stageLabel) · \(title). Teaching focus: \(note). Vocabulary: \(vocabulary.prefix(12).map(\.spanish).joined(separator:", ")). Model sentences: \(examples.prefix(3).map(\.spanish).joined(separator:" "))" }
    func questions(_ skill: String) -> [Question] {
        func choices(_ answer:String, _ pool:[String]) -> [String] {
            var result=[answer]
            var seen=Set([normalize(answer)])
            for candidate in pool {
                if seen.insert(normalize(candidate)).inserted {result.append(candidate)}
                if result.count==4 {break}
            }
            return result
        }
        func make(_ index:Int,_ prompt:String,_ answer:String,_ options:[String],_ explanation:String,_ audio:String?=nil, stableKey:String?=nil)->Question {
            Question(level:level,skill:skill,prompt:prompt,answer:answer,options:options,explanation:explanation,audio:audio,curriculumKey:"\(id)/\(skill)/\(stableKey ?? String(index))")
        }
        if skill=="단어" {return vocabulary.enumerated().map { i,w in
            make(i,w.spanish,w.korean,choices(w.korean,(articleGlosses.contains(w.korean) ? articleGlosses : [])+vocabulary.map(\.korean)),w.reference ?? "\(w.spanish) — \(w.korean)",w.spanish,stableKey:w.key)
        }}
        var questions:[Question]=examples.enumerated().compactMap { i,e in
            let explanation=(e.reference.map{$0+"\n"} ?? "")+"\(e.spanish)\n\(e.meaningLabel)"
            let meanings=examples.map(\.korean)
            let alternatives=choices(e.korean,meanings)
            switch skill {
            case "문법":
                let tiles=e.spanish.split(whereSeparator: \.isWhitespace).map(String.init)
                var q=make(i,e.meaningLabel,e.spanish,[],generated == true ? explanation : "\(note)\n\(explanation)",e.spanish,stableKey:e.key)
                // One-word legacy examples retain their old exercise and key; the round selector excludes them from sentence ordering.
                if tiles.count>=2 {q.wordTiles=tiles;return q}
                return make(i,e.blank+"\n\n"+e.meaningLabel,e.answer,choices(e.answer,examples.map(\.answer)+["no","de","es","que"]),explanation,e.spanish,stableKey:e.key)
            case "읽기": return make(i,e.spanish,e.korean,alternatives.count >= 2 ? alternatives : choices(e.korean,examples.map(\.korean)),explanation,e.spanish,stableKey:e.key)
            case "듣기": return make(i,"음성을 듣고 뜻을 선택하세요.",e.korean,alternatives.count >= 2 ? alternatives : choices(e.korean,examples.map(\.korean)),explanation,e.spanish,stableKey:e.key)
            case "쓰기": return make(i,"배운 표현으로 쓰세요.\n\(e.meaningLabel)",e.spanish,[],explanation,e.spanish,stableKey:e.key)
            case "말하기": return make(i,e.spanish,e.spanish,[],explanation,e.spanish,stableKey:e.key)
            default:return nil
            }
        }
        if let sc=scenario {
            if skill=="읽기",let answer=sc.readingOptions.first {questions.append(make(examples.filter{!($0.key?.hasPrefix("v15-") ?? false) && !($0.key?.hasPrefix("v17-") ?? false)}.count,"\(sc.spanish)\n\n\(sc.readingQuestion)",answer,sc.readingOptions,"\(sc.spanish)\n\(sc.korean)\n정답: \(answer)",sc.spanish))}
            if skill=="듣기",let answer=sc.listeningOptions.first {questions.append(make(examples.filter{!($0.key?.hasPrefix("v15-") ?? false) && !($0.key?.hasPrefix("v17-") ?? false)}.count,sc.listeningQuestion,answer,sc.listeningOptions,"\(sc.spanish)\n\(sc.korean)\n정답: \(answer)",sc.spanish))}
        }
        return questions
    }
}
struct CurriculumMark: Codable, Equatable {
    var attempts=0; var correct=false
    // Optional for backward-compatible decoding. Legacy correctness is exposure, not retention evidence.
    var learned:Bool? = nil
    var confirmations:Int? = nil
    var lastConfirmation:Date? = nil
    var hasLearned:Bool {learned ?? correct}
    var isMastered:Bool {(confirmations ?? 0)>=3 && correct}
    var nextCheck:Date? {
        guard let last=lastConfirmation,let n=confirmations,n>0 else{return nil}
        let days=[1,3,7,14,30,60][min(n-1,5)]
        return last.addingTimeInterval(Double(days)*86400)
    }
    mutating func migrateEvidence(){if confirmations==nil{learned=hasLearned;confirmations=0;lastConfirmation=nil;correct=false}}
    mutating func invalidateEvidence(){migrateEvidence();confirmations=0;lastConfirmation=nil;correct=false}
    mutating func submit(_ ok:Bool,independent:Bool,now:Date){
        migrateEvidence();attempts+=1
        guard ok && independent else{invalidateEvidence();return}
        learned=true
        // Early reviews never count as additional confirmations or postpone the next check.
        if let next=nextCheck,now<next{return}
        confirmations=min(6,(confirmations ?? 0)+1);lastConfirmation=now;correct=(confirmations ?? 0)>=3
    }
}
struct CurriculumProgress: Codable {
    var startUnitID: String; var unitID: String; var marks:[String:CurriculumMark]=[:]; var completed:[String]=[]; var placementStrength:[String:Double]=[:]
    init(start:String, strength:[String:Double]=[:]) { startUnitID=start;unitID=start;placementStrength=strength }
    mutating func record(_ q:Question,_ ok:Bool,now:Date=Date()) {recordPractice(q,ok,unitID:unitID,now:now)}
    mutating func recordPractice(_ q:Question,_ ok:Bool,unitID:String,independent:Bool=true,now:Date=Date()) {guard let key=q.curriculumKey,key.hasPrefix(unitID+"/") else{return};var mark=marks[key] ?? CurriculumMark();mark.submit(ok,independent:independent,now:now);marks[key]=mark}
    func status(_ unit:CurriculumUnit,_ skill:String)->(seen:Int,correct:Int,total:Int) {
        return masteryStatus(units:[unit],selectedSkills:[skill])
    }
    // The denominator is the set of eligible curriculum IDs, never submissions.
    // The stage includes every available unit with the same CEFR sublevel.
    func masteryStatus(units:[CurriculumUnit],selectedSkills:[String]=skills)->(seen:Int,correct:Int,total:Int) {
        let keys=Set(units.flatMap{u in selectedSkills.flatMap{skill in u.questions(skill).filter(roundEligible).compactMap(\.curriculumKey)}})
        return (keys.filter{marks[$0] != nil}.count,keys.filter{marks[$0]?.isMastered == true}.count,keys.count)
    }
    func stageStatus(_ stageLabel:String,skill:String?=nil,units:[CurriculumUnit])->(seen:Int,correct:Int,total:Int) {
        masteryStatus(units:units.filter{$0.stageLabel==stageLabel},selectedSkills:skill.map{[$0]} ?? skills)
    }
    func learnedStatus(units:[CurriculumUnit],selectedSkills:[String]=skills)->(learned:Int,total:Int) {
        let keys=Set(units.flatMap{u in selectedSkills.flatMap{skill in u.questions(skill).filter(roundEligible).compactMap(\.curriculumKey)}})
        return (keys.filter{marks[$0]?.hasLearned == true}.count,keys.count)
    }
    func learningComplete(_ unit:CurriculumUnit)->Bool {skills.allSatisfy{skill in let s=learnedStatus(units:[unit],selectedSkills:[skill]);return s.total>0 && s.learned==s.total}}
    func mastered(_ unit:CurriculumUnit,_ skill:String)->Bool { let s=status(unit,skill);return s.total>0 && s.correct==s.total }
    var finished:Bool {guard let i=curriculumUnits.firstIndex(where:{$0.id==unitID}) else{return false};return curriculumUnits.dropFirst(i).allSatisfy{completed.contains($0.id)}}
    func mastered(_ unit:CurriculumUnit)->Bool {skills.allSatisfy{mastered(unit,$0)}}
    mutating func refreshCompletion(_ unit:CurriculumUnit){if learningComplete(unit){if !completed.contains(unit.id){completed.append(unit.id)}}else{completed.removeAll{$0==unit.id}}}
    mutating func reconcileCompletion(_ units:[CurriculumUnit]){let known=Set(units.map(\.id));completed=completed.filter{!known.contains($0)};let marked=Set(marks.keys.compactMap{$0.split(separator:"/").first.map(String.init)});for u in units where marked.contains(u.id){refreshCompletion(u)};recommendNext(units)}
    mutating func recommendNext(_ units:[CurriculumUnit]){guard let start=units.firstIndex(where:{$0.id==startUnitID}) else{return};if let next=units.dropFirst(start).first(where:{!completed.contains($0.id)}){unitID=next.id}}
    // Different entry points use the same question IDs and mastery ledger.
    func recommendedSkill(_ unit:CurriculumUnit)->String? {
        skills.filter{let s=learnedStatus(units:[unit],selectedSkills:[$0]);return s.learned<s.total}.min {a,b in
            let x=learnedStatus(units:[unit],selectedSkills:[a]),y=learnedStatus(units:[unit],selectedSkills:[b])
            let ar=Double(x.learned)/Double(max(1,x.total)),br=Double(y.learned)/Double(max(1,y.total))
            return ar==br ? (skills.firstIndex(of:a) ?? 0)<(skills.firstIndex(of:b) ?? 0):ar<br
        }
    }
    func lessonQuestions(_ unit:CurriculumUnit,skill:String?=nil,limit:Int=12)->[Question] {
        guard limit>0 else{return []}
        let selected=skill.map{[$0]} ?? skills
        let all=selected.map{unit.questions($0)}
        let pending=all.map{$0.filter{marks[$0.curriculumKey ?? ""]?.hasLearned != true}}
        let groups=pending.allSatisfy{$0.isEmpty} ? all:pending
        var result:[Question]=[]
        for i in 0..<(groups.map(\.count).max() ?? 0) {for group in groups where group.indices.contains(i) {result.append(group[i]);if result.count==limit{return result}}}
        return result
    }
    func nextQuestions(_ unit:CurriculumUnit,_ skill:String,limit:Int=2)->[Question] {
        let pending=unit.questions(skill).filter{marks[$0.curriculumKey ?? ""]?.hasLearned != true}
        let sorted=pending.sorted { a,b in
            let am=marks[a.curriculumKey ?? ""],bm=marks[b.curriculumKey ?? ""]
            if (am == nil) != (bm == nil) {return am == nil}
            return (am?.attempts ?? 0)<(bm?.attempts ?? 0)
        }
        return Array((sorted.isEmpty ? unit.questions(skill).shuffled():sorted).prefix(limit)).map{q in var x=q;x.options=q.options.shuffled();return x}
    }
    func priority(_ unit:CurriculumUnit,_ skill:String)->Double {
        let s=status(unit,skill)
        if s.seen==0 { return placementStrength[skill] ?? 0.5 }
        return Double(s.correct)/Double(max(1,s.seen))
    }
    mutating func advanceIfReady(_ units:[CurriculumUnit])->Bool {
        guard let index=units.firstIndex(where:{$0.id==unitID}),learningComplete(units[index]) else{return false}
        if !completed.contains(unitID) {completed.append(unitID)}
        if let next=units.dropFirst(index+1).first(where:{!completed.contains($0.id)}) {unitID=next.id}
        return true
    }
}
// Append original, topic-specific material without changing existing corpus keys or cache.
func enrichCurriculum(_ units:[CurriculumUnit],words:[String:[CurriculumWord]],examples:[String:[CurriculumExample]])->[CurriculumUnit] {
    units.map { original in
        var u=original
        var wordKeys=Set(u.vocabulary.map{$0.spanish.precomposedStringWithCanonicalMapping.lowercased()})
        var exampleKeys=Set(u.examples.map{$0.spanish.precomposedStringWithCanonicalMapping.lowercased()})
        for w in words[u.id] ?? [] where wordKeys.insert(w.spanish.precomposedStringWithCanonicalMapping.lowercased()).inserted {u.vocabulary.append(w)}
        for e in examples[u.id] ?? [] where exampleKeys.insert(e.spanish.precomposedStringWithCanonicalMapping.lowercased()).inserted {u.examples.append(e)}
        return u
    }
}
private func curriculumResource<T:Decodable>(_ name:String,as type:T.Type)->T? {
    guard let url=Bundle.main.url(forResource:name,withExtension:"json"),let data=try? Data(contentsOf:url) else{return nil}
    return try? JSONDecoder().decode(type,from:data)
}
let curriculumUnits:[CurriculumUnit] = {
    for name in ["CurriculumExpanded","Curriculum"] {
        if let url=Bundle.main.url(forResource:name,withExtension:"json"),let data=try? Data(contentsOf:url),let units=try? JSONDecoder().decode([CurriculumUnit].self,from:data),!units.isEmpty {return koreanCurriculum(enrichCurriculum(units,words:curriculumResource("UnitVocabularyAdditions",as:[String:[CurriculumWord]].self) ?? [:],examples:curriculumResource("UnitExampleAdditions",as:[String:[CurriculumExample]].self) ?? [:]))}
    }
    return []
}()
func curriculumStart(_ level:String)->CurriculumUnit? { curriculumUnits.first{$0.level==level} ?? curriculumUnits.first }
extension Progress {
    var currentUnit:CurriculumUnit? { guard placed else{return nil}; return curriculumUnits.first{$0.id==curriculum?.unitID} ?? curriculumStart(level) }
    var currentPlan:CurriculumProgress? { guard let unit=currentUnit else{return nil};return curriculum ?? CurriculumProgress(start:unit.id) }
}
// The original corpus uses heuristic CEFR tags. Match exact words/phrases, not
// substring hits; unverified corpus items never determine curriculum mastery.
func spanishTokens(_ s:String)->[String] { s.lowercased().precomposedStringWithCanonicalMapping.components(separatedBy:CharacterSet.letters.inverted).filter{!$0.isEmpty} }
func containsPhrase(_ phrase:[String],in tokens:[String])->Bool {
    guard !phrase.isEmpty,tokens.count>=phrase.count else{return false}
    return (0...(tokens.count-phrase.count)).contains{Array(tokens[$0..<($0+phrase.count)])==phrase}
}
func curriculumMatches(_ q:Question,_ unit:CurriculumUnit)->Bool {
    guard q.isKoreanStudyReady,q.level==unit.level,q.curriculumKey==nil else{return false}
    let words=unit.vocabulary.map{spanishTokens($0.spanish)}
    if q.skill=="단어" {return words.contains(spanishTokens(q.prompt)) && (!levels.prefix(2).contains(unit.level) || !q.needsKoreanTranslation)}
    if q.skill=="문법" {
        let paradigm:[String:String]=["a1-05":"현재 직설법","a2-01":"단순과거","a2-02":"불완료과거","b1-02":"현재 접속법","b2-01":"조건법"]
        guard let form=paradigm[unit.id],q.prompt.contains(" · \(form) · ") else{return false}
        return words.contains(spanishTokens(q.prompt.components(separatedBy:" · ").first ?? ""))
    }
    guard let sentence=q.answerAudio else{return false}
    if levels.prefix(2).contains(unit.level),q.needsKoreanTranslation{return false}
    let tokens=spanishTokens(sentence)
    let maxWords:[String:Int]=["A1":6,"A2":10,"B1":16,"B2":22,"C1":30,"C2":42]
    guard tokens.count <= (maxWords[unit.level] ?? 10),tokens.count>=2 else{return false}
    let examples=unit.examples.map{spanishTokens($0.spanish)}
    if examples.contains(tokens){return false} // authored core already covers these
    return words.contains{containsPhrase($0,in:tokens)}
}
private let indexedCurriculumBank = Dictionary(grouping:bank,by:{$0.level+"/"+$0.skill})
func supplementalQuestions(_ unit:CurriculumUnit,_ skill:String,limit:Int=1)->[Question] {
    // Reservoir sampling avoids shuffling the entire large corpus each session.
    guard limit>0,unit.generated != true else{return []}
    var selected:[Question]=[];var n=0;var ids=Set<String>()
    for q in indexedCurriculumBank[unit.level+"/"+skill] ?? [] where curriculumMatches(q,unit) {
        guard ids.insert(q.id).inserted else{continue};n+=1
        if selected.count<limit {selected.append(q)} else {let i=Int.random(in:0..<n);if i<limit{selected[i]=q}}
    }
    return selected.map{q in var x=q;x.options=q.options.shuffled();return x}
}

// Korean is the teaching language. Digits alone are valid number glosses.
// Source attribution is metadata, not a learner-facing translation.
func hasKoreanMeaning(_ text:String)->Bool {
    let s=text.trimmingCharacters(in:.whitespacesAndNewlines)
    return s.unicodeScalars.contains{(0xAC00...0xD7A3).contains($0.value)} || (s.contains(where: \.isNumber) && s.allSatisfy{$0.isNumber || $0=="," || $0=="." || $0=="-"})
}
extension Question {
    var isKoreanStudyReady:Bool {
        guard !needsKoreanTranslation,!prompt.hasPrefix("영어 →"),!prompt.hasPrefix("영어 원뜻"),!prompt.hasPrefix("영어 번역") else{return false}
        switch skill {
        case "단어","읽기":return hasKoreanMeaning(answer) && options.allSatisfy(hasKoreanMeaning)
        case "듣기":return options.isEmpty ? hasKoreanMeaning(learningExplanation) : hasKoreanMeaning(answer) && options.allSatisfy(hasKoreanMeaning)
        case "쓰기":return hasKoreanMeaning(displayPrompt)
        case "문법":return hasKoreanMeaning(learningExplanation) || hasKoreanMeaning(displayPrompt)
        case "말하기":return hasKoreanMeaning(learningExplanation)
        default:return false
        }
    }
}

// New, independently authored learner-friendly Korean definitions. For isolated
// function words teach one common usage; do not expose obscure dictionary senses.
let basicKoreanGlosses:[String:String] = [
    "la":"여성 단수 정관사", "el":"남성 단수 정관사", "las":"여성 복수 정관사", "los":"남성 복수 정관사", "un":"남성 단수 부정관사", "una":"여성 단수 부정관사", "unos":"남성 복수 부정관사", "unas":"여성 복수 부정관사", "lo":"중성 정관사", "al":"a와 el의 결합형", "del":"de와 el의 결합형", "y":"그리고", "o":"또는", "pero":"하지만", "porque":"왜냐하면", "si":"만약", "sí":"네, 그렇습니다", "no":"아니요", "ni":"~도 아니다", "aunque":"비록 ~일지라도", "que":"~라는 것 (접속사)", "qué":"무엇", "quién":"누구", "quiénes":"누구들", "cuándo":"언제", "dónde":"어디", "cómo":"어떻게", "cuánto":"얼마나", "cuál":"어느 것", "de":"~의, ~에서", "a":"~에게, ~로", "en":"~에, ~안에서", "con":"~와 함께", "sin":"~없이", "por":"~때문에, ~을 통해", "para":"~을 위해", "sobre":"~위에, ~에 관하여", "entre":"~사이에", "desde":"~부터", "hasta":"~까지", "hacia":"~쪽으로", "contra":"~에 반대하여", "según":"~에 따르면", "tras":"~뒤에", "durante":"~동안", "ante":"~앞에서", "yo":"나", "tú":"너", "él":"그", "ella":"그녀", "usted":"당신 (존칭)", "nosotros":"우리 (남성 또는 혼성)", "nosotras":"우리 (여성)", "vosotros":"너희 (남성 또는 혼성)", "vosotras":"너희 (여성)", "ellos":"그들", "ellas":"그녀들", "ustedes":"여러분", "mi":"나의", "tu":"너의", "su":"그의, 그녀의, 당신의", "nuestro":"우리의", "vuestro":"너희의", "este":"이것, 이 ~ (남성)", "esta":"이 ~ (여성)", "ese":"그것, 그 ~ (남성)", "esa":"그 ~ (여성)", "aquel":"저것, 저 ~ (남성)", "aquella":"저 ~ (여성)", "esto":"이것 (중성)", "eso":"그것 (중성)", "aquello":"저것 (중성)", "aquí":"여기", "ahí":"거기", "allí":"저기", "hoy":"오늘", "ayer":"어제", "mañana":"내일", "ahora":"지금", "luego":"나중에", "antes":"이전에", "después":"이후에", "siempre":"항상", "nunca":"결코 ~않다", "jamás":"절대로 ~않다", "también":"또한", "tampoco":"~도 역시 아니다", "muy":"매우", "más":"더 많이", "menos":"더 적게", "mucho":"많이", "poco":"조금", "todo":"모든 것", "nada":"아무것도", "algo":"무언가", "alguien":"누군가", "nadie":"아무도", "otro":"다른 것", "mismo":"같은", "cada":"각각의", "alguno":"어떤 것", "ninguno":"아무것도 없는", "bien":"잘", "mal":"잘못, 나쁘게", "casi":"거의", "solo":"혼자, 오직", "ya":"이미", "aún":"아직", "todavía":"아직도", "pronto":"곧", "tarde":"늦게", "despacio":"천천히", "juntos":"함께", "dentro":"안쪽에", "fuera":"바깥에", "cerca":"가까이", "lejos":"멀리", "arriba":"위에", "abajo":"아래에", "ser":"~이다 (본질·신분)", "estar":"~에 있다, ~한 상태이다", "haber":"있다 (존재·완료 조동사)", "tener":"가지다", "hacer":"하다, 만들다", "ir":"가다", "venir":"오다", "decir":"말하다", "poder":"~할 수 있다", "querer":"원하다", "saber":"알다 (정보·방법)", "conocer":"알다 (사람·장소)", "ver":"보다", "dar":"주다", "poner":"놓다", "salir":"나가다", "entrar":"들어가다", "llevar":"가지고 가다", "traer":"가져오다", "dejar":"놓아두다", "pasar":"지나가다", "quedar":"남다, 약속하다", "parecer":"~처럼 보이다", "seguir":"따라가다, 계속하다", "volver":"돌아오다", "encontrar":"찾아내다", "creer":"믿다", "pensar":"생각하다", "sentir":"느끼다", "pedir":"요청하다", "mirar":"바라보다", "llamar":"부르다, 전화하다", "vivir":"살다", "trabajar":"일하다", "aprender":"배우다", "estudiar":"공부하다", "hablar":"말하다", "escuchar":"듣다", "leer":"읽다", "escribir":"쓰다", "comer":"먹다", "beber":"마시다", "dormir":"자다", "abrir":"열다", "cerrar":"닫다", "empezar":"시작하다", "terminar":"끝내다", "comprar":"사다", "vender":"팔다", "ayudar":"돕다", "buscar":"찾다", "esperar":"기다리다, 바라다", "necesitar":"필요로 하다", "gustar":"마음에 들다", "entender":"이해하다", "preguntar":"질문하다", "responder":"대답하다", "caminar":"걷다", "correr":"달리다", "jugar":"놀다", "viajar":"여행하다", "cocinar":"요리하다", "pagar":"지불하다", "usar":"사용하다", "llegar":"도착하다", "tomar":"취하다, 마시다", "recibir":"받다", "enviar":"보내다", "subir":"올라가다", "bajar":"내려가다", "cambiar":"바꾸다", "recordar":"기억하다", "olvidar":"잊다"
]
let articleGlosses = ["la","el","las","los","un","una","unos","unas","lo"].compactMap{basicKoreanGlosses[$0]}
func glossKey(_ s:String)->String {s.precomposedStringWithCanonicalMapping.lowercased().trimmingCharacters(in:.whitespacesAndNewlines)}

// Keep the original IDs, including positional legacy IDs, when filtering rows.
// English dictionary definitions are never used as translations.
func koreanCurriculum(_ units:[CurriculumUnit])->[CurriculumUnit] {
    var meanings:[String:Set<String>]=[:],sentences:[String:Set<String>]=[:]
    for u in units where u.generated != true {
        for w in u.vocabulary where w.language != "en" && hasKoreanMeaning(w.korean) {meanings[glossKey(w.spanish),default:[]].insert(w.korean)}
        for e in u.examples where e.language != "en" && hasKoreanMeaning(e.korean) {sentences[glossKey(e.spanish),default:[]].insert(e.korean)}
    }
    return units.compactMap { original in
        var u=original
        u.vocabulary=original.vocabulary.enumerated().compactMap { i,w in
            let k=glossKey(w.spanish)
            if w.language != "en",hasKoreanMeaning(w.korean) {return w}
            let authored=basicKoreanGlosses[k] ?? meanings[k].flatMap{$0.count==1 ? $0.first:nil}
            guard let ko=authored else{return nil}
            return CurriculumWord(spanish:w.spanish,korean:ko,language:"ko",reference:w.reference,key:w.key ?? String(i))
        }
        u.examples=original.examples.enumerated().compactMap { i,e in
            if e.language != "en",hasKoreanMeaning(e.korean) {return e}
            guard let match=sentences[glossKey(e.spanish)],match.count==1,let ko=match.first else{return nil}
            return CurriculumExample(spanish:e.spanish,korean:ko,blank:e.blank,answer:e.answer,language:"ko",reference:e.reference?.replacingOccurrences(of:"영어 번역",with:"한국어 자체 번역"),key:e.key ?? String(i))
        }
        // Only ready units enter the sequential mastery path. Raw licensed data
        // and original marks are retained for future localization releases.
        if u.generated==true {
            guard Set(u.vocabulary.map{normalize($0.korean)}).count>=4,Set(u.examples.filter{$0.spanish.split(whereSeparator:\.isWhitespace).count>=2}.map{normalize($0.korean)}).count>=4 else{return nil}
            u.note="한국어 뜻이 확보된 어휘와 예문을 연습합니다. 외부 자료의 난이도는 추정치이며 단원 주제와 직접 관련되지 않을 수 있습니다."
        }
        return u
    }
}
func localizedStudyQuestion(_ q:Question,units:[CurriculumUnit])->Question? {
    // Replace old saved external items with current canonical questions even
    // if the stored snapshot used English choices or an obsolete grammar form.
    if let raw=q.curriculumKey,let id=q.id.split(separator:"/").first.map(String.init),raw != "",!raw.hasPrefix("placement/") {
        guard let u=units.first(where:{$0.id==id}),var canonical=u.questions(q.skill).first(where:{$0.id==q.id}),canonical.isKoreanStudyReady else{return nil}
        if raw.hasPrefix("wordbook/"){canonical.curriculumKey=raw};return canonical
    }
    return q.isKoreanStudyReady ? q:nil
}
extension Progress {
    mutating func reconcileKoreanContent(units:[CurriculumUnit]=curriculumUnits) {
        guard !units.isEmpty else{return}
        // Don't lose XP, marks, or untranslated review/favorite payloads.
        if let checkpoint=quiz,!checkpoint.completed,checkpoint.session.questions.contains(where:{q in
            if !q.isKoreanStudyReady{return true}
            if let k=q.curriculumKey,!k.hasPrefix("placement/"){return localizedStudyQuestion(q,units:units)==nil};return false
        }) {preservePending(checkpoint);quiz=nil;quizOpen=false}
        var active:[Review]=[],deferred:[Review]=[];var seen=Set<String>()
        for var r in reviews+(deferredLanguageReviews ?? []) where seen.insert(r.id).inserted {
            if let q=localizedStudyQuestion(r.question,units:units){r.question=q;active.append(r)}else{deferred.append(r)}
        }
        reviews=active.sorted{$0.due<$1.due};deferredLanguageReviews=deferred.isEmpty ? nil:deferred
        var favorites:[String:Question]=[:],hidden:[String:Question]=[:]
        for q in Array((questionFavorites ?? [:]).values)+Array((deferredLanguageFavorites ?? [:]).values) {
            if let x=localizedStudyQuestion(q,units:units){favorites[x.id]=x}else{hidden[q.id]=q}
        }
        questionFavorites=favorites;deferredLanguageFavorites=hidden.isEmpty ? nil:hidden
        if var plan=curriculum {
            if !units.contains(where:{$0.id==plan.startUnitID}) {plan.startUnitID=units.first(where:{$0.level==level})?.id ?? units[0].id}
            if !units.contains(where:{$0.id==plan.unitID}) {plan.unitID=units.first(where:{$0.level==level && !plan.completed.contains($0.id)})?.id ?? plan.startUnitID}
            curriculum=plan
            reconcileMasteryEvidence(units:units)
            plan=curriculum ?? plan;plan.reconcileCompletion(units);curriculum=plan
            if let u=units.first(where:{$0.id==plan.unitID}) {level=u.level}
            if let selected=selectedUnitID,!units.contains(where:{$0.id==selected}){selectedUnitID=plan.unitID}
        }
    }
}

// The same evidence ledger drives every curriculum route, including wordbook and old-unit review.
extension Progress {
    @discardableResult mutating func recordCurriculumReview(_ q:Question,ok:Bool,independent:Bool,assisted:Bool,units:[CurriculumUnit]=curriculumUnits,now:Date=Date())->Bool {
        guard q.curriculumKey != nil,let unitID=q.id.split(separator:"/").first.map(String.init),let u=units.first(where:{$0.id==unitID}),var canonical=u.questions(q.skill).first(where:{$0.id==q.id}),roundEligible(canonical) else{return false}
        guard var plan=curriculum ?? (placed ? CurriculumProgress(start:units.first(where:{$0.level==level})?.id ?? u.id):nil) else{return false}
        canonical.curriculumKey=q.id
        plan.recordPractice(canonical,ok,unitID:unitID,independent:independent && !assisted,now:now);plan.refreshCompletion(u);curriculum=plan
        guard let mark=plan.marks[q.id] else{return false}
        let index=reviews.firstIndex(where:{$0.id==q.id})
        var r=index.map{reviews[$0]} ?? Review(question:canonical,misses:0)
        r.question=canonical;r.streak=mark.confirmations ?? 0;r.due=mark.nextCheck ?? now
        if !ok{r.misses+=1;r.requiresIndependent=true}
        else if assisted{r.hinted=true;r.requiresIndependent=true}
        else if independent{r.requiresIndependent=false}
        if let index{reviews[index]=r}else{reviews.append(r)}
        var seen=seenStudyIDs ?? [];seen.insert(q.id);seenStudyIDs=seen
        return true
    }
    // Old attempt counters and same-day streaks cannot prove delayed recall. Keep exposure,
    // XP and history, but require fresh confirmation. Seed even legacy items without a Review.
    mutating func reconcileMasteryEvidence(units:[CurriculumUnit],now:Date=Date()) {
        guard var plan=curriculum else{return}
        let oldKeys=Set(plan.marks.filter{$0.value.confirmations==nil}.keys)
        let markedUnits=Set(oldKeys.compactMap{$0.split(separator:"/").first.map(String.init)})
        var byID=Dictionary(reviews.enumerated().map{($0.element.id,$0.offset)},uniquingKeysWith:{a,_ in a})
        for u in units where markedUnits.contains(u.id) {
            for q in skills.flatMap({u.questions($0)}).filter(roundEligible) where oldKeys.contains(q.id) {
                plan.marks[q.id]?.migrateEvidence()
                if let i=byID[q.id] {reviews[i].question=q;reviews[i].streak=0;reviews[i].due=now}
                else{byID[q.id]=reviews.count;reviews.append(Review(question:q,due:now,streak:0,misses:0))}
            }
        }
        curriculum=plan
    }
}
