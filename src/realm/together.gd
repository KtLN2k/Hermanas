extends RefCounted
## Powers that belong to two or three, and the friendship they grow from.
## S.pals holds how much each pair went through together ("0-1": points), S.duo how often a shared power was used.
## Fighting side by side, talks by the fire, picnics and shared powers all add to it. Nothing takes it away.
const DB=preload("res://src/realm/db.gd")
const LEVEL=[0,5,16,34,60,95]               # points for each of the five hearts
const LEVEL_NAME=["מכירים","חברים","חברים טובים","חברים קרובים","חברי לב","ביחד עד הסוף"]
const LEVEL_GIFT=["","כוח משותף ראשון","עוד כוחות משותפים","לפעמים חבר מוסיף מכה משלו","כוחות משותפים גדולים","פעם בקרב, חבר סופג במקומך מכה שהייתה מפילה אותך"]
const USES=[0,6,18]                         # how many times until the second and the third rank
## [name, words, who, hearts, mana from each, strength of each, kind, target, effects, staging, the element of each]
const COMBO={
"star_shadow":["כוכב וצל","אביגיל מאירה, וארבל יוצאת מתוך הצל שנוצר.",[0,1],1,7,1.5,"hit","one",{},"cross",["light","shadow"]],
"arrow_blade":["חץ בתוך להב","אביה יורה, וארבל מסובבת את החץ בדרך.",[1,2],1,7,1.5,"hit","one",{"crit":.1},"join",["rose","nature"]],
"light_bow":["קשת של אור","אביגיל מציירת קשת, ואביה מותחת אותה.",[0,2],1,7,1.0,"hit","all",{},"join",["light","nature"]],
"star_quilt":["שמיכה של כוכבים","אחת פורשת, אחת מכסה, וכולם מתרפאים.",[0,2],3,15,.3,"aid","party",{"heal":1,"shield":1},"ring",["light","nature"]],
"hide_seek":["מחבואים","אביה סופרת. ארבל כבר מאחורי היצור.",[1,2],3,15,2.4,"hit","one",{"pierce":1,"weak":3},"cross",["shadow","nature"]],
"full_moon":["ירח מלא","הצל של ארבל מתמלא באור של אביגיל.",[0,1],4,21,2.1,"hit","all",{"mark":3},"fall",["light","shadow"]],
"rose_dance":["ריקוד הוורדים","הילה מנגנת מהר יותר ויותר, וארבל לא מפספסת צעד.",[1,6],2,11,1.3,"hit","all",{},"cross",["shadow","rose"]],
"wood_song":["שיר היער","העלים מצטרפים לפזמון. כולם מתרפאים ונקיים.",[2,6],2,11,.3,"aid","party",{"heal":1,"clean":1},"ring",["nature","rose"]],
"star_lullaby":["שיר ערש לכוכב","גם יצורים כועסים נרדמים כששרים להם יפה.",[0,6],3,15,1.2,"hit","all",{"sleep":1,"slow":2},"fall",["light","rose"]],
"sword_dagger":["חרב ופגיון","איתן מלמעלה, ארבל מלמטה.",[1,3],2,10,2.0,"hit","one",{},"cross",["rose","wind"]],
"over_shield":["חץ מעל המגן","אביה עומדת על המגן של איתן. משם רואים הכול.",[2,3],2,11,1.3,"hit","all",{"mark":2},"fall",["nature","wind"]],
"shield_light":["מגן של אור","האור עובר, המכות לא.",[0,3],3,15,.32,"aid","party",{"shield":1,"guard":3},"ring",["light","wind"]],
"hot_sword":["חרב בוערת","שלהבת מדליקה את החרב. איתן מנסה לא להיבהל.",[3,4],2,11,2.0,"hit","one",{"burn":3},"cross",["wind","fire"]],
"fire_snow":["אש ושלג","ענן של אדים, ואף אחד לא רואה כלום. חוץ מהם.",[4,5],2,12,1.35,"hit","all",{"weak":3},"fall",["fire","ice"]],
"ember_arrow":["חץ גחלת","חץ אחד עם נקודה חמה בקצה.",[2,4],3,15,2.4,"hit","one",{"burn":4,"crit":.15},"join",["nature","fire"]],
"comet":["שביט","ראש של אש וזנב של כוכבים.",[0,4],4,21,2.15,"hit","all",{"burn":3},"fall",["light","fire"]],
"quiet_note":["שקט מוזיקלי","ההפסקה שבין שני תווים. כולם מקבלים מאנה.",[5,6],3,6,30,"aid","party",{"mana":1,"clean":1},"ring",["ice","rose"]],
"sparkling_ice":["קרח מנצנץ","הקרח מפזר את האור לכל הכיוונים.",[0,5],3,15,1.65,"hit","all",{"slow":2},"fall",["light","ice"]],
"ice_slide":["החלקה על הקרח","שלגון סולל, ארבל מחליקה, היצור נופל.",[1,5],3,15,2.3,"hit","one",{"stun":1},"cross",["rose","ice"]],
"cold_wave":["גל קפוא","הגל נעצר באמצע. היצורים בתוכו.",[5,7],2,12,1.35,"hit","all",{"slow":3},"fall",["ice","ice"]],
"net_shadow":["רשת וצל","קודם הרשת, ואז ההפתעה.",[1,7],2,11,2.0,"hit","one",{"delay":1},"cross",["shadow","ice"]],
"bait":["פיתיון","גל משליך, אביה מחכה. שניהם טובים בזה.",[2,7],3,14,2.4,"hit","one",{"mark":4},"join",["nature","ice"]],
"two_lamps":["שתי מנורות","אור גדול ואור קטן. מי שנח קם.",[0,8],3,18,.34,"aid","party",{"heal":1,"wake":1},"ring",["light","light"]],
"night_light":["אור לילה","נורית מאירה, לילה מחשיך, ובאמצע נעים.",[8,12],2,12,1.35,"hit","all",{"weak":2},"fall",["light","shadow"]],
"giant_lantern":["פנס ענק","נורית מחזיקה. שלהבת סוף סוף לא צריכה להנמיך.",[4,8],4,21,2.2,"hit","all",{"burn":3},"fall",["fire","light"]],
"feather_arrow":["נוצה וחץ","הבז מכוון, אביה משחררת.",[2,9],2,11,2.0,"hit","one",{"crit":.2},"join",["nature","wind"]],
"sky_watch":["משמר ונסיך","הנסיך פוקד, והשומר כבר עשה.",[3,9],2,11,1.3,"hit","all",{},"cross",["wind","wind"]],
"wind_sea":["רוח וים","ככה נולדת סערה.",[7,9],4,20,2.15,"hit","all",{"delay":1},"fall",["ice","wind"]],
"two_mountains":["שני הרים","אין מעבר.",[3,10],3,14,.34,"aid","party",{"shield":1,"guard":4},"ring",["wind","nature"]],
"furnace":["כבשן","אבן חמה מאוד, זרוקה רחוק מאוד.",[4,10],3,15,2.5,"hit","one",{"burn":3,"pierce":1},"join",["fire","nature"]],
"gem_mine":["מכרה של אבני חן","סלע חוצב, ספיר בוחרת, היצורים חוטפים.",[10,11],2,12,1.3,"hit","all",{"steal":1},"fall",["nature","rose"]],
"gentle_theft":["שוד עדין","ספיר מסיחה את הדעת. ארבל מחזירה את הכעס למקום.",[1,11],2,10,1.9,"hit","one",{"steal":1,"weak":3},"cross",["shadow","rose"]],
"rainbow":["קשת בענן","קרן אחת, מנסרה אחת, שבעה צבעים.",[0,11],4,21,2.15,"hit","all",{"mark":3},"join",["light","rose"]],
"avia_shadow":["הצל של אביה","הם זזים יחד בלי לתאם. ככה זה כשהכרתם לפני כולם.",[2,12],3,15,2.45,"hit","one",{"pierce":1},"join",["nature","shadow"]],
"twice_dark":["פעמיים בחושך","לא ברור מי הצל ומי ארבל.",[1,12],4,20,3.0,"hit","one",{"crit":.25},"cross",["rose","shadow"]],
# three at once
"three_sisters":["שלוש אחיות","שלוש ידיים, מכה אחת.",[0,1,2],3,16,2.1,"hit","all",{"bless":.15},"fall",["light","rose","nature"]],
"weather":["מזג אוויר","רוח, אש וקרח. תלוי את מי שואלים.",[3,4,5],3,18,2.1,"hit","all",{"weak":2,"slow":2},"fall",["wind","fire","ice"]],
"sunrise":["זריחה","קודם נר, אחר כך פנס, ואז שמש.",[0,4,8],3,19,2.2,"hit","all",{"burn":2,"mark":2},"fall",["light","fire","light"]],
"fortress":["מבצר","מגן, סלע ויהלום. אפשר ללכת לישון.",[3,10,11],3,18,.5,"aid","party",{"shield":1,"guard":4,"heal":1},"ring",["wind","nature","rose"]],
"harbor_band":["להקת הנמל","עוד, חכה ומשרוקית. נשמע נורא, עובד נהדר.",[6,7,9],3,18,.36,"aid","party",{"heal":1,"haste":4,"might":4},"ring",["rose","ice","wind"]],
"pirates":["שודדי הים","דגל עם חיוך עליו.",[1,7,9],3,17,3.0,"hit","one",{"steal":1,"crit":.15},"cross",["rose","ice","wind"]],
"small_ones":["הקטנים","תמיד אומרים להם לחכות בצד. לא היום.",[2,5,12],3,18,3.1,"hit","one",{"pierce":1,"slow":3},"join",["nature","ice","shadow"]],
"campfire":["שיר מדורה","אש קטנה, שיר ישן, וסלע ששר נמוך.",[4,6,10],3,18,.4,"aid","party",{"heal":1,"wake":1,"regen":4,"might":3},"ring",["fire","rose","nature"]]}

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
	for a in d.joined:for b in d.joined:if int(a)<int(b):d.pals[key(int(a),int(b))]=mini(LEVEL[4],3+n/2 if int(b)<3 else n/4)
