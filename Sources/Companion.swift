import SwiftUI

struct CompanionCard:View {
    @EnvironmentObject var store:Store
    @State private var shop=false
    var body:some View {
        let lv=CompanionState.level(store.p.xp), low=CompanionState.threshold(lv), high=CompanionState.threshold(lv+1)
        let pet=store.p.companion ?? CompanionState()
        Button{shop=true}label:{HStack(spacing:16){PetThumbnail(state:pet).frame(width:104,height:104).clipShape(RoundedRectangle(cornerRadius:24));VStack(alignment:.leading,spacing:8){Text("MI COMPAÑERO").font(.caption2.bold()).tracking(2).foregroundStyle(electric);HStack{Text(pet.name).font(.title2.bold());Text("Lv. \(lv)").font(.caption.bold()).padding(6).background(electric.opacity(0.10),in:Capsule())};ProgressView(value:Double(max(0,store.p.xp-low)),total:Double(max(1,high-low))).tint(electric);Text("다음 레벨까지 \(max(0,high-store.p.xp)) XP").font(.caption).foregroundStyle(.secondary);Label("캐릭터 스튜디오",systemImage:"sparkles").font(.caption.bold()).foregroundStyle(electric)}}.frame(maxWidth:.infinity,alignment:.leading).panel()}.buttonStyle(.plain)
        .sheet(isPresented:$shop){CompanionShop().environmentObject(store).fontDesign(.rounded)}
    }
}
private enum WardrobeTab:String,CaseIterable,Identifiable {
    case character="캐릭터",accessory="액세서리",fur="컬러",background="배경"
    var id:String{rawValue}
    var symbol:String{switch self{case .character:"pawprint.fill";case .accessory:"sparkles";case .fur:"paintpalette";case .background:"photo.on.rectangle"}}
    var category:String{switch self{case .character:"character";case .accessory:"accessory";case .fur:"fur";case .background:"background"}}
}
struct CompanionShop:View {
    @EnvironmentObject var store:Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tab:WardrobeTab = .character
    @State private var previewID:String?
    @State private var notice=""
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
            HStack(alignment:.center){VStack(alignment:.leading,spacing:5){Text("THE COMPANION CLUB").font(.system(size:10,weight:.bold,design:.rounded)).tracking(2).foregroundStyle(electric);Text("캐릭터 스튜디오").font(.system(size:28,weight:.bold,design:.rounded));Text("오늘도 나만의 친구와 함께.").font(.subheadline).foregroundStyle(.secondary)};Spacer();HStack(spacing:6){Image(systemName:"seal.fill").foregroundStyle(Color(red:0.77,green:0.48,blue:0.12));Text("\(store.p.coins)").font(.headline.monospacedDigit())}.padding(12).background(Color(red:1,green:0.94,blue:0.80),in:Capsule())}
            ZStack(alignment:.topLeading){PetViewport(state:preview,interactive:true).frame(height:310).clipShape(RoundedRectangle(cornerRadius:30));VStack(alignment:.leading,spacing:5){Text(preview.name).font(.title2.bold());Text("LV. \(level)  /  \(preview.animal.title)").font(.system(size:11,weight:.semibold,design:.rounded)).tracking(1)}.padding(14).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:16)).padding(14).allowsHitTesting(false);VStack{Spacer();HStack{Spacer();Label("드래그하여 회전",systemImage:"arrow.triangle.2.circlepath").font(.caption2.bold()).padding(9).background(.ultraThinMaterial,in:Capsule())}}.padding(13).allowsHitTesting(false)}.overlay{RoundedRectangle(cornerRadius:30).strokeBorder(.white.opacity(0.65),lineWidth:1)}.shadow(color:ink.opacity(0.10),radius:18,y:9)
            HStack{VStack(alignment:.leading,spacing:6){Text("성장 레벨 \(level)").font(.caption.bold());ProgressView(value:Double(max(0,store.p.xp-CompanionState.threshold(level))),total:Double(max(1,CompanionState.threshold(level+1)-CompanionState.threshold(level)))).tint(electric)};Spacer();Button{ nameDraft=pet.name;rename=true }label:{Label("친구 이름 변경",systemImage:"pencil.line").font(.caption.bold()).padding(10).background(.white,in:Capsule())}} 
            HStack(spacing:4){ForEach(WardrobeTab.allCases){t in Button{withAnimation(reduceMotion ? nil:.spring(response:0.32,dampingFraction:0.85)){tab=t;previewID=nil;notice=""}}label:{VStack(spacing:5){Image(systemName:t.symbol).font(.system(size:17,weight:.semibold));Text(t.rawValue).font(.system(size:11,weight:.semibold,design:.rounded))}.foregroundStyle(tab==t ? Color.white:ink.opacity(0.65)).frame(maxWidth:.infinity).padding(.vertical,12).background{if tab==t{RoundedRectangle(cornerRadius:16).fill(LinearGradient(colors:[electric,Color(red:0.42,green:0.29,blue:0.77)],startPoint:.topLeading,endPoint:.bottomTrailing))}}}.buttonStyle(.plain)}}.padding(5).background(.white.opacity(0.85),in:RoundedRectangle(cornerRadius:21))
            HStack{Text(tab == .character ? "친구를 선택하세요":"컬렉션").font(.title3.bold());Spacer();Text(tab == .character ? "5종 · 무료":"\(companionItems.filter{$0.category==tab.category && pet.owned.contains($0.id)}.count)개 보유").font(.caption).foregroundStyle(.secondary)}
            LazyVGrid(columns:[GridItem(.flexible(),spacing:12),GridItem(.flexible(),spacing:12)],spacing:14){
                if tab == .character {ForEach(CompanionSpecies.allCases){animal in let selected=previewID==animal.id || (previewID==nil && pet.animal==animal);varStateCard(animal:animal,selected:selected)}}
                else {ForEach(companionItems.filter{$0.category==tab.category}){entry in itemCard(entry)}}
            }
            if !notice.isEmpty{Text(notice).font(.caption.bold()).foregroundStyle(electric)}
        }.padding(20)}.background(StudioBackdrop()).foregroundStyle(ink).safeAreaInset(edge:.bottom){checkout.padding(.horizontal,20).padding(.vertical,12).background(.regularMaterial)}.navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.confirmationAction){Button("완료"){dismiss()}.font(.headline)}}.alert("친구 이름",isPresented:$rename){TextField("이름",text:$nameDraft);Button("저장"){var p=store.p;var c=pet;let n=String(nameDraft.trimmingCharacters(in:.whitespacesAndNewlines).prefix(18));if !n.isEmpty{c.name=n;p.companion=c;store.p=p}};Button("취소",role:.cancel){}}}
    }
    private func varStateCard(animal:CompanionSpecies,selected:Bool)->some View {
        var sample=CompanionState();sample.choose(animal)
        return card(state:sample,title:animal.nickname,subtitle:animal.title,badge:pet.animal==animal ? "선택 중":"무료",selected:selected,locked:false){previewID=animal.id;notice=""}
    }
    private func itemCard(_ entry:CompanionItem)->some View {
        var sample=pet;sample.equipped=[entry.category:entry.id]
        let owned=pet.owned.contains(entry.id),equipped=pet.equipped[entry.category]==entry.id,locked=level<entry.requiredLevel && !owned
        return card(state:sample,title:entry.title,subtitle:equipped ? "장착 중":owned ? "보유 아이템":locked ? "Lv. \(entry.requiredLevel) 해금":"\(entry.price) 코인",badge:equipped ? "장착 중":owned ? "보유":locked ? "잠김":"미리보기",selected:previewID==entry.id || (previewID==nil && equipped),locked:locked){previewID=entry.id;notice=""}
    }
    private func card(state:CompanionState,title:String,subtitle:String,badge:String,selected:Bool,locked:Bool,action:@escaping ()->Void)->some View {
        Button{withAnimation(reduceMotion ? nil:.spring(response:0.28,dampingFraction:0.85)){action()}}label:{VStack(alignment:.leading,spacing:9){ZStack(alignment:.topTrailing){PetThumbnail(state:state).frame(height:116).frame(maxWidth:.infinity).clipShape(RoundedRectangle(cornerRadius:15));Text(badge).font(.system(size:10,weight:.bold,design:.rounded)).padding(.horizontal,8).padding(.vertical,5).background(.ultraThinMaterial,in:Capsule()).padding(7);if locked {Image(systemName:"lock.fill").font(.caption).padding(8).background(.ultraThinMaterial,in:Circle()).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.bottomLeading).padding(5)}};HStack{VStack(alignment:.leading,spacing:4){Text(title).font(.subheadline.bold()).lineLimit(1);Text(subtitle).font(.caption).foregroundStyle(.secondary)};Spacer(minLength:0);if selected{Image(systemName:"checkmark.circle.fill").foregroundStyle(electric).font(.title3)}}.padding(.horizontal,3)}.padding(8).padding(.bottom,4).frame(maxWidth:.infinity,alignment:.leading).background(.white,in:RoundedRectangle(cornerRadius:22)).overlay{RoundedRectangle(cornerRadius:22).strokeBorder(selected ? electric:Color.white.opacity(0.9),lineWidth:selected ? 2:1)}.shadow(color:ink.opacity(0.065),radius:9,y:4)}.buttonStyle(.plain)
    }
    @ViewBuilder private var checkout:some View {
        if let animal=species,animal != pet.animal {Button{var p=store.p;var c=pet;c.choose(animal);p.companion=c;store.p=p;notice="친구를 변경했어요.";previewID=nil}label:{Text("\(animal.nickname) 선택하기").cta()}}
        else if let entry=item {
            let owned=pet.owned.contains(entry.id),equipped=pet.equipped[entry.category]==entry.id,locked=level<entry.requiredLevel && !owned
            Button{var p=store.p;var c=pet;if c.select(entry,coins:&p.coins,xp:p.xp){p.companion=c;store.p=p;previewID=nil;notice=equipped ? "장착 해제":owned ? "장착 완료":"구매 및 장착 완료"}}label:{Text(locked ? "Lv. \(entry.requiredLevel)에서 해금":equipped ? "장착 해제":owned ? "장착하기":store.p.coins<entry.price ? "코인이 부족해요":"\(entry.price) 코인 · 구매 및 장착").cta()}.disabled(locked || (!owned && store.p.coins<entry.price))
        }else{Text("미리보기는 코인을 사용하지 않아요.").font(.caption).foregroundStyle(.secondary).frame(maxWidth:.infinity)}
    }
}
struct ConversationArchiveView: View {
    @EnvironmentObject var store:Store
    @Environment(\.dismiss) private var dismiss
    var body:some View {NavigationStack{List{ForEach((store.p.conversationArchives ?? []).reversed()){archive in DisclosureGroup{ForEach(archive.turns){turn in VStack(alignment:.leading,spacing:4){Text(turn.user ? "나":"Lucía").font(.caption.bold());Text(turn.text);ForEach(turn.lines){line in if !line.korean.isEmpty{Text(line.korean).font(.caption).foregroundStyle(.secondary)}};if let correction=turn.correction{Text("교정: "+correction).font(.caption)};if !turn.feedback.isEmpty{Text(turn.feedback).font(.caption).foregroundStyle(.secondary)}}}}label:{VStack(alignment:.leading){Text(archive.topic).font(.headline);Text(archive.session.started.formatted(date:.abbreviated,time:.shortened)).font(.caption)}}};if (store.p.conversationArchives ?? []).isEmpty{Text("아직 보관된 대화가 없어요.")}}.navigationTitle("지난 대화").toolbar{ToolbarItem(placement:.confirmationAction){Button("완료"){dismiss()}}}}}
}
