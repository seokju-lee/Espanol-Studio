"""Exercise the actual Codable state model using Swift (no iOS frameworks needed)."""
import pathlib, subprocess, tempfile
root=pathlib.Path(__file__).resolve().parents[1]
a=(root/'Sources/App.swift').read_text();s=(root/'Sources/Studio.swift').read_text();r=(root/'Sources/References.swift').read_text()
c=(root/'Sources/Curriculum.swift').read_text()
parts=[a[a.index('struct Question:'):a.index('let ink =')],a[a.index('struct Session:'):a.index('struct Quiz:')],s[s.index('enum StudioMode:'):s.index('import UIKit')],r[r.index('extension Question {'):r.index('struct SoundPreferences:')],a[a.index('func normalize('):a.index('@MainActor final class Store:')],(root/'Sources/Content.swift').read_text().split('let bonus =')[0], 'let bank: [Question] = []', c, (root/'Sources/Placement.swift').read_text(), (root/'Sources/TutorResponse.swift').read_text(), (root/'Sources/VocabularyBook.swift').read_text().split('struct VocabularyBook:View')[0].replace('import SwiftUI',''), (root/'Sources/VoiceEndpoint.swift').read_text()]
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
precondition(units.count==65 && units.first?.id=="a1-01")
let all=units.flatMap{u in skills.flatMap{u.questions($0)}}
precondition(all.count==2506 && Set(all.map(\.id)).count==all.count)
for q in all {precondition(!q.answer.isEmpty && q.answerAudio != nil);if !q.options.isEmpty{precondition(q.options.contains(q.answer) && q.options.count>=3 && Set(q.options.map(normalize)).count==q.options.count)}}
let unit=units[0];var plan=CurriculumProgress(start:unit.id,strength:["단어":0.1,"문법":0.8])
precondition(plan.priority(unit,"단어")<plan.priority(unit,"문법"))
precondition(!plan.advanceIfReady(units))
for skill in skills {let questions=unit.questions(skill);for (i,q) in questions.enumerated(){plan.record(q,i<2)}}
precondition(!plan.mastered(unit) && !plan.advanceIfReady(units))
for skill in skills {let questions=unit.questions(skill);let retry=plan.nextQuestions(unit,skill);precondition(retry.count==2 && retry.allSatisfy{plan.marks[$0.id]?.correct==false});for item in questions {plan.record(item,true)}}
precondition(plan.mastered(unit) && plan.advanceIfReady(units) && plan.unitID==units[1].id)
let before=plan.marks;plan.record(unit.questions("단어")[3],true);precondition(plan.marks==before)
p.curriculum=plan;let restored=try JSONDecoder().decode(Progress.self,from:JSONEncoder().encode(p));precondition(restored.curriculum?.unitID==units[1].id && restored.curriculum?.marks==plan.marks)
let matching=Question(level:"A1",skill:"읽기",prompt:"Hola, María.",answer:"안녕, 마리아.",options:[],explanation:"안녕, 마리아.",audio:"Hola, María.")
let mismatch=Question(level:"A1",skill:"읽기",prompt:"El elefante duerme.",answer:"코끼리가 자요.",options:[],explanation:"x",audio:"El elefante duerme.")
precondition(curriculumMatches(matching,unit) && !curriculumMatches(mismatch,unit))
precondition(!containsPhrase(["hola"],in:spanishTokens("holanda")))
print("65 units, 2506 core exercises, unique keys, weak-skill prioritization, mastery gate, advancement, migration and topic matching: PASS")
for level in levels {let block=placementBlock(level);precondition(block.count==6 && Set(block.map(\.skill))==Set(skills));precondition(Set(block.map(\.id)).count==6)}
precondition(placementNext(["A1"],scores:["A1":4])==nil)
precondition(placementNext(["A1"],scores:["A1":5])=="B1")
precondition(placementNext(["A1","B1"],scores:["B1":4])=="A2")
precondition(placementNext(["A1","B1"],scores:["B1":5])=="C1")
precondition(placementNext(["A1","B1","C1"],scores:["C1":6])==nil)
precondition(placementRecommendation(["A1","B1","A2"],scores:["A2":4])=="A2")
precondition(placementRecommendation(["A1","B1","C1"],scores:["C1":5])=="C2")
let b=placementBlock("A1"), skipped=Set(b.filter{$0.skill=="말하기"}.map(\.id))
let stats=placementCounts(b,scores:[:],skipped:skipped,skill:"말하기");precondition(stats.attempted==0 && stats.skipped==1)
let tutor=TutorResponse("YOU_ES: Me gusta café.\nYOU_KO: 커피를 좋아해요.\nES: ¿Tomas café?\nKO: 커피를 마시니?\nTIP: 관사를 사용하세요.\nNEXT_ES: Sí, tomo café.\nNEXT_KO: 네, 커피를 마셔요.")
precondition(tutor.learner.count==1 && tutor.reply.first?.korean=="커피를 마시니?" && tutor.suggestions.count==1 && !tutor.feedback.isEmpty)
precondition(TutorResponse.speakable("¿Cómo estás?") && !TutorResponse.speakable("Hola. 안녕"))
print("Six-skill adaptive placement, branching, skip accounting, tutor reply parsing and Spanish audio filtering: PASS")
var multi=Progress()
let vq=unit.questions("단어"),gq=unit.questions("문법")
let vSession=Session(title:unit.title+" · 단어",questions:vq,unitID:unit.id,routeKey:"unit/"+unit.id+"/단어")
let gSession=Session(title:unit.title+" · 문법",questions:gq,unitID:unit.id,routeKey:"unit/"+unit.id+"/문법")
multi.activate(vSession);multi.quiz?.index=2;multi.quiz?.input="draft";multi.quiz?.result=true;multi.quiz?.total=2
multi.activate(gSession);multi.quiz?.index=1;multi.quiz?.input="grammar draft"
precondition(multi.resumableQuizzes.count==2)
multi=try JSONDecoder().decode(Progress.self,from:JSONEncoder().encode(multi))
multi.activate(vSession);precondition(multi.quiz?.index==2 && multi.quiz?.input=="draft" && multi.quiz?.result==true && multi.quiz?.total==2)
multi.activate(gSession);precondition(multi.quiz?.index==1 && multi.quiz?.input=="grammar draft")
multi.completeActiveQuiz();precondition(multi.resumableQuizzes.count==1 && multi.resumableQuizzes.first?.session.id==vSession.id)
let oldSkill=Session(title:unit.title+" · 단어",questions:vq,unitID:unit.id)
precondition(oldSkill.resumeKey==vSession.resumeKey)
let oldFree=Session(title:"자유 연습 · 단어",questions:vq)
precondition(oldFree.resumeKey=="free/A1/단어")
var old=Progress();old.quiz=QuizCheckpoint(session:oldSkill,index:1,input:"legacy")
old.activate(vSession);precondition(old.quiz?.index==1 && old.quiz?.input=="legacy")
print("Independent per-skill session switching, persisted answers, legacy route migration, completion isolation: PASS")
let base=try JSONDecoder().decode([CurriculumUnit].self,from:Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[2])))
precondition(Set(units.map(\.stageLabel)).count==18)
for old in base {
    let updated=units.first{$0.id==old.id}!
    precondition(Array(updated.vocabulary.prefix(old.vocabulary.count))==old.vocabulary && Array(updated.examples.prefix(old.examples.count))==old.examples)
    for skill in skills {for (a,b) in zip(old.questions(skill),updated.questions(skill)){precondition(a.id==b.id && a.answer==b.answer && a.prompt==b.prompt)}}
}
func writeQuestion(_ target:String)->Question {Question(level:"A1",skill:"쓰기",prompt:"Translate",answer:target,options:[],explanation:target)}
let both=assessAnswer("Como estas",writeQuestion("¿Cómo estás?"))
precondition(both.correct && both.accent && both.punctuation && both.advice != nil)
precondition(assessAnswer("Me gusta el cafe.",writeQuestion("Me gusta el café.")).accent)
precondition(assessAnswer("Hola mundo",writeQuestion("¡Hola, mundo!")).punctuation)
precondition(assessAnswer("¿Cómo estás?",writeQuestion("¿Cómo estás?")).advice==nil)
precondition(!assessAnswer("ano",writeQuestion("año")).correct)
precondition(!assessAnswer("Me gustan el café",writeQuestion("Me gusta el café")).correct)
precondition(!assessAnswer("Hola mundo",writeQuestion("Holaamundo")).correct)
let choice=Question(level:"A1",skill:"문법",prompt:"x",answer:"sí",options:["si","sí"],explanation:"x")
precondition(!assessAnswer("si",choice).correct)
let spoken=Question(level:"A1",skill:"말하기",prompt:"¿Cómo estás?",answer:"¿Cómo estás?",options:[],explanation:"x")
precondition(assessAnswer("como estas",spoken).correct && assessAnswer("como estas",spoken).advice==nil)
var vocab=VocabularyRecord();let t=Date(timeIntervalSince1970:1234567890);vocab.bookmarked=true;vocab.review(true,now:t);precondition(vocab.learned && vocab.streak==1 && vocab.due>t);vocab.review(false,now:t);precondition(vocab.streak==0 && vocab.due==t)
var vp=Progress();vp.vocabularyBook=["a1-01/단어/0":vocab];let vr=try JSONDecoder().decode(Progress.self,from:JSONEncoder().encode(vp));precondition(vr.vocabularyBook==vp.vocabularyBook)
let entry=VocabularyEntry(unit:unit,index:0);precondition(entry.question.id=="wordbook/a1-01/단어/0" && entry.word.spanish==unit.vocabulary[0].spanish)
let scenarios=units.filter{$0.scenario != nil};precondition(scenarios.count==18 && Set(scenarios.map(\.stageLabel)).count==18)
for u in scenarios {let r=u.questions("읽기").last!,l=u.questions("듣기").last!;precondition(r.prompt.contains(u.scenario!.spanish) && !l.prompt.contains(u.scenario!.spanish) && r.audio==l.audio)}
var oldComplete=CurriculumProgress(start:unit.id);oldComplete.completed=[unit.id];precondition(oldComplete.mastered(unit) && oldComplete.status(unit,"단어").correct==0)
print("18 substages, original IDs/content preserved, accent/punctuation grading, vocabulary review schedule, contextual comprehension, legacy completion: PASS")

