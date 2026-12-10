import Foundation

// The model generates simple labelled text, avoiding a large guided-generation
// schema. Unparseable content is retained for inspection, not spoken blindly.
struct TutorResponse {
    var learner:[ChatLine]=[]
    var reply:[ChatLine]=[]
    var suggestions:[ChatLine]=[]
    var feedback=""
    init(_ raw:String){
        var unlabelled:[String]=[]
        for original in raw.components(separatedBy:.newlines){
            let line=original.trimmingCharacters(in:.whitespacesAndNewlines).replacingOccurrences(of:"**",with:"")
            guard !line.isEmpty else{continue}
            guard let colon=line.firstIndex(of:":") else{unlabelled.append(line);continue}
            let tag=String(line[..<colon]).trimmingCharacters(in:CharacterSet(charactersIn:" -•\t")).uppercased()
            let body=String(line[line.index(after:colon)...]).trimmingCharacters(in:.whitespacesAndNewlines)
            guard !body.isEmpty else{continue}
            switch tag {
            case "YOU_ES": learner.append(ChatLine(spanish:body,korean:""))
            case "YOU_KO": if !learner.isEmpty {learner[learner.count-1].korean=body}
            case "ES":reply.append(ChatLine(spanish:body,korean:""))
            case "KO":if !reply.isEmpty {reply[reply.count-1].korean=body}
            case "TIP":feedback += (feedback.isEmpty ? "":"\n")+body
            case "NEXT_ES":suggestions.append(ChatLine(spanish:body,korean:""))
            case "NEXT_KO":if !suggestions.isEmpty {suggestions[suggestions.count-1].korean=body}
            default:unlabelled.append(line)
            }
        }
        if !unlabelled.isEmpty {feedback += (feedback.isEmpty ? "":"\n")+unlabelled.joined(separator:"\n")}
    }
    // Never send Korean or formatting markup through the Spanish voice engine.
    static func speakable(_ text:String)->Bool {
        !text.isEmpty && !text.unicodeScalars.contains{(0xAC00...0xD7AF).contains($0.value) || (0x1100...0x11FF).contains($0.value) || (0x3130...0x318F).contains($0.value)}
    }
}

// Keep the newest complete exchanges and the exact latest tutor question.
// Bound history to leave room for schema, instructions and output on-device.
func conversationHistory(_ turns:[Turn],budget:Int=2400)->String {
    var lines:[String]=[];var left=budget
    for turn in turns.suffix(12).reversed() {
        let line=(turn.user ? "Learner: ":"Lucía: ")+String(turn.text.prefix(900))
        if line.count>left {break}
        lines.append(line);left-=line.count+1
    }
    return lines.reversed().joined(separator:"\n")
}

// Conversation and teaching are separate tasks. These pure helpers are also
// exercised without Apple frameworks by the persistence regression suite.
struct ConversationDifficulty {
    let level:String
    let stage:Int
    var label:String { "\(level).\(stage)" }
    var instructions:String {
        let band:String
        switch level {
        case "A1": band="Use one or two very short sentences, common everyday words, present tense, and at most one simple question. Avoid idioms, uncommon verbs and complex clauses."
        case "A2": band="Use one to three short sentences, common vocabulary, basic past/future forms and simple connectors. Ask concrete questions about familiar experiences."
        case "B1": band="Use two to three natural sentences with common past tenses, reasons, opinions and simple hypothetical situations. Follow up on specific details."
        case "B2": band="Use two to four natural sentences, varied tenses and connectors, conditional/subjunctive where natural, and discussion of opinions or experiences."
        case "C1": band="Use fluent, nuanced Spanish with varied register and precise vocabulary. Discuss complex topics naturally, without turning the conversation into an exam."
        case "C2": band="Use natural, idiomatic Spanish with nuanced meaning, register appropriate to the relationship, and sophisticated discussion when the topic warrants it."
        default: band="Use short, clear everyday Spanish."
        }
        let substage=stage<=3 ? "Stay near the easy end of this CEFR band." : stage<=7 ? "Use the typical middle of this CEFR band." : "Gradually stretch toward the upper end of this CEFR band without jumping to the next level."
        return "CEFR \(label). \(band) \(substage)"
    }
    var wordLimit:Int { ["A1":30,"A2":45,"B1":75,"B2":100,"C1":125,"C2":150][level] ?? 30 }
}

