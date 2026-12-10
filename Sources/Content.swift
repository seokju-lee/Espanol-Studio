import Foundation
// Original starter material; CEFR labels are approximate.
private let rows: [[String]] = [
["A1","hola|안녕하세요|감사합니다|안녕히 가세요","gracias|감사합니다|부탁합니다|미안합니다","Yo ___ estudiante.|soy|eres|es|ser의 1인칭 단수는 soy입니다.","Ella ___ en casa.|está|estoy|están|위치를 나타낼 때 estar를 사용합니다.","Me llamo Ana.|제 이름은 아나입니다.","Tengo un hermano.|저는 남자 형제가 한 명 있습니다.","¿Cómo estás?|잘 지내니?","Quiero agua.|물을 원합니다."],
["A2","siempre|항상|가끔|절대로","ayer|어제|내일|오늘","Ayer ___ una película.|vi|veo|veré|완료된 과거 사건은 단순과거를 사용합니다.","Mañana ___ a Madrid.|iré|fui|iba|iré는 ir의 미래형입니다.","Ayer fui al mercado.|어제 시장에 갔습니다.","Me duele la cabeza.|머리가 아픕니다.","Quiero reservar una mesa.|테이블을 예약하고 싶습니다.","¿Cuánto cuesta el billete?|표는 얼마인가요?"],
["B1","aunque|비록 ~일지라도|그러므로|게다가","consejo|조언|약속|회의","Espero que ___ bien.|estés|estás|estar|희망을 나타내는 esperar que 뒤에는 접속법을 사용합니다.","Cuando era niño, ___ mucho.|leía|leeré|lea|과거의 반복적 습관에는 불완료과거가 적절합니다.","Llevo dos años estudiando español.|스페인어를 공부한 지 2년 되었습니다.","No pude asistir por motivos personales.|개인적인 이유로 참석할 수 없었습니다.","Me gustaría conocer tu opinión.|네 의견을 알고 싶습니다.","Avísame cuando llegues.|도착하면 알려 줘."],
["B2","aprovechar|활용하다|포기하다|숨기다","plantear|제기하다|삭제하다|반복하다","Si lo hubiera sabido, te lo ___.|habría dicho|diré|digo|과거의 반사실적 조건문에는 조건법 완료를 사용합니다.","Es posible que ya ___.|hayan llegado|llegaron|llegan|가능성을 나타내므로 접속법 완료가 적절합니다.","Si tuviera tiempo, viajaría más.|시간이 있다면 여행을 더 할 텐데.","La medida podría tener efectos imprevistos.|그 조치는 예상치 못한 영향을 미칠 수 있다.","No estoy del todo de acuerdo.|전적으로 동의하지는 않습니다.","Habría que considerar otras alternativas.|다른 대안도 고려해야 할 것이다."],
["C1","menoscabar|훼손하다|강화하다|설명하다","esbozar|개략적으로 제시하다|완전히 지우다|확정하다","Por más que lo ___ mañana, no cambiará nada.|intentes|intentar|intentas|미래의 가정적 양보절에는 접속법을 사용합니다.","De ahí que ___ necesario intervenir.|sea|es|ser|de ahí que 뒤에는 접속법을 사용합니다.","De ahí que resulte imprescindible actuar.|그렇기에 행동하는 것이 필수적이다.","La propuesta adolece de falta de rigor.|그 제안은 엄밀성이 부족하다.","Conviene matizar esa afirmación.|그 주장에 단서를 달 필요가 있습니다.","No cabe descartar dicha posibilidad.|그 가능성을 배제할 수 없다."],
["C2","soslayar|회피하다|명시하다|강조하다","aquilatar|정밀하게 평가하다|무시하다|과장하다","De no ___ por su ayuda, habría fracasado.|ser|es|siendo|de no ser por는 반사실적 조건 표현입니다.","Lejos de ___ el problema, lo agravó.|resolver|resolvió|resuelva|lejos de 뒤에는 명사 또는 부정사가 옵니다.","No por mucho madrugar amanece más temprano.|서두른다고 일이 더 빨리 이루어지는 것은 아니다.","Sus palabras no hicieron sino avivar la polémica.|그의 말은 논란을 더욱 부추겼을 뿐이다.","Eso no quita que tenga razón.|그렇다고 그가 옳다는 사실이 달라지지는 않는다.","A la postre, todo quedó en agua de borrajas.|결국 모든 일이 흐지부지되었다."]
]
let starterBank: [Question] = rows.enumerated().flatMap { idx, r -> [Question] in
 let l=r[0]; var out:[Question]=[]
 func parts(_ i:Int)->[String]{r[i].components(separatedBy:"|")}
 for i in 1...2 {let a=parts(i);out.append(Question(level:l,skill:"단어",prompt:a[0],answer:a[1],options:Array(a[1...3]).shuffled(),explanation:"\(a[0]) = \(a[1])"))}
 for i in 3...4 {let a=parts(i);out.append(Question(level:l,skill:"문법",prompt:a[0],answer:a[1],options:Array(a[1...3]).shuffled(),explanation:a[4]))}
 for i in 5...6 {let a=parts(i);let b=rows[(idx+1)%6][i].components(separatedBy:"|")[1];let c=rows[(idx+2)%6][i].components(separatedBy:"|")[1];out.append(Question(level:l,skill:"읽기",prompt:a[0],answer:a[1],options:[a[1],b,c].shuffled(),explanation:a[1]));out.append(Question(level:l,skill:"쓰기",prompt:a[1],answer:a[0],options:[],explanation:"예시 답안: \(a[0])"))}
 for i in 7...8 {let a=parts(i);let b=rows[(idx+1)%6][i].components(separatedBy:"|")[1];let c=rows[(idx+2)%6][i].components(separatedBy:"|")[1];out.append(Question(level:l,skill:"듣기",prompt:"음성을 듣고 의미를 선택하세요. (\(i-6))",answer:a[1],options:[a[1],b,c].shuffled(),explanation:"\(a[0]) — \(a[1])",audio:a[0]));out.append(Question(level:l,skill:"말하기",prompt:a[0],answer:a[0],options:[],explanation:a[1],audio:a[0]))}
 return out
}
let bonus = [Question(level:"A1",skill:"말하기",prompt:"Quisiera un café con leche, por favor.",answer:"Quisiera un café con leche, por favor.",options:[],explanation:"우유를 넣은 커피 한 잔 주세요.",audio:"Quisiera un café con leche, por favor."),Question(level:"A1",skill:"쓰기",prompt:"계산서 주세요.",answer:"La cuenta, por favor.",options:[],explanation:"la cuenta: 계산서")]

let bank: [Question] = (starterBank + corpusBank + dictionaryBank + ((Bundle.main.url(forResource: "Expanded", withExtension: "json").flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([Question].self, from: $0) } ?? []).map { q in Question(level:q.level,skill:q.skill,prompt:q.prompt,answer:q.answer,options:q.options.shuffled(),explanation:q.explanation,audio:q.audio) })).filter(\.isKoreanStudyReady)

private let corpusBank: [Question] = Bundle.main.url(forResource: "Corpus", withExtension: "json").flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([Question].self, from: $0) } ?? []

private let dictionaryBank: [Question] = Bundle.main.url(forResource: "Dictionary", withExtension: "json").flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([Question].self, from: $0) } ?? []
