"""Exercise the actual Codable state model using Swift (no iOS frameworks needed)."""
import pathlib, subprocess, tempfile
root=pathlib.Path(__file__).resolve().parents[1]
a=(root/'Sources/App.swift').read_text();s=(root/'Sources/Studio.swift').read_text();r=(root/'Sources/References.swift').read_text()
c=(root/'Sources/Curriculum.swift').read_text()
parts=[a[a.index('struct Question:'):a.index('let ink =')],a[a.index('struct Session:'):a.index('struct Quiz:')],s[s.index('enum StudioMode:'):s.index('@Generable struct GeneratedLine')],r[r.index('extension Question {'):r.index('struct SoundPreferences:')],a[a.index('func normalize('):a.index('@MainActor final class Store:')],'let bank: [Question] = []', c]
checks=r'''
let legacy = """
{"level":"B1","placed":true,"xp":50,"coins":10,"reviews":[],"correct":{},"attempts":{},"days":{},"unlocked":false}
"""
var p=try JSONDecoder().decode(Progress.self,from:Data(legacy.utf8))
precondition(p.level=="B1" && p.xp==50 && p.quiz==nil)
let q=Question(level:"A1",skill:"읽기",prompt:"Hola.",answer:"Hello.",options:["Hello.","Bye."],explanation:"Tatoeba #1 (author) / #2 (author) · CC BY 2.0 FR · 난이도 추정 · 영어 번역\nHola. — Hello.")
var c=QuizCheckpoint(session:Session(title:"test",questions:[q,q],placement:true));c.index=1;c.input="Hello.";c.result=true;c.total=1;c.koreanTranslation="안녕하세요."
p.quiz=c;p.quizOpen=true;p.studioDrafts=["AI 자유 회화":StudioDraft(text:"Hola",turns:[Turn(user:false,text:"Hola.",lines:[ChatLine(spanish:"Hola.",korean:"안녕하세요.")])])]
let round=try JSONDecoder().decode(Progress.self,from:JSONEncoder().encode(p))
precondition(round.quiz?.session.id==c.session.id && round.quiz?.index==1 && round.quiz?.result==true && round.quiz?.input=="Hello." && round.quiz?.total==1)
precondition(round.studioDrafts?["AI 자유 회화"]?.turns.first?.lines.first?.korean=="안녕하세요.")
precondition(q.learningExplanation=="Hola. — Hello." && q.sourceReference!.contains("CC BY") && q.needsKoreanTranslation && q.answerAudio=="Hola.")
let verb=Question(level:"A1",skill:"문법",prompt:"hablar · 현재 직설법 · yo",answer:"hablo",options:[],explanation:"x")
precondition(verb.answerAudio=="hablo" && verb.questionAudio==nil)
print("Legacy migration, checkpoint and chat round-trip, attribution and audio selection: PASS")
let units=try JSONDecoder().decode([CurriculumUnit].self,from:Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[1])))
precondition(units.count==29 && units.first?.id=="a1-01")
let all=units.flatMap{u in skills.flatMap{u.questions($0)}}
precondition(all.count==696 && Set(all.map(\.id)).count==all.count)
for q in all {precondition(!q.answer.isEmpty && q.answerAudio != nil);if !q.options.isEmpty{precondition(q.options.contains(q.answer) && q.options.count>=3 && Set(q.options.map(normalize)).count==q.options.count)}}
let unit=units[0];var plan=CurriculumProgress(start:unit.id,strength:["단어":0.1,"문법":0.8])
precondition(plan.priority(unit,"단어")<plan.priority(unit,"문법"))
precondition(!plan.advanceIfReady(units))
for skill in skills {let questions=unit.questions(skill);for (i,q) in questions.enumerated(){plan.record(q,i<2)}}
precondition(!plan.mastered(unit) && !plan.advanceIfReady(units))
for skill in skills {let questions=unit.questions(skill);let retry=plan.nextQuestions(unit,skill);precondition(retry.count==2 && retry.allSatisfy{plan.marks[$0.id]?.correct==false});plan.record(questions[2],true)}
precondition(plan.mastered(unit) && plan.advanceIfReady(units) && plan.unitID==units[1].id)
let before=plan.marks;plan.record(unit.questions("단어")[3],true);precondition(plan.marks==before)
p.curriculum=plan;let restored=try JSONDecoder().decode(Progress.self,from:JSONEncoder().encode(p));precondition(restored.curriculum?.unitID==units[1].id && restored.curriculum?.marks==plan.marks)
let matching=Question(level:"A1",skill:"읽기",prompt:"Hola, María.",answer:"안녕, 마리아.",options:[],explanation:"안녕, 마리아.",audio:"Hola, María.")
let mismatch=Question(level:"A1",skill:"읽기",prompt:"El elefante duerme.",answer:"코끼리가 자요.",options:[],explanation:"x",audio:"El elefante duerme.")
precondition(curriculumMatches(matching,unit) && !curriculumMatches(mismatch,unit))
precondition(!containsPhrase(["hola"],in:spanishTokens("holanda")))
print("29 units, 696 core exercises, unique keys, weak-skill prioritization, mastery gate, advancement, migration and topic matching: PASS")
'''
with tempfile.TemporaryDirectory() as d:
    f=pathlib.Path(d)/'main.swift';f.write_text('import Foundation\n'+'\n'.join(parts)+checks)
    binary=pathlib.Path(d)/'test';subprocess.run(['swiftc',str(f),'-o',str(binary)],check=True);subprocess.run([str(binary),str(root/'Sources/Curriculum.json')],check=True)