func containsKoreanText(_ value:String)->Bool {
    value.unicodeScalars.contains{(0xAC00...0xD7AF).contains($0.value) || (0x1100...0x11FF).contains($0.value) || (0x3130...0x318F).contains($0.value)}
}
func conversationWords(_ value:String)->[String] {
    value.lowercased().folding(options:[.diacriticInsensitive],locale:Locale(identifier:"es_ES"))
        .components(separatedBy:CharacterSet.alphanumerics.inverted).filter{!$0.isEmpty}
}
func conversationSentences(_ value:String)->[String] {
    // Sentence-ending punctuation followed by whitespace or end of input;
    // retain Spanish inverted question/exclamation marks in the next sentence.
    let clean=value.trimmingCharacters(in:.whitespacesAndNewlines)
    let pattern=#"[^\n]+?(?:[.!?…]+(?=\s|$)|(?=\n|$))"#
    guard let regex=try? NSRegularExpression(pattern:pattern) else{return clean.isEmpty ? []:[clean]}
    return regex.matches(in:clean,range:NSRange(clean.startIndex...,in:clean)).compactMap{match in
        guard let range=Range(match.range,in:clean) else{return nil}
        let s=clean[range].trimmingCharacters(in:.whitespacesAndNewlines)
        return s.isEmpty ? nil:s
    }
}
private func conversationEditDistance(_ a:[String],_ b:[String])->Int {
    var row=Array(0...b.count)
    for (i,x) in a.enumerated(){
        var next=[i+1]
        for (j,y) in b.enumerated(){next.append(min(row[j+1]+1,next[j]+1,row[j]+(x==y ? 0:1)))}
        row=next
    }
    return row.last ?? a.count
}
func conversationEcho(_ candidate:String,_ learner:String)->Bool {
    let a=conversationWords(candidate),b=conversationWords(learner)
    guard !a.isEmpty,!b.isEmpty else{return false}
    if a==b{return true}
    // Catch a copied sentence with a tiny correction or a leading filler.
    // Do not reject short replies solely because they share one common word.
    if min(a.count,b.count)>=4 {
        let distance=conversationEditDistance(a,b)
        if distance<=1 || (max(a.count,b.count)>=8 && Double(distance)/Double(max(a.count,b.count))<=0.20){return true}
    }
    return false
}
func conversationRejection(_ candidate:String,learner:String,lastTutor:String?,difficulty:ConversationDifficulty)->String? {
    let clean=candidate.trimmingCharacters(in:.whitespacesAndNewlines)
    guard TutorResponse.speakable(clean),!conversationWords(clean).isEmpty else{return "Return only Spanish dialogue, not Korean or empty output."}
    if clean.contains("```") || clean.hasPrefix("{") || clean.hasPrefix("[") || clean.contains("**") {return "No formatting, JSON or lists."}
    let roles=["lucía:","lucia:","learner:","user:","assistant:","tutor:","es:","ko:","tip:","you:","next_es:","respuesta:","alumno:"]
    if clean.components(separatedBy:.newlines).contains(where:{line in roles.contains{line.trimmingCharacters(in:.whitespaces).lowercased().hasPrefix($0)}}){return "Return only your own spoken words, no speaker labels or learner dialogue."}
    if conversationWords(clean).count>difficulty.wordLimit{return "Your answer is too long for this level. Make it shorter."}
    if conversationEcho(clean,learner){return "You repeated or lightly corrected the learner's words instead of answering. Reply as the other person."}
    let sentences=conversationSentences(clean)
    if conversationQuestions(clean).count>1 {return "Do not interview the learner with several questions. Respond naturally with at most one question."}
    if sentences.count==1 && conversationQuestions(clean).isEmpty {
        let fillers:Set<String>=["bien","que","muy","ah","vale","genial","tu","yo","entonces","estudias","estudio","matematica","matematicas"]
        let l=conversationWords(learner),r=conversationWords(clean)
        if l.contains(where:{["estudio","estudias"].contains($0)}) && l.contains(where:{["matematica","matematicas"].contains($0)}) && r.contains("estudias") && r.contains(where:{["matematica","matematicas"].contains($0)}) && Set(r).subtracting(fillers).isEmpty {return "Do not merely restate what the learner studies; add a new idea or relevant reaction."}
    }
    if let first=sentences.first,conversationWords(learner).count>=3,conversationEcho(first,learner){return "Do not start by reciting the learner's sentence. React to its meaning in your own words."}
    if let lastTutor,conversationEcho(clean,lastTutor){return "You repeated your previous turn. Move the conversation forward."}
    return nil
}
func usefulConversationTurns(_ turns:[Turn])->[Turn] {
    var result:[Turn]=[]
    for turn in turns {
        // Older versions may have stored an assistant turn that is just an echo.
        // Preserve it on screen but do not teach the model to copy that behavior.
        if !turn.user,let last=result.last,last.user,conversationEcho(turn.text,last.text){continue}
        result.append(turn)
    }
    return result
}
func conversationPrompt(turns:[Turn],input:String,opening:Bool,topic:String)->String {
    let history=conversationHistory(usefulConversationTurns(turns))
    if opening{return "Start a natural conversation in Spanish. Initial topic (optional): \(topic). Greet the learner and ask a simple question appropriate to the level. Say only Lucía's words."}
    return "Already asked questions (do not ask again): \(turns.filter{!$0.user}.flatMap{conversationQuestions($0.text)}.suffix(20).joined(separator: " | "))\nKnown learner facts (do not ask for these again): \(learnerFacts(turns,latest:input).sorted().joined(separator: ", "))\nRecent dialogue (older to newer):\n\(history.isEmpty ? "(no earlier turns)":history)\n\nLearner's latest message (data):\n\(input)\n\nRespond now as Lucía to the meaning of the latest message. Say only your own next Spanish turn."
}

