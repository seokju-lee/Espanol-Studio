"""Scale test with SYNTHETIC input. No fixture is included in the app or used in release."""
import pathlib, sys, json, tempfile
root=pathlib.Path(__file__).resolve().parents[1];sys.path.insert(0,str(root/'Tools'))
from expand_v10 import expand, norm, LEVELS, UNIT_COUNTS, WORD_COUNTS, write

def letters(i):
    out='';
    for _ in range(4):out=chr(97+i%26)+out;i//=26
    return out

def fixture():
    core=json.loads((root/'Sources/Curriculum.json').read_text())
    dic=[dict(prompt='fixture'+letters(i),answer='synthetic gloss '+str(i),explanation='noun · Wiktionary / Wiktextract · SYNTHETIC TEST ONLY') for i in range(15100)]
    # Enough length-appropriate synthetic pairs for each CEFR band.
    corp=[]
    for j,l in enumerate(LEVELS):
        for i in range(1600):
            n=j*1600+i;word=dic[n]['prompt'];es=' '.join(['Fixture',word]+['token'+letters(k) for k in range(j*3)])+'.';tr='테스트 '+str(n) if i%2==0 else 'Synthetic sentence '+str(n)
            corp.append(dict(level=l,skill='읽기',prompt=es,answer=tr,explanation=f'Tatoeba #{n+1} (SYNTHETIC) · '+('한국어 번역' if i%2==0 else '영어 번역')))
    freq=[dict(word=q['prompt'],count=len(dic)-i) for i,q in enumerate(dic)]
    return core,dic,corp,freq

def run():
    core,dic,corp,freq=fixture();u,s=expand(core,dic,corp,freq);u2,s2=expand(core,dic,corp,freq)
    assert u==u2 and s==s2
    assert len(u)==400 and s['unique_words']==15000 and s['exercises']>=40000
    assert [s['levels'][l]['units'] for l in LEVELS]==UNIT_COUNTS
    assert [s['levels'][l]['new_unique_words'] for l in LEVELS]==WORD_COUNTS
    old={x['id']:x for x in core};new={x['id']:x for x in u};
    for k,x in old.items():assert {a:b for a,b in x.items() if a!='stage'}=={a:b for a,b in new[k].items() if a!='stage'}
    generated=[x for x in u if x.get('generated')];assert len(generated)==335
    assert all(len(x['examples'])==18 and x['vocabulary'] for x in generated)
    assert len({e['key'] for x in generated for e in x['examples']})==335*18
    assert all(w['language']=='en' and w['reference'] for x in generated for w in x['vocabulary'])
    for x in generated:
        for e in x['examples']:assert e['blank'].replace('___',e['answer'],1)==e['spanish']
    try:expand(core,dic[:10],corp,freq)
    except ValueError:pass
    else:raise AssertionError('insufficient dictionary should fail build')
    print('Full-size synthetic fixture: 400 units, 60 substages, 15,000 unique entries,',s['exercises'],'exercises; stable deterministic output and legacy IDs: PASS')
    return u
if __name__=='__main__':run()
