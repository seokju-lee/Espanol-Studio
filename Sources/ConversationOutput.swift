import FoundationModels

// Generate only annotations here. The conversation partner's Spanish reply is
// already fixed and cannot be rewritten or replaced by this model call.
@Generable
struct ConversationGuidance {
    @Guide(description: "Korean translations of the supplied tutor sentences, exactly one per sentence in the same order. Do not repeat any Spanish text.")
    var translations:[String]
    @Guide(description: "Korean meaning of the learner's actual message, empty for an opening turn.")
    var learnerKorean:String
    @Guide(description: "Brief Korean correction or natural usage tip on the learner's actual message. Empty if correct or opening. Do not correct speech punctuation or accents.")
    var feedbackKorean:String
    @Guide(description: "One short possible Spanish response the learner could give to the tutor's final question, or empty if there is no question.")
    var suggestedAnswer:String
    @Guide(description: "Korean meaning of suggestedAnswer, or empty.")
    var suggestedKorean:String
}
