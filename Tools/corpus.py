"""Build offline corpus from Tatoeba weekly exports. No machine translations.
Use --fixture for deterministic integration test only (never release).
"""
import argparse, collections, json, pathlib, random, re, tarfile, urllib.request, tempfile, hashlib
ROOT=pathlib.Path(__file__).resolve().parents[1]
BASE='https://downloads.tatoeba.org/exports/'
def download(name, folder):
 p=folder/name
 if not p.exists():
  with urllib.request.urlopen(BASE+name,timeout=120) as r, p.open('wb') as f:
   import shutil; shutil.copyfileobj(r,f)
 return p

def rows(path):
 with tarfile.open(path,'r:bz2') as t:
  for m in t:
   if m.isfile():
    for line in t.extractfile(m): yield line.decode('utf-8').rstrip('\r\n').split('\t')

def build(sentences,links,cap=50000,minimum=30000):
 data={}; bylang=collections.Counter()
 for r in sentences:
  if len(r)<4 or r[1] not in {'spa','kor','eng'}:continue
  i,lang,text,author=r[:4];text=text.strip()
  if not author or author=='\\N' or len(text)<4 or len(text)>400:continue
  data[i]=(lang,text,author);bylang[lang]+=1
 pairs={}
 for r in links:
  if len(r)<2:continue
  a,b=r[:2]; x,y=data.get(a),data.get(b)
  if not x or not y:continue
  if y[0]=='spa':a,b,x,y=b,a,y,x
  if x[0]!='spa' or y[0] not in {'kor','eng'}:continue
  old=pairs.get(x[1])
  rank=(y[0]!='kor',int(b),int(a))
  if old is None or rank<old[0]:pairs[x[1]]=(rank,a,b,x,y)
 # Balanced length bands are difficulty proxies, NOT certified CEFR.
 bands=collections.defaultdict(list)
 for v in pairs.values():
  _,a,b,x,y=v;n=len(x[1].split());l=min(5,max(0,(n-1)//4));bands[l].append(v)
 rng=random.Random(2026)
 for v in bands.values():rng.shuffle(v)
 chosen=[]
 while len(chosen)<cap and any(bands.values()):
  for k in range(6):
   if bands[k] and len(chosen)<cap:chosen.append((k,bands[k].pop()))
 if len(chosen)<minimum:raise RuntimeError(f'Only {len(chosen)} unique linked sentences; expected >= {minimum}')
 pools=collections.defaultdict(list)
 for k,(_,a,b,x,y) in chosen:pools[k,y[0]].append(y[1])
 out=[]; credits=[]; words=collections.Counter(); counts=collections.Counter()
 for k,(_,a,b,x,y) in chosen:
  es=x[1];tr=y[1];l=['A1','A2','B1','B2','C1','C2'][k];label='한국어' if y[0]=='kor' else '영어';note=f'Tatoeba #{a} ({x[2]}) / #{b} ({y[2]}) · CC BY 2.0 FR · 난이도 추정 · {label} 번역'
  credits.append({'spanish_id':a,'spanish_author':x[2],'translation_id':b,'translation_author':y[2],'language':y[0]});counts[y[0]]+=1
  words.update(re.findall(r'[a-záéíóúüñ]+',es.lower()))
  alternatives=list(dict.fromkeys(t for t in rng.sample(pools[k,y[0]],min(24,len(pools[k,y[0]]))) if t!=tr))[:3]
  if len(alternatives)<2:alternatives=[]
  def add(skill,prompt,answer,options,audio=None):out.append(dict(level=l,skill=skill,prompt=prompt,answer=answer,options=options,explanation=note+'\n'+es+' — '+tr,audio=audio))
  if alternatives:add('읽기',es,tr,[tr]+alternatives)
  add('듣기',f'받아쓰기 · #{a}',es,[],es)
  add('말하기',es,es,[],es)
  add('쓰기',f'{label} → 스페인어 · #{a}\n{tr}',es,[])
 return out,credits,words,dict(counts)

def main():
 p=argparse.ArgumentParser();p.add_argument('--fixture',action='store_true');args=p.parse_args()
 with tempfile.TemporaryDirectory() as t:
  if args.fixture:
   s=[[str(i),'spa',f'Esta es una frase de prueba {i}.','test'] for i in range(1,13)]+[[str(i+100),'eng',f'Test sentence {i}.','test'] for i in range(1,13)]; links=[[str(i),str(i+100)] for i in range(1,13)];q,c,w,n=build(s,links,12,12);assert len(c)==12 and len(q)==48;print('fixture OK');return
  folder=pathlib.Path(t);q,c,w,n=build(rows(download('sentences_detailed.tar.bz2',folder)),rows(download('links.tar.bz2',folder)))
  dest=ROOT/'Sources'; (dest/'Corpus.json').write_text(json.dumps(q,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
  (dest/'CorpusCredits.json').write_text(json.dumps(c,ensure_ascii=False),encoding='utf-8')
  (dest/'VocabularyIndex.json').write_text(json.dumps([{'word':word,'count':count} for word,count in w.most_common(50000)],ensure_ascii=False),encoding='utf-8')
  (dest/'CorpusStats.json').write_text(json.dumps({'unique_sentences':len(c),'exercises':len(q),'word_forms':len(w),'translations':n,'sha256':hashlib.sha256((dest/'Corpus.json').read_bytes()).hexdigest()}));print((dest/'CorpusStats.json').read_text())
if __name__=='__main__':main()
