"""Original Spanish/Korean curriculum supplements. Reference curricula guide topics only."""
import json,re,pathlib,collections
root=pathlib.Path(__file__).resolve().parents[1]
base=json.loads((root/'Tools/Curriculum-v8-base.json').read_text())
units={u['id']:u for u in base}
def words(s):
 return [dict(zip(('spanish','korean'),map(str.strip,w.split('=',1)))) for w in s.split(';')]
def examples(s):
 out=[]
 while s:
  es,s=s.split('=',1);ko,_,s=s.partition(';');es,ko=es.strip(),ko.strip();m=re.search(r'\[([^\]]+)\]',es);assert m,es
  out.append(dict(spanish=es.replace('[','').replace(']',''),korean=ko,blank=es[:m.start()]+'___'+es[m.end():],answer=m.group(1)))
 return out
for row in (root/'Tools/curriculum_v9_legacy.txt').read_text().splitlines():
 id,v,e=row.split('|');u=units[id];u['vocabulary']+=words(v);u['examples']+=examples(e)
lines=(root/'Tools/curriculum_v9.txt').read_text().splitlines()
for i in range(0,len(lines),3):
 id,level,title,note=lines[i].split('|');assert id not in units
 units[id]=dict(id=id,level=level,title=title,note=note,vocabulary=words(lines[i+1]),examples=examples(lines[i+2]))
# Earlier lessons remain in their relative order so IDs/checkpoints remain valid.
order={
'A1': [1,14,15,2,16,3,4,5,6,17,7,8,9,10,11,18,12,13,19],
'A2': [5,6,7,1,2,9,3,4,8,10],
'B1': [1,4,3,9,2,5,6,7,8],
'B2': [2,1,9,4,5,6,3,7,8],
'C1': [1,4,6,2,5,3,7,8,9],
'C2': [1,4,5,2,6,3,7,8,9],
}
# Keep legacy order for A2,B1,B2,C1,C2 as well.
order.update({'B1':[1,4,9,2,5,3,6,7,8],'B2':[1,9,2,4,5,6,3,7,8]})
out=[]
for level,seq in order.items():
 for i,n in enumerate(seq):
  u=units[f'{level.lower()}-{n:02d}'];u['stage']=min(3,i*3//len(seq)+1)
  assert len(u['vocabulary'])>=8 and len(u['examples'])>=6, u['id']
  assert len({w['spanish'].casefold() for w in u['vocabulary']})==len(u['vocabulary']),u['id']
  assert len({e['spanish'] for e in u['examples']})==len(u['examples']),u['id']
  out.append(u)
assert len(out)==len(units)==65
for row in (root/'Tools/curriculum_v9_context.txt').read_text().splitlines():
 id,spanish,korean,read,ro,listen,lo,task=row.split('|');u=units[id]
 u['scenario']=dict(spanish=spanish,korean=korean,readingQuestion=read,readingOptions=ro.split(';'),listeningQuestion=listen,listeningOptions=lo.split(';'),task=task)
assert len({(u['level'],u['stage']) for u in out if 'scenario' in u})==18
(root/'Sources/Curriculum.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n')
print(collections.Counter(u['level'] for u in out),sum(len(u['vocabulary'])+5*len(u['examples'])+2*('scenario' in u) for u in out),'core items')
