import Foundation

struct CurriculumWord: Codable, Hashable { let spanish: String; let korean: String }
struct CurriculumExample: Codable, Hashable { let spanish: String; let korean: String; let blank: String; let answer: String }
struct CurriculumUnit: Codable, Identifiable, Hashable {
    let id: String; let level: String; let title: String; let note: String
    let vocabulary: [CurriculumWord]; let examples: [CurriculumExample]
    var context: String { "\(level) · \(title). Teaching focus: \(note). Vocabulary: \(vocabulary.map(\.spanish).joined(separator:", ")). Model sentences: \(examples.map(\.spanish).joined(separator:" "))" }
    func questions(_ skill: String) -> [Question] {
        func choices(_ answer:String, _ pool:[String]) -> [String] {
            var result=[answer]
            for candidate in pool where !result.contains(where:{normalize($0)==normalize(candidate)}) { result.append(candidate) }
            return Array(result.prefix(4))
        }
        func make(_ index:Int,_ prompt:String,_ answer:String,_ options:[String],_ explanation:String,_ audio:String?=nil)->Question {
            Question(level:level,skill:skill,prompt:prompt,answer:answer,options:options,explanation:explanation,audio:audio,curriculumKey:"\(id)/\(skill)/\(index)")
        }
        if skill=="단어" {return vocabulary.enumerated().map { i,w in
            make(i,w.spanish,w.korean,choices(w.korean,vocabulary.map(\.korean)),"\(w.spanish) — \(w.korean)",w.spanish)
        }}
        return examples.enumerated().compactMap { i,e in
            let explanation="\(e.spanish)\n\(e.korean)"
            switch skill {
            case "문법": return make(i,"\(e.blank)\n\n\(e.korean)",e.answer,choices(e.answer,examples.map(\.answer)+["no","de","es","que"]),"\(note)\n\(explanation)",e.spanish)
            case "읽기": return make(i,e.spanish,e.korean,choices(e.korean,examples.map(\.korean)),explanation,e.spanish)
            case "듣기": return make(i,"음성을 듣고 뜻을 선택하세요.",e.korean,choices(e.korean,examples.map(\.korean)),explanation,e.spanish)
            case "쓰기": return make(i,"배운 표현으로 쓰세요.\n\(e.korean)",e.spanish,[],explanation,e.spanish)
            case "말하기": return make(i,e.spanish,e.spanish,[],explanation,e.spanish)
            default:return nil
            }
        }
    }
}
struct CurriculumMark: Codable, Equatable { var attempts=0; var correct=false }
struct CurriculumProgress: Codable {
    var startUnitID: String; var unitID: String; var marks:[String:CurriculumMark]=[:]; var completed:[String]=[]; var placementStrength:[String:Double]=[:]
    init(start:String, strength:[String:Double]=[:]) { startUnitID=start;unitID=start;placementStrength=strength }
    mutating func record(_ q:Question,_ ok:Bool) { guard !completed.contains(unitID),let key=q.curriculumKey,key.hasPrefix(unitID+"/") else{return};var mark=marks[key] ?? CurriculumMark();mark.attempts+=1;mark.correct=ok;marks[key]=mark }
    func status(_ unit:CurriculumUnit,_ skill:String)->(seen:Int,correct:Int,total:Int) {
        let keys=unit.questions(skill).compactMap(\.curriculumKey);return (keys.filter{marks[$0] != nil}.count,keys.filter{marks[$0]?.correct == true}.count,keys.count)
    }
    func mastered(_ unit:CurriculumUnit,_ skill:String)->Bool { let s=status(unit,skill);return s.total>0 && s.seen==s.total && s.correct*4>=s.total*3 }
    var finished:Bool { curriculumUnits.last.map{completed.contains($0.id)} ?? false }
    func mastered(_ unit:CurriculumUnit)->Bool { skills.allSatisfy{mastered(unit,$0)} }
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
        if units.indices.contains(index+1) {unitID=units[index+1].id}
        return true
    }
}
let curriculumUnits:[CurriculumUnit] = Bundle.main.url(forResource:"Curriculum",withExtension:"json").flatMap{try? Data(contentsOf:$0)}.flatMap{try? JSONDecoder().decode([CurriculumUnit].self,from:$0)} ?? []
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
    guard limit>0 else{return []}
    var selected:[Question]=[];var n=0;var ids=Set<String>()
    for q in indexedCurriculumBank[unit.level+"/"+skill] ?? [] where curriculumMatches(q,unit) {
        guard ids.insert(q.id).inserted else{continue};n+=1
        if selected.count<limit {selected.append(q)} else {let i=Int.random(in:0..<n);if i<limit{selected[i]=q}}
    }
    return selected.map{q in var x=q;x.options=q.options.shuffled();return x}
}
