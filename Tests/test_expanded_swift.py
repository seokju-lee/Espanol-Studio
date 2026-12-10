"""Decode and exercise the actual Swift question/progress models on an expanded curriculum.
With no argument, use a synthetic fixture that is never packaged into the app.
"""
import pathlib, subprocess, tempfile, sys, json
root=pathlib.Path(__file__).resolve().parents[1]
a=(root/'Sources/App.swift').read_text(); s=(root/'Sources/Studio.swift').read_text(); r=(root/'Sources/References.swift').read_text()
parts=[a[a.index('struct Question:'):a.index('let ink =')],a[a.index('struct Session:'):a.index('struct Quiz:')],s[s.index('enum StudioMode:'):s.index('import UIKit')],r[r.index('extension Question {'):r.index('struct SoundPreferences:')],a[a.index('func normalize('):a.index('@MainActor final class Store:')],'let bank: [Question] = []',(root/'Sources/Curriculum.swift').read_text(),(root/'Sources/VocabularyBook.swift').read_text().split('struct VocabularyBook:View')[0].replace('import SwiftUI',''), (root/'Sources/ConversationSession.swift').read_text(), (root/'Sources/CompanionState.swift').read_text(), (root/'Sources/TutorResponse.swift').read_text()]
parts += [(root/'Sources/StudyRounds.swift').read_text()]
checks=r'''
let units=try JSONDecoder().decode([CurriculumUnit].self,from:Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[1])))
let base=try JSONDecoder().decode([CurriculumUnit].self,from:Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[2])))
precondition(units.count==400 && units.filter{$0.generated==true}.count==335)
precondition(Set(units.map(\.stageLabel)).count==60)
precondition(Set(units.flatMap{$0.vocabulary.map{$0.spanish.precomposedStringWithCanonicalMapping.lowercased().trimmingCharacters(in:.whitespacesAndNewlines)}}).count==15000)
let all=units.flatMap{u in skills.flatMap{u.questions($0)}}
precondition(all.count>=40000 && Set(all.map(\.id)).count==all.count)
for q in all {precondition(!q.answer.isEmpty && q.answerAudio != nil); if !q.options.isEmpty {precondition(q.options.contains(q.answer) && Set(q.options.map(normalize)).count==q.options.count)}}
for old in base {
    let new=units.first{$0.id==old.id}!
    for skill in skills {precondition(old.questions(skill)==new.questions(skill))}
}
let generated=units.first{$0.generated==true}!
let vocab=generated.questions("단어")[0]
precondition(vocab.needsKoreanTranslation && vocab.sourceReference != nil)
let word=VocabularyEntry(unit:generated,index:0);precondition(word.id==vocab.id && word.question.id==vocab.id)
var progress=CurriculumProgress(start:generated.id,strength:["단어":0.1]);precondition(!progress.mastered(generated))
for skill in skills {for q in generated.questions(skill){progress.record(q,true)}}
precondition(!progress.mastered(generated));precondition(!progress.advanceIfReady(units))
print("Expanded Swift models: \(units.count) units, \(all.count) exercises, stable legacy questions and wordbook keys, mastery gate: PASS")
let sourceDir=URL(fileURLWithPath:CommandLine.arguments[2]).deletingLastPathComponent()
let w=try JSONDecoder().decode([String:[CurriculumWord]].self,from:Data(contentsOf:sourceDir.appendingPathComponent("UnitVocabularyAdditions.json")))
let e=try JSONDecoder().decode([String:[CurriculumExample]].self,from:Data(contentsOf:sourceDir.appendingPathComponent("UnitExampleAdditions.json")))
let enriched=enrichCurriculum(units,words:w,examples:e)
let full=enriched.flatMap{u in skills.flatMap{u.questions($0)}}
precondition(enriched.count==400 && Set(enriched.map(\.stageLabel)).count==60)
let added=w.values.reduce(0){$0+$1.count}+5*e.values.reduce(0){$0+$1.count}
precondition(full.count==all.count+added && Set(full.map(\.id)).count==full.count)
for (old,new) in zip(units,enriched) {for skill in skills {let ids=Set(new.questions(skill).map(\.id));precondition(old.questions(skill).allSatisfy{ids.contains($0.id)})}}
let greeting=enriched.first{$0.id=="a1-01"}!
precondition(greeting.vocabulary.count==42)
let pool=Progress().studyRoundPool(unit:greeting,skill:"단어",units:enriched)
precondition(pool.select(total:30,reviews:0)!.allSatisfy{$0.curriculumKey!.hasPrefix(greeting.id+"/")})
print("V17 raw full-size enriched fixture: \(enriched.count) units, \(full.count) exercises, legacy IDs and current-unit priority: PASS")

let active=koreanCurriculum(enriched)
let ready=active.flatMap{u in skills.flatMap{u.questions($0).filter(roundEligible)}}
precondition(active.count>=65 && active.allSatisfy{u in skills.allSatisfy{!u.questions($0).filter(roundEligible).isEmpty}})
precondition(active.allSatisfy{u in u.vocabulary.allSatisfy{hasKoreanMeaning($0.korean) && $0.language != "en"} && u.examples.allSatisfy{hasKoreanMeaning($0.korean) && $0.language != "en"}})
precondition(ready.allSatisfy(\.isKoreanStudyReady) && Set(ready.map(\.id)).count==ready.count)
let articles=active.first{$0.id=="a1-03"}!.questions("단어")
let la=articles.first{$0.prompt=="la"}!
precondition(la.answer=="여성 단수 정관사" && la.options.count==4 && la.options.allSatisfy{articleGlosses.contains($0)})
let positive=CurriculumUnit(id:"v10-test-localized",level:"A1",title:"Test",note:"English source",vocabulary:["la","el","las","los","untranslated-fixture"].enumerated().map{i,w in CurriculumWord(spanish:w,korean:"English definition",language:"en",reference:"Wiktionary / Wiktextract",key:"key-\(i)")},examples:Array(active.first{$0.id=="a1-03"}!.examples.filter{$0.spanish.split(whereSeparator:\.isWhitespace).count>=2}.prefix(5)),stage:1,scenario:nil,generated:true)
let translated=koreanCurriculum(active+[positive]).first{$0.id==positive.id}!
precondition(translated.vocabulary.count==4 && translated.vocabulary.map(\.key)==["key-0","key-1","key-2","key-3"])
precondition(translated.questions("단어").allSatisfy(\.isKoreanStudyReady))
let oldEnglish=Question(level:"A1",skill:"단어",prompt:"la",answer:"impersonal neuter pronoun",options:["bishop","that","impersonal neuter pronoun"],explanation:"Wiktionary / Wiktextract")
precondition(!oldEnglish.isKoreanStudyReady && localizedStudyQuestion(oldEnglish,units:active)==nil)
var saved=Progress();saved.xp=123;saved.coins=45;saved.placed=true;saved.curriculum=CurriculumProgress(start:generated.id);saved.selectedUnitID=generated.id;saved.reviews=[Review(question:oldEnglish),Review(question:la)];saved.questionFavorites=[oldEnglish.id:oldEnglish];saved.quiz=QuizCheckpoint(session:Session(title:"legacy",questions:[oldEnglish]));saved.quizOpen=true
saved.reconcileKoreanContent(units:active)
precondition(saved.xp==123 && saved.coins==45 && saved.quiz==nil && saved.quizOpen==false && saved.reviews.count==1 && saved.deferredLanguageReviews?.count==1 && saved.deferredLanguageFavorites?.count==1)
precondition(active.contains{$0.id==saved.curriculum?.unitID} && saved.selectedUnitID==saved.curriculum?.unitID)
saved.reconcileKoreanContent(units:active);precondition(saved.deferredLanguageReviews?.count==1)
print("V17 Korean-only active fixture: \(active.count) units, \(ready.count) eligible exercises; article distractors, archived English, migration: PASS")
'''
with tempfile.TemporaryDirectory() as d:
    d=pathlib.Path(d); f=d/'main.swift';f.write_text('import Foundation\n'+'\n'.join(parts)+checks)
    if len(sys.argv)>1: data=pathlib.Path(sys.argv[1]).resolve()
    else:
        from test_expansion import fixture
        from expand_v10 import expand
        data=d/'fixture.json';data.write_text(json.dumps(expand(*fixture())[0],ensure_ascii=False))
    exe=d/'test';subprocess.run(['swiftc',str(f),'-o',str(exe)],check=True);subprocess.run([str(exe),str(data),str(root/'Sources/Curriculum.json')],check=True)
