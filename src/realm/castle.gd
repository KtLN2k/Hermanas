extends RefCounted
## The Folding Castle: the ground shakes, and a castle that folded itself away a hundred years ago stands in the forest again.
## Five places (castle, castlehall, castlesew, castlenursery, castletower), seven people and one storm.
## S.flags "castle" is the step, "castle:h0-2" the hands of the clock that were found, "castle:m0-2" the memories.
const DB=preload("res://src/realm/db.gd")
const K=preload("res://src/realm/kit.gd")
const NEED=5                       # seals that are home before the ground shakes
const HALL=["castlehall","castlesew","castlenursery","castletower"]
const GOAL=["","משהו עלה מהאדמה ביער הפנסים. ללכת לראות","לדבר עם השעון שליד דלת הטירה","למצוא בחצר שלושה מחוגים שנפלו","להחזיר את המחוגים לשעון","להיכנס לטירה ולדבר עם המלכה","לחפש בטירה למי היה המעיל: %d מתוך 3","לחזור אל המלכה","לעלות אל הסערה שבמגדל","הטירה פתוחה. טיפי בבית"]
const QUAKE=[["dudido","קראא. למה הנוצות שלי עומדות?","quake"],["1","זאת לא אני! נשבעת!"],["0","תחזיקו ידיים. לא לעמוד ליד קיר.","quake"],["2","האדמה מתיישרת. כמו דף שהיה מקופל."],["lily","ילדות… משהו גדול נפתח עכשיו ביער הפנסים. הוא ישן מאה שנה.","quake"],["dudido","מצוין. בואו נלך לכיוון ההפוך."],["2","דודידו."],["dudido","…ליער הפנסים. ברור. זה מה שאמרתי."]]
const YARD=[["1","טירה! באמצע היער! עם מזרקה!","gust"],["0","ואף עלה לא זז. חוץ מאשר מתחת למטרייה ההיא."],["npc/22","שלום! אתן אמיתיות? אתן נראות אמיתיות."],["2","אנחנו אמיתיות. ואת?"],["npc/22","אני טיפי. אני גרה כאן. כלומר, שם, בפנים. יצאתי רגע להביא מטרייה, ואז הייתה סערה, ואז הטירה התקפלה."],["0","מתי זה היה?"],["npc/22","היום. אני חושבת. זה היה יום ארוך מאוד."],["1","למה יורד גשם רק עליך?"],["npc/22","הוא נשאר לחכות איתי. הוא מנומס, רק רטוב."],["2","לא דפקת בדלת?"],["npc/22","דפקתי. השעון אומר שאין לו שעה לפתוח בה. אולי אתן תדברו איתו?"]]
const CLOCK=[["npc/19","סגור! סגור סגור סגור!","bell"],["0","ערב טוב. באיזו שעה פותחים?"],["npc/19","בדיוק! באיזו?! אין לי מחוגים! איך אפשר לפתוח דלת בלי לדעת מתי זה עכשיו?!"],["1","עכשיו זה עכשיו."],["npc/19","אל תגידי דברים כאלה לשעון."],["npc/19","כשהטירה התקפלה עפו לי שלושה מחוגים אל החצר. הגדול, הקטן, וזה שרץ. תביאו לי אותם, ואני אדע. אני מתחנן. אני מצלצל ומתחנן.","bell"]]
const HANDS=[[["2","הקטן. הוא עדיין מצביע על שעת שינה."]],[["1","הגדול! הוא כבד. ככה זה כשסוחבים שעות."]],[["0","וזה שרץ. הוא רועד לי ביד. כאילו הוא מאחר."],["npc/22","אתן מצאתן את כולם?! אני מחפשת אותם כל היום!"]]]
const OPEN=[["npc/19","שמתם? שמתם? רגע. רגע רגע רגע.","bell"],["npc/19","…עכשיו מאוחר. עכשיו כל כך מאוחר. מאה שנה מאוחר."],["2","אז אפשר לפתוח?"],["npc/19","אם מאוחר, צריך לפתוח מיד! היכנסו! תגידו למלכה שאני מתנצל! תגידו לה שהשעה היא: סוף סוף!","knock"],["npc/22","אתן נכנסות?"],["0","בואי איתנו."],["npc/22","אני… אבוא עוד רגע. מה אם היא שכחה איך אני נראית?"]]
const QUEEN=[["npc/18","ששש. לא להפריע. הוד מלכותה תופרת. אני תקתוק, שומר הזמן, ואני תוהה מי נתן לכן להיכנס."],["1","השעון."],["npc/18","הוא תמיד היה רגשן."],["npc/17","עוד תפר אחד. עוד תפר אחד ואני פנויה.","hush"],["0","הוד מלכותך, למי המעיל?"],["npc/17","לילדה. אני תופרת לה מעיל, ואז היא גדלה, אז אני פורמת ומתחילה מעיל גדול יותר. עשיתי את זה שלושים ושש אלף פעם."],["2","איזו ילדה?"],["npc/17","…"],["npc/17","אני לא זוכרת. קיפלתי את הטירה מהר כל כך, כדי שהסערה לא תיקח אף אחד. ומשהו נשאר בתוך הקפל. בכל בוקר אני סופרת את כולם, וחסר לי אחד, ואני לא יודעת מי."],["npc/18","איש מאיתנו לא זוכר. זה מה שקיפול עושה. הוא מסתיר יפה."],["0","אנחנו נעבור על החדרים. אם משהו נשאר בקפל, אביה תמצא אותו."]]
const FOUND=[
[["0","על המתלה תלויים מעילים. מאות. לכל אחד יש כובע, ובכל כיס שמאלי יש ממחטה."],["1","ובכל כיס ימני…"],["1","טיפת גשם. מזכוכית. היא תפרה לה גשם, למקרה שתתגעגע אליו."]],
[["2","החדר הזה קטן בדיוק עליי. המיטה מסודרת, ומתחתיה יש ציור."],["2","טירה, ושמש, ומישהי גבוהה עם סיכות בשיער. ולידה מישהי קטנה עם מטרייה צהובה."],["0","כתוב מתחת: ״אני ואמא. יצאתי רגע. תכף חוזרת״."],["dudido","זה אבק. בעין. בשתי העיניים."]],
[["npc/21","דינג! אני קפיץ! רוצות לשמוע את הבדיחה האחרונה שסיפרתי לפני הקיפול?","bell"],["1","ברור."],["npc/21","למה הילדה יצאה בגשם?"],["1","למה?"],["npc/21","אף פעם לא הגעתי לסוף. היא צחקה כבר בהתחלה, ורצה להביא מטרייה. ומאז אני בתוך הקופסה עם חצי בדיחה."],["2","איך קראו לה?"],["npc/21","הייתי קורא לה ״טיפ טיפ טיפ״. כי ככה היא ירדה במדרגות."]]]
const TELL=[["2","הוד מלכותך. המעיל צריך להיות צהוב."],["npc/17","צהוב? …למה צהוב?"],["2","כי היא אוהבת לראות את הטיפות. וכי היא כבר לא גדלה. היא חיכתה."],["1","והיא יורדת במדרגות ככה: טיפ, טיפ, טיפ."],["npc/17","טיפ…","hush"],["npc/17","טיפי."],["npc/17","הבת שלי. סגרתי את הדלת, והיא הייתה בצד השני. טיפי!!!","quake"],["npc/18","הוד מלכותך! המגדל!"],["storm","מישהו אמר את השם שלה. מישהו אמר את השם שלה בקול!","thunder"],["npc/17","הסערה. קיפלתי גם אותה. מאה שנה היא נעולה למעלה, ואף אחד לא שאל אותה למה באה."],["0","אז נשאל."]]
const PRE=[["storm","מאה שנה בתוך תקרה! מאה שנה בלי שמיים!","thunder"],["2","כעסת כשבאת, או שכעסת כשנעלו אותך?"],["storm","…"],["storm","באתי לשחק איתה! היא יצאה אליי עם מטרייה! ואז הכול נסגר לי על הראש!","quake"],["1","ואת לא יודעת לדבר בשקט, נכון?"],["storm","אני סערה!!!","thunder"],["1","אני מבינה אותך לגמרי."]]
const POST=[["storm","הו. …הו. זה יצא. הכול יצא."],["2","איך זה מרגיש?"],["storm","כמו אוויר אחרי גשם."],["0","החלון פתוח. אפשר לצאת. ואפשר גם לחזור, אם דופקים קודם."],["storm","ואם אשכח לדפוק?"],["1","אז תגידי סליחה. אני עושה את זה כל יום."],["npc/22","…אמא?","hush"],["npc/17","טיפי. את רטובה."],["npc/22","יצאתי רגע. התעכבתי."],["npc/17","אני סגרתי מוקדם מדי. פחדתי, וסגרתי. סליחה."],["npc/22","הנה המטרייה. היא מספיקה לשתינו."],["npc/18","אהמ. השעה היא… השעה היא בדיוק עכשיו."],["dudido","אני רוצה להגיד משהו חכם, אבל נכנס לי עוד אבק."],["npc/17","הטירה הזאת לא תתקפל יותר. אתן תמיד תמצאו כאן דלת. וקחו את זה. תפרתי שלושים ושש אלף מעילים, ובסוף התברר שהיו חסרים שלושה."]]
const LINES={"17":[["npc/17","היום תפרתי כיס אחד בלבד. ואז הלכנו לקפוץ בשלוליות."]],"18":[["npc/18","הזמן שוב זז. הוא קצת חלוד, אבל הוא זז. כואבות לי הברכיים, איזה יופי."]],"19":[["npc/19","בוקר טוב! צהריים טובים! ערב טוב! אני יודע את כולם!","bell"]],"20":[["npc/20","אוי, אורחות! ואין לי ציפית נקייה! שבו עליי, בבקשה. לא, באמת. זה התפקיד שלי."]],"21":[["npc/21","למה הילדה יצאה בגשם? כי בפנים כבר היה לה יבש! …זה הסוף. חיכיתי מאה שנה. זה לא היה שווה את זה, אבל היא צחקה."]],"22":[["npc/22","הסערה באה לבקר ביום שלישי. היא דפקה! שברה את הדלת, אבל דפקה!"]]}
const PILLOW=[["npc/20","אוי ואבוי. אורחות! ואני כולי קמטים!"],["1","את כרית."],["npc/20","כרית ארמון! ישנו עליי מלכים! ואף אחד לא ישן כבר מאה שנה, כי בלילה, כשסופרים את כולם, חסר מישהו."],["npc/20","אם תיכנסו לחדר שבמזרח, תיזהרו. המיטה שם מסודרת מדי. זה מפחיד אותי."]]

