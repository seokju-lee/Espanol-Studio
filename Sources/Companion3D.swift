import SwiftUI
import SceneKit
import Metal
import UIKit

// Original procedural, real 3D geometry. No downloaded textures or paid assets.
// SceneKit is used for its native camera, physically based materials and lighting.
@MainActor enum PetScene {
    static func color(_ hex:UInt32)->UIColor {UIColor(red:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)}
    static func material(_ hex:UInt32, metal:CGFloat=0, rough:CGFloat=0.62)->SCNMaterial {
        let m=SCNMaterial();m.lightingModel = .blinn;m.diffuse.contents=color(hex);m.ambient.contents=color(hex);m.specular.contents=UIColor.white.withAlphaComponent(metal>0 ? 0.85:0.23);m.shininess=rough<0.4 ? 72:24;return m
    }
    @discardableResult static func shape(_ parent:SCNNode,_ geometry:SCNGeometry,_ mat:SCNMaterial,_ x:Float,_ y:Float,_ z:Float,_ sx:Float=1,_ sy:Float=1,_ sz:Float=1)->SCNNode {
        geometry.materials=[mat];let n=SCNNode(geometry:geometry);n.position=SCNVector3(x,y,z);n.scale=SCNVector3(sx,sy,sz);parent.addChildNode(n);return n
    }
    @discardableResult static func ball(_ p:SCNNode,_ m:SCNMaterial,_ x:Float,_ y:Float,_ z:Float,_ sx:Float,_ sy:Float,_ sz:Float)->SCNNode {
        let g=SCNSphere(radius:1);g.segmentCount=32;return shape(p,g,m,x,y,z,sx,sy,sz)
    }
    static func palette(_ pet:CompanionState)->UInt32 {
        switch pet.equipped["fur"] {case "mint":return 0x83c7b2;case "lavender":return 0xb2a0df;case "rose":return 0xe8a3b4;default:break}
        switch pet.animal {case .fox:return 0xe8a05c;case .rabbit:return 0xe2d6d1;case .cat:return 0x9eabc3;case .bear:return 0xb68b69;case .penguin:return 0x47536c}
    }
    static func backdrop(_ id:String?)->(UInt32,UInt32) {
        switch id {case "sky":return (0xc9e5fa,0x97bddb);case "sunset":return (0xf8d7bd,0xe6a586);case "night":return (0x343758,0x575c89);case "forest":return (0xcfe1cb,0x91b0a1);default:return (0xe2def6,0xbfb5e3)}
    }
    static func pet(_ state:CompanionState)->SCNNode {
        let root=SCNNode(),fur=material(palette(state)),cream=material(0xfff2e1),inner=material(0xe9a9ae),dark=material(0x292638,rough:0.18),white=material(0xffffff),orange=material(0xf2ae5b)
        let penguin=state.animal == .penguin, face=PetFaceGeometry(state.animal)
        if penguin {
            // A penguin has a continuous egg-shaped torso, short feet, tapered
            // flippers and a real projecting beak, not the mammal head/body rig.
            ball(root,fur,0,1.15,0,0.78,1.08,0.66)
            ball(root,white,0,0.91,0.48,0.57,0.70,0.22)
            renderFace(face,animal:state.animal,root:root,fur:fur,cream:white,inner:inner,dark:dark,white:white,orange:orange)
            for side:Float in [-1,1] {
                let flipper=ball(root,fur,side*0.73,1.06,0.02,0.18,0.54,0.21);flipper.eulerAngles.z=side*0.42
                ball(root,orange,side*0.32,0.13,0.37,0.30,0.13,0.35)
            }
            if let id=state.equipped["accessory"]{accessory(id,root:root,face:face)}
            return root
        }
        let bodySize:(Float,Float,Float)
        switch state.animal {case .fox:bodySize=(0.48,0.72,0.43);case .rabbit:bodySize=(0.49,0.64,0.48);case .cat:bodySize=(0.64,0.52,0.53);case .bear:bodySize=(0.74,0.73,0.58);case .penguin:bodySize=(0.58,0.69,0.48)}
        ball(root,fur,0,0.83,0,bodySize.0,bodySize.1,bodySize.2)
        ball(root,cream,0,0.80,bodySize.2*0.78,bodySize.0*0.66,bodySize.1*0.66,0.16)
        for side:Float in [-1,1] {
            let arm=ball(root,fur,side*(bodySize.0*0.87),0.91,0.03,state.animal == .bear ? 0.29:0.19,state.animal == .cat ? 0.27:0.39,0.22);arm.eulerAngles.z=side*0.32
            ball(root,penguin ? orange:fur,side*0.29,0.19,0.21,0.27,0.19,0.31)
        }
        // Each species has its own silhouette and ears, tail or flippers.
        switch state.animal {
        case .fox,.cat:
            for side:Float in [-1,1] {
                let ear=shape(root,SCNCone(topRadius:0.015,bottomRadius:0.35,height:0.73),fur,side*0.49,2.35,-0.04,0.90,1,0.52);ear.eulerAngles.z = -side*0.23
                let inset=shape(root,SCNCone(topRadius:0.015,bottomRadius:0.22,height:0.45),inner,side*0.48,2.35,0.13,0.83,1,0.25);inset.eulerAngles.z = -side*0.23
            }
            let tail=ball(root,fur,0.58,0.64,-0.46,state.animal == .fox ? 0.34:0.12,state.animal == .fox ? 0.78:0.90,state.animal == .fox ? 0.34:0.12);tail.eulerAngles.z = state.animal == .fox ? -0.95:-0.55
            if state.animal == .fox {let tip=ball(root,cream,0.94,0.92,-0.46,0.21,0.30,0.21);tip.eulerAngles.z = -0.87}
        case .rabbit:
            for side:Float in [-1,1] {let e=ball(root,fur,side*0.32,2.55,-0.03,0.20,0.66,0.19);e.eulerAngles.z = -side*0.16;let i=ball(root,inner,side*0.32,2.55,0.14,0.115,0.48,0.05);i.eulerAngles.z = -side*0.16}
            ball(root,cream,0,0.49,-0.50,0.27,0.27,0.27)
        case .bear:
            for side:Float in [-1,1] {ball(root,fur,side*0.62,2.22,-0.02,0.29,0.30,0.21);ball(root,inner,side*0.62,2.23,0.15,0.17,0.18,0.075)}
        case .penguin:break
        }
        renderFace(face,animal:state.animal,root:root,fur:fur,cream:cream,inner:inner,dark:dark,white:white,orange:orange)
        if let id=state.equipped["accessory"] {accessory(id,root:root,face:face)}
        return root
    }
    static func renderFace(_ face:PetFaceGeometry,animal:CompanionSpecies,root:SCNNode,fur:SCNMaterial,cream:SCNMaterial,inner:SCNMaterial,dark:SCNMaterial,white:SCNMaterial,orange:SCNMaterial){
        func ellipsoid(_ e:PetFaceGeometry.Ellipsoid,_ m:SCNMaterial){ball(root,m,e.x,e.y,e.z,e.rx,e.ry,e.rz)}
        ellipsoid(face.head,fur);for patch in face.patches{ellipsoid(patch,cream)}
        // Dark eyes and highlights are positioned relative to each actual face.
        for side:Float in [-1,1] {
            let eye=ball(root,dark,side*face.eyeX,face.eyeY,face.eyeZ(side),face.eyeRX,face.eyeRY,0.066);eye.name="eye-\(side)"
            let (x,y,z)=face.glint(side);let highlight=ball(root,white,x,y,z,0.022,0.025,0.013);highlight.name="glint-\(side)"
            let cx=side*face.cheekX,cy=face.cheekY
            if animal != .penguin {ball(root,inner,cx,cy,face.front(cx,cy)+0.006,0.080,0.036,0.028)}
        }
        let nz=face.front(0,face.noseY)
        if animal == .penguin {
            let beak=shape(root,SCNCone(topRadius:0.025,bottomRadius:0.13,height:0.25),orange,0,face.noseY,nz+0.075,1,1,0.70);beak.eulerAngles.x=Float.pi/2;beak.name="beak"
            return
        }
        let nose=ball(root,animal == .rabbit ? inner:dark,0,face.noseY,nz+0.016,animal == .bear ? 0.125:0.085,animal == .bear ? 0.078:0.059,0.060);nose.name="nose"
        for i in -5...5 {let x=Float(i)*0.016,y=face.mouthY+0.032*pow(abs(Float(i))/5,2);ball(root,dark,x,y,face.front(x,y)+0.009,0.013,0.013,0.017)}
        if animal == .rabbit {for x:Float in [-0.035,0.035]{let y=face.mouthY-0.048;shape(root,SCNBox(width:0.060,height:0.086,length:0.055,chamferRadius:0.013),white,x,y,face.front(x,y)+0.028)}}
        if animal == .cat {for side:Float in [-1,1] {for i in 0..<3 {let x=side*0.49,y=1.57+Float(i)*0.060;let whisker=ball(root,dark,x,y,face.front(x,y)+0.06,0.17,0.009,0.012);whisker.eulerAngles.z=side*Float(i-1)*0.14}}}
    }
    static func accessory(_ id:String,root:SCNNode,face:PetFaceGeometry) {
        let head=face.top+0.035
        let gold=material(0xf0be5d,metal:0.72,rough:0.26),red=material(0xc85868),purple=material(0x8c77cc),black=material(0x38364d,metal:0.15,rough:0.32),sage=material(0x759d8a)
        switch id {
        case "scarf":
            shape(root,SCNTorus(ringRadius:0.46,pipeRadius:0.115),red,0,1.30,0,1,1,0.87)
            let flap=shape(root,SCNBox(width:0.21,height:0.55,length:0.10,chamferRadius:0.05),red,0.27,1.01,0.47);flap.eulerAngles.z=0.20
            for i in 0..<3 {shape(root,SCNBox(width:0.035,height:0.11,length:0.04,chamferRadius:0.015),red,0.19+Float(i)*0.065,0.72,0.47)}
        case "bow":
            for side:Float in [-1,1] {let n=ball(root,purple,side*0.16,1.30,0.54,0.19,0.12,0.09);n.eulerAngles.z=side*0.25};ball(root,purple,0,1.30,0.60,0.09,0.09,0.07)
        case "crown":
            shape(root,SCNTorus(ringRadius:0.30,pipeRadius:0.065),gold,0,head,0.05)
            for i in 0..<7 {let a=Float(i)*2*Float.pi/7;shape(root,SCNCone(topRadius:0.025,bottomRadius:0.13,height:0.26),gold,0.30*sin(a),head+0.14,0.05+0.30*cos(a));ball(root,material(0xe38aa4,metal:0.15,rough:0.2),0.30*sin(a),head+0.28,0.05+0.30*cos(a),0.045,0.045,0.045)}
        case "glasses":
            let radius=CGFloat(max(face.eyeRX,face.eyeRY)+0.071)
            for side:Float in [-1,1] {let n=shape(root,SCNTorus(ringRadius:radius,pipeRadius:0.021),black,side*face.eyeX,face.eyeY,face.glassesZ);n.eulerAngles.x=Float.pi/2}
            shape(root,SCNBox(width:CGFloat(max(0.05,2*face.eyeX-2*Float(radius)+0.04)),height:0.035,length:0.04,chamferRadius:0.015),black,0,face.eyeY+0.025,face.glassesZ)
        case "headphones":
            let hoop=shape(root,SCNTorus(ringRadius:0.75,pipeRadius:0.055),black,0,1.91,-0.04,1,1,1);hoop.eulerAngles.x=Float.pi/2
            for side:Float in [-1,1] {ball(root,purple,side*0.77,1.81,0.04,0.12,0.25,0.24);ball(root,black,side*0.83,1.81,0.04,0.075,0.19,0.18)}
        case "cap":
            ball(root,sage,0,head-0.13,0.02,0.46,0.24,0.40);ball(root,sage,0,head-0.22,0.38,0.46,0.045,0.35);ball(root,sage,0,head+0.09,0.02,0.06,0.04,0.06)
        default:break
        }
    }
    static func scene(_ state:CompanionState,animated:Bool=false)->SCNScene {
        let scene=SCNScene(),root=scene.rootNode;let bg=backdrop(state.equipped["background"]);scene.background.contents=color(bg.0)
        let platform=material(bg.1,rough:0.75)
        shape(root,SCNCylinder(radius:1.35,height:0.17),platform,0,0.0,0)
        shape(root,SCNCylinder(radius:1.42,height:0.07),material(0xf7f2ff,rough:0.55),0,-0.115,0)
        shape(root,SCNTorus(ringRadius:1.18,pipeRadius:0.014),material(0xffffff,rough:0.42),0,0.087,0)
        let avatar=pet(state);root.addChildNode(avatar);avatar.position.y=0.085
        if animated {avatar.runAction(.repeatForever(.sequence([.moveBy(x:0,y:0.045,z:0,duration:1.4),.moveBy(x:0,y:-0.045,z:0,duration:1.4)])))}
        let cam=SCNNode();cam.camera=SCNCamera();cam.camera?.fieldOfView=34;cam.camera?.wantsHDR=false;cam.camera?.wantsExposureAdaptation=false;cam.camera?.exposureOffset=0;cam.position=SCNVector3(1.35,2.45,7.9);cam.look(at:SCNVector3(0,1.45,0));root.addChildNode(cam)
        func light(_ type:SCNLight.LightType,_ intensity:CGFloat,_ tint:UInt32,_ x:Float,_ y:Float,_ z:Float,shadow:Bool=false){let n=SCNNode(),l=SCNLight();l.type=type;l.intensity=intensity;l.color=color(tint);if shadow{l.castsShadow=true;l.shadowRadius=6;l.shadowSampleCount=24;l.shadowMapSize=CGSize(width:1024,height:1024);l.shadowColor=UIColor.black.withAlphaComponent(0.24)};n.light=l;n.position=SCNVector3(x,y,z);n.look(at:SCNVector3(0,1.2,0));root.addChildNode(n)}
        light(.ambient,800,0xffffff,0,0,0);light(.directional,850,0xfff0dc,-3,6,4,shadow:true);light(.directional,500,0xd9e5ff,3,2,4);light(.directional,500,0xffffff,0,4,-5)
        return scene
    }
}
@MainActor struct PetViewport:View {
    var state:CompanionState
    var interactive=false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scene:SCNScene?
    var body:some View {
        Group {if let scene {SceneView(scene:scene,options:interactive ? [.allowsCameraControl]:[],preferredFramesPerSecond:interactive ? 30:15,antialiasingMode:.multisampling4X)} else {Color(uiColor:PetScene.color(PetScene.backdrop(state.equipped["background"]).0))}}
        .onAppear{scene=PetScene.scene(state,animated:interactive && !reduceMotion)}
        .onChange(of:state){_,new in scene=PetScene.scene(new,animated:interactive && !reduceMotion)}
        .onDisappear{scene=nil}
        .accessibilityLabel(state.animal.title+" 3D 캐릭터")
    }
}
@MainActor struct PetThumbnail:View {
    var state:CompanionState
    @State private var image:UIImage?
    private static let cache:NSCache<NSString,UIImage> = {let cache=NSCache<NSString,UIImage>();cache.countLimit=48;cache.totalCostLimit=18*1024*1024;return cache}()
    private var key:String {state.animal.rawValue+"/"+state.equipped.keys.sorted().map{$0+":"+(state.equipped[$0] ?? "")}.joined(separator:"/")}
    var body:some View {
        Group {if let image{Image(uiImage:image).resizable().scaledToFill()}else{Color(uiColor:PetScene.color(PetScene.backdrop(state.equipped["background"]).0)).overlay{ProgressView().controlSize(.small)}}}
        .clipped().task(id:key){let k=key as NSString;if let cached=Self.cache.object(forKey:k){image=cached;return};if Task.isCancelled{return};let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil);renderer.scene=PetScene.scene(state);renderer.pointOfView=renderer.scene?.rootNode.childNodes.first(where:{$0.camera != nil});let shot=renderer.snapshot(atTime:0,with:CGSize(width:240,height:240),antialiasingMode:.multisampling4X);Self.cache.setObject(shot,forKey:k,cost:240*240*4);if !Task.isCancelled{image=shot}}
    }
}
