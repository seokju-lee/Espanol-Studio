import SwiftUI

struct StudioBackdrop:View {
    var body:some View {
        ZStack {
            cream
            LinearGradient(colors:[Color(red:0.90,green:0.91,blue:1),cream,.white.opacity(0.8)],startPoint:.topLeading,endPoint:.bottomTrailing)
            Circle().fill(electric.opacity(0.075)).frame(width:320,height:320).blur(radius:75).offset(x:155,y:-270)
        }.ignoresSafeArea().allowsHitTesting(false)
    }
}
struct VoiceMeter:View {
    let level:Double;let active:Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body:some View {
        HStack(spacing:4){ForEach(0..<19,id:\.self){i in
            let envelope=0.35+0.65*sin(Double(i)*Double.pi/18)
            let variation=0.65+0.35*abs(sin(Double(i)*1.9))
            Capsule().fill(LinearGradient(colors:[electric,mint],startPoint:.bottom,endPoint:.top)).frame(width:4,height:active ? 5+34*max(0,min(1,level))*envelope*variation:5)
        }}.frame(height:42).animation(reduceMotion ? nil:.easeOut(duration:0.12),value:level).accessibilityLabel(active ? "마이크 입력 크기":"음성 입력 대기")
    }
}
struct VoiceOrb:View {
    let recording:Bool;let speaking:Bool;let busy:Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse=false
    var body:some View {
        ZStack {
            Circle().fill(electric.opacity(0.08)).frame(width:86,height:86)
                .scaleEffect(pulse && (recording || speaking) && !reduceMotion ? 1.14:1)
            Circle().fill(LinearGradient(colors:[recording ? Color(red:0.90,green:0.32,blue:0.42):electric,Color(red:0.32,green:0.21,blue:0.72)],startPoint:.topLeading,endPoint:.bottomTrailing)).frame(width:66,height:66).shadow(color:electric.opacity(0.3),radius:12,y:5)
            if busy {ProgressView().tint(.white)}else{Image(systemName:recording ? "stop.fill":speaking ? "pause.fill":"mic.fill").font(.system(size:25,weight:.semibold)).foregroundStyle(.white).contentTransition(.symbolEffect(.replace))}
        }.frame(width:98,height:98).onAppear{if !reduceMotion{withAnimation(.easeInOut(duration:1.15).repeatForever(autoreverses:true)){pulse=true}}}.accessibilityHidden(true)
    }
}
struct TutorAvatar:View {
    var size:CGFloat=42
    var body:some View {ZStack{Circle().fill(LinearGradient(colors:[electric,Color(red:0.61,green:0.42,blue:0.91)],startPoint:.topLeading,endPoint:.bottomTrailing));Image(systemName:"waveform").font(.system(size:size*0.43,weight:.semibold)).foregroundStyle(.white)}.frame(width:size,height:size).shadow(color:electric.opacity(0.18),radius:7,y:3).accessibilityHidden(true)}
}