static func step(g)->int:return int(g.S.flags.get("castle",0))
static func have(g,k:String)->int:
	var n=0
	for i in 3:if g.S.flags.has("castle:%s%d"%[k,i]):n+=1
	return n
static func active(g)->bool:return step(g)>0 and step(g)<9
static func goal(g)->String:
	var n=step(g)
	if n==6:return GOAL[6]%have(g,"m")
	return GOAL[clampi(n,0,9)]
static func go(g,n:int):
	g.S.flags["castle"]=n
	g.store()
	g.sound("sfx_perfect")
	g.toast(goal(g),"loot/b20.webp")
	if not g.world.m.is_empty():load("res://src/realm/tales.gd").refresh(g.world)
## The first quiet arrival after the fifth seal.
static func begins(g)->bool:
	if step(g)!=0 or int(g.S.seals)<NEED or g.S.flags.has("open") or g.S.map.begins_with("lair_") or g.S.map=="bedroom":return false
	g.S.flags["castle"]=1
	g.say(QUAKE.duplicate(),func():
		go(g,1)
		if g.world.id=="lanterns":g.world.open_den("castle"))
	return true
static func greet(g)->bool:
	if begins(g):return true
	if g.S.map=="castle" and step(g)==1:
		g.say(YARD.duplicate(),func():go(g,2))
		return true
	return false
