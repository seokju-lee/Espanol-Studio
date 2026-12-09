import SwiftUI

struct UnitOverview: View {
    let unit:CurriculumUnit; let plan:CurriculumProgress
    @State private var expanded=true
    var body:some View {
        VStack(alignment:.leading,spacing:12){
            let done=skills.filter{plan.mastered(unit,$0)}.count
            HStack{Text("\(unit.level) · \(unit.id.suffix(2))").font(.caption.monospaced().bold()).foregroundStyle(electric);Spacer();Text("\(done)/6 영역 완료").font(.caption.bold())}
            Text(unit.title).font(.title2.bold());ProgressView(value:Double(done),total:6).tint(electric)
            DisclosureGroup("먼저 배우기 · 핵심 표현과 문법",isExpanded:$expanded){VStack(alignment:.leading,spacing:12){
                Text(unit.note).font(.subheadline)
                ForEach(unit.vocabulary,id:\.spanish){w in HStack(alignment:.top){Text(w.spanish).font(.headline);Spacer();Text(w.korean).font(.subheadline).foregroundStyle(.secondary)}}
                Divider()
                ForEach(unit.examples,id:\.spanish){e in VStack(alignment:.leading,spacing:4){Text(e.spanish).font(.headline);Text(e.korean).font(.subheadline).foregroundStyle(.secondary)}}
            }.padding(.top,12)}
            Text("영역별 필수 표현 4개를 모두 연습하고 3개 이상 맞히면 완료됩니다. 틀린 표현과 약한 영역부터 다시 연습합니다.").font(.caption).foregroundStyle(.secondary)
        }.panel().id(unit.id)
    }
}
