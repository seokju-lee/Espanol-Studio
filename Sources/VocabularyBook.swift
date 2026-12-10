import SwiftUI

struct VocabularyRecord:Codable,Equatable {
    var learned=false;var bookmarked=false;var streak=0;var due=Date.distantPast
    mutating func review(_ ok:Bool,now:Date=Date()) {
        learned=true
        if ok {streak=min(streak+1,6);let days=[1,3,7,14,30,60][max(0,streak-1)];due=Calendar.current.date(byAdding:.day,value:days,to:now) ?? now}
        else {streak=0;due=now}
    }
}
struct VocabularyEntry:Identifiable {
    let unit:CurriculumUnit;let index:Int
    var id:String {"\(unit.id)/단어/\(word.key ?? String(index))"}
    var word:CurriculumWord {unit.vocabulary[index]}
    var question:Question {var q=unit.questions("단어")[index];q.curriculumKey="wordbook/"+id;q.options.shuffle();return q}
}
let vocabularyEntries:[VocabularyEntry]=curriculumUnits.flatMap{u in u.vocabulary.indices.map{VocabularyEntry(unit:u,index:$0)}}
private let vocabularyIndex=Dictionary(uniqueKeysWithValues:vocabularyEntries.map{($0.id,$0)})
func vocabularyEntry(for q:Question)->VocabularyEntry? {
    if let key=q.curriculumKey {return vocabularyIndex[key.hasPrefix("wordbook/") ? String(key.dropFirst("wordbook/".count)):key]}
    return nil
}
struct VocabularyBook:View {
    @EnvironmentObject var store:Store
    @Environment(\.dismiss) private var dismiss
    @StateObject private var voice=Voice()
    @State private var filter="배운 단어";@State private var search="";@State private var level="전체"
    @State private var revealed=Set<String>()
    let onPractice:([Question])->Void
    var records:[String:VocabularyRecord] {store.p.vocabularyBook ?? [:]}
    // Include words learned in earlier versions even before the vocabulary book existed.
    func learned(_ e:VocabularyEntry)->Bool {records[e.id]?.learned==true || store.p.curriculum?.marks[e.id] != nil}
    var filtered:[VocabularyEntry] {vocabularyEntries.filter{e in
        let r=records[e.id];let ok:Bool
        switch filter {case "배운 단어":ok=learned(e);case "즐겨찾기":ok=r?.bookmarked==true;case "현재 단원":ok=e.unit.id==(store.p.quiz?.session.unitID ?? store.p.selectedUnitID ?? store.p.currentUnit?.id);default:ok=true}
        let text=search.trimmingCharacters(in:.whitespacesAndNewlines)
        return ok && (level=="전체" || e.unit.level==level) && (text.isEmpty || spellingKey(e.word.spanish,ignoreAccents:true).contains(spellingKey(text,ignoreAccents:true)) || e.word.korean.localizedCaseInsensitiveContains(text))
    }}
    var due:[VocabularyEntry] {let dates=Dictionary(store.p.reviews.map{($0.id,$0.due)},uniquingKeysWith:min);return vocabularyEntries.filter{(learned($0) || records[$0.id]?.bookmarked==true) && (dates[$0.id] ?? records[$0.id]?.due ?? .distantPast)<=Date()}}
    var body:some View {NavigationStack{
        ScrollView{VStack(alignment:.leading,spacing:16){
            VStack(alignment:.leading,spacing:12){Text("MI VOCABULARIO").font(.caption.monospaced().bold()).tracking(2);Text("나의 단어장").font(.largeTitle.bold());Text("배운 표현을 모으고, 듣고, 다시 기억하세요.").font(.subheadline);HStack{Text("\(vocabularyEntries.filter{learned($0)}.count)개 학습");Spacer();Text("\(due.count)개 복습 가능")}.font(.headline);Button{voice.stop();onPractice(Array(due.prefix(12)).map(\.question))}label:{Text("오늘의 단어 복습").cta()}.disabled(due.isEmpty).opacity(due.isEmpty ? 0.45:1)}.panel()
            Picker("단어 목록",selection:$filter){ForEach(["배운 단어","즐겨찾기","현재 단원","전체"],id:\.self){Text($0).tag($0)}}.pickerStyle(.segmented)
            HStack{Image(systemName:"magnifyingglass");TextField("스페인어 / 한국어 검색",text:$search).autocorrectionDisabled();Picker("수준",selection:$level){ForEach(["전체"]+levels,id:\.self){Text($0).tag($0)}}.pickerStyle(.menu)}.panel()
            HStack{Text("\(filtered.count)개 표현").font(.headline);Spacer();Button{voice.stop();onPractice(Array(filtered.shuffled().prefix(12)).map(\.question))}label:{Label("연습",systemImage:"play.fill").font(.subheadline.bold())}.disabled(filtered.isEmpty)}
            if filtered.isEmpty {Text("아직 표시할 단어가 없어요. 현재 단원 또는 전체에서 표현을 둘러보세요.").font(.subheadline).foregroundStyle(.secondary).panel()}
            LazyVStack(spacing:10){ForEach(filtered){e in
                VStack(alignment:.leading,spacing:8){HStack{Text(e.unit.stageLabel+" · "+e.unit.title).font(.caption).foregroundStyle(.secondary);Spacer();Button{store.toggleBookmark(e)}label:{Image(systemName:records[e.id]?.bookmarked==true ? "bookmark.fill":"bookmark").foregroundStyle(electric)}.accessibilityLabel("즐겨찾기")};HStack{Text(e.word.spanish).font(.title3.bold());Spacer();Button{voice.speak(e.word.spanish)}label:{Image(systemName:"speaker.wave.2.fill").foregroundStyle(electric)}.accessibilityLabel("발음 듣기")};Text(e.word.meaningLabel).font(.subheadline);if let example=e.unit.examples.first(where:{containsPhrase(spanishTokens(e.word.spanish),in:spanishTokens($0.spanish))}) {DisclosureGroup("예문"){VStack(alignment:.leading,spacing:5){Text(example.spanish);Text(example.meaningLabel).font(.caption).foregroundStyle(.secondary);Button{voice.speak(example.spanish)}label:{Label("예문 듣기",systemImage:"speaker.wave.2").font(.caption.bold())}}.padding(.top,6)}}}.panel()
            }}
        }.padding(20)}.background(StudioBackdrop()).navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.confirmationAction){Button("닫기"){dismiss()}}}.onDisappear{voice.stop()}
    }}
}
struct CurriculumRoadmap:View {
    let unit:CurriculumUnit;let plan:CurriculumProgress;let onReview:(CurriculumUnit)->Void;let onStart:(CurriculumUnit)->Void
    @State private var selected="";@State private var showing:CurriculumUnit?;@State private var pendingReview:CurriculumUnit?
    var active:String {selected.isEmpty ? unit.level:selected}
    var currentIndex:Int {curriculumUnits.firstIndex(where:{$0.id==unit.id}) ?? 0}
    var body:some View {VStack(alignment:.leading,spacing:14){
        HStack{Text("나의 커리큘럼").font(.title2.bold());Spacer();Text("\(curriculumUnits.filter{plan.completed.contains($0.id)}.count)/\(curriculumUnits.count) 단원").font(.caption.bold()).foregroundStyle(.secondary)}
        Text("\(Set(curriculumUnits.map(\.stageLabel)).count)개 세부 단계 · A1부터 C2까지").font(.caption).foregroundStyle(.secondary)
        Text("한국어 학습 자료가 확보된 단원만 표시됩니다. 이전 진도는 유지됩니다.").font(.caption).foregroundStyle(.secondary)
        HStack(spacing:5){ForEach(levels,id:\.self){l in Button{withAnimation(.easeInOut(duration:0.2)){selected=l}}label:{VStack(spacing:3){Text(l).font(.subheadline.bold());Text("\(curriculumUnits.filter{$0.level==l && plan.completed.contains($0.id)}.count)/\(curriculumUnits.filter{$0.level==l}.count)").font(.caption2)}.frame(maxWidth:.infinity).padding(.vertical,10).background(active==l ? electric.opacity(0.14):Color.white,in:RoundedRectangle(cornerRadius:12))}.foregroundStyle(active==l ? electric:ink)}}
        ForEach(Array(Set(curriculumUnits.filter{$0.level==active}.map{$0.stage ?? 1})).sorted(),id:\.self){stage in
            let group=curriculumUnits.filter{$0.level==active && $0.stage==stage}
            VStack(alignment:.leading,spacing:8){HStack{Text("\(active).\(stage)").font(.headline).foregroundStyle(electric);Spacer();Text("\(group.filter{plan.completed.contains($0.id)}.count)/\(group.count)").font(.caption).foregroundStyle(.secondary)};ForEach(group){u in
                let complete=plan.completed.contains(u.id);let now=u.id==unit.id;let earlier=(curriculumUnits.firstIndex(where:{$0.id==u.id}) ?? Int.max)<currentIndex
                Button{showing=u}label:{HStack(spacing:10){Image(systemName:complete ? "checkmark.circle.fill":now ? "play.circle.fill":"book.circle").foregroundStyle(now || complete ? electric:.secondary);Text(u.title).font(.subheadline.weight(now ? .bold:.medium));Spacer();Text(complete ? "1차 완료":now ? "추천":"선택 가능").font(.caption).foregroundStyle(.secondary)}.padding(12).background(now ? electric.opacity(0.09):Color.white,in:RoundedRectangle(cornerRadius:14))}
            }}.panel()
        }
    }.sheet(item:$showing,onDismiss:{if let u=pendingReview{pendingReview=nil;onReview(u)}}){u in NavigationStack{ScrollView{VStack(alignment:.leading,spacing:14){UnitOverview(unit:u,plan:plan);Button{pendingReview=u;showing=nil}label:{Text("이 단원 선택하기").cta()}}.padding(20)}.background(StudioBackdrop()).navigationTitle(u.stageLabel).toolbar{ToolbarItem(placement:.confirmationAction){Button("닫기"){showing=nil}}}}}
    }
}