## Doors that are still shut.
static func blocks(g,to:String)->String:
	if to=="castlehall" and step(g)<5:return "הדלת סגורה. השעון שלידה לא יודע מה השעה."
	if to=="castletower" and step(g)<8:return "המדרגות למגדל מקופלות. צריך קודם שהמלכה תיזכר."
	return ""
static func person(w,n:int,at:Vector2,role:String,text:String,flip:=false):
	var a=w.person("npc",n,w.nearest(at),.44)
	a.walk=null
	a.set_meta("home",a.position)
	a.set_meta("roam",false)
	if flip:a.face=-1
	w.people.append(a)
	w.tales.append(a)
	w.spots.append({"p":a.position+Vector2(0,30),"r":104,"kind":"tale","role":"castle:"+role,"n":n,"who":a,"text":text})
	return a
static func populate(w,Tales):
	var g=w.g
	var n=step(g)
	if n==0:return
	match w.id:
		"castle":
			if n<9:person(w,22,Vector2(1010,1180),"talk","לדבר עם טיפי").set_meta("rain",true)
			person(w,19,Vector2(1330,520),"clock","לדבר עם השעון",true)
			if n==3:
				for i in 3:
					if not g.S.flags.has("castle:h%d"%i):Tales.keepsake(w,[Vector2(560,960),Vector2(1880,960),Vector2(1430,1560)][i],"loot/b22.webp",{"kind":"tale","role":"castle:hand","i":i,"text":"להרים את המחוג"})
		"castlehall":
			person(w,17,Vector2(1200,860),"queen","לדבר עם המלכה")
			person(w,18,Vector2(1010,900),"talk","לדבר עם תקתוק")
			person(w,20,Vector2(1500,1180),"talk","לדבר עם הכרית")
			if n==9:person(w,22,Vector2(1370,900),"talk","לדבר עם טיפי",true)
			person(w,21,Vector2(900,1200),"memory2" if n==6 and not g.S.flags.has("castle:m2") else "talk","לדבר עם קפיץ")
		"castlesew":if n==6 and not g.S.flags.has("castle:m0"):Tales.keepsake(w,Vector2(800,430),"loot/c14.webp",{"kind":"tale","role":"castle:memory0","text":"לבדוק את המעילים"})
		"castlenursery":if n==6 and not g.S.flags.has("castle:m1"):Tales.keepsake(w,Vector2(520,520),"loot/b20.webp",{"kind":"tale","role":"castle:memory1","text":"להציץ מתחת למיטה"})
		"castletower":
			if n==8:
				var a=w.person("boss",19,w.nearest(Vector2(1150,640)),.56)
				a.set_meta("home",a.position)
				a.set_meta("roam",false)
				a.set_meta("tale","castle")
				w.people.append(a)
				w.tales.append(a)
				w.tale_boss=a
