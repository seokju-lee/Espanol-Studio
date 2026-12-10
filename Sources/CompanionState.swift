import Foundation

struct CompanionItem: Identifiable {
    let id:String
    let title:String
    let price:Int
    let requiredLevel:Int
    let symbol:String
    let category:String
}
let companionItems:[CompanionItem]=[
    .init(id:"sky",title:"봄날의 초원",price:30,requiredLevel:1,symbol:"cloud.fill",category:"background"),
    .init(id:"sunset",title:"노을빛 마을",price:80,requiredLevel:2,symbol:"sunset.fill",category:"background"),
    .init(id:"night",title:"별빛 캠핑",price:180,requiredLevel:4,symbol:"moon.stars.fill",category:"background"),
    .init(id:"scarf",title:"빨간 스카프",price:40,requiredLevel:1,symbol:"heart.fill",category:"accessory"),
    .init(id:"bow",title:"보라색 리본",price:90,requiredLevel:2,symbol:"bow",category:"accessory"),
    .init(id:"crown",title:"금빛 왕관",price:200,requiredLevel:5,symbol:"crown.fill",category:"accessory"),
    .init(id:"glasses",title:"동그란 안경",price:120,requiredLevel:3,symbol:"eyeglasses",category:"accessory"),
    .init(id:"mint",title:"민트색 털",price:100,requiredLevel:3,symbol:"leaf.fill",category:"fur"),
    .init(id:"lavender",title:"라벤더색 털",price:160,requiredLevel:4,symbol:"sparkles",category:"fur"),
    .init(id:"headphones",title:"스튜디오 헤드폰",price:150,requiredLevel:3,symbol:"headphones",category:"accessory"),
    .init(id:"cap",title:"세이지 볼캡",price:110,requiredLevel:2,symbol:"baseball.cap.fill",category:"accessory"),
    .init(id:"forest",title:"숲속 오솔길",price:150,requiredLevel:3,symbol:"tree.fill",category:"background"),
    .init(id:"rose",title:"로즈 컬러",price:130,requiredLevel:3,symbol:"paintpalette.fill",category:"fur"),
    .init(id:"room",title:"햇살 공부방",price:130,requiredLevel:2,symbol:"book.fill",category:"background"),
    .init(id:"cafe",title:"작은 카페",price:220,requiredLevel:4,symbol:"cup.and.saucer.fill",category:"background"),
    .init(id:"satchel",title:"산책 가방",price:65,requiredLevel:1,symbol:"bag.fill",category:"accessory"),
    .init(id:"flower",title:"데이지 브로치",price:55,requiredLevel:1,symbol:"flower.fill",category:"accessory"),
    .init(id:"beret",title:"크림 베레모",price:140,requiredLevel:3,symbol:"sparkles",category:"accessory")
]
enum CompanionSpecies:String, CaseIterable, Codable, Identifiable {
    case fox, rabbit, cat, bear, penguin
    var id:String {rawValue}
    var title:String {switch self {case .fox:"여우";case .rabbit:"토끼";case .cat:"고양이";case .bear:"곰";case .penguin:"펭귄"}}
    var nickname:String {switch self {case .fox:"Nico";case .rabbit:"Luna";case .cat:"Milo";case .bear:"Bruno";case .penguin:"Pipo"}}
}
struct CompanionState: Codable, Equatable {
    var name="Nico"
    var species:CompanionSpecies? = nil // Optional for v11 backups.
    var animal:CompanionSpecies {species ?? .fox}
    mutating func choose(_ next:CompanionSpecies) {
        if name==animal.nickname {name=next.nickname}
        species=next
    }
    var owned:Set<String>=[]
    var equipped:[String:String]=[:]
    static func level(_ xp:Int)->Int {let x=Double(max(0,xp))/100.0;let root=sqrt(1.0+8.0*x);return 1+Int((root-1.0)/2.0)}
    static func threshold(_ level:Int)->Int {let n=max(0,level-1);return 50*n*(n+1)}
    mutating func select(_ item:CompanionItem,coins:inout Int,xp:Int)->Bool {
        guard owned.contains(item.id) || Self.level(xp)>=item.requiredLevel else{return false}
        if !owned.contains(item.id){guard coins>=item.price else{return false};coins-=item.price;owned.insert(item.id)}
        if equipped[item.category]==item.id {equipped.removeValue(forKey:item.category)}else{equipped[item.category]=item.id}
        return true
    }
}
