import Foundation

struct ConversationSession: Codable, Equatable {
    var id=UUID()
    let minutes:Int
    let started:Date
    var ended:Date? = nil
    var reason:String? = nil
    var xp:Int = 0
    var coins:Int = 0
    var deadline:Date {started.addingTimeInterval(Double(minutes*60))}
    func remaining(at now:Date)->Int {max(0,Int(ceil(deadline.timeIntervalSince(now))))}
    var finished:Bool {ended != nil}
    mutating func finish(at now:Date,reason:String,exchanges:Int) {
        guard !finished else{return}
        ended=now;self.reason=reason
        if exchanges>=2 {xp=min(80,exchanges*5);coins=min(40,exchanges*2)}
    }
}
struct ConversationArchive: Codable, Identifiable {
    var id:UUID {session.id}
    let session:ConversationSession
    let topic:String
    let turns:[Turn]
}

func conversationQuestions(_ text:String)->[String] {
    // Extract questions independently of the introductory reaction.
    let regex=try! NSRegularExpression(pattern:#"¿[^¿?\n]+\?"#)
    let matches=regex.matches(in:text,range:NSRange(text.startIndex...,in:text)).compactMap{Range($0.range,in:text).map{String(text[$0])}}
    if !matches.isEmpty{return matches}
    return conversationSentences(text).filter{$0.hasSuffix("?")}
}
func questionIntent(_ question:String)->String? {
    let w=conversationWords(question),s=w.joined(separator:" ")
    if s.contains("como te llamas") || s.contains("tu nombre") || s.contains("cual es su nombre") {return "name"}
    if s.contains("que estudias") || s.contains("que estas estudiando") || s.contains("que carrera estudias") || s.contains("cual es tu carrera") || s.contains("que materia estudias") || s.contains("a que te dedicas") && s.contains("estudio") {return "study_subject"}
    if s.contains("donde estudias") || s.contains("en que universidad") {return "study_place"}
    if s.contains("donde vives") || s.contains("en que ciudad vives") {return "home"}
    if s.contains("de donde eres") || s.contains("de que pais eres") {return "origin"}
    if s.contains("cuantos anos tienes") || s.contains("tu edad") {return "age"}
    if s.contains("como estas") || s.contains("que tal estas") || s=="que tal" {return "mood"}
    return nil
}
func learnerFacts(_ turns:[Turn],latest:String)->Set<String> {
    var result=Set<String>()
    for t in turns.filter(\.user).map(\.text)+[latest] {
        let s=conversationWords(t).joined(separator:" ")
        if s.contains("me llamo ") || s.contains("mi nombre es "){result.insert("name")}
        if s.contains("vivo en "){result.insert("home")}
        if s.contains("soy de "){result.insert("origin")}
        if (s.contains("estudio ") || s.contains("yo estudias ") || s.contains("estoy estudiando ")) && !s.contains("donde estudio") && !s.contains("estudio en "){result.insert("study_subject")}
        if s.contains("estudio en "){result.insert("study_place")}
    }
    return result
}
func answeredOrRepeatedQuestion(_ candidate:String,turns:[Turn],latest:String)->Bool {
    let facts=learnerFacts(turns,latest:latest)
    let old=turns.filter{!$0.user}.flatMap{conversationQuestions($0.text)}
    return conversationQuestions(candidate).contains{q in
        if let key=questionIntent(q),facts.contains(key) || old.contains(where:{questionIntent($0)==key}){return true}
        return old.contains{prev in
            if conversationEcho(q,prev){return true}
            let a=Set(conversationWords(q)).subtracting(["tu","usted","vos","el","la","los","las","un","una"])
            let b=Set(conversationWords(prev)).subtracting(["tu","usted","vos","el","la","los","las","un","una"])
            return !a.isEmpty && a==b
        }
    }
}
func conversationFarewell(_ value:String)->Bool {
    guard !value.contains("?") else{return false}
    let s=conversationWords(value).joined(separator:" ")
    let phrases=["adios","hasta luego","hasta pronto","hasta manana","me tengo que ir","tengo que irme","nos vemos","hasta la proxima","terminemos la conversacion","quiero terminar la conversacion"]
    return phrases.contains{ s==$0 || s.hasPrefix($0+" ") || s.hasSuffix(" "+$0) }
}
// Conservative recovery for familiar topics when the model repeats a question.
// Never substitute an unrelated canned topic for arbitrary input.
func conversationRecovery(learner:String,turns:[Turn],difficulty:ConversationDifficulty)->String? {
    let s=conversationWords(learner).joined(separator:" ")
    let candidates:[String]
    if ["y tu","y usted"].contains(s) {
        let question=turns.filter{!$0.user}.flatMap{conversationQuestions($0.text)}.last
        switch question.flatMap(questionIntent) {
        case "study_subject": candidates=["Me gusta aprender idiomas. ¿Te gustan las matemáticas?", "Me interesan los idiomas y la música."]
        case "mood": candidates=["¡Estoy muy bien, gracias! Hoy hace sol."]
        case "home", "origin": candidates=["Soy de España. Me encanta conocer otros países."]
        default:return nil
        }
    }else if learner.contains("?") {return nil} // factual questions must be answered by the model
    else if s.contains("matematica") || s.contains("matematicas") || s.contains("estudio") || s.contains("estudias") {
        candidates=["¡Qué interesante! ¿Te gustan las clases?","A mí me gusta aprender cosas nuevas. ¿Es difícil?","¿Qué haces después de clase?","¿Tienes mucho tiempo libre?"]
    }else if s.contains("futbol") || s.contains("deporte") {candidates=["¡Qué divertido! ¿Juegas con amigos?","¿Juegas los fines de semana?","A mí también me gusta el deporte."]}
    else if s.contains("cafe") || s.contains("comida") || s.contains("cocinar") {candidates=["¡Qué rico! ¿Lo tomas todos los días?","¿Te gusta cocinar?","¿Qué comes normalmente por la mañana?"]}
    else if s.contains("me llamo") {candidates=["¡Mucho gusto! ¿De dónde eres?","¡Encantada! ¿Cómo va tu día?"]}
    else if s.contains("vivo en") || s.contains("soy de") {candidates=["¡Qué interesante! ¿Te gusta vivir allí?","¿Qué haces allí los fines de semana?"]}
    else {candidates=["¡Qué interesante! Cuéntame un poco más.","Entiendo. ¿Y cómo te sientes con eso?"]}
    return candidates.first{candidate in
        conversationRejection(candidate,learner:learner,lastTutor:turns.last(where:{!$0.user})?.text,difficulty:difficulty)==nil && !answeredOrRepeatedQuestion(candidate,turns:turns,latest:learner) && !turns.filter{!$0.user}.contains{conversationEcho(candidate,$0.text)}
    }
}

// Small deterministic correction for the reported recurrent A1 agreement error.
// Do not use an unrelated example as feedback on arbitrary learner messages.
func commonLearnerCorrection(_ input:String)->(spanish:String,tip:String)? {
    let words=conversationWords(input)
    if words==["yo","estudias","matematica"] || words==["yo","estudias","matematicas"] {
        return ("Estudio matemáticas.","yo(나)와 함께 쓰는 동사는 estudio입니다. estudias는 tú(너)에 해당해요. 수학은 matemáticas로 표현하는 것이 일반적이에요.")
    }
    return nil
}

// At the beginning of a beginner conversation, answering a reciprocal greeting
// without offering a new conversational hook leaves the learner stranded.
func greetingNeedsNextTopic(learner:String,reply:String,turns:[Turn],difficulty:ConversationDifficulty,remaining:Int)->Bool {
    guard ["A1","A2"].contains(difficulty.level),remaining>30,turns.filter(\.user).count<=2,conversationQuestions(reply).isEmpty else{return false}
    let words=conversationWords(learner)
    let reciprocal=words.suffix(2).elementsEqual(["y","tu"]) || words.suffix(2).elementsEqual(["y","usted"])
    let mood=words.contains("bien") || words.contains("mal") || words.contains("regular") || words.contains("cansado") || words.contains("cansada")
    let last=turns.last(where:{!$0.user})?.text ?? ""
    return reciprocal && mood && (conversationQuestions(last).contains{questionIntent($0)=="mood"} || words.contains("hola"))
}

// Safe local response hints for a few common conversational moves. Never reuse
// the preceding learner message; when no specific match exists, ask the model.
func immediateConversationHint(for tutor:Turn,history:[Turn],difficulty:ConversationDifficulty)->ChatLine? {
    let question=conversationQuestions(tutor.text).last ?? ""
    let q=conversationWords(question).joined(separator:" ")
    let options:[ChatLine]
    if q.contains("que haces hoy") || q.contains("que vas a hacer hoy") || q.contains("que haces esta tarde") {
        options=[ChatLine(spanish:"Hoy estudio español.",korean:"오늘은 스페인어를 공부해요."),ChatLine(spanish:"Hoy descanso.",korean:"오늘은 쉬어요.")]
    } else if q.contains("que haces en tu tiempo libre") || q.contains("que te gusta hacer") {
        options=[ChatLine(spanish:"Me gusta escuchar música.",korean:"음악을 듣는 것을 좋아해요."),ChatLine(spanish:"Me gusta leer.",korean:"책 읽기를 좋아해요.")]
    } else if question.isEmpty && (conversationWords(tutor.text).contains("bien") || conversationWords(tutor.text).contains("alegro")) {
        options=[ChatLine(spanish:"¡Me alegro! ¿Qué haces hoy?",korean:"기쁘네요! 오늘 뭐 해요?"),ChatLine(spanish:"¿Qué te gusta hacer en tu tiempo libre?",korean:"여가 시간에 무엇을 하는 걸 좋아해요?")]
    } else {return nil}
    return options.first{validConversationHint($0,for:tutor,difficulty:difficulty,history:history)}
}
