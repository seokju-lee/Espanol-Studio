"""Verify real Foundation-only tile, hint and grading helpers without iOS SDK."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
app = (root / 'Sources/App.swift').read_text()
rounds = (root / 'Sources/StudyRounds.swift').read_text()
curriculum = (root / 'Sources/Curriculum.swift').read_text()
parts = [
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
precondition(fallback.studyHint(unitNote:"wrong").contains("6 · 5") && !fallback.studyHint(unitNote:"wrong").contains("wrong"))
let word=Question(level:"A1",skill:"단어",prompt:"casa",answer:"집",options:["집","학교"],explanation:"")
precondition(word.studyHint(example:"Mi casa es grande.").contains("Mi casa es grande."))
precondition(assessAnswer("집",word).correct && !assessAnswer("학교",word).correct)
let dictation=Question(level:"A1",skill:"듣기",prompt:"받아쓰기",answer:"¿Cómo estás?",options:[],explanation:"",audio:"¿Cómo estás?")
precondition(dictation.studyGhost(stage:3)=="¿Cómo estás?" && dictation.studyHint().contains("들"))
precondition(assessAnswer("como estas",dictation).correct && assessAnswer("como estas",dictation).accent)
print("Grammar tiles: lowercase, punctuation, accents, repeated words, reordering, shuffle, grading, hints, Codable and non-tile regressions: PASS")
'''
with tempfile.TemporaryDirectory() as d:
    f=Path(d)/'main.swift'
    f.write_text('import Foundation\n'+'\n'.join(parts)+checks)
    subprocess.run(['swift',str(f)],check=True)
