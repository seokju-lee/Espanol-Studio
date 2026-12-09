import json, pathlib, collections
# Original controlled language templates. Level tags denote the construction, not certified CEFR.
verbs = '''hablar|말하다
estudiar|공부하다
trabajar|일하다
viajar|여행하다
caminar|걷다
cantar|노래하다
bailar|춤추다
cocinar|요리하다
comprar|구매하다
escuchar|듣다
mirar|보다
ayudar|돕다
llamar|전화하다
esperar|기다리다
buscar|찾다
preparar|준비하다
limpiar|청소하다
lavar|씻다
visitar|방문하다
preguntar|질문하다
contestar|대답하다
terminar|끝내다
necesitar|필요로 하다
usar|사용하다
llevar|가지고 가다
cambiar|바꾸다
alquilar|빌리다
reservar|예약하다
pagar|지불하다
enseñar|가르치다
aprender|배우다
comer|먹다
beber|마시다
vender|팔다
correr|달리다
comprender|이해하다
responder|응답하다
prometer|약속하다
depender|의존하다
temer|두려워하다
vivir|살다
escribir|쓰다
recibir|받다
subir|올라가다
compartir|공유하다
decidir|결정하다
permitir|허락하다
existir|존재하다
asistir|참석하다
cumplir|이행하다
admitir|인정하다
insistir|주장하다
sufrir|고통받다
resumir|요약하다
discutir|논의하다
analizar|분석하다
considerar|고려하다
observar|관찰하다
comparar|비교하다
explicar|설명하다
presentar|제시하다
argumentar|논증하다
justificar|정당화하다
evaluar|평가하다
revisar|검토하다
interpretar|해석하다
formular|정식화하다
cuestionar|의문을 제기하다
matizar|뉘앙스를 조정하다
delimitar|범위를 정하다
ponderar|숙고하다
esbozar|개략적으로 제시하다
soslayar|회피하다
menoscabar|훼손하다
refutar|반박하다
corroborar|입증하다
constatar|확인하다
postular|상정하다
contemplar|고려하다
abordar|다루다'''
# Exclude orthographic-changing verbs from generated paradigms to avoid errors.
V=[x.split('|') for x in verbs.splitlines()]; V=[(v,k) for v,k in V if not v.endswith(('car','gar','zar','uar','iar')) and v not in {'cumplir','temer'}]
# viajar, estudiar and cambiar excluded conservatively; regular forms retained elsewhere.
subjects=['yo','tú','ella','nosotros','vosotros','ellos']; kinds=['ar','er','ir'];
paradigms=[('A1','현재 직설법',[['o','as','a','amos','áis','an'],['o','es','e','emos','éis','en'],['o','es','e','imos','ís','en']]),('A2','단순과거',[['é','aste','ó','amos','asteis','aron'],['í','iste','ió','imos','isteis','ieron'],['í','iste','ió','imos','isteis','ieron']]),('A2','불완료과거',[['aba','abas','aba','ábamos','abais','aban'],['ía','ías','ía','íamos','íais','ían'],['ía','ías','ía','íamos','íais','ían']]),('B1','현재 접속법',[['e','es','e','emos','éis','en'],['a','as','a','amos','áis','an'],['a','as','a','amos','áis','an']]),('B2','불완료 접속법 (-ra)',[['ara','aras','ara','áramos','arais','aran'],['iera','ieras','iera','iéramos','ierais','ieran'],['iera','ieras','iera','iéramos','ierais','ieran']]),('B1','미래',[['é','ás','á','emos','éis','án']]*3),('B2','조건법',[['ía','ías','ía','íamos','íais','ían']]*3)]
Q=[]
def add(l,s,p,a,o,e,audio=None):
 Q.append(dict(level=l,skill=s,prompt=p,answer=a,options=o,explanation=e,audio=audio))
for v,k in V:
 for l,t,table in paradigms:
  endings=table[kinds.index(v[-2:])]; base=v if t in ('미래','조건법') else v[:-2]; forms=[base+e for e in endings]
  for i,sub in enumerate(subjects):
   a=forms[i]; opts=list(dict.fromkeys([a]+forms)); opts=opts[:4]; add(l,'문법',f'{v} · {t} · {sub}',a,opts,f'{v} ({k})의 {t}, {sub}: {a}')
