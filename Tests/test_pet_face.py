"""Check actual Swift face layout without requiring SceneKit / iOS."""
from pathlib import Path
import subprocess
import tempfile

root=Path(__file__).resolve().parents[1]
program=r'''
import Foundation
for species in CompanionSpecies.allCases {
    let face=PetFaceGeometry(species)
    for side:Float in [-1,1] {
        let x=side*face.eyeX,y=face.eyeY,z=face.eyeZ(side)
        precondition(z > face.front(x,y), "buried eye: \(species)")
        // Sample the central 70% of the projected pupil. Its visible front
        // must remain in front of the head and any muzzle / eye patches.
        for i in -7...7 {for j in -7...7 {
            let u=Float(i)/10,v=Float(j)/10,q=u*u+v*v
            if q>0.49 {continue}
            let front=z+0.066*sqrt(1-q)
            precondition(front>face.front(x+u*face.eyeRX,y+v*face.eyeRY), "occluded pupil: \(species)")
        }}
        let (gx,gy,gz)=face.glint(side)
        precondition(gz>face.front(gx,gy), "hidden highlight: \(species)")
        precondition(face.glassesZ-0.021>z+0.066, "glasses intersect eye: \(species)")
    }
    precondition(face.front(0,face.noseY)>0 && face.front(0,face.mouthY)>0)
    print("\(species.rawValue): eye surface, highlights and glasses clearance OK")
}
'''
with tempfile.TemporaryDirectory() as tmp:
    tmp=Path(tmp);main=tmp/'main.swift';main.write_text(program)
    subprocess.run(['swiftc',str(root/'Sources/CompanionState.swift'),str(root/'Sources/PetFaceGeometry.swift'),str(main),'-o',str(tmp/'test')],check=True)
    subprocess.run([str(tmp/'test')],check=True)
