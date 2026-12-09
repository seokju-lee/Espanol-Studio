import gzip,json,pathlib,re,urllib.request,collections,random,html
ROOT=pathlib.Path(__file__).resolve().parents[1]; dest=ROOT/'Sources'
# Discover official current Spanish dictionary link rather than pinning deprecated path.
page='https://kaikki.org/dictionary/Spanish/'
from html.parser import HTMLParser
from urllib.parse import urljoin
class Links(HTMLParser):
 def __init__(self):super().__init__();self.hrefs=[]
 def handle_starttag(self,tag,attrs):
  if tag=='a':self.hrefs.extend(v for k,v in attrs if k=='href' and v)
p=Links();p.feed(urllib.request.urlopen(page,timeout=90).read().decode());urls=[urljoin(page,h) for h in p.hrefs if '.jsonl' in h and 'Spanish' in h];assert urls,'No dictionary URL found';url=next((u for u in urls if u.endswith('.gz')),urls[0]);print(url)
freq={x['word']:i for i,x in enumerate(json.loads((dest/'VocabularyIndex.json').read_text()))}
entries={}
with urllib.request.urlopen(url,timeout=180) as response:
 stream=gzip.GzipFile(fileobj=response) if url.endswith('.gz') else response
 for line in stream:
  d=json.loads(line);w=d.get('word','').lower();pos=d.get('pos','')
  if not re.fullmatch(r'[a-záéíóúüñ]+',w) or pos not in {'noun','verb','adj','adv','pron','prep','conj','intj','det','num'}:continue
  for sense in d.get('senses',[]):
   if sense.get('form_of') or sense.get('alt_of') or set(sense.get('tags',[])) & {'form-of','obsolete','archaic','misspelling'}:continue
   gloss=next(iter(sense.get('glosses',[])),'')
   if not 3<=len(gloss)<=180 or gloss.startswith(('Alternative','inflection of','plural of')):continue
   entries.setdefault(w,(gloss,pos));break
ordered=sorted(entries,key=lambda w:(freq.get(w,10**9),w))[:25000]
assert len(ordered)>=15000,f'Only {len(ordered)} dictionary headwords'
rng=random.Random(8);out=[];groups=collections.defaultdict(list)
for i,w in enumerate(ordered):groups[min(5,i//max(1,len(ordered)//6)),entries[w][1]].append(w)
for i,w in enumerate(ordered):
 k=min(5,i//max(1,len(ordered)//6));g,pos=entries[w];pool=groups[k,pos];opts=[g]+list(dict.fromkeys(entries[v][0] for v in rng.sample(pool,min(len(pool),30)) if entries[v][0]!=g))[:3]
 if len(opts)<3:continue
 rng.shuffle(opts);out.append(dict(level=['A1','A2','B1','B2','C1','C2'][k],skill='단어',prompt=w,answer=g,options=opts,explanation=f'{pos} · 영어 정의 · Wiktionary / Wiktextract · CC BY-SA 4.0 · https://en.wiktionary.org/wiki/{w} · 난이도 추정',audio=w))
assert len(out)>=15000
(dest/'Dictionary.json').write_text(json.dumps(out,ensure_ascii=False,separators=(',',':')));print('Dictionary headwords:',len(out))