static func visit(g,s):
	var role=str(s.role).trim_prefix("castle:")
	if s.has("who"):s.who.act("talk")
	match role:
		"clock":
			match step(g):
				2:g.say(CLOCK.duplicate(),func():go(g,3))
				4:g.say(OPEN.duplicate(),func():go(g,5))
				9:g.say(LINES["19"].duplicate())
				_:g.say([["npc/19","מהר! כלומר, לאט! כלומר, אני לא יודע!","bell"]] if step(g)<5 else [["npc/19","סוף סוף! סוף סוף! סוף סוף! ככה כל שעה עגולה.","bell"]])
		"hand":
			var n=have(g,"h")
			g.S.flags["castle:h%d"%s.i]=1
			picked(g,s)
			g.say(HANDS[n].duplicate(),func():
				if have(g,"h")==3:go(g,4)
				else:g.toast("%d מחוגים מתוך 3"%have(g,"h"),"loot/b22.webp"))
		"queen":
			match step(g):
				5:g.say(QUEEN.duplicate(),func():go(g,6))
				7:g.say(TELL.duplicate(),func():go(g,8))
				9:g.say(LINES["17"].duplicate())
				_:g.say([["npc/17","עוד תפר אחד. אתן מוצאות משהו? אל תגידו לי מה, אם זה עצוב. …לא. תגידו."]] if step(g)==6 else [["npc/17","תעלו אליה. ותגידו לה שאני מצטערת שלא שאלתי."]])
		"memory0","memory1","memory2":
			var i=int(role.right(1))
			g.S.flags["castle:m%d"%i]=1
			if s.has("node"):picked(g,s)
			g.say(FOUND[i].duplicate(),func():
				if have(g,"m")==3:go(g,7)
				else:
					g.toast(goal(g),"loot/b20.webp")
					load("res://src/realm/tales.gd").refresh(g.world))
		_:
			var n=int(s.n)
			if step(g)==9:g.say(LINES[str(n)].duplicate())
			elif n==20:g.say(PILLOW.duplicate())
			elif n==22:g.say([["npc/22","אני אחכה כאן. אני טובה בזה."],["2","את לא צריכה להיות טובה בזה."]] if step(g)>3 else [["npc/22","המחוגים נוצצים. גם יצורים אוהבים דברים שנוצצים, אז תיזהרו."]])
			elif n==21:g.say([["npc/21","למה הילדה יצאה בגשם? …אני לא יכול לספר את זה בלי קהל."]])
			else:g.say([["npc/18","הזמן כאן נכנס, אבל לא יוצא. אני מנגב אותו מהשולחנות כל בוקר."]])
