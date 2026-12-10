import Foundation

// Shared, testable face geometry. Coordinates are in pet-local space; +Z faces camera.
struct PetFaceGeometry {
    struct Ellipsoid {
        let x:Float,y:Float,z:Float,rx:Float,ry:Float,rz:Float
        init(_ x:Float,_ y:Float,_ z:Float,_ rx:Float,_ ry:Float,_ rz:Float){self.x=x;self.y=y;self.z=z;self.rx=rx;self.ry=ry;self.rz=rz}
        func front(_ px:Float,_ py:Float)->Float? {
            let q=pow((px-x)/rx,2)+pow((py-y)/ry,2)
            guard q<=1 else{return nil};return z+rz*sqrt(max(0,1-q))
        }
    }
    let head:Ellipsoid
    let patches:[Ellipsoid]
    let eyeX:Float,eyeY:Float,eyeRX:Float,eyeRY:Float
    let noseY:Float,mouthY:Float,cheekX:Float,cheekY:Float
    init(_ animal:CompanionSpecies){
        switch animal {
        case .fox:
            head=Ellipsoid(0,1.82,0,0.69,0.62,0.57);patches=[Ellipsoid(-0.25,1.61,0.40,0.45,0.27,0.23),Ellipsoid(0.25,1.61,0.40,0.45,0.27,0.23)]
            (eyeX,eyeY,eyeRX,eyeRY)=(0.27,1.94,0.075,0.105);(noseY,mouthY,cheekX,cheekY)=(1.68,1.56,0.46,1.68)
        case .rabbit:
            head=Ellipsoid(0,1.82,0,0.63,0.70,0.60);patches=[Ellipsoid(0,1.58,0.47,0.40,0.27,0.20)]
            (eyeX,eyeY,eyeRX,eyeRY)=(0.265,1.98,0.074,0.115);(noseY,mouthY,cheekX,cheekY)=(1.69,1.55,0.42,1.72)
        case .cat:
            head=Ellipsoid(0,1.82,0,0.82,0.56,0.60);patches=[Ellipsoid(-0.16,1.62,0.46,0.25,0.20,0.18),Ellipsoid(0.16,1.62,0.46,0.25,0.20,0.18)]
            (eyeX,eyeY,eyeRX,eyeRY)=(0.35,1.92,0.102,0.089);(noseY,mouthY,cheekX,cheekY)=(1.71,1.59,0.54,1.70)
        case .bear:
            head=Ellipsoid(0,1.82,0,0.83,0.71,0.66);patches=[Ellipsoid(0,1.60,0.60,0.36,0.25,0.16)]
            (eyeX,eyeY,eyeRX,eyeRY)=(0.35,1.98,0.090,0.110);(noseY,mouthY,cheekX,cheekY)=(1.68,1.54,0.54,1.74)
        case .penguin:
            head=Ellipsoid(0,1.96,-0.03,0.65,0.56,0.56);patches=[Ellipsoid(-0.25,1.93,0.42,0.34,0.35,0.20),Ellipsoid(0.25,1.93,0.42,0.34,0.35,0.20)]
            (eyeX,eyeY,eyeRX,eyeRY)=(0.235,2.04,0.070,0.085);(noseY,mouthY,cheekX,cheekY)=(1.82,1.76,0.43,1.85)
        }
    }
    var surfaces:[Ellipsoid]{[head]+patches}
    func front(_ x:Float,_ y:Float)->Float {surfaces.compactMap{$0.front(x,y)}.max() ?? 0}
    // Use a shallow lens at the surface, rather than a fixed global Z.
    func eyeZ(_ side:Float)->Float {front(side*eyeX,eyeY)+0.024}
    func glint(_ side:Float)->(Float,Float,Float){
        let dx = -eyeRX*0.28, dy=eyeRY*0.36
        let z=eyeZ(side)+0.066*sqrt(1-pow(dx/eyeRX,2)-pow(dy/eyeRY,2))+0.008
        return (side*eyeX+dx,eyeY+dy,z)
    }
    var glassesZ:Float {max(front(0,eyeY),eyeZ(1)+0.066)+0.075}
    var top:Float {head.y+head.ry}
}
