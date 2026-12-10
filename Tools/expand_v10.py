"""Build v10 practice units from already licensed, attributed dictionary/corpus data.
The 65 authored units are unchanged except for display substages. Generated units
are frequency/length/topic-overlap practice, NOT CEFR-certified new lessons.
No network, model-generated translations, or fabricated lexical definitions here.
"""
import argparse, collections, hashlib, json, pathlib, re, unicodedata
ROOT=pathlib.Path(__file__).resolve().parents[1]; LEVELS=['A1','A2','B1','B2','C1','C2']
UNIT_COUNTS=[40,50,60,70,80,100]; WORD_COUNTS=[1000,1500,2000,2500,3000,5000]
EXAMPLES=18
TOKEN=re.compile(r'[^\W\d_]+',re.UNICODE)
def norm(s): return unicodedata.normalize('NFC',s).casefold().strip()
def toks(s): return set(norm(t) for t in TOKEN.findall(s))
def key(s): return hashlib.sha256(s.encode()).hexdigest()[:20]
def read(p): return json.loads(p.read_text(encoding='utf-8'))
def write(p,data): p.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':'))+'\n',encoding='utf-8')
def expand(core,dictionary,corpus,freq):
    seen=set(); core_counts=collections.Counter(); groups=collections.defaultdict(list)
    for u in core:
        groups[u['level']].append(u)
        for w in u['vocabulary']:
            k=norm(w['spanish'])
            if k not in seen: seen.add(k);core_counts[u['level']]+=1
    unique={}
    for q in dictionary:
        w=norm(q['prompt']); a=q['answer'].strip()
        if not w or not a or w in seen or 'Wiktionary / Wiktextract' not in q.get('explanation',''):continue
        unique.setdefault(w,q)
    ranks={norm(x['word']):i for i,x in enumerate(freq)}
    ordered=sorted(unique,key=lambda w:(ranks.get(w,10**9),w))
    need=sum(WORD_COUNTS)-len(seen)
    if len(ordered)<need:raise ValueError(f'Need {need} distinct dictionary headwords, have {len(ordered)}')
    # Select unique Spanish originals with direct linked translation. No synthetic translation.
    rows=[]; used_text=set(); inv=collections.defaultdict(list); bands=collections.defaultdict(list)
    for q in corpus:
        if q['skill']!='읽기':continue
        es=q['prompt'].strip(); tr=q['answer'].strip(); src=q.get('explanation','').split('\n',1)[0]
        n=norm(es); ts=toks(es); length=len(TOKEN.findall(es))
        if n in used_text or not tr or not src.startswith('Tatoeba #') or not 2<=length<=60:continue
        used_text.add(n); lang='ko' if src.endswith('한국어 번역') else 'en'
        i=len(rows); rows.append((es,tr,src,lang,ts,length)); bands[q['level']].append(i)
        for t in ts:inv[t].append(i)
    generated_count=sum(UNIT_COUNTS)-len(core)
    if len(rows)<generated_count*EXAMPLES:raise ValueError(f'Need {generated_count*EXAMPLES} unique parallel sentences; have {len(rows)}')
    # deterministic order and stable question keys, independent of randomized options
    for v in bands.values():v.sort(key=lambda i:(rows[i][3]!='ko',key(rows[i][0])))
    chosen=set(); cursor=0; result=[]; stats={'source':'v10 corpus expansion; estimated difficulty','levels':{},'authored_units':len(core),'generated_units':generated_count,'fallback_sentences':0,'related_sentences':0,'korean_sentences':0,'english_sentences':0,'english_dictionary_words':0,'ranked_dictionary_words':0}
    for li,level in enumerate(LEVELS):
        old=groups[level]; nnew=UNIT_COUNTS[li]-len(old); target=WORD_COUNTS[li]-core_counts[level]
        if nnew<=0 or target<=0:raise ValueError(level)
        words=ordered[cursor:cursor+target];cursor+=target
        # Split each CEFR band into ten internal stages. Spread authored lessons while
        # preserving their original relative order; practice follows the core lessons.
        per_stage=[UNIT_COUNTS[li]//10+(s<UNIT_COUNTS[li]%10) for s in range(10)]
        old_at=collections.defaultdict(list)
        for i,u in enumerate(old):
            stage=1+min(9,i*10//len(old));u=dict(u,stage=stage);old_at[stage].append(u)
        # Spread evenly, avoiding more authored units than stage capacity.
        assert all(len(old_at[s+1])<=per_stage[s] for s in range(10))
        n=0; offset=0; level_units=[]; used_words=0; exact_before=stats['related_sentences'];ko_before=stats['korean_sentences']
        for stage in range(1,11):
            level_units+=old_at[stage]
            for _ in range(per_stage[stage-1]-len(old_at[stage])):
                n+=1; size=target//nnew+(n<=target%nnew); ww=words[offset:offset+size];offset+=size
                assert len(ww)==size;used_words+=size
                vocab=[]
                for w in ww:
                    q=unique[w];vocab.append(dict(spanish=q['prompt'],korean=q['answer'],language='en',reference=q['explanation'],key=key(w)))
                stats['english_dictionary_words']+=len(vocab);stats['ranked_dictionary_words']+=sum(w in ranks for w in ww)
                terms=set(ww); related=set(i for w in ww for i in inv.get(w,[]))-chosen
                # Same/neighbor band and reasonable length first. All remaining data are
                # explicit fallback exposure, not asserted to be semantically on-topic.
                minlen,maxlen=[(2,8),(3,12),(5,18),(7,26),(9,40),(10,60)][li]
                def rank(i):
                    es,tr,src,lang,ts,length=rows[i];return (not minlen<=length<=maxlen,lang!='ko',-len(ts&terms),abs(length-(minlen+maxlen)//2),key(es))
                pick=sorted((i for i in related if minlen<=rows[i][5]<=maxlen),key=rank)[:EXAMPLES]
                if len(pick)<EXAMPLES:
                    for idx in (li, max(0,li-1),min(5,li+1),*range(6)):
                        if len(pick)>=EXAMPLES:break
                        for i in bands[LEVELS[idx]]:
                            if i not in chosen and i not in pick and minlen<=rows[i][5]<=maxlen:pick.append(i)
                            if len(pick)==EXAMPLES:break
                if len(pick)<EXAMPLES:
                    for i in range(len(rows)):
                        if i not in chosen and i not in pick:pick.append(i)
                        if len(pick)==EXAMPLES:break
                if len(pick)!=EXAMPLES:raise ValueError('Corpus exhausted')
                examples=[]
                for i in pick:
                    es,tr,src,lang,ts,length=rows[i];chosen.add(i)
                    matches=list(TOKEN.finditer(es)); target_match=max(matches,key=lambda m:(norm(m.group()) in terms,len(m.group())))
                    examples.append(dict(spanish=es,korean=tr,blank=es[:target_match.start()]+'___'+es[target_match.end():],answer=target_match.group(),language=lang,reference=src,key=key(norm(es))))
                    stats['related_sentences']+=bool(ts&terms);stats['fallback_sentences']+=not bool(ts&terms);stats['korean_sentences' if lang=='ko' else 'english_sentences']+=1
                uid=f'v10-{level.lower()}-{n:03d}'
                level_units.append(dict(id=uid,level=level,stage=stage,title=f'어휘·문장 실전 {n:02d}',note='빈도 기반 어휘 확장과 실제 번역 문장 연습입니다. 난이도는 추정치이며 일부 예문은 해당 어휘와 직접 관련되지 않습니다. 문법 영역에서는 원문 표현을 복원합니다. 영어 원뜻은 한국어 AI 해석과 구분됩니다.',vocabulary=vocab,examples=examples,generated=True))
        assert n==nnew and used_words==target and len(level_units)==UNIT_COUNTS[li]
        result+=level_units
        stats['levels'][level]={'units':len(level_units),'new_unique_words':WORD_COUNTS[li],'generated_units':n,'related_sentences':stats['related_sentences']-exact_before,'korean_sentences':stats['korean_sentences']-ko_before}
    assert len(result)==400 and len({u['id'] for u in result})==400
    assert len({(u['level'],u['stage']) for u in result})==60
    stats['unique_words']=len({norm(w['spanish']) for u in result for w in u['vocabulary']});assert stats['unique_words']==15000
    stats['vocabulary_items']=sum(len(u['vocabulary']) for u in result)
    stats['examples']=sum(len(u['examples']) for u in result)
    stats['exercises']=sum(len(u['vocabulary'])+5*len(u['examples'])+2*bool(u.get('scenario')) for u in result)
    assert stats['exercises']>=40000
    return result,stats

def main():
    p=argparse.ArgumentParser();p.add_argument('--source-dir',type=pathlib.Path,default=ROOT/'Sources');args=p.parse_args();d=args.source_dir
    units,stats=expand(read(d/'Curriculum.json'),read(d/'Dictionary.json'),read(d/'Corpus.json'),read(d/'VocabularyIndex.json'))
    write(d/'CurriculumExpanded.json',units);write(d/'CurriculumExpansionStats.json',stats);print(json.dumps(stats,ensure_ascii=False,indent=2))
if __name__=='__main__':main()
