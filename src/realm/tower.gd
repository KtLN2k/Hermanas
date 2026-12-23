extends RefCounted
## The tower of folds: thirty floors of battles, open after the third seal, and ten more after the second book. S.flags.tower is the highest floor won.
const DB=preload("res://src/realm/db.gd")
const TOP=40
static func limit(g)->int:return TOP if int(g.S.flags.get("tale:white9",0))==2 else 30
const DOOR=[2510,1730]
const NAME=["קומת הטירונים","קומת העלים","קומת החול","קומת הגלים","קומת הפנסים","קומת השלג","קומת הגחלים","קומת הדרקון","קומת השעון","קומת השומר"]
static func best(g)->int:return int(g.S.flags.get("tower",0))
static func is_open(g)->bool:return int(g.S.seals)>=3
static func tier(n:int)->float:return 1.4+(n-1)*.33 if n<=30 else 11.0+(n-30)*.2
## Who waits on a floor. Always the same, so that a lost floor can be prepared for.
static func foes(n:int)->Array:
	if n%10==0:return [[1,4,8,12][n/10-1]]
	var r=RandomNumberGenerator.new()
	r.seed=7100+n*37
	var out=[]
	for i in clampi(2+n/6,2,4):out.append(r.randi_range(58,67) if n>30 else r.randi_range(0,15)+(16 if n>6 else 0)+(16 if n>13 and r.randf()<.6 else 0) if n<=22 or r.randf()<.4 else r.randi_range(48,56))
	return out
static func spec(n:int)->Dictionary:
	var s={"foes":foes(n),"tower":n,"tier":tier(n),"first":0,"arena":DB.REGION[(n-1)%9]}
	if n%10==0:
		s["boss"]=s.foes[0]
		s["arena"]="lair_"+str(DB.BOSS_OF.find_key(s.foes[0]) if s.foes[0]<9 else "temple")
	elif n%5==0:
		s["elite"]="tale"
		s["leader"]="מנהל הקומה: "+DB.FOE[s.foes[0]][0]
	return s
static func prize(n:int)->Dictionary:
	var d={5:{"d22":1,"b3":1},10:{"c18":1,"b9":1,"d6":1},15:{"d23":1,"b28":3},20:{"c8":1,"c21":1},25:{"d20":1,"d6":2},30:{"c9":1,"c22":1,"c23":1},35:{"d75":3,"b28":4},40:{"c24":1,"c20":2,"d76":3}}.get(n,{["b11","b25","b10","b27"][n%4]:1+n/8,["d13","d14","d12","d2"][n%4]:1}).duplicate()
	d["b6"]=60+45*n
	return d
static func climb(g,n:int):
	if n<1 or n>mini(limit(g),best(g)+1) or not is_open(g):return
	g.scr.close()
	g.begin(spec(n))
static func won(g,n:int):
	var first=n>best(g)
	if first:
		g.S.flags["tower"]=n
	g.store()
	if first:g.gift(prize(n),"קומה %d נקייה"%n if n<limit(g) else "ראש המגדל!",[],func():g.scr.open("tower"))
	else:g.scr.open("tower")
static func greet(g):
	if not is_open(g):g.say([["foe/40","המגדל עוד מקופל. אני צריך שלושה חותמות כדי לפתוח אותו."],["1","מגדל מקופל? בתוך מה?"],["foe/40","בתוך הכיס שלי. נייר, חביבתי. הכול נייר."]])
	elif best(g)==0 and not g.S.flags.has("tower:met"):
		g.S.flags["tower:met"]=1
		g.say([["foe/40","שלושה חותמות! זוזו אחורה. אני פותח… קפל… ועוד קפל… הנה. מגדל הקיפולים. שלושים קומות."],["2","מי גר בו?"],["foe/40","כל מי שרוצה להתאמן. בכל קומה מחכה קבוצה, וכל קומה חזקה מהקודמת."],["1","ומה יש למעלה?"],["foe/40","נוף. ופרס. בעיקר נוף."]],func():g.scr.open("tower"))
	else:g.scr.open("tower")