let dialogue=[Turn(user:false,text:"¿Cómo te llamas?"),Turn(user:true,text:"Me llamo Ana."),Turn(user:false,text:"¿Dónde vives?")]
let history=conversationHistory(dialogue)
precondition(history=="Lucía: ¿Cómo te llamas?\nLearner: Me llamo Ana.\nLucía: ¿Dónde vives?")
precondition(conversationHistory(dialogue,budget:25)=="Lucía: ¿Dónde vives?")
let beginner=ConversationDifficulty(level:"A1",stage:1)
let advanced=ConversationDifficulty(level:"C2",stage:10)
precondition(beginner.label=="A1.1" && advanced.label=="C2.10")
precondition(beginner.instructions != advanced.instructions && beginner.wordLimit<advanced.wordLimit)
precondition(ConversationDifficulty(level:"B1",stage:1).instructions != ConversationDifficulty(level:"B1",stage:10).instructions)
let learner="Me llamo Ana y vivo en Madrid."
precondition(conversationRejection("Me llamo Ana y vivo en Madrid",learner:learner,lastTutor:nil,difficulty:beginner) != nil)
precondition(conversationRejection("Me llamo Ana y vivo en Barcelona.",learner:learner,lastTutor:nil,difficulty:beginner) != nil)
precondition(conversationRejection("Me llamo Ana y vivo en Madrid. ¿Y tú?",learner:learner,lastTutor:nil,difficulty:beginner) != nil)
precondition(conversationRejection("¡Mucho gusto, Ana! ¿Te gusta Madrid?",learner:learner,lastTutor:"¿Cómo te llamas?",difficulty:beginner)==nil)
precondition(conversationRejection("¿Cómo te llamas?",learner:learner,lastTutor:"¿Cómo te llamas?",difficulty:beginner) != nil)
precondition(conversationRejection("Learner: Hola",learner:learner,lastTutor:nil,difficulty:beginner) != nil)
precondition(conversationRejection("안녕하세요",learner:learner,lastTutor:nil,difficulty:beginner) != nil)
precondition(conversationRejection("¡Hola! ¿Cómo estás?",learner:"Hola",lastTutor:nil,difficulty:beginner)==nil)
precondition(conversationSentences("¡Qué bien! ¿Dónde juegas? En Madrid.")==["¡Qué bien!","¿Dónde juegas?","En Madrid."])
precondition(conversationSentences("Bien.\n¿Y tú?\nHasta luego")==["Bien.","¿Y tú?","Hasta luego"])
let echoHistory=[Turn(user:false,text:"¿Cómo te llamas?"),Turn(user:true,text:learner),Turn(user:false,text:learner)]
precondition(usefulConversationTurns(echoHistory).count==2)
let followup=conversationPrompt(turns:echoHistory,input:"Me gusta la música.",opening:false,topic:"viajes")
precondition(followup.contains("¿Cómo te llamas?") && followup.contains("Me gusta la música.") && !followup.contains("viajes"))
precondition(!followup.contains("Lucía: "+learner))
print("Conversation level profile, echo rejection, prior echo filtering, sentence segmentation and latest-turn routing: PASS")
var endpoint=VoiceEndpoint()
precondition(endpoint.update(db:-65,elapsed:1,partial:"",autoEnd:true ) == .keepListening)
precondition(endpoint.update(db:-22,elapsed:1.1,partial:"",autoEnd:true ) == .keepListening)
precondition(endpoint.update(db:-22,elapsed:1.2,partial:"Hola",autoEnd:true ) == .keepListening)
precondition(endpoint.update(db:-65,elapsed:2.0,partial:"Hola",autoEnd:true ) == .keepListening)
precondition(endpoint.update(db:-65,elapsed:2.6,partial:"Hola",autoEnd:true ) == .finish)
var empty=VoiceEndpoint();precondition(empty.update(db:-65,elapsed:18,partial:"",autoEnd:true ) == .noSpeech)
print("Conversation context order and budget, speech endpoint and no-speech cases: PASS")

'''
with tempfile.TemporaryDirectory() as d:
    f=pathlib.Path(d)/'main.swift';f.write_text('import Foundation\n'+'\n'.join(parts)+checks)
    binary=pathlib.Path(d)/'test';subprocess.run(['swiftc',str(f),'-o',str(binary)],check=True);subprocess.run([str(binary),str(root/'Sources/Curriculum.json'),str(root/'Tools/Curriculum-v8-base.json')],check=True)
