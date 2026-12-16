"""Verify real Foundation-only tile, hint and grading helpers without iOS SDK."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
app = (root / 'Sources/App.swift').read_text()
rounds = (root / 'Sources/StudyRounds.swift').read_text()
curriculum = (root / 'Sources/Curriculum.swift').read_text()
references = (root / "Sources/References.swift").read_text()
parts = [
    references[references.index("extension Question {"):references.index("struct SoundPreferences:")],
    app[app.index("struct Session: Codable"):app.index("extension Progress {", app.index("struct QuizCheckpoint:"))],
    "let skills = [\"문법\"]",
    app[app.index('struct Question:'):app.index('let levels =')],
    app[app.index('func normalize('):app.index('extension Progress {')],
    rounds[rounds.index('func shuffleStudyQuestion('):rounds.index('func roundEligible(')],
    curriculum[curriculum.index('func hasKoreanMeaning('):curriculum.index('extension Question {', curriculum.index('func hasKoreanMeaning('))],
]
checks = r'''
let tiles = ["¿Cómo", "estás?", "!", "María,"]
let q=Question(level:"A1",skill:"문법",prompt:"마리아, 어떻게 지내?",answer:"¿Cómo estás? María,",options:[],explanation:"unrelated",curriculumKey:"a1-01/문법/0",wordTiles:tiles)
precondition(grammarVisibleIndices(tiles)==[0,1,3])
precondition(grammarTileLabel("¡ÁRBOL!")=="árbol")
precondition(grammarTileLabel("NIÑO.")=="niño")
precondition(grammarTileKey("  ¿Cómo estás? ! MARÍA,  ")=="cómo estás maría")
precondition(assessAnswer(tileSentence(tiles,[0,1,3]),q).correct)
precondition(assessAnswer("CÓMO ESTÁS MARÍA",q).correct)
precondition(!assessAnswer("maría estás cómo",q).correct)
precondition(!assessAnswer("como estas maria",q).correct)
precondition(!assessAnswer("cómo estás",q).correct)
precondition(assessAnswer("cómo estás maría",q).advice==nil)
precondition(grammarReordered([0,1,3],source:0,target:3)==[1,3,0])
precondition(grammarReordered([0,1,3],source:3,target:0)==[3,0,1])
precondition(grammarReordered([0,1,3],source:0,target:0)==nil)
precondition(grammarReordered([0,1,3],source:2,target:0)==nil)
precondition(grammarReordered([0,1,3],source:0,target:2)==nil)
let repeatTiles=["La", "la", "vi."]
precondition(grammarReordered([0,1,2],source:1,target:0)==[1,0,2])
let restored=try JSONDecoder().decode(Question.self,from:JSONEncoder().encode(q))
precondition(restored==q && restored.id==q.id && restored.wordTiles==tiles)
for _ in 0..<200 {
    let shuffled=shuffleStudyQuestion(q)
    precondition(shuffled.id==q.id && shuffled.answer==q.answer && shuffled.wordTiles!.sorted()==tiles.sorted())
    precondition(grammarTileKey(shuffled.wordTiles!.joined(separator:" ")) != grammarTileKey(q.answer))
}
let allSame=Question(level:"A1",skill:"문법",prompt:"예",answer:"Sí sí.",options:[],explanation:"",wordTiles:["Sí","sí."])
precondition(grammarTileKey(shuffleStudyQuestion(allSame).wordTiles!.joined(separator:" "))=="sí sí")
precondition(q.studyMask=="c▁▁▁ e▁▁▁▁ m▁▁▁▁")
precondition(q.studyGhost(stage:3)=="cómo estás maría")
let question=Question(level:"A1",skill:"문법",prompt:"어떻게 지내?",answer:"¿Cómo estás?",options:[],explanation:"",wordTiles:["¿Cómo","estás?"])
precondition(question.studyHint(unitNote:"UNRELATED-UNIT-NOTE").contains("의문사"))
precondition(!question.studyHint(unitNote:"UNRELATED-UNIT-NOTE").contains("UNRELATED"))
let preference=Question(level:"A1",skill:"문법",prompt:"나는 음악을 좋아해.",answer:"Me gusta la música.",options:[],explanation:"",wordTiles:["Me","gusta","la","música."])
precondition(preference.studyHint().contains("gustar") && !preference.studyHint().contains(preference.answer))
let fallback=Question(level:"A1",skill:"문법",prompt:"비가 와요.",answer:"Llueve mucho.",options:[],explanation:"",wordTiles:["Llueve","mucho."])
precondition(fallback.studyHint(unitNote:"wrong").contains("비인칭 동사") && !fallback.studyHint(unitNote:"wrong").contains("wrong"))
let semantic=Question(level:"A1",skill:"문법",prompt:"오늘 학교에 가요.",answer:"Hoy camino a clase.",options:[],explanation:"",wordTiles:["Hoy","camino","a","clase."])
precondition(semantic.studyHint(vocabulary:["hoy":"오늘","clase":"수업","perro":"개"]).contains("hoy: 오늘"))
precondition(!semantic.studyHint(vocabulary:["perro":"개"]).contains("perro"))
precondition(!semantic.studyHint().contains("글자 수"))
precondition(semantic.feedbackExplanation=="오늘 학교에 가요.")
let word=Question(level:"A1",skill:"단어",prompt:"casa",answer:"집",options:["집","학교"],explanation:"")
precondition(word.studyHint(example:"Mi casa es grande.").contains("Mi casa es grande."))
precondition(assessAnswer("집",word).correct && !assessAnswer("학교",word).correct)
let dictation=Question(level:"A1",skill:"듣기",prompt:"받아쓰기",answer:"¿Cómo estás?",options:[],explanation:"",audio:"¿Cómo estás?")
precondition(dictation.studyGhost(stage:3)=="¿Cómo estás?" && dictation.studyHint().contains("들"))
precondition(assessAnswer("como estas",dictation).correct && assessAnswer("como estas",dictation).accent)
var checkpoint=QuizCheckpoint(session:Session(title:"test",questions:[semantic]))
precondition(checkpoint.registerAnswer("wrong",correct:false))
precondition(checkpoint.canAnswerAgain && checkpoint.remainingAttempts==2 && checkpoint.answerRevealed != true)
checkpoint=try JSONDecoder().decode(QuizCheckpoint.self,from:JSONEncoder().encode(checkpoint))
precondition(!checkpoint.registerAnswer("wrong again",correct:false))
precondition(checkpoint.canAnswerAgain && checkpoint.remainingAttempts==1 && checkpoint.answerRevealed != true)
precondition(!checkpoint.registerAnswer("third wrong",correct:false))
precondition(checkpoint.remainingAttempts==0 && checkpoint.answerRevealed==true)
precondition(!checkpoint.canAnswerAgain && checkpoint.total==0 && checkpoint.missedPositions==[0])
precondition(!checkpoint.registerAnswer(semantic.answer,correct:true))
checkpoint=try JSONDecoder().decode(QuizCheckpoint.self,from:JSONEncoder().encode(checkpoint))
precondition(checkpoint.answerRevealed==true && !checkpoint.canAnswerAgain)
precondition(checkpoint.startRetryIfNeeded() && checkpoint.answerRevealed==nil && checkpoint.canAnswerAgain)
precondition(checkpoint.remainingAttempts==3)
precondition(checkpoint.registerAnswer(semantic.answer,correct:true) && checkpoint.total==1)
var second=QuizCheckpoint(session:Session(title:"second",questions:[semantic]))
precondition(second.registerAnswer("wrong",correct:false))
precondition(second.registerAnswer(semantic.answer,correct:true) && second.total==1 && !second.canAnswerAgain && second.answerRevealed != true)
var third=QuizCheckpoint(session:Session(title:"third",questions:[semantic]))
precondition(third.registerAnswer("wrong",correct:false))
precondition(!third.registerAnswer("wrong again",correct:false))
precondition(third.registerAnswer(semantic.answer,correct:true) && third.total==1 && third.answerRevealed != true)
var legacy=QuizCheckpoint(session:Session(title:"legacy",questions:[semantic]));legacy.result=false
precondition(legacy.remainingAttempts==2 && legacy.canAnswerAgain)
precondition(!legacy.registerAnswer("wrong again",correct:false) && legacy.remainingAttempts==1)
var placement=QuizCheckpoint(session:Session(title:"placement",questions:[semantic],placement:true))
precondition(placement.registerAnswer("wrong",correct:false) && !placement.canAnswerAgain && placement.wrongSubmissions==nil)
print("Grammar tiles: lowercase, punctuation, accents, repeated words, reordering, shuffle, grading, hints, Codable and non-tile regressions: PASS")
'''
with tempfile.TemporaryDirectory() as d:
    f=Path(d)/'main.swift'
    f.write_text('import Foundation\n'+'\n'.join(parts)+checks)
    subprocess.run(['swift',str(f)],check=True)
