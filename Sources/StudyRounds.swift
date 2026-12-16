import Foundation

struct StudyRoundPreferences: Codable, Equatable {
    var count=30
    var reviewCount=0
    func normalized(reviewOnly:Bool=false)->Self {
        let n=max(1,min(100,count))
        return Self(count:n,reviewCount:reviewOnly ? n:max(0,min(n,reviewCount)))
    }
    func fitting(fresh:Int,review:Int,reviewOnly:Bool=false)->Self {
        let p=normalized(reviewOnly:reviewOnly)
        let n=min(p.count,max(0,fresh)+max(0,review))
        guard n>0 else{return p}
        let r=reviewOnly ? n:max(max(0,n-fresh),min(p.reviewCount,min(n,review)))
        return Self(count:n,reviewCount:r)
    }
}
struct StudyRoundRequest: Identifiable {
    let id=UUID(); let unitID:String; let skill:String?; var reviewOnly=false
    var key:String {reviewOnly ? "review/today":(skill ?? "mixed")}
    var title:String {reviewOnly ? "오늘의 복습":(skill.map{$0+" 학습"} ?? "통합 학습")}
}
struct StudyRoundPool {
    let fresh:[Question]; let review:[Question]; let dueCount:Int; let primaryCount:Int
    func select(total:Int,reviews:Int)->[Question]? {
        guard total>0,reviews>=0,reviews<=total,review.count>=reviews,fresh.count>=total-reviews else{return nil}
        let a=Array(fresh.prefix(total-reviews)),b=Array(review.prefix(reviews))
        var result:[Question]=[];var n=0,m=0
        for i in 0..<total {
            if m<b.count && (i+1)*reviews/total>m {result.append(b[m]);m+=1}
            else if n<a.count {result.append(a[n]);n+=1}
            else if m<b.count {result.append(b[m]);m+=1}
        }
        return result.map(shuffleStudyQuestion)
    }
}
func shuffleStudyQuestion(_ q:Question)->Question {
    var x=q;x.options.shuffle()
    if var tiles=x.wordTiles {tiles.shuffle();if tiles.count>1 && grammarTileKey(tiles.joined(separator:" "))==grammarTileKey(x.answer),let first=grammarVisibleIndices(tiles).first,let other=tiles.indices.first(where:{!grammarTileLabel(tiles[$0]).isEmpty && grammarTileLabel(tiles[$0]) != grammarTileLabel(tiles[first])}) {tiles.swapAt(first,other)};x.wordTiles=tiles}
    return x
}
// Keep the original spelling in the model and saved questions; only the
// exercise-facing labels and comparison key are normalized.
func grammarTileLabel(_ text:String)->String {String(text.precomposedStringWithCanonicalMapping.lowercased().filter{!$0.isPunctuation})}
func grammarTileKey(_ text:String)->String {text.split(whereSeparator:\.isWhitespace).map{grammarTileLabel(String($0))}.filter{!$0.isEmpty}.joined(separator:" ")}
func grammarVisibleIndices(_ tiles:[String])->[Int] {tiles.indices.filter{!grammarTileLabel(tiles[$0]).isEmpty}}
func grammarReordered(_ order:[Int],source:Int,target:Int)->[Int]? {
    guard source != target,let from=order.firstIndex(of:source),let to=order.firstIndex(of:target) else{return nil}
    var result=order;result.remove(at:from);result.insert(source,at:to);return result
}
func tileSentence(_ tiles:[String],_ order:[Int])->String {order.filter{tiles.indices.contains($0)}.map{tiles[$0]}.joined(separator:" ")}
func roundEligible(_ q:Question)->Bool {q.isKoreanStudyReady && (q.skill != "문법" || (q.wordTiles?.count ?? 0)>=2)}
func studyQuestionFormat(_ q:Question,units:[CurriculumUnit])->Question {
    guard q.skill=="문법",q.wordTiles==nil,let unitID=q.curriculumKey?.split(separator:"/").first.map(String.init),let unit=units.first(where:{$0.id==unitID}),let replacement=unit.questions("문법").first(where:{$0.id==q.id}),roundEligible(replacement) else{return q}
    return shuffleStudyQuestion(replacement)
}
func interleavedStudyQuestions(_ u:CurriculumUnit,selected:[String])->[Question] {
    let groups=selected.map{u.questions($0).filter(roundEligible)}
    var all:[Question]=[]
    for i in 0..<(groups.map(\.count).max() ?? 0) {for g in groups where g.indices.contains(i){all.append(g[i])}}
    return all
}
extension Progress {
    func preferredRound(_ request:StudyRoundRequest)->StudyRoundPreferences {
        (roundPreferences?[request.key] ?? StudyRoundPreferences(count:30,reviewCount:min(10,reviews.filter{request.skill==nil || $0.question.skill==request.skill}.count))).normalized(reviewOnly:request.reviewOnly)
    }
    mutating func rememberRound(_ preference:StudyRoundPreferences,request:StudyRoundRequest) {
        var values=roundPreferences ?? [:];values[request.key]=preference.normalized(reviewOnly:request.reviewOnly);roundPreferences=values
    }
    func studyRoundPool(unit:CurriculumUnit,skill:String?,units:[CurriculumUnit],now:Date=Date())->StudyRoundPool {
        let selected=skill.map{[$0]} ?? skills
        // Exhaust the selected unit before borrowing. Nearby units in the same CEFR band
        // are fallback only; never silently change the selected unit or user's level.
        let same=units.filter{$0.level==unit.level}
        let origin=same.firstIndex(where:{$0.id==unit.id}) ?? 0
        let neighbors=same.enumerated().filter{$0.element.id != unit.id}.sorted{a,b in
            let aStage=abs((a.element.stage ?? 1)-(unit.stage ?? 1)),bStage=abs((b.element.stage ?? 1)-(unit.stage ?? 1))
            if aStage != bStage{return aStage<bStage}
            let da=abs(a.offset-origin),db=abs(b.offset-origin)
            return da==db ? a.offset<b.offset:da<db
        }.map(\.element)
        let primary=interleavedStudyQuestions(unit,selected:selected)
        let all=primary+neighbors.flatMap{interleavedStudyQuestions($0,selected:selected)}
        let reviewMap=Dictionary(reviews.map{($0.id,$0)},uniquingKeysWith:{a,b in a.due<=b.due ? a:b})
        let seen=Set((curriculum?.marks ?? [:]).keys).union(seenStudyIDs ?? []).union(reviewMap.keys)
        let byID=Dictionary(all.map{($0.id,$0)},uniquingKeysWith:{a,_ in a})
        var past:[Question]=[];var pastIDs=Set<String>();var due=0
        let scheduled=reviews.filter{selected.contains($0.question.skill)}.sorted{a,b in
            let ar=a.requiresIndependent==true,br=b.requiresIndependent==true
            if ar != br{return ar};let ad=a.due<=now,bd=b.due<=now;if ad != bd{return ad};return a.due==b.due ? a.id<b.id:a.due<b.due
        }
        for r in scheduled {
            let q=byID[r.id] ?? (localizedStudyQuestion(r.question,units:units) ?? r.question)
            guard roundEligible(q) else{continue}
            if pastIDs.insert(q.id).inserted {past.append(q);if r.due<=now || r.requiresIndependent==true{due+=1}}
        }
        // A prior correct answer is reviewable even before its scheduled due date.
        for q in all where seen.contains(q.id) {if pastIDs.insert(q.id).inserted {past.append(q)}}
        var fresh:[Question]=[];var freshIDs=Set<String>();var count=0
        // Prevent duplicate vocabulary spellings within a single pool, but keep the
        // original unit-specific IDs for completion and future rounds.
        var wordForms=Set<String>()
        for q in all where !seen.contains(q.id) {
            guard freshIDs.insert(q.id).inserted else{continue}
            if q.skill=="단어" && !wordForms.insert(q.prompt.precomposedStringWithCanonicalMapping.lowercased()).inserted{continue}
            fresh.append(q);if q.curriculumKey?.hasPrefix(unit.id+"/")==true{count+=1}
        }
        return StudyRoundPool(fresh:fresh,review:past,dueCount:due,primaryCount:count)
    }
    mutating func scheduleRoundQuestion(_ q:Question,ok:Bool,assisted:Bool,independent:Bool,now:Date=Date()) {
        var seen=seenStudyIDs ?? [];seen.insert(q.id);seenStudyIDs=seen
        if ok && !assisted && independent && !reviews.contains(where:{$0.id==q.id}) {
            reviews.append(Review(question:q,due:Calendar.current.date(byAdding:.day,value:1,to:now) ?? now,streak:1,misses:0))
        }
    }
}
