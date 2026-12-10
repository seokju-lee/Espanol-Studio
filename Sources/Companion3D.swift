import SwiftUI
import SceneKit
import Metal
import UIKit

// Original procedural, real 3D geometry. No downloaded textures or paid assets.
// SceneKit is used for its native camera, physically based materials and lighting.
@MainActor enum PetScene {
    static func color(_ hex:UInt32)->UIColor {UIColor(red:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)}
    static func material(_ hex:UInt32, metal:CGFloat=0, rough:CGFloat=0.62)->SCNMaterial {
        let m=SCNMaterial();m.lightingModel = .blinn;m.diffuse.contents=color(hex);m.ambient.contents=color(hex);m.specular.contents=UIColor.white.withAlphaComponent(metal>0 ? 0.85:0.23);m.shininess=rough<0.4 ? 56:18;return m
    }
    @discardableResult static func shape(_ parent:SCNNode,_ geometry:SCNGeometry,_ mat:SCNMaterial,_ x:Float,_ y:Float,_ z:Float,_ sx:Float=1,_ sy:Float=1,_ sz:Float=1)->SCNNode {
        geometry.materials=[mat];let n=SCNNode(geometry:geometry);n.position=SCNVector3(x,y,z);n.scale=SCNVector3(sx,sy,sz);parent.addChildNode(n);return n
    }
    @discardableResult static func ball(_ p:SCNNode,_ m:SCNMaterial,_ x:Float,_ y:Float,_ z:Float,_ sx:Float,_ sy:Float,_ sz:Float)->SCNNode {
        let g=SCNSphere(radius:1);g.segmentCount=32;return shape(p,g,m,x,y,z,sx,sy,sz)
    }
    static func palette(_ pet:CompanionState)->UInt32 {
        switch pet.equipped["fur"] {case "mint":return 0x83c7b2;case "lavender":return 0xb2a0df;case "rose":return 0xe8a3b4;default:break}
        switch pet.animal {case .fox:return 0xe6a060;case .rabbit:return 0xe8dacf;case .cat:return 0x8faeb3;case .bear:return 0xc29a73;case .penguin:return 0x536f8a}
    }
    static func backdrop(_ id:String?)->(UInt32,UInt32) {
        let t=CozyWorld.theme(id);return (t.sky,t.grass)
    }
    static func pet(_ state:CompanionState)->SCNNode {
        let root=SCNNode(),fur=material(palette(state)),cream=material(0xfff2e1),inner=material(0xe9a9ae),dark=material(0x292638,rough:0.18),white=material(0xffffff),orange=material(0xf2ae5b)
        let penguin=state.animal == .penguin, face=PetFaceGeometry(state.animal)
        if penguin {
            // A penguin has a continuous egg-shaped torso, short feet, tapered
            // flippers and a real projecting beak, not the mammal head/body rig.
            ball(root,fur,0,1.10,0,0.80,1.06,0.69)
            ball(root,cream,0,0.93,0.49,0.57,0.75,0.23)
            renderFace(face,animal:state.animal,root:root,fur:fur,cream:white,inner:inner,dark:dark,white:white,orange:orange)
            for side:Float in [-1,1] {
                let flipper=ball(root,fur,side*0.74,1.13,0.02,0.18,0.50,0.22);flipper.eulerAngles.z=side*0.42
                ball(root,orange,side*0.31,0.13,0.38,0.29,0.13,0.34)
            }
            if let id=state.equipped["accessory"]{accessory(id,root:root,face:face)}
            return root
        }
        let bodySize:(Float,Float,Float)
        switch state.animal {case .fox:bodySize=(0.44,0.76,0.43);case .rabbit:bodySize=(0.49,0.69,0.50);case .cat:bodySize=(0.62,0.55,0.55);case .bear:bodySize=(0.78,0.76,0.62);case .penguin:bodySize=(0.58,0.69,0.48)}
        ball(root,fur,0,0.83,0,bodySize.0,bodySize.1,bodySize.2)
        ball(root,cream,0,0.80,bodySize.2*0.78,bodySize.0*0.66,bodySize.1*0.66,0.16)
        for side:Float in [-1,1] {
            let arm=ball(root,fur,side*(bodySize.0*0.87),0.91,0.03,state.animal == .bear ? 0.29:0.19,state.animal == .cat ? 0.27:0.39,0.22);arm.eulerAngles.z=side*0.32
            let pawX:Float=state.animal == .bear ? 0.39:0.29
            let pawWidth:Float=state.animal == .rabbit ? 0.23:state.animal == .bear ? 0.34:0.26
            ball(root,fur,side*pawX,0.19,0.24,pawWidth,0.19,state.animal == .rabbit ? 0.43:0.32)
            if state.animal == .bear || state.animal == .cat {
                ball(root,cream,side*pawX,0.16,0.51,pawWidth*0.53,0.10,0.047)
                for toe in -1...1 {ball(root,cream,side*pawX+Float(toe)*0.08,0.25,0.51,0.035,0.035,0.025)}
            }
        }
        // Each species has its own silhouette and ears, tail or flippers.
        switch state.animal {
        case .fox,.cat:
            for side:Float in [-1,1] {
                let ear=roundedEar(root,fur,side*0.49,2.32,-0.03,cat:state.animal == .cat);ear.eulerAngles.z = -side*0.18
                let inset=roundedEar(root,inner,side*0.49,2.36,0.12,cat:state.animal == .cat);inset.scale=SCNVector3(0.63,0.68,0.38);inset.eulerAngles.z = -side*0.18
            }
            if state.animal == .fox {
                let tail=ball(root,fur,0.73,0.70,-0.47,0.38,0.83,0.37);tail.eulerAngles.z = -0.89
                let tip=ball(root,cream,1.14,1.07,-0.47,0.25,0.33,0.28);tip.eulerAngles.z = -0.89
            } else {
                let stripe=material(0x64878F)
                // The cat's curved tail is made from a smooth sweep, distinct from the fox.
                let points:[SCNVector3]=[.init(0.35,0.44,-0.43),.init(0.72,0.48,-0.53),.init(1.03,0.72,-0.55),.init(1.07,1.08,-0.55),.init(0.93,1.34,-0.55)]
                for i in 0..<points.count-1 {tube(root,i==points.count-2 ? stripe:fur,points[i],points[i+1],0.13)}
                for i in -1...1 {let brow=ball(root,stripe,Float(i)*0.17,2.25,0.36,0.045,0.10,0.028);brow.eulerAngles.z=Float(i)*0.18}
            }
        case .rabbit:
            for side:Float in [-1,1] {let e=ball(root,fur,side*0.32,2.55,-0.03,0.20,0.66,0.19);e.eulerAngles.z = -side*0.16;let i=ball(root,inner,side*0.32,2.55,0.14,0.115,0.48,0.05);i.eulerAngles.z = -side*0.16}
            ball(root,cream,0,0.49,-0.50,0.27,0.27,0.27)
        case .bear:
            for side:Float in [-1,1] {ball(root,fur,side*0.64,2.27,-0.03,0.31,0.31,0.24);ball(root,cream,side*0.66,2.29,0.15,0.19,0.19,0.09)}
        case .penguin:break
        }
        renderFace(face,animal:state.animal,root:root,fur:fur,cream:cream,inner:inner,dark:dark,white:white,orange:orange)
        if let id=state.equipped["accessory"] {accessory(id,root:root,face:face)}
        return root
    }
    @discardableResult static func roundedEar(_ root:SCNNode,_ material:SCNMaterial,_ x:Float,_ y:Float,_ z:Float,cat:Bool)->SCNNode {
        let path=UIBezierPath();let h:CGFloat=cat ? 0.45:0.64
        path.move(to:CGPoint(x:-0.30,y:-0.17));path.addQuadCurve(to:CGPoint(x:-0.06,y:h-0.06),controlPoint:CGPoint(x:-0.23,y:h*0.62));path.addQuadCurve(to:CGPoint(x:0.10,y:h-0.07),controlPoint:CGPoint(x:0.02,y:h+0.06));path.addQuadCurve(to:CGPoint(x:0.29,y:-0.17),controlPoint:CGPoint(x:0.24,y:h*0.35));path.addQuadCurve(to:CGPoint(x:-0.30,y:-0.17),controlPoint:CGPoint(x:0,y:-0.26));path.close()
        let g=SCNShape(path:path,extrusionDepth:0.20);g.chamferRadius=0.09
        return shape(root,g,material,x,y,z)
    }
    static func tube(_ root:SCNNode,_ material:SCNMaterial,_ a:SCNVector3,_ b:SCNVector3,_ radius:CGFloat) {
        let dx=b.x-a.x,dy=b.y-a.y,dz=b.z-a.z
        let length=sqrt(dx*dx+dy*dy+dz*dz)
        let n=shape(root,SCNCapsule(capRadius:radius,height:CGFloat(length)+radius*2),material,(a.x+b.x)/2,(a.y+b.y)/2,(a.z+b.z)/2)
        n.eulerAngles.z = -atan2(dx,dy);n.eulerAngles.x = atan2(dz,sqrt(dx*dx+dy*dy))
    }
    static func renderFace(_ face:PetFaceGeometry,animal:CompanionSpecies,root:SCNNode,fur:SCNMaterial,cream:SCNMaterial,inner:SCNMaterial,dark:SCNMaterial,white:SCNMaterial,orange:SCNMaterial){
        func ellipsoid(_ e:PetFaceGeometry.Ellipsoid,_ m:SCNMaterial){ball(root,m,e.x,e.y,e.z,e.rx,e.ry,e.rz)}
        ellipsoid(face.head,fur);for patch in face.patches{ellipsoid(patch,cream)}
        // Dark eyes and highlights are positioned relative to each actual face.
        for side:Float in [-1,1] {
            let eye=ball(root,dark,side*face.eyeX,face.eyeY,face.eyeZ(side),face.eyeRX,face.eyeRY,0.066);eye.name="eye-\(side)"
            let (x,y,z)=face.glint(side);let highlight=ball(root,white,x,y,z,0.022,0.025,0.013);highlight.name="glint-\(side)"
            let cx=side*face.cheekX,cy=face.cheekY
            ball(root,inner,cx,cy,face.front(cx,cy)+0.016,0.083,0.040,0.024)
            let by=face.eyeY+face.eyeRY+0.075,bx=side*face.eyeX
            let brow=ball(root,material(animal == .bear ? 0x98724F:animal == .fox ? 0xB87648:0x827B78),bx,by,face.front(bx,by)+0.012,0.060,0.017,0.022);brow.eulerAngles.z=side*0.12
        }
        let nz=face.front(0,face.noseY)
        if animal == .penguin {
            let beak=ball(root,orange,0,face.noseY,nz+0.06,0.145,0.075,0.16);beak.name="beak"
            ball(root,material(0xD98D42),0,face.noseY-0.043,nz+0.06,0.115,0.026,0.13)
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
            let collar=max(0.46,face.head.rx*0.73);shape(root,SCNTorus(ringRadius:CGFloat(collar),pipeRadius:0.115),red,0,1.30,0,1,1,0.93)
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
            let radius=face.head.rx+0.07
            for i in 0..<18 {
                let a=Float(i)*Float.pi/18,b=Float(i+1)*Float.pi/18
                let rise=face.head.ry+0.10
                tube(root,black,SCNVector3(cos(a)*radius,face.head.y+sin(a)*rise,-0.06),SCNVector3(cos(b)*radius,face.head.y+sin(b)*rise,-0.06),0.052)
            }
            for side:Float in [-1,1] {ball(root,purple,side*(radius+0.02),face.head.y-0.10,0.02,0.12,0.25,0.24);ball(root,black,side*(radius+0.08),face.head.y-0.10,0.02,0.075,0.19,0.18)}
        case "cap":
            ball(root,sage,0,head-0.13,0.02,0.46,0.24,0.40);ball(root,sage,0,head-0.22,0.38,0.46,0.045,0.35);ball(root,sage,0,head+0.09,0.02,0.06,0.04,0.06)
        case "satchel":
            let leather=material(0xC28D62),strap=material(0xA77956)
            let band=shape(root,SCNTorus(ringRadius:0.47,pipeRadius:0.042),strap,0,1.02,0,1,1,0.93);band.eulerAngles.z=0.62
            shape(root,SCNBox(width:0.43,height:0.36,length:0.19,chamferRadius:0.09),leather,0.39,0.84,0.48)
            shape(root,SCNBox(width:0.43,height:0.16,length:0.06,chamferRadius:0.04),strap,0.39,0.95,0.60)
            ball(root,gold,0.39,0.90,0.64,0.04,0.04,0.02)
        case "flower":
            for i in 0..<6 {let a=Float(i)*2*Float.pi/6;ball(root,material(0xFFF1D4),0.37+sin(a)*0.074,1.25+cos(a)*0.074,0.57,0.058,0.058,0.034)}
            ball(root,gold,0.37,1.25,0.60,0.055,0.055,0.034)
        case "beret":
            let felt=material(0xD4A98E)
            let cap=ball(root,felt,0.05,head-0.04,0.02,0.47,0.18,0.38);cap.eulerAngles.z = -0.15
            ball(root,felt,0.04,head+0.13,0.01,0.045,0.07,0.045)
        default:break
        }
    }
    static func scene(_ state:CompanionState,animated:Bool=false,focus:String="world")->SCNScene {
        let scene=SCNScene(),root=scene.rootNode
        let theme=CozyWorld.theme(state.equipped["background"])
        scene.background.contents=CozyWorld.gradient(theme)
        let avatar=SCNNode();avatar.name="companion-avatar";root.addChildNode(avatar)
        var center=SCNVector3(0,1.47,0),distance:Float=7.4
        if focus == "world" || focus == "background" {
            CozyWorld.build(root,state.equipped["background"])
            if focus == "world" {avatar.addChildNode(pet(state));avatar.position.y=0.04}
            else {center=SCNVector3(0,1.2,-0.6);distance=8.6}
        } else if focus == "accessory",let id=state.equipped["accessory"] {
            accessory(id,root:avatar,face:PetFaceGeometry(state.animal))
            let (lo,hi)=avatar.boundingBox
            center=SCNVector3((lo.x+hi.x)/2,(lo.y+hi.y)/2,(lo.z+hi.z)/2)
            distance=max(0.85, max(hi.x-lo.x,max(hi.y-lo.y,hi.z-lo.z))*2.3)
        } else {
            avatar.addChildNode(pet(state));distance=7.0
            shape(root,SCNCylinder(radius:1.28,height:0.12),material(0xE7D5B7),0,-0.06,0)
        }
        if animated {
            let up=SCNAction.moveBy(x:0,y:0.032,z:0,duration:1.45),down=SCNAction.moveBy(x:0,y:-0.032,z:0,duration:1.45)
            up.timingMode = .easeInEaseOut;down.timingMode = .easeInEaseOut
            avatar.runAction(.repeatForever(.sequence([up,down])))
        }
        let cam=SCNNode();cam.name="companion-camera";cam.camera=SCNCamera();cam.camera?.fieldOfView=36;cam.camera?.wantsHDR=false;cam.camera?.wantsExposureAdaptation=false;cam.camera?.exposureOffset=0;cam.camera?.zNear=0.1;cam.camera?.zFar=35
        cam.position=SCNVector3(center.x+distance*0.025,center.y+distance*0.16,center.z+distance);cam.look(at:center);root.addChildNode(cam)
        func light(_ type:SCNLight.LightType,_ intensity:CGFloat,_ tint:UInt32,_ x:Float,_ y:Float,_ z:Float,shadow:Bool=false){let n=SCNNode(),l=SCNLight();l.type=type;l.intensity=intensity;l.color=color(tint);if shadow{l.castsShadow=true;l.shadowRadius=7;l.shadowSampleCount=16;l.shadowMapSize=CGSize(width:1024,height:1024);l.shadowColor=UIColor.black.withAlphaComponent(0.20)};n.light=l;n.position=SCNVector3(x,y,z);n.look(at:SCNVector3(0,1.2,0));root.addChildNode(n)}
        light(.ambient,650,0xfff8ee,0,0,0);light(.directional,820,0xffecd5,-3,6,4,shadow:true);light(.directional,480,0xe2f1ff,3,2,4);light(.directional,350,0xfff4e8,0,4,-5)
        return scene
    }
}
@MainActor struct PetViewport:View {
    var state:CompanionState
    var interactive=false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scene:SCNScene?
    @State private var yaw:Float=0
    @State private var zoom:CGFloat=36
    @GestureState private var drag:CGFloat=0
    @GestureState private var pinch:CGFloat=1
    private func refresh(){scene=PetScene.scene(state,animated:interactive && !reduceMotion);applyTransform()}
    private func applyTransform(){scene?.rootNode.childNode(withName:"companion-avatar",recursively:false)?.eulerAngles.y=yaw+Float(drag)*0.012;scene?.rootNode.childNode(withName:"companion-camera",recursively:false)?.camera?.fieldOfView=max(29,min(43,zoom/pinch))}
    var body:some View {
        Group {if let scene {SceneView(scene:scene,pointOfView:scene.rootNode.childNode(withName:"companion-camera",recursively:false),options:[],preferredFramesPerSecond:interactive ? 30:15,antialiasingMode:.multisampling4X)} else {Color(uiColor:PetScene.color(PetScene.backdrop(state.equipped["background"]).0))}}
        .gesture(DragGesture(minimumDistance:6).updating($drag){value,gesture,_ in if interactive {gesture=value.translation.width}}.onEnded{value in if interactive {yaw+=Float(value.translation.width)*0.012;applyTransform()}})
        .simultaneousGesture(MagnificationGesture().updating($pinch){value,gesture,_ in if interactive{gesture=value}}.onEnded{value in if interactive{zoom=max(29,min(43,zoom/value));applyTransform()}})
        .onChange(of:drag){_,_ in applyTransform()}.onChange(of:pinch){_,_ in applyTransform()}
        .onAppear{refresh()}.onChange(of:state){_,_ in refresh()}.onDisappear{scene=nil}
        .accessibilityLabel(state.animal.title+" 3D 캐릭터")
    }
}
@MainActor struct PetThumbnail:View {
    var state:CompanionState
    var focus="portrait"
    @State private var image:UIImage?
    private static let cache:NSCache<NSString,UIImage> = {let cache=NSCache<NSString,UIImage>();cache.countLimit=40;cache.totalCostLimit=18*1024*1024;return cache}()
    private var key:String {"v16/"+focus+"/"+state.animal.rawValue+"/"+state.equipped.keys.sorted().map{$0+":"+(state.equipped[$0] ?? "")}.joined(separator:"/")}
    var body:some View {
        Group {if let image{Image(uiImage:image).resizable().scaledToFill()}else{Color(uiColor:PetScene.color(PetScene.backdrop(state.equipped["background"]).0)).overlay{ProgressView().controlSize(.small)}}}
        .clipped().task(id:key){let k=key as NSString;if let cached=Self.cache.object(forKey:k){image=cached;return};image=nil;await Task.yield();if Task.isCancelled{return};let renderer=SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil);renderer.scene=PetScene.scene(state,focus:focus);renderer.pointOfView=renderer.scene?.rootNode.childNodes.first(where:{$0.camera != nil});let size=focus=="world" ? CGSize(width:520,height:270):CGSize(width:320,height:320);let shot=renderer.snapshot(atTime:0,with:size,antialiasingMode:.multisampling4X);Self.cache.setObject(shot,forKey:k,cost:Int(size.width*size.height)*4);if !Task.isCancelled{image=shot}}
    }
}
