import Foundation

// A short screening test, not a validated CEFR certification. Every block
// covers all six skills. A1 failure stops early; stronger learners branch up.
func placementBlock(_ level:String)->[Question] {
    skills.compactMap { skill in
        let pool=starterBank.filter{$0.level==level && $0.skill==skill}
        guard var q=pool.randomElement() else{return nil}
        q.options.shuffle();q.curriculumKey="placement/v7/\(level)/\(skill)";return q
    }
}
func placementNext(_ tested:[String],scores:[String:Int])->String? {
    guard tested.count<3,let last=tested.last else{return nil}
    let pass=scores[last,default:0]>=5
    if tested == ["A1"] {return pass ? "B1":nil}
    if tested == ["A1","B1"] {return pass ? "C1":"A2"}
    return nil
}
func placementRecommendation(_ tested:[String],scores:[String:Int])->String {
    if tested.contains("C1") {return scores["C1",default:0]>=5 ? "C2":"B2"}
    if tested.contains("A2") {return scores["A2",default:0]>=5 ? "B1":"A2"}
    if tested.contains("B1") {return scores["B1",default:0]>=5 ? "B2":"A2"}
    return scores["A1",default:0]>=5 ? "A2":"A1"
}
func placementCounts(_ questions:[Question],scores:[String:Int],skipped:Set<String>,skill:String)->(correct:Int,attempted:Int,skipped:Int) {
    let items=questions.filter{$0.skill==skill}
    let missed=items.filter{skipped.contains($0.id)}.count
    let correct=Set(items.map(\.level)).reduce(0){$0+scores[$1+"/"+skill,default:0]}
    return (correct,items.count-missed,missed)
}

func levelsInOrder(_ questions:[Question])->[String] {var result:[String]=[];for q in questions where !result.contains(q.level){result.append(q.level)};return result}
