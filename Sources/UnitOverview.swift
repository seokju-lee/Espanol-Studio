import SwiftUI

struct UnitOverview: View {
    let unit:CurriculumUnit; let plan:CurriculumProgress
    @EnvironmentObject var store:Store
    @StateObject private var voice=Voice()
    @State private var expanded=false
    var body:some View {
        VStack(alignment:.leading,spacing:12){
            let learned=plan.learnedStatus(units:[unit])
            let mastery=plan.masteryStatus(units:[unit])
            HStack{Text("\(unit.stageLabel) · \(unit.id.suffix(2))").font(.caption.monospaced().bold()).foregroundStyle(electric);Spacer();Text("학습 진도 \(learned.total>0 ? "\(learned.learned*100/learned.total)%":"—")").font(.caption.bold())}
            Text(unit.title).font(.title2.bold());ProgressView(value:Double(learned.learned),total:Double(max(1,learned.total))).tint(electric)
            Text("학습 완료 \(learned.learned)/\(learned.total)문항 · 장기 숙달 \(mastery.total>0 ? "\(mastery.correct*100/mastery.total)%":"—")").font(.caption).foregroundStyle(.secondary)
            Text(unit.note).font(.subheadline)
            if unit.generated == true {Label("자동 확장 연습 · 난이도 추정",systemImage:"books.vertical").font(.caption.bold()).foregroundStyle(electric)}
            DisclosureGroup("학습 자료 · 어휘 \(unit.vocabulary.count)개 · 예문 \(unit.examples.count)개",isExpanded:$expanded){VStack(alignment:.leading,spacing:12){
                ForEach(Array(unit.vocabulary.enumerated()),id:\.offset){i,w in
                    let entry=VocabularyEntry(unit:unit,index:i)
                    HStack(alignment:.center,spacing:10){Button{voice.speak(w.spanish)}label:{Image(systemName:"speaker.wave.2.fill").foregroundStyle(electric)}.accessibilityLabel("\(w.spanish) 듣기");VStack(alignment:.leading,spacing:3){Text(w.spanish).font(.headline);Text(w.meaningLabel).font(.subheadline).foregroundStyle(.secondary)};Spacer();Button{store.toggleBookmark(entry)}label:{Image(systemName:store.p.vocabularyBook?[entry.id]?.bookmarked==true ? "bookmark.fill":"bookmark").foregroundStyle(electric)}.accessibilityLabel("즐겨찾기")}
                }
                Divider()
                ForEach(unit.examples,id:\.spanish){e in VStack(alignment:.leading,spacing:4){Text(e.spanish).font(.headline);Text(e.meaningLabel).font(.subheadline).foregroundStyle(.secondary);Button{voice.speak(e.spanish)}label:{Label("듣기",systemImage:"speaker.wave.2").font(.caption.bold())}}}
            }.padding(.top,12)}
            if let sc=unit.scenario {VStack(alignment:.leading,spacing:8){Label("실전 표현 과제",systemImage:"bubble.left.and.bubble.right").font(.headline).foregroundStyle(electric);Text(sc.task).font(.subheadline);Text("읽기·듣기 문제에서 문맥 이해를 연습하고, AI 스튜디오에서 표현을 자유롭게 써 보세요.").font(.caption).foregroundStyle(.secondary)}.padding(12).background(electric.opacity(0.06),in:RoundedRectangle(cornerRadius:14))}
            if plan.completed.contains(unit.id) {Text("1차 학습을 완료했습니다. 이전 문항은 계속 복습해요.").font(.caption).foregroundStyle(.secondary)}
            Text("모든 필수 문항을 도움 없이 한 번 맞히면 다음 단원으로 이동합니다. 24시간 후, 다시 72시간 후 독립 정답을 확인해야 장기 숙달로 인정됩니다.").font(.caption).foregroundStyle(.secondary)
        }.panel().id(unit.id).onDisappear{voice.stop()}
    }
}
