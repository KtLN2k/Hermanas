extends RefCounted
## Optional story in the same world. Even steps find a guide, odd steps ring a bell.
const DB=preload("res://src/realm/db.gd")
const Wild=preload("res://src/realm/wildlife.gd")
const FX=preload("res://src/realm/fx.gd")
const K=preload("res://src/realm/kit.gd")
const INK=Color("#24274c")
const SEA=Color("#8ffff3")
const GOLD=Color("#ffe09b")
const LAST=19
# Guide, bell, species, title, conversation, puzzle, two answers, solution, recovered memory.
const VERSES=[
	[Vector2(1230,1110),Vector2(1030,2090),0,"מה ששמעו האוזניים",
	[["2","הארנבת הזאת מחכה לנו. תראו מה היא מחזיקה בפה!"],["1","סרט משי. בצד אחד רקום ירח ובשני שמש."],["lily","זה הסרט של פעמון הבוקר. פעם הוא היה מעיר את כל הכפר. זוכרות מה בא אחרי הלילה?"]],
	"איזה צד של הסרט נפנה אל האור?",["השמש","הירח"],0,
	[["0","שמעתי צלצול קטן. ממש כמו הכפית של אמא בכוס התה."],["lily","הצליל מכיר את הבית שלכן. יש עוד שמונה כמוהו."]]],
	[Vector2(1170,1390),Vector2(2290,370),2,"הגן שקרא לאחור",
	[["1","על הכנף שלו כתובות שלוש אותיות. ר… ו… א…"],["0","תסתכלי על הצל שלו על העלה. האות האחרונה נעשתה ראשונה!"],["2","אני יודעת מה חסר לפעמון."]],
	"מה מקבלים כשקוראים את האותיות בסדר הפוך?",["רוח","אור"],1,
	[["1","צלצול שני. זה הצחוק של אביה!"],["2","זה מהפעם שניסינו לגדל עוגיות בעציץ. השקיתי אותו חודש."]]],
	[Vector2(1970,1390),Vector2(870,310),1,"הצל הקטן בעולם",
	[["2","לציפור יש שעון שמש על הגב."],["0","בבוקר הצל שלו מגיע עד הסלע. בצהריים הוא מתחבא מתחת לכנף."],["1","על הפעמון מצויר צל קצרצר."]],
	"מתי ייפתח המנעול של השעון?",["בחצות","בצהריים"],1,
	[["0","אני שומעת את דלת החדר שלנו נפתחת."],["1","גם אני. ומישהי סוגרת אותה מיד, בשקט."]]],
	[Vector2(1630,630),Vector2(2330,1390),1,"שני גלים וצדף",
	[["1","הציפור השאירה לנו סימנים בחול."],["2","גל, גל, צדף. גל, גל, צדף. גל, גל…"],["0","הים מחק את הסימן האחרון. בואו נשלים אותו."]],
	"איזה סימן צריך לצייר עכשיו?",["צדף","גל קטן"],0,
	[["2","הפעמון שר את שיר הערש שלנו. מי לימד אותו?"],["lily","מישהי שישבה לידכן בלילות שבהם לא הצלחתן להירדם."]]],
	[Vector2(1470,1310),Vector2(2430,1730),2,"האור מתחת לדלת",
	[["0","שני פנסים דלקו כשהגענו. העש הדליק עוד שלושה."],["1","והרוח כיבתה אחד. מהר, לפני שהיא חוזרת!"],["2","נצלצל פעם אחת לכל פנס שעדיין דולק."]],
	"כמה צלצולים צריך?",["ארבעה","חמישה"],0,
	[["1","אני זוכרת את האור מתחת לדלת. הייתי קמה לבדוק אם מישהו עוד ער."],["0","ידעתי. תמיד השארתי לך פנס קטן במסדרון."]]],
	[Vector2(2170,1470),Vector2(830,1150),0,"שתי כפפות שמאליות",
	[["2","יש שלושה זוגות של כפפות בשלג. הארנבת לקחה שתיים לידיים שלה."],["1","שתיהן שמאליות. ככה זה כשיש לך כפות."],["0","כמה זוגות של ימין ושמאל עדיין נוכל להרכיב?"]],
	"כמה זוגות שלמים נשארו?",["שניים","אחד"],1,
	[["2","את הכפפה האחרונה אני נותנת לארבל."],["1","ואת היד השנייה שלך תחזיקי אצלי בכיס. הנה, ככה."]]],
	[Vector2(1290,1410),Vector2(2590,1010),3,"הגחל שלא שורף",
	[["1","הדרקון מנסה לנשוף אש ויוצאים לו עיגולים של עשן."],["2","יש בתוכם תמונות! קודם זרע, אחר כך נבט ואז פרח."],["0","בפעמון יש מקום לתמונה אחת שקדמה לנבט."]],
	"מה נניח בתוך הפעמון?",["פרח","זרע"],1,
	[["lily","מכירות את הזרע הזה? ככה נראה הכוכב שלכן כשהוא רק נולד."],["0","ומה יקרה לו כשנתעורר?"]]],
	[Vector2(1430,1810),Vector2(2370,930),3,"מישהו בצד השני",
	[["1","שלוש דפיקות על האבן, הפסקה, עוד שלוש. זה הקוד שלנו!"],["0","וכשאנחנו עונות, אנחנו דופקות פעם אחת פחות בכל קבוצה."],["2","שתי קבוצות, שלא יתבלבל."]],
	"כמה דפיקות נשמיע בסך הכול?",["ארבע","שתיים"],0,
	[["lily","אני דפקתי. לא ידעתי איך לבקש מכן להישאר."],["2","לילי, גם את מפחדת מהבוקר?"]]],
	[Vector2(870,1390),Vector2(2130,1390),2,"מי מעיר את מי",
	[["lily","אני זו שהחבאתי את הצלילים. חשבתי שאם לא יהיה בוקר, אף פעם לא תעזבו."],["1","אז בגללך הפעמון שתק. את חיכית לנו כאן כל הזמן?"],["0","אצלנו, כשמישהו מפחד בלילה, אנחנו עושות משהו אחר."]],
	"איזו הבטחה ניקח איתנו הביתה?",["נעצור את השעון","נחזור גם מחר"],1,
	[["2","בכל ערב נשאיר לך אור בחלון. את תשאירי לנו אור בשמיים."],["lily","הצליל התשיעי חזר! אחרי החותם האחרון חפשו אותי במצפה הכוכבים."]]]
]

