extends RefCounted
## Powers that belong to two sisters or to all three, and the friendship they grow from.
## S.pals holds how much each pair went through together ("0-1": points), S.duo how often a shared power was used.
## Fighting side by side, talks by the fire, picnics and shared powers all add to it. Nothing takes it away.
const DB=preload("res://src/realm/db.gd")
const LEVEL=[0,5,16,34,60,95]               # points for each of the five hearts
const LEVEL_NAME=["מכירות","חברות","חברות טובות","חברות קרובות","חברות לב","ביחד עד הסוף"]
const LEVEL_GIFT=["","כוח משותף ראשון","עוד כוחות משותפים","לפעמים אחות מוסיפה מכה משלה","כוחות משותפים גדולים","פעם בקרב, אחות סופגת במקומך מכה שהייתה מפילה אותך"]
const USES=[0,6,18]                         # how many times until the second and the third rank
## [name, words, who, hearts, mana from each, strength of each, kind, target, effects, staging, the element of each]
const COMBO={
"star_shadow":["כוכב וצל","אביגיל מאירה, וארבל יוצאת מתוך הצל שנוצר.",[0,1],1,7,1.5,"hit","one",{},"cross",["light","shadow"]],
"arrow_blade":["חץ בתוך להב","אביה יורה, וארבל מסובבת את החץ בדרך.",[1,2],1,7,1.5,"hit","one",{"crit":.1},"join",["rose","nature"]],
"light_bow":["קשת של אור","אביגיל מציירת קשת, ואביה מותחת אותה.",[0,2],1,7,1.0,"hit","all",{},"join",["light","nature"]],
"star_quilt":["שמיכה של כוכבים","אחת פורשת, אחת מכסה, וכולם מתרפאים.",[0,2],3,15,.3,"aid","party",{"heal":1,"shield":1},"ring",["light","nature"]],
"hide_seek":["מחבואים","אביה סופרת. ארבל כבר מאחורי היצור.",[1,2],3,15,2.4,"hit","one",{"pierce":1,"weak":3},"cross",["shadow","nature"]],
"full_moon":["ירח מלא","הצל של ארבל מתמלא באור של אביגיל.",[0,1],4,21,2.1,"hit","all",{"mark":3},"fall",["light","shadow"]],
"bed_story":["סיפור לפני השינה","אביגיל מספרת, ארבל עושה את הקולות. היצורים נרדמים באמצע.",[0,1],2,12,1.1,"hit","all",{"sleep":1,"slow":2},"fall",["light","rose"]],
"two_doors":["שתי דלתות","אביגיל פותחת דלת של אור, ארבל יוצאת מהשנייה.",[0,1],5,24,3.3,"hit","one",{"pierce":1,"crit":.25},"cross",["light","shadow"]],
"spinning_top":["סביבון","ארבל מסתובבת, אביה יורה מתוך הסיבוב.",[1,2],2,11,1.3,"hit","all",{},"cross",["rose","nature"]],
"blossom":["מטר פריחה","עלי כותרת מכל הכיוונים, ובאמצע שתי אחיות צוחקות.",[1,2],4,21,2.15,"hit","all",{"poison":3},"fall",["rose","nature"]],
"night_lamp":["מנורת לילה","אחת מדליקה, אחת שומרת. מי שנח קם.",[0,2],2,14,.3,"aid","party",{"heal":1,"wake":1},"ring",["light","nature"]],
"comet":["שביט","אביגיל מציירת לו זנב, ואביה משחררת אותו.",[0,2],5,24,2.35,"hit","all",{"burn":3},"fall",["light","fire"]],
# three at once
"blanket_fort":["אוהל משמיכות","בפנים מותר רק לאחיות. בחוץ, שידפקו.",[0,1,2],2,14,.3,"aid","party",{"shield":1,"guard":3},"ring",["light","rose","nature"]],
"three_sisters":["שלוש אחיות","שלוש ידיים, מכה אחת.",[0,1,2],3,16,2.1,"hit","all",{"bless":.15},"fall",["light","rose","nature"]],
"morning_run":["מי אחרונה לסלון","אף אחת לא רוצה להיות האחרונה.",[0,1,2],5,20,3.0,"hit","all",{"crit":.2},"fall",["light","rose","nature"]]}

static func key(a:int,b:int)->String:return "%d-%d"%[mini(a,b),maxi(a,b)]
static func points(S:Dictionary,a:int,b:int)->int:return int(S.get("pals",{}).get(key(a,b),0))
static func hearts(S:Dictionary,a:int,b:int)->int:
	var p=points(S,a,b)
	var n=0
	while n<5 and p>=LEVEL[n+1]:n+=1
	return n
## The hearts of a group are those of the two who know each other least.
static func least(S:Dictionary,who:Array)->int:
	var n=5
	for i in who.size():for j in i:n=mini(n,hearts(S,int(who[i]),int(who[j])))
	return n
## Adds to the friendship of everyone in the list with everyone else in it, and tells about new hearts.
static func grow(g,who:Array,by:int):
	if not g.S.has("pals"):g.S["pals"]={}
	for i in who.size():
		for j in i:
			var a=int(who[i])
			var b=int(who[j])
			var was=hearts(g.S,a,b)
			g.S.pals[key(a,b)]=mini(LEVEL[5],points(g.S,a,b)+by)
			var now=hearts(g.S,a,b)
			if now<=was:continue
			g.toast("%s ו%s: %s"%[DB.SIS[mini(a,b)],DB.SIS[maxi(a,b)],LEVEL_NAME[now]],"res://art/paper/face_%d.png"%maxi(a,b))
			g.deed("hearts")
			for id in COMBO:if COMBO[id][2].size()==2 and COMBO[id][2].has(a) and COMBO[id][2].has(b) and int(COMBO[id][3])>was and int(COMBO[id][3])<=now:g.toast("כוח משותף חדש: %s"%COMBO[id][0],"res://art/star.webp")
static func open(S:Dictionary,id:String)->bool:
	var q=COMBO[id]
	return q[2].all(func(i):return S.joined.any(func(k):return int(k)==i)) and least(S,q[2])>=int(q[3])
static func uses(S:Dictionary,id:String)->int:return int(S.get("duo",{}).get(id,0))
static func rank(S:Dictionary,id:String)->int:
	var n=uses(S,id)
	return 3 if n>=USES[2] else 2 if n>=USES[1] else 1
static func strength(S:Dictionary,id:String)->float:return COMBO[id][5]*(1.0+.15*(rank(S,id)-1))
static func used(g,id:String):
	if not g.S.has("duo"):g.S["duo"]={}
	var was=rank(g.S,id)
	g.S.duo[id]=uses(g.S,id)+1
	g.deed("combo")
	if rank(g.S,id)>was:g.toast("%s: דרגה %d"%[COMBO[id][0],rank(g.S,id)],"res://art/star.webp")
## What a journey from before all this already knows: they did fight together, after all.
static func remember(d:Dictionary):
	if d.has("pals"):return
	d["pals"]={}
	d["duo"]={}
	var n=int(d.get("fights",0))
	for a in d.joined:for b in d.joined:if int(a)<int(b):d.pals[key(int(a),int(b))]=mini(LEVEL[4],3+n/2)
