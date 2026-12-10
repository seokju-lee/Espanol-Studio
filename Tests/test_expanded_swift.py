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
precondition(progress.mastered(generated));let idx=units.firstIndex{$0.id==generated.id}!;precondition(progress.advanceIfReady(units) && progress.unitID==units[idx+1].id)
print("Expanded Swift models: \(units.count) units, \(all.count) exercises, stable legacy questions and wordbook keys, mastery gate: PASS")
let sourceDir=URL(fileURLWithPath:CommandLine.arguments[2]).deletingLastPathComponent()
let w=try JSONDecoder().decode([String:[CurriculumWord]].self,from:Data(contentsOf:sourceDir.appendingPathComponent("UnitVocabularyAdditions.json")))
let e=try JSONDecoder().decode([String:[CurriculumExample]].self,from:Data(contentsOf:sourceDir.appendingPathComponent("UnitExampleAdditions.json")))
let enriched=enrichCurriculum(units,words:w,examples:e)
let full=enriched.flatMap{u in skills.flatMap{u.questions($0)}}
precondition(enriched.count==400 && Set(enriched.map(\.stageLabel)).count==60)
precondition(full.count==all.count+1893+5*375 && Set(full.map(\.id)).count==full.count)
for (old,new) in zip(units,enriched) {for skill in skills {let ids=Set(new.questions(skill).map(\.id));precondition(old.questions(skill).allSatisfy{ids.contains($0.id)})}}
let greeting=enriched.first{$0.id=="a1-01"}!
precondition(greeting.vocabulary.count==42)
let pool=Progress().studyRoundPool(unit:greeting,skill:"단어",units:enriched)
precondition(pool.select(total:30,reviews:0)!.allSatisfy{$0.curriculumKey!.hasPrefix(greeting.id+"/")})
print("V15 full-size enriched fixture: \(enriched.count) units, \(full.count) exercises, legacy IDs and current-unit priority: PASS")

'''
with tempfile.TemporaryDirectory() as d:
    d=pathlib.Path(d); f=d/'main.swift';f.write_text('import Foundation\n'+'\n'.join(parts)+checks)
    if len(sys.argv)>1: data=pathlib.Path(sys.argv[1]).resolve()
    else:
        from test_expansion import fixture
        from expand_v10 import expand
        data=d/'fixture.json';data.write_text(json.dumps(expand(*fixture())[0],ensure_ascii=False))
    exe=d/'test';subprocess.run(['swiftc','-O',str(f),'-o',str(exe)],check=True);subprocess.run([str(exe),str(data),str(root/'Sources/Curriculum.json')],check=True)