static func step(g)->int:return clampi(int(g.S.get("song",0)),0,LAST)
static func destination(g)->String:
	var n=step(g)
	if n==LAST:return ""
	return "observatory" if n==18 else DB.REGION[n/2]

static func ready(g)->bool:return step(g)<LAST and int(g.S.seals)>=step(g)/2

static func hint(g)->String:
	var n=step(g)
	if n==LAST:return "הפעמון שוב מצלצל בכפר השקד"
	if not ready(g):return "קודם משיגים את החותם של "+DB.REGION_NAME[DB.REGION[int(g.S.seals)]]
	if n==18:return "חזרו למצפה בכפר השקד ונגנו את שיר הבוקר"
	var v=VERSES[n/2]
	return ("חפשו את "+Wild.NAMES[v[2]] if n%2==0 else "מצאו את הפעמון")+ " · "+DB.REGION_NAME[destination(g)]

static func target(w)->Array:
	if not ready(w.g):return []
	var place=destination(w.g)
	if place!=w.id:return [place,null]
	for s in w.spots:
		if s.kind=="chime":return [place,s.p]
	return []

static func populate(w):
	w.wild=[]
	if w.id=="village":
		for p in [[0,1520,1610],[1,1860,1240],[2,2440,840],[1,1010,1700],[0,720,2110]]:
			resident(w,p[0],Vector2(p[1],p[2]),false)
		if step(w.g)==LAST:bell(w,Vector2(1690,1360),true)
	elif DB.REGION.has(w.id):
		var v=VERSES[DB.REGION.find(w.id)]
		var active=w.id==destination(w.g) and ready(w.g)
		var guide=active and step(w.g)%2==0
		var a=resident(w,v[2],v[0],guide)
		resident(w,v[2],v[1]+Vector2(-104,68),false)
		resident(w,[1,0,2,1,2,1,3,2,2][DB.REGION.find(w.id)],Vector2(w.m.spawn[0],w.m.spawn[1]).lerp(v[0],.24),false)
		if guide:
			w.spots.append({"p":a.position,"r":112,"kind":"chime","who":a,"text":"להקשיב לחיה"})
		elif active:bell(w,v[1],false)
		elif step(w.g)/2>DB.REGION.find(w.id):bell(w,v[1],true)
	elif w.id=="observatory" and step(w.g)==18 and ready(w.g):bell(w,Vector2(370,650),false)

