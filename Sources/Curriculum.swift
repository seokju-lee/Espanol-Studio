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
    let id: String; let level: String; let title: String; let note: String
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
            make(i,w.spanish,w.korean,choices(w.korean,vocabulary.filter{$0.language == w.language}.map(\.korean)),w.reference ?? "\(w.spanish) — \(w.korean)",w.spanish,stableKey:w.key)
        }}
        var questions:[Question]=examples.enumerated().compactMap { i,e in
            let explanation=(e.reference.map{$0+"\n"} ?? "")+"\(e.spanish)\n\(e.meaningLabel)"
            let meanings=examples.filter{$0.language == e.language}.map(\.korean)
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
            if skill=="읽기",let answer=sc.readingOptions.first {questions.append(make(examples.filter{!($0.key?.hasPrefix("v15-") ?? false)}.count,"\(sc.spanish)\n\n\(sc.readingQuestion)",answer,sc.readingOptions,"\(sc.spanish)\n\(sc.korean)\n정답: \(answer)",sc.spanish))}
            if skill=="듣기",let answer=sc.listeningOptions.first {questions.append(make(examples.filter{!($0.key?.hasPrefix("v15-") ?? false)}.count,sc.listeningQuestion,answer,sc.listeningOptions,"\(sc.spanish)\n\(sc.korean)\n정답: \(answer)",sc.spanish))}
        }
        return questions
    }
}
struct CurriculumMark: Codable, Equatable { var attempts=0; var correct=false }
struct CurriculumProgress: Codable {
    var startUnitID: String; var unitID: String; var marks:[String:CurriculumMark]=[:]; var completed:[String]=[]; var placementStrength:[String:Double]=[:]
    init(start:String, strength:[String:Double]=[:]) { startUnitID=start;unitID=start;placementStrength=strength }
    mutating func record(_ q:Question,_ ok:Bool) {recordPractice(q,ok,unitID:unitID)}
    mutating func recordPractice(_ q:Question,_ ok:Bool,unitID:String) {guard let key=q.curriculumKey,key.hasPrefix(unitID+"/") else{return};var mark=marks[key] ?? CurriculumMark();mark.attempts+=1;mark.correct=ok;marks[key]=mark}
    func status(_ unit:CurriculumUnit,_ skill:String)->(seen:Int,correct:Int,total:Int) {
        let keys=unit.questions(skill).filter{skill != "문법" || ($0.wordTiles?.count ?? 0)>=2}.compactMap(\.curriculumKey);return (keys.filter{marks[$0] != nil}.count,keys.filter{marks[$0]?.correct == true}.count,keys.count)
    }
    func mastered(_ unit:CurriculumUnit,_ skill:String)->Bool { let s=status(unit,skill);return s.total>0 && s.correct==s.total }
    var finished:Bool {guard let i=curriculumUnits.firstIndex(where:{$0.id==unitID}) else{return false};return curriculumUnits.dropFirst(i).allSatisfy{completed.contains($0.id)}}
    func mastered(_ unit:CurriculumUnit)->Bool { skills.allSatisfy{mastered(unit,$0)} }
    mutating func refreshCompletion(_ unit:CurriculumUnit){if mastered(unit){if !completed.contains(unit.id){completed.append(unit.id)}}else{completed.removeAll{$0==unit.id}}}
    mutating func reconcileCompletion(_ units:[CurriculumUnit]){let known=Set(units.map(\.id));completed=completed.filter{!known.contains($0)};let marked=Set(marks.keys.compactMap{$0.split(separator:"/").first.map(String.init)});for u in units where marked.contains(u.id){refreshCompletion(u)};recommendNext(units)}
    mutating func recommendNext(_ units:[CurriculumUnit]){guard let start=units.firstIndex(where:{$0.id==startUnitID}) else{return};if let next=units.dropFirst(start).first(where:{!completed.contains($0.id)}){unitID=next.id}}
    // Different entry points use the same question IDs and mastery ledger.
    func recommendedSkill(_ unit:CurriculumUnit)->String? {
        skills.filter{!mastered(unit,$0) && status(unit,$0).total>0}.min {a,b in
            let x=status(unit,a),y=status(unit,b)
            let ar=Double(x.correct)/Double(max(1,x.total)),br=Double(y.correct)/Double(max(1,y.total))
            return ar==br ? (skills.firstIndex(of:a) ?? 0)<(skills.firstIndex(of:b) ?? 0):ar<br
        }
    }
    func lessonQuestions(_ unit:CurriculumUnit,skill:String?=nil,limit:Int=12)->[Question] {
        guard limit>0 else{return []}
        let selected=skill.map{[$0]} ?? skills
        let all=selected.map{unit.questions($0)}
        let pending=all.map{$0.filter{marks[$0.curriculumKey ?? ""]?.correct != true}}
        let groups=pending.allSatisfy{$0.isEmpty} ? all:pending
        var result:[Question]=[]
        for i in 0..<(groups.map(\.count).max() ?? 0) {for group in groups where group.indices.contains(i) {result.append(group[i]);if result.count==limit{return result}}}
        return result
    }
    func nextQuestions(_ unit:CurriculumUnit,_ skill:String,limit:Int=2)->[Question] {
        let pending=unit.questions(skill).filter{marks[$0.curriculumKey ?? ""]?.correct != true}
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
        guard let index=units.firstIndex(where:{$0.id==unitID}),mastered(units[index]) else{return false}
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
        if let url=Bundle.main.url(forResource:name,withExtension:"json"),let data=try? Data(contentsOf:url),let units=try? JSONDecoder().decode([CurriculumUnit].self,from:data),!units.isEmpty {return enrichCurriculum(units,words:curriculumResource("UnitVocabularyAdditions",as:[String:[CurriculumWord]].self) ?? [:],examples:curriculumResource("UnitExampleAdditions",as:[String:[CurriculumExample]].self) ?? [:])}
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
    guard q.level==unit.level,q.curriculumKey==nil else{return false}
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
