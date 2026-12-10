import Foundation

// Silence endpoint is independent of the speech recognizer and UI clock.
// The transcript is supporting evidence, never a final answer.
struct VoiceEndpoint {
    enum Decision: Equatable { case keepListening, finish, noSpeech }
    var heard=false
    private var lastSound=0.0
    private var consecutive=0
    private var floor = -60.0
    private var previous=""
    mutating func update(db:Double,elapsed:Double,partial:String,autoEnd:Bool,pause:Double=1.35)->Decision {
        if !heard && db < -35 {floor=max(-65,min(-42,0.90*floor+0.10*db))}
        let threshold=max(-52,min(-32,floor+10))
        if db>threshold {consecutive+=1;if consecutive>=2{heard=true;lastSound=elapsed}}else{consecutive=0}
        if !partial.isEmpty && previous != partial {heard=true;lastSound=elapsed};previous=partial
        if autoEnd && !heard && elapsed>=18 {return .noSpeech}
        if elapsed>=45 || (autoEnd && heard && elapsed>0.8 && elapsed-lastSound>=pause) {return .finish}
        return .keepListening
    }
}

// Allow a learner more time to self-correct an incomplete answer, but close
// the microphone promptly after the complete sentence appears and goes quiet.
func practiceSilencePause(target:String?,partial:String)->Double {
    guard let target else{return 1.35}
    return spokenSentenceMatches(partial,target:target) ? 0.60:1.85
}