static func resident(w,kind:int,p:Vector2,marked:bool):
	var a=Wild.new()
	a.spawn(w,kind,p,marked)
	w.wild.append(a)
	return a

static func bell(w,p:Vector2,done:bool):
	var b=Bell.new()
	b.position=w.nearest(p)
	b.done=done
	w.stage.add_child(b)
	if not done:w.spots.append({"p":b.position,"r":102,"kind":"chime","node":b,"text":"לצלצל בפעמון"})

static func visit(g,s):
	var n=step(g)
	if not ready(g) or g.S.map!=destination(g):return
	g.world.lead().act("wish")
	if n==18:
		g.say([["npc/0","חיכיתי ללילה שבו יגיעו לכאן שלוש אחיות עם בוקר שלם בכיסים."],["1","אחת, שתיים… אביה, את מצלצלת ראשונה."],["2","אני רוצה שנחזיק את הסרט ביחד."],["lily","כשהשמש תעלה, תסתכלו על הקיר ליד החלון."],["0","שלושה כתמים של אור. אחד לכל אחת מאיתנו."],["2","תסתכלי שוב. יש ארבעה."]],func():finish(g,s,n))
		return
	var v=VERSES[n/2]
	if n%2==0:
		g.say(v[4],func():
			if n!=step(g) or not g.world.spots.has(s):return
			s.who.marked=false
			g.world.spots.erase(s)
			g.world.near=null
			g.S.song=n+1
			g.S.track_song=true
			bell(g.world,v[1],false)
			g.store()
			g.toast(hint(g)))
	else:
		# The clue can be replayed after reloading or leaving the region.
		g.say(v[4],func():
			g.ask(v[5],[[v[6][0],func():answer(g,s,n,0)],[v[6][1],func():answer(g,s,n,1)]]))

static func answer(g,s,n:int,choice:int):
	if n!=step(g) or not g.world.spots.has(s):return
	var v=VERSES[n/2]
	if choice!=v[7]:
		g.say([["lily","רק הד קטן. בואו נקשיב לרמז וננסה שוב."]])
		return
	g.say(v[8],func():finish(g,s,n))

static func finish(g,s,n:int):
	if n!=step(g) or not g.world.spots.has(s):return
	g.world.spots.erase(s)
	g.world.near=null
	s.node.done=true
	g.S.song=n+1
	g.S.track_song=n+1<LAST
	g.S.bond=minf(1,g.S.bond+.12)
	FX.play(g.world.top,"act_14",s.p+Vector2.UP*55,{"size":220})
	if n==18:
		g.gift({"c20":1,"b6":300},"שיר הבוקר חזר לכפר")
	else:
		g.gift({"b6":30+5*(n/2),"b11":1},"צליל %d מתוך תשעה"%(n/2+1))
	g.store()

class Bell extends Node2D:
	var done=false
	var t=0.0
	func _process(dt):
		if not is_visible_in_tree():return
		t+=dt
		queue_redraw()
	func _draw():
		var color=GOLD if done else SEA
		var y=-46+sin(t*2.4)*4
		var glow=K.pic("res://art/ui/fx_glow.png")
		draw_texture_rect(glow,Rect2(-58,-17,116,34),false,Color(color,.72))
		draw_texture_rect(glow,Rect2(-86,y-86,172,172),false,Color(color,.45 if done else .85))
		draw_set_transform(Vector2(0,y),sin(t*3.1)*.15)
		draw_arc(Vector2(0,-25),7,0,TAU,20,GOLD,4,true)
		draw_circle(Vector2(sin(t*4)*6,18),7,INK)
		draw_circle(Vector2(sin(t*4)*6,18),4,GOLD)
		var body=PackedVector2Array([Vector2(-26,15),Vector2(-18,4),Vector2(-15,-14),Vector2(-9,-21),Vector2(0,-24),Vector2(9,-21),Vector2(15,-14),Vector2(18,4),Vector2(26,15),Vector2(-26,15)])
		draw_colored_polygon(body,Color("#44547c"))
		draw_polyline(body,GOLD,4,true)
		draw_line(Vector2(-21,8),Vector2(21,8),color,3,true)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-17),Vector2(6,-6),Vector2(0,4),Vector2(-6,-6)]),color)
		draw_set_transform(Vector2.ZERO)
		for i in 5:
			var a=t+i*TAU/5
			draw_circle(Vector2(cos(a)*42,y+sin(a)*17),2.2,color)
