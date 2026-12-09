"""Exercise the actual Codable state model using Swift (no iOS frameworks needed)."""
import pathlib, subprocess, tempfile
root=pathlib.Path(__file__).resolve().parents[1]
a=(root/'Sources/App.swift').read_text();s=(root/'Sources/Studio.swift').read_text();r=(root/'Sources/References.swift').read_text()
parts=[a[a.index('struct Question:'):a.index('let ink =')],a[a.index('struct Session:'):a.index('struct Quiz:')],s[s.index('enum StudioMode:'):s.index('@Generable struct GeneratedLine')],r[r.index('extension Question {'):r.index('struct SoundPreferences:')]]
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
'''
with tempfile.TemporaryDirectory() as d:
    f=pathlib.Path(d)/'main.swift';f.write_text('import Foundation\n'+'\n'.join(parts)+checks)
    subprocess.run(['swift',str(f)],check=True)
