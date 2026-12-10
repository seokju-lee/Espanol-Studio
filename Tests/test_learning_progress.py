"""Run actual curriculum ledger with a minimal synthetic question fixture."""
import pathlib, subprocess, tempfile
root=pathlib.Path(__file__).resolve().parents[1]
s=(root/'Sources/Curriculum.swift').read_text()
mark=s[s.index('struct CurriculumMark:'):s.index('struct CurriculumProgress:')]
ledger=s[s.index('struct CurriculumProgress:'):s.index('    var finished:Bool')]+ '\n}'
fixture='''import Foundation
struct Question { let curriculumKey:String? }
struct CurriculumUnit { let id:String; let stageLabel:String; func questions(_ skill:String)->[Question] { [Question(curriculumKey:id+"/"+skill)] } }
let skills=["word","grammar"]
func roundEligible(_ q:Question)->Bool { true }
'''
checks='''
let u=CurriculumUnit(id:"a1",stageLabel:"A1.1"), v=CurriculumUnit(id:"a2",stageLabel:"A2.1")
let q=u.questions("word")[0], t=Date(timeIntervalSince1970:1800000000)
var p=CurriculumProgress(start:u.id)
precondition(p.learnedStatus(units:[u,v]).total==4)
p.recordPractice(q,true,unitID:u.id,independent:false,now:t)
precondition(p.learnedStatus(units:[u]).learned==0)
for _ in 0..<133 { p.record(q,true,now:t) }
precondition(p.learnedStatus(units:[u,u]).learned==1 && p.learnedStatus(units:[u,u]).total==2)
precondition(p.masteryStatus(units:[u]).correct==0)
p.record(q,true,now:t.addingTimeInterval(86400));p.record(q,true,now:t.addingTimeInterval(4*86400))
precondition(p.masteryStatus(units:[u]).correct==1)
p.record(q,false,now:t.addingTimeInterval(11*86400))
precondition(p.masteryStatus(units:[u]).correct==0 && p.learnedStatus(units:[u]).learned==1)
precondition(p.learnedStatus(units:[v]).learned==0 && p.learnedStatus(units:[u,v]).learned==1)
let restored=try JSONDecoder().decode(CurriculumProgress.self,from:JSONEncoder().encode(p))
precondition(restored.learnedStatus(units:[u],selectedSkills:["word"]).learned==1)
print("Learning progress: fixed denominator, unique IDs, independent answers, repeat, lapse, persistence: PASS")
'''
with tempfile.TemporaryDirectory() as d:
    f=pathlib.Path(d)/'main.swift';f.write_text(fixture+mark+ledger+checks)
    subprocess.run(['swift',str(f)],check=True)
