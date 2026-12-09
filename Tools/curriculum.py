"""Original authored Spanish/Korean curriculum. Each line contains a sentence with
one bracketed grammar target; the corresponding Korean meaning is authored.
No external data needed. Run from any directory to regenerate Curriculum.json.
"""
import json,pathlib,re
# level | title | teaching note; 4 vocabulary pairs and 4 sentence pairs per unit.
DATA='''A1|첫 인사와 소리|스페인어 모음 a, e, i, o, u는 짧고 분명하게 발음해요. hola의 h는 발음하지 않아요. 인사와 감사 표현을 통째로 익혀요.
hola=안녕하세요;gracias=감사합니다;adiós=안녕히 가세요;perdón=실례합니다
[Hola], Ana.=안녕, 아나.;Muchas [gracias].=정말 감사합니다.;[Adiós], Pablo.=잘 가, 파블로.;[Perdón], señor.=실례합니다, 선생님.
A1|나를 소개하기|me llamo는 내 이름을 말하는 표현이에요. ser의 yo 형태는 soy, tú 형태는 eres, él/ella 형태는 es예요.
nombre=이름;estudiante=학생;profesor=교사;Corea=한국
Me [llamo] Ana.=제 이름은 아나입니다.;[Soy] estudiante.=저는 학생입니다.;¿[Eres] de Corea?=너는 한국 출신이니?;Ella [es] profesora.=그녀는 교사입니다.
A1|사물과 관사|명사에는 문법적 성이 있어요. 단수 정관사는 el/la, 부정관사는 un/una예요. 명사와 관사를 함께 외워요.
libro=책;mesa=탁자;silla=의자;puerta=문
[El] libro es rojo.=그 책은 빨간색이에요.;[La] mesa es blanca.=그 탁자는 흰색이에요.;Tengo [un] libro.=책 한 권이 있어요.;Hay [una] silla.=의자 하나가 있어요.
A1|숫자와 가족|tener는 소유와 나이를 표현해요. tengo는 내가 가지고 있다, tienes는 네가 가지고 있다, tiene는 그가 가지고 있다는 뜻이에요.
uno=하나;dos=둘;hermano=남자 형제;hermana=여자 형제
[Tengo] dos hermanos.=저는 남자 형제가 두 명 있어요.;¿[Tienes] una hermana?=여자 형제가 한 명 있니?;Ana [tiene] veinte años.=아나는 스무 살이에요.;[Tenemos] un hermano.=우리에게는 남자 형제가 한 명 있어요.
A1|현재형과 일상|규칙동사 -ar/-er/-ir는 주어에 따라 어미가 바뀌어요. yo는 hablo, como, vivo처럼 끝나요. tú는 hablas, comes, vives예요.
hablar=말하다;comer=먹다;vivir=살다;estudiar=공부하다
Yo [hablo] español.=저는 스페인어를 말해요.;Tú [comes] pan.=너는 빵을 먹어요.;Ella [vive] en Madrid.=그녀는 마드리드에 살아요.;Nosotros [estudiamos] español.=우리는 스페인어를 공부해요.
A1|위치와 상태|estar는 위치와 상태에 자주 사용돼요. hay는 무엇이 존재한다고 말할 때 사용해요. estar의 형태는 estoy, estás, está, están 등이에요.
casa=집;escuela=학교;parque=공원;cansado=피곤한
[Estoy] en casa.=저는 집에 있어요.;La escuela [está] cerca.=학교가 가까이 있어요.;[Hay] un parque aquí.=여기에 공원이 하나 있어요.;Ellos [están] cansados.=그들은 피곤해요.
A1|좋아하는 것과 주문|gustar는 좋아하는 대상에 맞춰 gusta(단수/부정사), gustan(복수)을 써요. quiero는 원하는 것을 말할 때 사용해요.
café=커피;agua=물;pan=빵;leche=우유
Me [gusta] el café.=저는 커피를 좋아해요.;Me [gustan] los libros.=저는 책을 좋아해요.;[Quiero] agua, por favor.=물 주세요.;No me [gusta] la leche.=저는 우유를 좋아하지 않아요.
A1|질문과 기본 이동|qué는 무엇, dónde는 어디, cuánto는 얼마, cómo는 어떻게라는 질문 표현이에요. 질문에는 ¿와 ?를 사용해요.
dónde=어디;cuánto=얼마;estación=역;billete=표
¿[Dónde] está la estación?=역은 어디에 있나요?;¿[Cuánto] cuesta el billete?=표는 얼마인가요?;¿[Cómo] vas a casa?=집에 어떻게 가니?;¿[Qué] quieres comer?=무엇을 먹고 싶니?
A1|시간과 날짜|시간을 물을 때 ¿Qué hora es?를 쓰고 한 시는 es la una, 두 시부터는 son las ...를 써요. 요일 앞에는 보통 el을 써요.
hora=시간;lunes=월요일;hoy=오늘;tarde=오후
¿Qué hora [es]?=몇 시인가요?;[Son] las dos.=두 시입니다.;Es [la] una.=한 시입니다.;Nos vemos [el] lunes.=월요일에 만나요.
A1|복수와 색깔|모음으로 끝나는 명사는 보통 -s를 붙여 복수를 만들어요. 정관사는 los/las, 형용사도 명사의 성과 수에 일치시켜요.
rojo=빨간;azul=파란;verde=초록;blanco=흰
Los libros son [rojos].=책들은 빨간색이에요.;Las mesas son [blancas].=탁자들은 흰색이에요.;Tengo dos [camisas].=셔츠가 두 벌 있어요.;La puerta es [verde].=문은 초록색이에요.
A1|하루 일과와 재귀동사|levantarse나 acostarse처럼 자신의 일과를 나타내는 재귀동사는 me, te, se 등을 주어에 맞춰 사용해요.
levantarse=일어나다;desayunar=아침을 먹다;dormir=자다;acostarse=잠자리에 들다
[Me] levanto a las siete.=저는 일곱 시에 일어나요.;¿A qué hora [te] acuestas?=몇 시에 잠자리에 드니?;Ella [se] levanta temprano.=그녀는 일찍 일어나요.;Yo [desayuno] en casa.=저는 집에서 아침을 먹어요.
A1|할 수 있는 일과 쇼핑|puedo는 할 수 있다, necesito는 필요하다, busco는 찾고 있다는 뜻이에요. 동사 뒤에 동사원형을 붙여 말할 수 있어요.
tienda=가게;precio=가격;zapatos=신발;dinero=돈
¿[Puedo] pagar con tarjeta?=카드로 결제할 수 있나요?;[Necesito] unos zapatos.=신발이 필요해요.;[Busco] una tienda.=가게를 찾고 있어요.;No [tengo] dinero.=저는 돈이 없어요.
A1|길 찾기와 전치사|a la derecha는 오른쪽에, a la izquierda는 왼쪽에, cerca de는 가까이에라는 뜻이에요. estar와 함께 위치를 표현해요.
derecha=오른쪽;izquierda=왼쪽;calle=거리;cerca=가까이
La tienda está [a] la derecha.=가게는 오른쪽에 있어요.;El banco está cerca [de] aquí.=은행은 여기 가까이에 있어요.;La estación está [en] esta calle.=역은 이 거리에 있어요.;Gira a la [izquierda].=왼쪽으로 돌아가세요.
A2|지난 일 이야기|단순과거는 완료된 과거 사건을 말해요. ayer와 el lunes pasado 같은 표현과 함께 연습해요.
ayer=어제;viaje=여행;mercado=시장;película=영화
Ayer [compré] pan.=어제 빵을 샀어요.;Ana [visitó] Madrid.=아나는 마드리드를 방문했어요.;[Vimos] una película.=우리는 영화를 봤어요.;Ellos [comieron] en casa.=그들은 집에서 식사했어요.
A2|과거의 습관|불완료과거는 과거의 반복적인 습관이나 배경을 설명해요. -ar는 -aba, -er/-ir는 -ía 형태를 연습해요.
antes=예전에;infancia=어린 시절;siempre=항상;cada día=매일
Antes [vivía] en Sevilla.=예전에는 세비야에 살았어요.;De niño [jugaba] mucho.=어릴 때 많이 놀았어요.;Siempre [comíamos] juntos.=우리는 항상 함께 식사했어요.;Ella [era] muy tímida.=그녀는 매우 수줍음이 많았어요.
A2|계획과 약속|ir a + 동사원형은 가까운 미래의 계획을 말해요. poder는 가능 여부, tener que는 해야 할 일을 나타내요.
mañana=내일;semana=주;plan=계획;reunión=회의
Mañana [voy] a estudiar.=내일 공부할 거예요.;¿[Puedes] venir mañana?=내일 올 수 있니?;Tenemos [que] salir pronto.=우리는 곧 나가야 해요.;Ellos [van] a viajar.=그들은 여행할 예정이에요.
A2|비교와 생활|más/menos ... que는 비교, tan ... como는 동등 비교에 사용돼요. mejor는 더 좋다는 뜻이에요.
barato=저렴한;caro=비싼;rápido=빠른;lento=느린
Este libro es [más] barato que aquel.=이 책은 저 책보다 저렴해요.;El tren es [menos] lento que el autobús.=기차는 버스보다 덜 느려요.;Ana es tan alta [como] Luis.=아나는 루이스만큼 키가 커요.;Hoy estoy [mejor].=오늘은 상태가 더 좋아요.
B1|의견과 이유|porque는 이유, por eso는 결과, aunque는 양보, sin embargo는 대조를 나타내요.
opinión=의견;motivo=이유;acuerdo=동의;ventaja=장점
Estudio español [porque] me interesa.=흥미가 있어서 스페인어를 공부해요.;Llueve, [por eso] me quedo en casa.=비가 와서 집에 있어요.;[Aunque] llueve, salgo.=비가 오지만 나가요.;Es difícil; [sin embargo], vale la pena.=어렵지만 그럴 가치가 있어요.
B1|희망과 권유|esperar que, recomendar que, querer que 뒤에 다른 주어의 희망이나 권유를 표현할 때 현재 접속법을 사용해요.
consejo=조언;deseo=소망;ayuda=도움;oportunidad=기회
Espero que [estés] bien.=잘 지내기를 바라요.;Te recomiendo que [descanses].=쉬기를 권해요.;Quiero que [vengas] mañana.=내일 네가 오기를 원해요.;Es importante que [practiquemos].=우리가 연습하는 것이 중요해요.
B1|경험과 변화|llevar + 기간 + 동명사로 지속된 활동을, desde hace로 지금까지 이어지는 기간을 표현해요. acabar de는 방금 한 일을 뜻해요.
experiencia=경험;cambio=변화;mes=달;progreso=진전
Llevo un año [estudiando] español.=스페인어를 공부한 지 일 년 됐어요.;Vivo aquí desde [hace] dos meses.=여기서 산 지 두 달 됐어요.;Acabo [de] llegar.=방금 도착했어요.;He [aprendido] mucho.=많이 배웠어요.
B2|가정과 조건|si + 불완료 접속법, 조건법은 현재의 가정적 상황에 사용해요. 과거 반사실은 si hubiera + 과거분사와 habría + 과거분사를 사용해요.
hipótesis=가설;alternativa=대안;consecuencia=결과;riesgo=위험
Si tuviera tiempo, [viajaría] más.=시간이 있다면 더 여행할 텐데요.;Si [pudiera], te ayudaría.=할 수 있다면 도와줄 텐데요.;Si lo hubiera sabido, te habría [llamado].=알았더라면 전화했을 텐데요.;Si [hubieras] venido, lo habrías visto.=왔더라면 그것을 봤을 텐데요.
B2|확실성과 가능성|es posible que, dudo que, no creo que 뒤에는 보통 접속법을 사용해요. creo que의 긍정문에는 보통 직설법을 사용해요.
certeza=확실성;duda=의심;posibilidad=가능성;evidencia=증거
Es posible que [llueva].=비가 올 수도 있어요.;Dudo que [sea] cierto.=그것이 사실인지 의심스러워요.;No creo que [tengan] razón.=그들이 옳다고 생각하지 않아요.;Creo que [tienen] razón.=그들이 옳다고 생각해요.
B2|논증과 대조|a pesar de는 명사나 부정사 앞에, a pesar de que는 절 앞에 사용해요. por lo tanto는 결론, en cambio는 대조를 표현해요.
argumento=논거;medida=조치;impacto=영향;perspectiva=관점
A pesar [de] las dificultades, seguimos.=어려움에도 불구하고 계속해요.;A pesar de [que] es caro, lo compré.=비싸지만 샀어요.;No hay pruebas; [por lo tanto], no podemos concluir nada.=증거가 없으므로 아무 결론도 내릴 수 없어요.;Él prefiere esperar; yo, [en cambio], quiero actuar.=그는 기다리길 선호하지만 저는 행동하고 싶어요.
C1|격식 있는 논증|conviene + 부정사, cabe + 부정사 등으로 신중한 판단을 표현해요. de ahí que는 접속법을 취해요.
matizar=단서를 달다;rigor=엄밀성;alcance=범위;premisa=전제
Conviene [matizar] esa afirmación.=그 주장에 단서를 다는 것이 좋습니다.;No cabe [descartar] esa posibilidad.=그 가능성을 배제할 수 없습니다.;De ahí que [sea] necesario actuar.=그렇기에 행동하는 것이 필요합니다.;La propuesta adolece [de] falta de rigor.=그 제안은 엄밀성이 부족합니다.
C1|양보와 뉘앙스|por más que, por muy ... que 등으로 양보를 강조해요. 가정적인 양보절에서는 접속법을 연습해요.
obstáculo=장애물;esfuerzo=노력;criterio=기준;postura=입장
Por más que lo [intentes], no cambiará.=아무리 시도해도 그것은 바뀌지 않을 거예요.;Por muy difícil que [sea], lo haré.=아무리 어려워도 할 거예요.;Sea [cual] sea tu postura, te escucharé.=네 입장이 어떻든 들어줄게요.;Aun [cuando] hubiera errores, el resultado sería útil.=설령 오류가 있어도 결과는 유용할 것입니다.
C1|학술적 요약|poner de manifiesto, dar cuenta de, a la luz de 등으로 근거와 해석을 정확하게 연결해요.
hallazgo=발견;sesgo=편향;validez=타당성;enfoque=접근법
Los datos ponen [de] manifiesto un sesgo.=데이터는 편향을 드러냅니다.;El modelo da cuenta [de] los resultados.=모델은 결과를 설명합니다.;A la [luz] de los hallazgos, revisamos la hipótesis.=발견에 비추어 가설을 수정합니다.;Es preciso [delimitar] el alcance del estudio.=연구 범위를 한정할 필요가 있습니다.
C2|관용적 표현|표현을 구성 단어 그대로 해석하지 말고 맥락 속 의미와 사용되는 상황을 익혀요.
borrajas=보리지(식물);meollo=핵심;polémica=논란;trasfondo=배경
Todo quedó en agua de [borrajas].=모든 일이 흐지부지됐어요.;Vamos al [meollo] de la cuestión.=문제의 핵심으로 들어갑시다.;Sus palabras avivaron la [polémica].=그의 말은 논란을 부추겼어요.;No se puede pasar por [alto] ese detalle.=그 세부 사항을 간과할 수 없어요.
C2|수사와 정밀한 표현|lejos de + 부정사는 예상과 반대되는 결과, no hacer sino + 부정사는 한 행동을 강조해요. de no ser por는 반사실적 조건 표현이에요.
soslayar=회피하다;aquilatar=정밀하게 평가하다;menoscabar=훼손하다;refutar=반박하다
Lejos de [resolver] el problema, lo agravó.=문제를 해결하기는커녕 악화시켰어요.;No hizo sino [avivar] la polémica.=그는 논란을 부추겼을 뿐이에요.;De no [ser] por su ayuda, habría fracasado.=그의 도움 없이는 실패했을 거예요.;Conviene [aquilatar] el valor de la propuesta.=제안의 가치를 정밀하게 평가할 필요가 있어요.
C2|미묘한 동의와 반론|eso no quita que로 앞의 사실과 양립하는 다른 사실을 인정하고, poner en tela de juicio로 의문을 제기해요.
réplica=반론;matiz=미묘한 차이;plausible=그럴듯한;contundente=설득력 있고 단호한
Eso no quita que [tenga] razón.=그렇다고 그가 옳다는 사실이 달라지지는 않아요.;Puso en tela de [juicio] su buena fe.=그의 선의를 의심했어요.;No es que [carezca] de mérito.=가치가 없다는 뜻은 아니에요.;Dicho sea de [paso], el argumento es plausible.=덧붙이자면 그 논거는 그럴듯합니다.'''
units=[]; counts={}
lines=DATA.splitlines()
assert len(lines)%3==0
for i in range(0,len(lines),3):
 level,title,note=lines[i].split('|');counts[level]=counts.get(level,0)+1
 vocab=[dict(zip(('spanish','korean'),v.split('=',1))) for v in lines[i+1].split(';')]
 # Semicolons followed by a space are valid within Spanish sentences; split only between records.
 # Protect semicolons inside the Spanish and split after Korean translation.
 # distinguish separators from semicolons within Spanish by scanning until '=' then next ';'
 parts=[];rest=lines[i+2]
 while rest:
  es,ko=rest.split('=',1)
  ko,sep,rest=ko.partition(';')
  parts.append((es,ko))
 examples=[]
 for es,ko in parts:
  match=re.search(r'\[([^\]]+)\]',es);assert match,(title,es)
  examples.append(dict(spanish=es.replace('[','').replace(']',''),korean=ko,blank=es[:match.start()]+'___'+es[match.end():],answer=match.group(1)))
 assert len(vocab)==len(examples)==4,(title,vocab,examples)
 units.append(dict(id=f'{level.lower()}-{counts[level]:02}',level=level,title=title,note=note,vocabulary=vocab,examples=examples))
path=pathlib.Path(__file__).resolve().parents[1]/'Sources/Curriculum.json';path.write_text(json.dumps(units,ensure_ascii=False,indent=2),encoding='utf8');print(len(units),'units')
