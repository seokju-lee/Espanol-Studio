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
    @Guide(description: "Corrected natural Spanish version of the learner actual message, preserving meaning. Empty if already correct or opening. Never supply an answer to the tutor question here.")
    var correctedSpanish:String
    @Guide(description: "One short possible Spanish response the learner could give to the tutor's final question, or empty if there is no question.")
    var suggestedAnswer:String
    @Guide(description: "Korean meaning of suggestedAnswer, or empty.")
    var suggestedKorean:String
}

@Generable
struct ConversationHintOutput {
    @Guide(description: "A short Korean strategy for replying to Lucía, without giving the complete Spanish answer.")
    var idea:String
    @Guide(description: "One plausible Spanish example reply from the learner's perspective at the requested level, not Lucía's question or a translation of it.")
    var spanish:String
    @Guide(description: "Accurate Korean translation of the example Spanish reply.")
    var korean:String
}

@Generable
struct KoreanTranslationItem {
    @Guide(description: "Exact id copied from the supplied item.")
    var id:String
    @Guide(description: "Natural Korean translation of the supplied Spanish text only.")
    var korean:String
}
@Generable
struct KoreanTranslationRepair {
    @Guide(description: "Translate each input item into Korean, keeping its exact id.")
    var items:[KoreanTranslationItem]
}
