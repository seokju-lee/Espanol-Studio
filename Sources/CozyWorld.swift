import SwiftUI
import SceneKit
import UIKit

// Original miniature dioramas, built from geometry rather than a flat wallpaper.
@MainActor enum CozyWorld {
    struct Theme {
        let sky:UInt32, horizon:UInt32, grass:UInt32, edge:UInt32, warm:UInt32
        let name:String
    }
    static func theme(_ id:String?)->Theme {
        switch id {
        case "sky":return .init(sky:0xB8DFEE,horizon:0xFFF4D6,grass:0xA4C98B,edge:0xD0DFAB,warm:0xF6C481,name:"봄날의 초원")
        case "sunset":return .init(sky:0xE8ACB6,horizon:0xFFE3B5,grass:0xB3C59B,edge:0xE6C2A2,warm:0xF6B879,name:"노을빛 마을")
        case "night":return .init(sky:0x4C648B,horizon:0xA2B0C5,grass:0x839C98,edge:0xB4C1B5,warm:0xFFE1A4,name:"별빛 캠핑")
        case "forest":return .init(sky:0xA7D3C8,horizon:0xE8E8BA,grass:0x83B38D,edge:0xB0CDA0,warm:0xF5D7A0,name:"숲속 오솔길")
        case "room":return .init(sky:0xD8E5D5,horizon:0xFFF2DE,grass:0xD9B68E,edge:0xF0D5AE,warm:0xF6D1A0,name:"햇살 공부방")
        case "cafe":return .init(sky:0xB7DAD9,horizon:0xF8E4C8,grass:0xD4BA98,edge:0xE9D6B6,warm:0xE8A99A,name:"작은 카페")
        default:return .init(sky:0xC6E1EC,horizon:0xFFF0D9,grass:0x9AC38E,edge:0xCFDCA3,warm:0xF9C68F,name:"나의 작은 정원")
        }
    }
    static func mat(_ c:UInt32)->SCNMaterial {PetScene.material(c)}
    static func box(_ p:SCNNode,_ c:UInt32,_ x:Float,_ y:Float,_ z:Float,_ w:CGFloat,_ h:CGFloat,_ d:CGFloat,_ round:CGFloat=0.05)->SCNNode {
        PetScene.shape(p,SCNBox(width:w,height:h,length:d,chamferRadius:round),mat(c),x,y,z)
    }
    static func sphere(_ p:SCNNode,_ c:UInt32,_ x:Float,_ y:Float,_ z:Float,_ a:Float,_ b:Float,_ d:Float)->SCNNode {let g=SCNSphere(radius:1);g.segmentCount=16;return PetScene.shape(p,g,mat(c),x,y,z,a,b,d)}
    static func cylinder(_ p:SCNNode,_ c:UInt32,_ x:Float,_ y:Float,_ z:Float,_ r:CGFloat,_ h:CGFloat)->SCNNode {PetScene.shape(p,SCNCylinder(radius:r,height:h),mat(c),x,y,z)}
    static func gradient(_ theme:Theme)->UIImage {
        let format=UIGraphicsImageRendererFormat();format.scale=1;format.opaque=true
        return UIGraphicsImageRenderer(size:CGSize(width:512,height:512),format:format).image{context in
            let colors=[PetScene.color(theme.sky).cgColor,PetScene.color(theme.horizon).cgColor] as CFArray
            if let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors,locations:[0,1]){context.cgContext.drawLinearGradient(g,start:CGPoint(x:0,y:0),end:CGPoint(x:0,y:512),options:[])}
        }
    }
    static func flower(_ p:SCNNode,_ x:Float,_ z:Float,_ c:UInt32,_ h:Float=0.22) {
        _=cylinder(p,0x588A63,x,h/2,z,0.022,CGFloat(h))
        let leaf=sphere(p,0x6EAC75,x+0.065,h*0.48,z,0.095,0.033,0.045);leaf.eulerAngles.z=0.55
        let flower=SCNNode();flower.position=SCNVector3(x,h,z);p.addChildNode(flower)
        for i in 0..<5 {let a=Float(i)*2*Float.pi/5;_=sphere(flower,c,sin(a)*0.075,cos(a)*0.075,0,0.058,0.058,0.038)}
        _=sphere(flower,0xF6CA64,0,0,0.035,0.045,0.045,0.035)
    }
    static func tree(_ p:SCNNode,_ x:Float,_ z:Float,_ scale:Float,_ c:UInt32,fruit:Bool=false) {
        let n=SCNNode();n.position=SCNVector3(x,0,z);n.scale=SCNVector3(scale,scale,scale);p.addChildNode(n)
        _=cylinder(n,0x9F7657,0,0.78,0,0.14,1.56)
        _=sphere(n,c,0,1.85,0,0.70,0.85,0.64)
        _=sphere(n,c,-0.43,1.62,0.06,0.47,0.57,0.47)
        _=sphere(n,c,0.43,1.68,-0.02,0.45,0.59,0.43)
        _=sphere(n,0xA8CC8C,-0.20,2.18,0.11,0.40,0.39,0.42)
        if fruit {for (a,b,d) in [(Float(-0.36),Float(1.7),Float(0.45)),(0.33,1.91,0.46),(0.04,1.45,0.55)]{_=sphere(n,0xECA47D,a,b,d,0.105,0.11,0.10);_=sphere(n,0x729B63,a+0.04,b+0.1,d,0.065,0.025,0.04)}}
    }
    static func fence(_ p:SCNNode,_ x:Float,_ z:Float,_ count:Int) {
        for i in 0..<count {_=box(p,0xF9E7C7,x+Float(i)*0.32,0.29,z,0.11,0.56,0.12,0.035)}
        for y:Float in [0.18,0.38] {_=box(p,0xF9E7C7,x+Float(count-1)*0.16,y,z-0.015,CGFloat(count-1)*0.32+0.1,0.075,0.08,0.02)}
    }
    static func cottage(_ p:SCNNode,_ x:Float,_ z:Float,_ color:UInt32) {
        let n=SCNNode();n.position=SCNVector3(x,0,z);p.addChildNode(n)
        _=box(n,0xF8E5C8,0,0.76,0,1.75,1.52,1.38,0.10)
        for side:Float in [-1,1] {let roof=box(n,color,side*0.49,1.67,0,1.23,0.18,1.75,0.05);roof.eulerAngles.z = -side*0.48}
        _=box(n,0xAD8872,0,0.49,0.71,0.44,0.89,0.12,0.08);_=sphere(n,0xE6BD74,0.13,0.43,0.80,0.043,0.043,0.03)
        for x:Float in [-0.58,0.58]{_=box(n,0xB4D6DD,x,0.96,0.72,0.42,0.45,0.12,0.055);_=box(n,0xFFF4DC,x,0.96,0.80,0.045,0.42,0.025,0.01);_=box(n,0xFFF4DC,x,0.96,0.80,0.40,0.045,0.025,0.01);_=box(n,0xC18E6B,x,0.67,0.82,0.49,0.14,0.19,0.04);for j in 0..<3 {flower(n,x+Float(j-1)*0.12,0.85,0xEFBAA7,0.15)}}
        _=box(n,0xC68F77,0.54,1.93,-0.35,0.26,0.49,0.33,0.03)
    }
    static func mushroom(_ p:SCNNode,_ x:Float,_ z:Float,_ c:UInt32) {
        _=cylinder(p,0xF4DFBF,x,0.14,z,0.07,0.28);_=sphere(p,c,x,0.27,z,0.18,0.10,0.17)
        for (dx,dz) in [(Float(-0.07),Float(0.035)),(0.06,0.05),(0.03,-0.075)]{_=sphere(p,0xFFF0DA,x+dx,0.35,z+dz,0.035,0.015,0.035)}
    }
    static func lamp(_ p:SCNNode,_ x:Float,_ z:Float) {
        _=cylinder(p,0x987E6C,x,0.55,z,0.045,1.1);_=box(p,0xFFE3A3,x,1.16,z,0.23,0.30,0.23,0.06);_=sphere(p,0x9C7964,x,1.34,z,0.17,0.07,0.17)
    }
    static func plant(_ p:SCNNode,_ x:Float,_ z:Float,_ y:Float=0) {
        _=PetScene.shape(p,SCNCone(topRadius:0.21,bottomRadius:0.15,height:0.33),mat(0xD69B80),x,y+0.17,z)
        for i in 0..<5 {let a=Float(i)*2*Float.pi/5;let l=sphere(p,i%2==0 ? 0x75A783:0x92BC86,x+sin(a)*0.13,y+0.48,z+cos(a)*0.12,0.11,0.23,0.055);l.eulerAngles.z = -sin(a)*0.55;l.eulerAngles.x=cos(a)*0.4}
    }
    static func build(_ p:SCNNode,_ id:String?) {
        let t=theme(id)
        // Oversized terrain prevents the empty-space pedestal look when zooming.
        _=cylinder(p,t.edge,0,-0.24,0,4.5,0.38)
        _=cylinder(p,t.grass,0,-0.075,0,4.42,0.15)
        if id == "room" || id == "cafe" {
            for i in -6...6 {_=box(p,i%2==0 ? 0xDEC09D:0xD5B28E,Float(i)*0.56,0.005,0,0.55,0.035,7.5,0.01)}
            _=box(p,id == "room" ? 0xE5EAD4:0xF6D9C6,0,1.5,-2.65,7.8,3.0,0.15,0.08)
            _=box(p,0xF7EAD2,-1.55,1.98,-2.54,1.58,1.30,0.14,0.08)
            _=box(p,0xB3DCE4,-1.55,1.98,-2.44,1.38,1.10,0.08,0.04)
            _=box(p,0xFFF6DF,-1.55,1.98,-2.37,0.07,1.10,0.045,0.015);_=box(p,0xFFF6DF,-1.55,1.98,-2.37,1.38,0.07,0.045,0.015)
            _=box(p,0xB88A68,1.85,0.91,-1.95,1.47,0.14,0.72,0.06)
            for x:Float in [1.26,2.42] {for z:Float in [-2.19,-1.69] {_=box(p,0xB88A68,x,0.44,z,0.11,0.88,0.11,0.03)}}
            plant(p,2.32,-1.98,0.98);plant(p,-2.7,-1.3)
            for i in 0..<4 {let book=box(p,[UInt32(0xB5C9A9),0xEAAFA6,0x8FB6C7,0xE7C88C][i],1.32+Float(i)*0.13,1.15,-1.96,0.11,0.34,0.23,0.018);book.eulerAngles.z=Float(i%2)*0.08}
            if id == "cafe" {_=cylinder(p,0xFAEBD9,-1.9,0.62,-0.7,0.45,0.10);_=cylinder(p,0xA48671,-1.9,0.30,-0.7,0.07,0.60);_=cylinder(p,0xE9AF99,-1.9,0.78,-0.7,0.12,0.22);_=cylinder(p,0x966B56,-1.9,0.89,-0.7,0.095,0.025)}
            _=sphere(p,id == "room" ? 0xB3C7A3:0xE9B9AF,0,0.035,0,1.45,0.045,1.10)
            return
        }
        // A subtle stepping-stone path, garden edge, layered trees and furniture.
        for i in 0..<5 {let x=Float(i%2)*0.11-0.055;_=sphere(p,0xE8D7B9,x,0.015,0.86+Float(i)*0.48,0.38,0.045,0.22)}
        tree(p,-2.0,-1.45,1.04,id=="night" ? 0x658F84:0x83B77A,fruit:id != "night")
        tree(p,2.25,-1.9,1.10,id=="night" ? 0x759B8F:0x88B77B)
        tree(p,-3.05,-2.75,0.95,0x92B59C);tree(p,3.08,-2.85,0.9,0x9ABC96)
        fence(p,-2.9,-0.9,4);fence(p,1.65,-0.95,4)
        switch id {
        case "sunset":cottage(p,0.3,-2.85,0xC9897B);lamp(p,1.76,-0.40)
        case "night":
            let tent=PetScene.shape(p,SCNCone(topRadius:0,bottomRadius:0.95,height:1.58),mat(0xEAC79A),0.52,0.79,-2.35,1,1,0.75);tent.eulerAngles.y=0.12
            _=sphere(p,0x8A786E,0.52,0.37,-1.73,0.30,0.40,0.06);lamp(p,-1.75,-0.55);lamp(p,1.75,-0.45)
            for i in 0..<12 {let x=Float(i%6)*0.88-2.2,y=Float(i/6)*0.7+3.05;_=sphere(p,0xFFF1B5,x,y,-3.6,0.033,0.033,0.025)}
            _=sphere(p,0xFBE6AC,2.1,3.8,-3.8,0.30,0.30,0.06)
        case "forest":for i in 0..<4 {mushroom(p,-1.85+Float(i)*0.20,0.55+Float(i%2)*0.21,0xDC9B82)};_=box(p,0xC29C76,1.85,0.32,-0.15,0.94,0.12,0.46,0.05);for x:Float in [1.55,2.15] {_=box(p,0xAB876D,x,0.14,-0.15,0.10,0.28,0.35,0.03)}
        default:cottage(p,0.25,-3.0,id=="sky" ? 0x91B7AD:0xD8A085)
        }
        for i in 0..<12 {let sign:Float=i%2==0 ? -1:1;let x=sign*(1.35+Float(i%3)*0.27),z=Float(i/3)*0.38-0.40;flower(p,x,z,[UInt32(0xF8D69D),0xEBA6AC,0xF4EEE0,0xC5B6E7][i%4],0.18+Float(i%3)*0.045)}
        for side:Float in [-1,1] {_=sphere(p,0x8FB584,side*2.55,0.17,0.4,0.43,0.24,0.32);_=sphere(p,0xA7C894,side*2.85,0.13,0.72,0.32,0.19,0.28)}
    }
}
