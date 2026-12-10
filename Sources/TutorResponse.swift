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