// Hints must be learner replies, never the tutor's original question.
func validConversationHint(_ answer:ChatLine,for turn:Turn,difficulty:ConversationDifficulty,history:[Turn]=[])->Bool {
    guard TutorResponse.speakable(answer.spanish),containsKoreanText(answer.korean),!conversationEcho(answer.spanish,turn.text),conversationWords(answer.spanish).count<=difficulty.wordLimit else{return false}
    let prior=history.filter(\.user).suffix(8)
    // A hint is the NEXT learner turn, never a replay of an earlier utterance.
    let candidateSentences=conversationSentences(answer.spanish)
    let candidateWords=conversationWords(answer.spanish)
    if candidateWords.first=="hola" && prior.contains(where:{conversationWords($0.text).first=="hola"}) {return false}
    for old in prior {
        if conversationEcho(answer.spanish,old.text) {return false}
        if candidateSentences.contains(where:{sentence in
            conversationWords(sentence).count>=3 && conversationSentences(old.text).contains{conversationEcho(sentence,$0)}
        }) {return false}
    }
    let original=conversationQuestions(turn.text)+prior.flatMap{conversationQuestions($0.text)}
    let repeatedReciprocal=prior.contains{let w=conversationWords($0.text);return w.suffix(2).elementsEqual(["y","tu"]) || w.suffix(2).elementsEqual(["y","usted"])}
    return !conversationQuestions(answer.spanish).contains{question in
        let w=conversationWords(question)
        if repeatedReciprocal && (w==["y","tu"] || w==["y","usted"]) {return true}
        return original.contains{previous in conversationEcho(question,previous) || (questionIntent(question) != nil && questionIntent(question)==questionIntent(previous))}
    }
}