static func picked(g,s):
	g.world.lead().act("pick")
	g.sound("sfx_perfect")
	load("res://src/realm/tales.gd").refresh(g.world)
static func face(g):
	g.world.path=[]
	g.say(PRE.duplicate(),func():g.begin({"foes":[19],"boss":19,"tale":"castle","tier":5.4,"first":0,"arena":"castletower"}))
static func won(g):
	g.say(POST.duplicate(),func():
		g.S.flags["castle"]=9
		for i in g.joined():g.S.party[i].pts=int(g.S.party[i].pts)+2
		g.S.bond=1.0
		load("res://src/realm/tales.gd").refresh(g.world)
		g.store()
		g.gift({"b6":900,"e40":1,"b5":2,"b3":3},"שתי נקודות כוח לכל אחת",[],func():
			await g.travel("castlehall","castletower")
			g.toast(goal(g),"loot/b20.webp")))
## Where the arrow leads: [map, point or null].
static func target(g)->Array:
	var n=step(g)
	if n<1 or n>8:return []
	var map=["","castle","castle","castle","castle","castlehall","","castlehall","castletower"][n]
	if n==6:
		map=g.S.map if g.S.map in HALL and g.world.spots.any(func(s):return str(s.get("role","")).begins_with("castle:memory")) else "castlesew" if not g.S.flags.has("castle:m0") else "castlenursery" if not g.S.flags.has("castle:m1") else "castlehall"
	if g.S.map!=map:return [map,null]
	var want={2:"castle:clock",3:"castle:hand",4:"castle:clock",5:"castle:queen",6:"castle:memory",7:"castle:queen"}.get(n,"")
	if n==8:return load("res://src/realm/tales.gd").den_target(g)
	var best=null
	for s in g.world.spots:
		if want!="" and str(s.get("role","")).begins_with(want) and (best==null or s.p.distance_to(g.world.here())<best.distance_to(g.world.here())):best=s.p
	return [map,best] if best!=null else []
