import SwiftUI

private let meadowInk=Color(red:0.26,green:0.36,blue:0.29)
private let meadowGreen=Color(red:0.35,green:0.53,blue:0.40)
private let meadowCream=Color(red:0.99,green:0.97,blue:0.93)
private let meadowSand=Color(red:0.95,green:0.91,blue:0.84)
private let meadowGold=Color(red:0.79,green:0.55,blue:0.23)

@MainActor struct CompanionCard:View {
    @EnvironmentObject var store:Store
    @State private var shop=false
    var body:some View {
        let lv=CompanionState.level(store.p.xp), low=CompanionState.threshold(lv), high=CompanionState.threshold(lv+1)
        let pet=store.p.companion ?? CompanionState()
        Button{shop=true}label:{VStack(alignment:.leading,spacing:13){
            ZStack(alignment:.bottomLeading){
                PetThumbnail(state:pet,focus:"world").frame(height:168).frame(maxWidth:.infinity).clipShape(RoundedRectangle(cornerRadius:22))
                HStack(spacing:5){Image(systemName:"leaf.fill");Text(CozyWorld.theme(pet.equipped["background"]).name)}.font(.caption2.bold()).padding(8).foregroundStyle(meadowInk).background(.white.opacity(0.92),in:Capsule()).padding(10)
            }
            HStack(alignment:.center,spacing:12){VStack(alignment:.leading,spacing:6){HStack{Text(pet.name).font(.title2.bold());Text("Lv. \(lv)").font(.caption.bold()).padding(6).background(meadowGreen.opacity(0.12),in:Capsule())};ProgressView(value:Double(max(0,store.p.xp-low)),total:Double(max(1,high-low))).tint(meadowGreen);Text("다음 레벨까지 \(max(0,high-store.p.xp)) XP").font(.caption).foregroundStyle(.secondary)};Spacer();Image(systemName:"chevron.right").font(.headline).padding(12).background(meadowSand,in:Circle())}
        }.foregroundStyle(meadowInk).padding(12).frame(maxWidth:.infinity,alignment:.leading).background(meadowCream,in:RoundedRectangle(cornerRadius:28)).overlay{RoundedRectangle(cornerRadius:28).strokeBorder(meadowGreen.opacity(0.1))}}.buttonStyle(.plain)
        .sheet(isPresented:$shop){CompanionShop().environmentObject(store).fontDesign(.rounded)}
    }
}
private enum WardrobeTab:String,CaseIterable,Identifiable {
    case character="캐릭터",accessory="액세서리",fur="컬러",background="배경"
    var id:String{rawValue}
    var symbol:String{switch self{case .character:"pawprint.fill";case .accessory:"sparkles";case .fur:"paintpalette";case .background:"photo.on.rectangle"}}
    var category:String{switch self{case .character:"character";case .accessory:"accessory";case .fur:"fur";case .background:"background"}}
}
@MainActor struct CompanionShop:View {
    @EnvironmentObject var store:Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tab:WardrobeTab = .character
    @State private var previewID:String?
    @State private var notice=""
    @State private var ownedOnly=false
    @State private var rename=false
    @State private var nameDraft=""
    private var pet:CompanionState{store.p.companion ?? CompanionState()}
    private var level:Int{CompanionState.level(store.p.xp)}
    private var item:CompanionItem?{companionItems.first{$0.id==previewID && $0.category==tab.category}}
    private var preview:CompanionState {
        var p=pet
        if tab == .character,let id=previewID,let animal=CompanionSpecies(rawValue:id){p.choose(animal)}
        else if let item{p.equipped[item.category]=item.id}
        return p
    }
    private var species:CompanionSpecies?{tab == .character ? previewID.flatMap(CompanionSpecies.init(rawValue:)):nil}
    var body:some View {
        NavigationStack{ScrollView{VStack(alignment:.leading,spacing:20){
            HStack(alignment:.center){VStack(alignment:.leading,spacing:5){Text("MI PEQUEÑO MUNDO").font(.system(size:10,weight:.bold,design:.rounded)).tracking(2).foregroundStyle(meadowGreen);Text("나의 작은 세계").font(.system(size:28,weight:.bold,design:.rounded));Text("친구와 함께 가꾸는 작은 일상.").font(.subheadline).foregroundStyle(.secondary)};Spacer();HStack(spacing:6){Image(systemName:"seal.fill").foregroundStyle(Color(red:0.77,green:0.48,blue:0.12));Text("\(store.p.coins)").font(.headline.monospacedDigit())}.padding(12).background(Color(red:1,green:0.94,blue:0.80),in:Capsule())}
            ZStack(alignment:.topLeading){PetViewport(state:preview,interactive:true).frame(height:365).clipShape(RoundedRectangle(cornerRadius:30));VStack(alignment:.leading,spacing:5){Text(preview.name).font(.title2.bold());Text("LV. \(level)  /  \(preview.animal.title)").font(.system(size:11,weight:.semibold,design:.rounded)).tracking(1)}.padding(14).background(meadowCream.opacity(0.92),in:RoundedRectangle(cornerRadius:16)).padding(14).allowsHitTesting(false);VStack{Spacer();HStack{Spacer();Label("회전 · 두 손가락 확대",systemImage:"arrow.triangle.2.circlepath").font(.caption2.bold()).padding(9).background(meadowCream.opacity(0.92),in:Capsule())}}.padding(13).allowsHitTesting(false)}.overlay{RoundedRectangle(cornerRadius:30).strokeBorder(.white.opacity(0.65),lineWidth:1)}.shadow(color:ink.opacity(0.10),radius:18,y:9)
            HStack{VStack(alignment:.leading,spacing:6){Text("성장 레벨 \(level)").font(.caption.bold());ProgressView(value:Double(max(0,store.p.xp-CompanionState.threshold(level))),total:Double(max(1,CompanionState.threshold(level+1)-CompanionState.threshold(level)))).tint(meadowGreen)};Spacer();Button{ nameDraft=pet.name;rename=true }label:{Label("친구 이름 변경",systemImage:"pencil.line").font(.caption.bold()).padding(10).background(.white,in:Capsule())}} 
            HStack(spacing:4){ForEach(WardrobeTab.allCases){t in Button{withAnimation(reduceMotion ? nil:.spring(response:0.32,dampingFraction:0.85)){tab=t;previewID=nil;notice="";ownedOnly=false}}label:{VStack(spacing:5){Image(systemName:t.symbol).font(.system(size:17,weight:.semibold));Text(t.rawValue).font(.system(size:11,weight:.semibold,design:.rounded))}.foregroundStyle(tab==t ? Color.white:ink.opacity(0.65)).frame(maxWidth:.infinity).padding(.vertical,12).background{if tab==t{RoundedRectangle(cornerRadius:16).fill(LinearGradient(colors:[meadowGreen,meadowInk],startPoint:.topLeading,endPoint:.bottomTrailing))}}}.buttonStyle(.plain)}}.padding(5).background(.white.opacity(0.85),in:RoundedRectangle(cornerRadius:21))
            HStack{VStack(alignment:.leading,spacing:4){Text(tab == .character ? "함께할 친구":"나만의 컬렉션").font(.title3.bold());Text(tab == .character ? "모두 무료로 만날 수 있어요":"아이템을 선택하면 위 장면에 미리 적용돼요.").font(.caption).foregroundStyle(.secondary)};Spacer();if tab != .character {Button{ownedOnly.toggle()}label:{Label(ownedOnly ? "보유만":"전체",systemImage:ownedOnly ? "checkmark.circle.fill":"square.grid.2x2").font(.caption.bold()).padding(9).background(meadowSand,in:Capsule())}}}
            LazyVGrid(columns:[GridItem(.flexible(),spacing:12),GridItem(.flexible(),spacing:12)],spacing:14){
                if tab == .character {ForEach(CompanionSpecies.allCases){animal in let selected=previewID==animal.id || (previewID==nil && pet.animal==animal);varStateCard(animal:animal,selected:selected)}}
                else {ForEach(companionItems.filter{$0.category==tab.category && (!ownedOnly || pet.owned.contains($0.id))}){entry in itemCard(entry)}}
            }
            if !notice.isEmpty{Text(notice).font(.caption.bold()).foregroundStyle(meadowGreen)}
        }.padding(20)}.background(LinearGradient(colors:[meadowCream,meadowSand,Color(red:0.91,green:0.95,blue:0.88)],startPoint:.topLeading,endPoint:.bottomTrailing)).foregroundStyle(meadowInk).safeAreaInset(edge:.bottom){checkout.padding(.horizontal,20).padding(.vertical,12).background(meadowCream)}.navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.confirmationAction){Button("완료"){dismiss()}.font(.headline)}}.alert("친구 이름",isPresented:$rename){TextField("이름",text:$nameDraft);Button("저장"){var p=store.p;var c=pet;let n=String(nameDraft.trimmingCharacters(in:.whitespacesAndNewlines).prefix(18));if !n.isEmpty{c.name=n;p.companion=c;store.p=p}};Button("취소",role:.cancel){}}}
    }
    private func varStateCard(animal:CompanionSpecies,selected:Bool)->some View {
        var sample=CompanionState();sample.choose(animal)
        return card(state:sample,title:animal.nickname,subtitle:animal.title,badge:pet.animal==animal ? "선택 중":"무료",selected:selected,locked:false){previewID=animal.id;notice=""}
    }
    private func itemCard(_ entry:CompanionItem)->some View {
        var sample=pet;sample.equipped=[entry.category:entry.id]
        let owned=pet.owned.contains(entry.id),equipped=pet.equipped[entry.category]==entry.id,locked=level<entry.requiredLevel && !owned
        return card(state:sample,focus:entry.category == "fur" ? "portrait":entry.category,title:entry.title,subtitle:equipped ? "장착 중":owned ? "보유 아이템":locked ? "Lv. \(entry.requiredLevel) 해금":"\(entry.price) 코인",badge:equipped ? "장착 중":owned ? "보유":locked ? "잠김":"미리보기",selected:previewID==entry.id || (previewID==nil && equipped),locked:locked){previewID=entry.id;notice=""}
    }
    private func card(state:CompanionState,focus:String="portrait",title:String,subtitle:String,badge:String,selected:Bool,locked:Bool,action:@escaping ()->Void)->some View {
        Button{withAnimation(reduceMotion ? nil:.spring(response:0.28,dampingFraction:0.85)){action()}}label:{
            VStack(alignment:.leading,spacing:10){
                ZStack(alignment:.topLeading){
                    PetThumbnail(state:state,focus:focus).frame(height:142).frame(maxWidth:.infinity).clipShape(RoundedRectangle(cornerRadius:17))
                    Text(badge).font(.system(size:10,weight:.bold,design:.rounded)).padding(.horizontal,9).padding(.vertical,6).foregroundStyle(selected ? .white:meadowInk).background(selected ? meadowGreen:meadowCream.opacity(0.96),in:Capsule()).padding(8)
                    if locked {Image(systemName:"lock.fill").font(.caption).padding(8).background(meadowCream,in:Circle()).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.bottomTrailing).padding(6)}
                }
                HStack(alignment:.center){VStack(alignment:.leading,spacing:5){Text(title).font(.subheadline.bold()).lineLimit(1);Text(subtitle).font(.caption.weight(.semibold)).foregroundStyle(subtitle.contains("코인") ? meadowGold:Color.secondary)};Spacer(minLength:0);Image(systemName:selected ? "checkmark.circle.fill":"circle").foregroundStyle(selected ? meadowGreen:meadowGreen.opacity(0.30)).font(.title3)}.padding(.horizontal,4).padding(.bottom,3)
            }.padding(8).frame(maxWidth:.infinity,alignment:.leading).background(meadowCream,in:RoundedRectangle(cornerRadius:24)).overlay{RoundedRectangle(cornerRadius:24).strokeBorder(selected ? meadowGreen:meadowGreen.opacity(0.12),lineWidth:selected ? 2:1)}.shadow(color:meadowInk.opacity(0.08),radius:8,y:4)
        }.buttonStyle(.plain)
    }
    private func shopAction(_ text:String)->some View {Text(text).font(.headline).frame(maxWidth:.infinity).padding(16).foregroundStyle(.white).background(LinearGradient(colors:[meadowGreen,meadowInk],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:18))}
    @ViewBuilder private var checkout:some View {
        if let animal=species,animal != pet.animal {Button{var p=store.p;var c=pet;c.choose(animal);p.companion=c;store.p=p;notice="친구를 변경했어요.";previewID=nil}label:{shopAction("\(animal.nickname) 선택하기")}}
        else if let entry=item {
            let owned=pet.owned.contains(entry.id),equipped=pet.equipped[entry.category]==entry.id,locked=level<entry.requiredLevel && !owned
            Button{var p=store.p;var c=pet;if c.select(entry,coins:&p.coins,xp:p.xp){p.companion=c;store.p=p;previewID=nil;notice=equipped ? "장착 해제":owned ? "장착 완료":"구매 및 장착 완료"}}label:{shopAction(locked ? "Lv. \(entry.requiredLevel)에서 해금":equipped ? "장착 해제":owned ? "장착하기":store.p.coins<entry.price ? "코인이 부족해요":"\(entry.price) 코인 · 구매 및 장착")}.disabled(locked || (!owned && store.p.coins<entry.price))
        }else{Text("미리보기는 코인을 사용하지 않아요.").font(.caption).foregroundStyle(.secondary).frame(maxWidth:.infinity)}
    }
}
struct ConversationArchiveView: View {
    @EnvironmentObject var store:Store
    @Environment(\.dismiss) private var dismiss
    var body:some View {NavigationStack{List{ForEach((store.p.conversationArchives ?? []).reversed()){archive in DisclosureGroup{ForEach(archive.turns){turn in VStack(alignment:.leading,spacing:4){Text(turn.user ? "나":"Lucía").font(.caption.bold());Text(turn.text);ForEach(turn.lines){line in if !line.korean.isEmpty{Text(line.korean).font(.caption).foregroundStyle(.secondary)}};if let correction=turn.correction{Text("교정: "+correction).font(.caption)};if !turn.feedback.isEmpty{Text(turn.feedback).font(.caption).foregroundStyle(.secondary)}}}}label:{VStack(alignment:.leading){Text(archive.topic).font(.headline);Text(archive.session.started.formatted(date:.abbreviated,time:.shortened)).font(.caption)}}};if (store.p.conversationArchives ?? []).isEmpty{Text("아직 보관된 대화가 없어요.")}}.navigationTitle("지난 대화").toolbar{ToolbarItem(placement:.confirmationAction){Button("완료"){dismiss()}}}}}
}