# Contextual phrases with independently authored translations.
sets=[('A1','Quiero','원해요', [('agua','물'),('pan','빵'),('café','커피'),('té','차'),('leche','우유'),('arroz','쌀밥'),('fruta','과일'),('sopa','수프'),('queso','치즈'),('pescado','생선')]),('A2','Ayer compré','어제 샀어요', [('un libro','책 한 권'),('una camisa','셔츠 한 벌'),('una mochila','배낭 하나'),('un billete','표 한 장'),('una botella','병 하나'),('un regalo','선물 하나')]),('B1','Me alegra que hayas','해서 기뻐요',[('venido','와 줘서'),('llamado','전화해 줘서'),('participado','참여해 줘서'),('aprendido','배워서'),('descansado','쉬어서')]),('B2','Si hubieras','했더라면', [('avisado, habría venido','알렸다면 왔을 텐데'),('llamado, habría contestado','전화했다면 받았을 텐데'),('estudiado, habrías aprobado','공부했다면 합격했을 텐데')]),('C1','Conviene','하는 것이 좋다',[('matizar la afirmación','주장에 단서를 달다'),('delimitar el alcance','범위를 한정하다'),('contrastar las fuentes','출처를 대조하다'),('cuestionar las premisas','전제에 의문을 제기하다')]),('C2','No cabe','할 여지가 없다',[('soslayar la cuestión','문제를 회피하다'),('poner en tela de juicio su buena fe','그의 선의를 의심하다'),('descartar de plano esa hipótesis','그 가설을 단칼에 배제하다')])]
for l,p,k,items in sets:
 for es,ko in items:
  sentence=p+' '+es+'.'; meaning={'A1':f'{ko}을(를) 원해요.','A2':f'어제 {ko}을(를) 샀어요.','B1':f'{ko} 기뻐요.','B2':ko+'.','C1':ko+' — 하는 것이 좋다.','C2':ko+' — 할 여지가 없다.'}[l]
  add(l,'읽기',sentence,meaning,[],meaning); add(l,'듣기','받아쓰기: '+sentence.split()[0]+'… '+str(len(Q)),sentence,[],meaning,sentence); add(l,'쓰기',meaning,sentence,[],sentence);add(l,'말하기',sentence,sentence,[],meaning,sentence)
# Core vocabulary: real entries, not fabricated translations of a frequency corpus.
for i,(v,k) in enumerate(V):
 l='A1' if i<20 else 'A2' if i<35 else 'B1' if i<45 else 'B2' if i<55 else 'C1'
 opts=list(dict.fromkeys([k]+[V[(i+j)%len(V)][1] for j in (1,2,3)]));add(l,'단어',v,k,opts,v+' = '+k,v)
# More advanced vocabulary and fixed expressions.
for l,raw in [('C1','dilucidar|명확히 밝히다;discrepancia|불일치;envergadura|규모;incidencia|영향;sesgo|편향;índole|성격;escrutinio|면밀한 조사;menoscabo|훼손'),('C2','a la postre|결국;de soslayo|곁눈질로;sin ambages|거리낌 없이;en ciernes|초기 단계에;con creces|훨씬 넘게;por antonomasia|대표적으로;de motu propio|자발적으로;ni por asomo|전혀')]:
 pairs=[x.split('|') for x in raw.split(';')]
 for i,(v,k) in enumerate(pairs):add(l,'단어',v,k,[k,pairs[(i+1)%len(pairs)][1],pairs[(i+2)%len(pairs)][1]],v+' = '+k,v)
# C1/C2 grammar: fixed frames with regular verbs in infinitive, no claim of unique lesson per permutation.
for l,frame,meaning in [('C1','Cabe ___ la posibilidad.','~할 가능성을 고려하는 표현'),('C2','Lejos de ___, optó por guardar silencio.','~하기는커녕 침묵하기로 했다')]:
 for v,k in V:
  if l=='C1' and v not in ['considerar','contemplar','examinar','admitir','ponderar']:continue
  if l=='C2' and v not in ['hablar','contestar','responder','discutir','insistir','argumentar','preguntar','explicar','admitir','refutar']:continue
  add(l,'문법',frame+' ('+v+')',v,[v,v[:-2]+'o',v[:-2]+'aba'],meaning+'; 뒤에는 부정사.')
# remove duplicates
Q=list({(q['level'],q['skill'],q['prompt']):q for q in Q}.values())
# Korean translation prompts for reading are self-check, not Spanish input: create multiple choices.
for q in Q:
 if q['skill']=='읽기':
  pool=[r['answer'] for r in Q if r['skill']=='읽기' and r['level']==q['level'] and r['answer']!=q['answer']];q['options']=[q['answer']]+list(dict.fromkeys(pool))[:3]
path=pathlib.Path(__file__).resolve().parents[1]/'Sources'/'Expanded.json';path.write_text(json.dumps(Q,ensure_ascii=False),encoding='utf-8');print(len(Q),collections.Counter(q['skill'] for q in Q))
