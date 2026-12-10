import FoundationModels

@Generable
struct ConversationSentence {
    @Guide(description: "One natural Spanish sentence only, no Korean or markup.")
    var spanish:String
    @Guide(description: "Natural Korean translation of that exact sentence.")
    var korean:String
}
@Generable
struct ConversationOutput {
    @Guide(description: "One or two sentences directly responding to the latest learner utterance, each with its own translation.")
    var reply:[ConversationSentence]
    @Guide(description: "Korean meaning of the actual learner message; empty when opening the conversation.")
    var learnerKorean:String
    @Guide(description: "Brief Korean feedback on the actual input only; empty if none needed.")
    var feedbackKorean:String
    @Guide(description: "One natural short Spanish example answer to your own follow-up, or empty if unnecessary.")
    var suggestedAnswer:String
    @Guide(description: "Korean translation of suggestedAnswer, or empty.")
    var suggestedKorean:String
}
extension ConversationOutput {
    var validReply:Bool {
        !reply.isEmpty && reply.count<=3 && reply.allSatisfy{TutorResponse.speakable($0.spanish.trimmingCharacters(in:.whitespacesAndNewlines)) && !$0.korean.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty}
    }
}
