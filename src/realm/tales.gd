extends RefCounted
## The opening, where Avia is alone, and the personal stories that bring friends.
## Progress lives in S.flags: "open" is the step of the opening (missing or 0 when it is over),
## "tale:<key>" is 1 while a story is running and 2 when it is told, and one flag per thing found.
const DB=preload("res://src/realm/db.gd")
const K=preload("res://src/realm/kit.gd")
const FX=preload("res://src/realm/fx.gd")
const Actor=preload("res://src/realm/actor.gd")
const Trail=preload("res://src/realm/trail.gd")
const Book=preload("res://src/realm/tales_book.gd")
const White=preload("res://src/realm/white_book.gd")
const Sewn=preload("res://src/realm/thread_book.gd")
const Friends=preload("res://src/realm/friends_book.gd")
const Chain=preload("res://src/realm/chain_book.gd")
const DUDU=97                     # who tells a story, besides the heroes: Dudido, and Laila as long as he only stood aside
const NILA=98
const Tower=preload("res://src/realm/tower.gd")
const Castle=preload("res://src/realm/castle.gd")
const Together=preload("res://src/realm/together.gd")
const People=preload("res://src/realm/people.gd")
static var TALES:Dictionary=Book.TALES.merged(White.TALES).merged(Sewn.TALES).merged(Friends.TALES).merged(Chain.TALES).merged(DB.Guests.TALES)       # new stories go at the end: S.flags.follow is a place in this list

## Something small to pick up, floating in its own light.
class Keepsake extends Node2D:
	var tex
	var t=0.0
	func _process(dt):t+=dt

## Dudido flies beside whoever leads, a little behind and always with an opinion.
class Bird extends Node2D:
	var w
	var tex=K.pic("res://art/dudu.webp")
	var high=112.0
	var face=1.0
	func _process(dt):
		if w.dolls.is_empty():return
		var d=w.lead()
		var side=-1.0 if d.dir in [1,2,3] else 1.0 if d.dir in [5,6,7] else -face
		var to=d.position+Vector2(side*74,-10)
		var far=position.distance_to(to)
		if far>700:position=to
		if far>26:
			position=position.lerp(to,1.0-exp(-dt*3.4))
			if absf(to.x-position.x)>14:face=signf(to.x-position.x)

# ------------------------------------------------------------------ the opening
static func opening(g)->int:return int(g.S.flags.get("open",0))
static func open_goal(g)->String:return Book.OPEN_GOAL[clampi(opening(g),0,Book.OPEN_GOAL.size()-1)]
static func open_step(g,n:int):
	if n==0:g.S.flags.erase("open")
	else:g.S.flags["open"]=n
	if not g.world.m.is_empty():refresh(g.world)
	g.store()
	if n>0:
		g.sound("sfx_perfect")
		g.toast(open_goal(g),"loot/b20.webp")
## What the first arrival in a place sets off. True when the opening takes care of the greeting.
static func open_greet(g)->bool:
	var n=opening(g)
	if n==0:return false
	if n==1 and g.S.map=="meadow" and not g.S.flags.has("open:woke"):
		g.S.flags["open:woke"]=1
		g.say(Book.OPEN.wake.duplicate(),func():g.toast(open_goal(g),"loot/b20.webp"))
	elif n==3 and g.S.map=="village":open_step(g,4)
	return true
## During the opening only the way of the story is open.
static func open_blocks(g,to:String)->bool:
	var n=opening(g)
	if n==0:return false
	if g.S.map=="meadow":return n<3
	if g.S.map=="village":return not (to=="grove" and n>=5 or to=="observatory" and n>=6 or not to in DB.REGION and to!="observatory" and to!="meadow")
	if g.S.map=="grove":return to!="village"
	return false
static func open_spot(w):
	var g=w.g
	var n=opening(g)
	if n==0 or w.id!=Book.OPEN_MAP[n]:return
	match n:
		1:keepsake(w,Vector2(1610,1500),"gear/2_2_5.webp",{"kind":"tale","role":"bow","text":"לבדוק מה נוצץ שם"})
		2:
			var f=w.creature(0,w.nearest(Vector2(1400,1255)),1,0)
			f.set_meta("i","open")
			f.set_meta("open",true)
			w.foes.append(f)
			w.tales.append(f)
		5:
			var a=girl(w,1,Vector2(720,1190))
			w.spots.append({"p":a.position+Vector2(0,30),"r":120,"kind":"tale","role":"arbel","who":a,"text":"ארבל!"})
		6:
			var a=girl(w,0,Vector2(720,560))
			w.spots.append({"p":a.position+Vector2(0,30),"r":140,"kind":"tale","role":"tower","who":a,"text":"להעיר את אביגיל"})
		7:
			var a=girl(w,0,Vector2(720,560))
			w.spots.append({"p":a.position+Vector2(0,30),"r":160,"kind":"tale","role":"star","who":a,"text":"לחבק את אביגיל"})
## A sister standing on the map as herself, before she joins.
static func girl(w,who:int,at:Vector2):
	var a=Actor.new()
	a.setup("npc",6,.4)
	a.walk=null
	a.set_meta("sister",who)
	a.set_meta("roam",false)
	a.position=w.nearest(at)
	a.set_meta("home",a.position)
	w.stage.add_child(a)
	w.people.append(a)
	w.tales.append(a)
	return a
static func keepsake(w,at:Vector2,pic:String,spot:Dictionary):
	var k=Keepsake.new()
	k.tex=K.pic(pic)
	k.position=w.nearest(at)
	w.stage.add_child(k)
	w.tales.append(k)
	var s={"p":k.position,"r":88,"node":k}
	s.merge(spot)
	w.spots.append(s)
	return k

# ------------------------------------------------------------------ personal stories
static func state(g,key:String)->int:return int(g.S.flags.get("tale:"+key,0))
static func ready(g,key:String)->bool:
	var t=TALES[key]
	if opening(g)>0 or state(g,key)>0 or int(g.S.seals)<int(t.need):return false
	if t.has("after") and state(g,t.after)<2:return false
	if t.has("ended") and not g.S.flags.has("end"):return false
	return t.who<3 or t.who>=DUDU or t.has("join") or People.met(g,int(t.who))
## Whether somebody has left home and waits where a story of theirs begins or goes on.
static func busy_with(g,who:int)->bool:
	return TALES.keys().any(func(k):return int(TALES[k].who)==who and ready(g,k))
## Somebody met on the way who has a home and stays in it: see guests_book.gd.
static func guest(key:String)->bool:return int(TALES[key].who)>=100
static func home(key:String)->String:return TALES[key].get("home",TALES[key].region)
static func got(g,key:String,i:int)->bool:return g.S.flags.has("tale:%s:%d"%[key,i])
static func count(g,key:String)->int:
	var n=0
	for i in 3:if got(g,key,i):n+=1
	return n
static func den_open(g,den:String)->bool:
	if den=="meadow":return opening(g)==0
	if den=="castle":return Castle.step(g)>0
	if DB.Guests.HOUSE.has(den):return opening(g)==0
	for key in TALES:if TALES[key].get("den","")==den:return state(g,key)>0
	return false
## The words of a story: the sisters, whoever tells it, and everyone who is not a person met on the way.
static func cast(g,rows:Array,teller_:=-1)->Array:return rows.filter(func(q):return not str(q[0]).is_valid_int() or int(q[0])<3 or int(q[0])==teller_)
## A leader that waits in the open once the three things are found.
static func waits(g,key:String)->bool:return TALES[key].has("boss") and not TALES[key].has("den") and state(g,key)==1 and count(g,key)==3
## The chapter of the second, the third or the fourth book that comes now, or "".
static func second(g)->String:
	if not g.S.flags.has("end"):return ""
	for key in White.TALES.keys()+Sewn.TALES.keys()+Chain.TALES.keys():if state(g,key)==1 or ready(g,key):return key
	return ""
static func hint(g,key:String)->String:
	var t=TALES[key]
	if waits(g,key):return "לפגוש את %s ב%s"%[t.boss.name,DB.REGION_NAME[t.region]]
	if t.has("den"):return "להגיע ללב המקום: "+JSON_name(t.den) if g.S.map!=t.den else "למצוא את %s"%t.boss.name if g.world.flag("gate") else "למשוך בשתי הידיות ולפתוח את השער"
	if guest(key) and count(g,key)==3:return "לחזור אל "+DB.speaker(str(int(t.who)))
	return "%s: %d מתוך 3, %s"%[t.items.name,count(g,key),DB.REGION_NAME[t.region]]
static var names={}
static func JSON_name(id:String)->String:
	if not names.has(id):names[id]=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json"%id)).name
	return names[id]
static func running(g)->Array:return TALES.keys().filter(func(k):return state(g,k)==1)
static func followed(g)->String:
	var i=int(g.S.flags.get("follow",0))-1
	if i<0 or i>=TALES.size():return "" if g.S.track_song or g.S.map=="bedroom" else second(g)
	var key=TALES.keys()[i]
	return key if state(g,key)==1 or ready(g,key) else "" if g.S.track_song or g.S.map=="bedroom" else second(g)
static func follow(g,key:String):
	if key=="":g.S.flags.erase("follow")
	else:g.S.flags["follow"]=TALES.keys().find(key)+1
	g.store()
## Where the arrow should lead for the opening or a followed story: [map, point or null], or [].
static func target(g)->Array:
	var n=opening(g)
	var w=g.world
	if n>0:
		if g.S.map!=Book.OPEN_MAP[n]:return [Book.OPEN_MAP[n],null]
		for s in w.spots:if s.kind=="tale":return [g.S.map,s.p]
		for f in w.foes:if f.has_meta("open"):return [g.S.map,f.position]
		if n==3:return ["village",null]
		if n==4:for s in w.spots:if s.kind=="npc" and int(s.i)==6:return [g.S.map,s.p]
		return []
	if Castle.active(g):return Castle.target(g)
	for key in TALES:                          # inside a hidden place its own story leads
		if TALES[key].get("den","")==g.S.map and state(g,key)==1:return den_target(g)
	var key=followed(g)
	if key=="":return []
	var t=TALES[key]
	if state(g,key)==1 and t.has("den"):return [t.den,null]
	var place=home(key) if guest(key) and (state(g,key)==0 or count(g,key)==3 and not t.has("boss")) else str(t.region)
	if g.S.map!=place:return [place,null]
	var best=null
	for s in w.spots:
		if s.kind=="tale" and s.get("key","")==key and (best==null or s.p.distance_to(w.here())<best.distance_to(w.here())):best=s.p
	if waits(g,key) and w.tale_boss!=null:best=w.tale_boss.position
	return [place,best] if best!=null else []
static func den_target(g)->Array:
	var w=g.world
	var best=null
	for s in w.spots:if s.kind=="lever" and (best==null or s.p.distance_to(w.here())<best.distance_to(w.here())):best=s.p
	if best==null and w.tale_boss!=null:best=w.tale_boss.position
	return [g.S.map,best] if best!=null else []

# ------------------------------------------------------------------ putting it on the map
static func populate(w):
	w.tales=[]
	w.tale_boss=null
	if w.dudu==null or not is_instance_valid(w.dudu) or w.dudu.is_queued_for_deletion():
		w.dudu=Bird.new()
		w.dudu.w=w
		w.stage.add_child(w.dudu)
	open_spot(w)
	var g=w.g
	if opening(g)==0:
		People.populate(w,load("res://src/realm/tales.gd"))
		Castle.populate(w,load("res://src/realm/tales.gd"))
	if w.id=="village" and opening(g)==0:
		var a=w.person("foe",40,w.nearest(Vector2(Tower.DOOR[0],Tower.DOOR[1])),.44)
		a.set_meta("home",a.position)
		a.set_meta("roam",false)
		w.people.append(a)
		w.tales.append(a)
		w.spots.append({"p":a.position+Vector2(0,30),"r":104,"kind":"tale","role":"tower_door","who":a,"text":"מגדל הקיפולים"})
	for key in TALES:
		var t=TALES[key]
		if t.get("den","")==w.id and state(g,key)==1 or t.region==w.id and waits(g,key):
			var a=w.person("boss",int(t.boss.keeper),w.nearest(Vector2(t.boss.at[0],t.boss.at[1])),.56) if t.boss.has("keeper") else w.person("foe",int(t.boss.id),w.nearest(Vector2(t.boss.at[0],t.boss.at[1])),.66)
			a.set_meta("home",a.position)
			a.set_meta("roam",false)
			a.set_meta("tale",key)
			w.people.append(a)
			w.tales.append(a)
			w.tale_boss=a
		if guest(key):resident(w,key)
		if t.region!=w.id or guest(key) and state(g,key)==0:continue
		if ready(g,key):
			var a=teller(w,int(t.who),Vector2(t.at[0],t.at[1]))
			w.spots.append({"p":a.position+Vector2(0,30),"r":112,"kind":"tale","role":"teller","key":key,"who":a,"text":"להקשיב: "+t.name})
		elif state(g,key)==1 and t.has("items"):
			for i in 3:
				if got(g,key,i):continue
				keepsake(w,Vector2(t.items.at[i][0],t.items.at[i][1]),t.items.pic,{"kind":"tale","role":"item","key":key,"i":i,"text":"להרים: "+t.items.name})
## Whoever lives in one of the houses on the way, and whoever lives with them.
static func resident(w,key:String):
	var g=w.g
	var t=TALES[key]
	if opening(g)>0:return
	var n=state(g,key)
	var now=[home(key)]+t.at
	if n==2 and t.has("settle"):now=t.settle
	if now[0]!=w.id:return
	var a=teller(w,int(t.who),Vector2(now[1],now[2]))
	var name=DB.speaker(str(int(t.who)))
	w.spots.append({"p":a.position+Vector2(0,30),"r":112,"kind":"tale","role":"teller" if ready(g,key) else "guest","key":key,"who":a,"text":"להקשיב: "+t.name if ready(g,key) else "לדבר עם "+name})
	if t.has("beside"):teller(w,100+int(t.beside[0]),Vector2(t.beside[1],t.beside[2])).face=-1
static func teller(w,who:int,at:Vector2):
	if who<3:return girl(w,who,at)
	if who>=100:
		var p=w.person("npc",who-100,w.nearest(at),.5 if who in [128,131] else .44)
		p.walk=null
		if who in [130,132]:p.gait="fly"
		p.set_meta("roam",false)
		p.set_meta("home",p.position)
		w.people.append(p)
		w.tales.append(p)
		return p
	var a=Actor.new()
	a.setup("npc",6,.44)
	a.walk=null
	a.tex=K.pic("res://art/dudu.webp") if who==DUDU else K.pic("npc/shade.webp") if who in [NILA,12] else K.pic("friend/%d_0.webp"%who)
	if who>=DUDU or who==12:
		a.scale_to=.30
		a.gait="fly"
	a.set_meta("roam",false)
	a.position=w.nearest(at)
	a.set_meta("home",a.position)
	w.stage.add_child(a)
	w.people.append(a)
	w.tales.append(a)
	return a
static func refresh(w):
	for n in w.tales:
		if not is_instance_valid(n):continue
		w.people.erase(n)
		w.foes.erase(n)
		n.queue_free()
	w.spots=w.spots.filter(func(s):return s.kind!="tale")
	w.near=null
	populate(w)

# ------------------------------------------------------------------ playing it
static func visit(g,s):
	if str(s.role).begins_with("castle:"):
		Castle.visit(g,s)
		return
	match s.role:
		"bow":
			g.world.lead().act("pick")
			g.sound("sfx_chest")
			g.say(Book.OPEN.bow.duplicate(),func():open_step(g,2))
		"arbel":g.say(Book.OPEN.arbel.duplicate(),func():g.begin({"foes":[1,1],"tale":"arbel","tier":0.0,"first":1,"arena":"grove"}))
		"tower":g.say(Book.OPEN.tower.duplicate(),func():g.begin({"foes":[8,8],"tale":"tower","tier":0.0,"first":0,"arena":"village"}))
		"star":
			g.say(Book.OPEN.tower_after.duplicate(),func():
				welcome(g,0)
				g.show_found("אביגיל הצטרפה",[["res://art/paper/face_0.png",DB.JOB[0],Color(DB.TINT[0]),1]],func():
					g.say(Book.OPEN.star.duplicate()+DB.STORY.village.duplicate(),func():
						g.S.flags["met:village"]=1
						open_step(g,0)
						g.sound("sfx_perfect")
						g.toast(DB.GOAL[0],"loot/b20.webp"))))
		"teller":
			s.who.act("talk")
			g.say(cast(g,TALES[s.key].open,int(TALES[s.key].who)),func():
				g.S.flags["tale:"+s.key]=1
				follow(g,s.key)
				if TALES[s.key].has("den"):g.world.open_den(TALES[s.key].den)
				refresh(g.world)
				g.store()
				g.sound("sfx_perfect")
				g.toast(hint(g,s.key),"loot/b20.webp"))
		"tower_door":Tower.greet(g)
		"guest":
			var t=TALES[s.key]
			var n=state(g,s.key)
			s.who.act("talk")
			if n==1 and count(g,s.key)==3 and not t.has("boss"):g.say(t.end.duplicate(),func():told(g,s.key))
			elif n==0:g.say([["npc/%d"%(int(t.who)-100),"בואו שוב אחרי שתמצאו עוד חותם. יהיה לי אז מה לספר."]])
			else:g.say((t.later if n==2 else t.mid).duplicate())
		"friend":
			s.who.act("talk")
			People.talk(g,int(s.n))
		"item":
			var t=TALES[s.key]
			var n=count(g,s.key)
			g.S.flags["tale:%s:%d"%[s.key,s.i]]=1
			g.world.lead().act("pick")
			FX.play(g.world.top,"act_17",s.p+Vector2(0,-40),{"size":190})
			g.sound("sfx_perfect")
			refresh(g.world)
			g.store()
			var rows=cast(g,[t.found[n]],int(t.who))
			if rows.is_empty():rows=[["2",t.found[n][1]]]
			if n<2:g.say(rows,func():g.toast(hint(g,s.key),t.items.pic))
			elif t.has("boss") or guest(s.key):g.say(rows,func():g.toast(hint(g,s.key),t.items.pic))
			else:g.say(rows+cast(g,t.end,int(t.who)),func():told(g,s.key))
static func told(g,key:String):
	var t=TALES[key]
	g.S.flags["tale:"+key]=2
	if followed(g)=="":follow(g,"")
	g.S.bond=1.0
	if t.has("dudu"):g.S.flags["dudu"]=mini(3,int(g.S.flags.get("dudu",0))+1)
	if t.who<3:
		var h=g.S.party[t.who]
		h.pts=int(h.pts)+2
	else:for i in g.joined():g.S.party[i].pts=int(g.S.party[i].pts)+1
	refresh(g.world)
	g.store()
	var d=t.get("gift",{}).duplicate()
	d["b6"]=120+60*int(t.need)
	g.gift(d,"דודידו למד משהו חדש!" if t.has("dudu") else "%s: שתי נקודות כוח"%DB.SIS[t.who] if t.who<3 else "נקודת כוח לכולם",[],func():
		if key=="white9":g.scr.open("drawing")
		elif key=="thread8":g.scr.open("string")
		elif key=="chain11":g.scr.open("chain")
		elif guest(key):People.gave(g,int(t.who))
		elif t.has("join"):helped(g,int(t.join)))
## Fights that belong to a story end here instead of on the map.
static func won(g,what:String):
	match what:
		"castle":
			g.world.set_flag("den")
			Castle.won(g)
		"slime":g.say(Book.OPEN.slime_after.duplicate(),func():open_step(g,3))
		"arbel":
			g.say(Book.OPEN.arbel_after.duplicate(),func():
				welcome(g,1)
				open_step(g,6)
				g.show_found("ארבל הצטרפה",[["res://art/paper/face_1.png",DB.JOB[1],Color(DB.TINT[1]),1]]))
		"tower":open_step(g,7)
		_:
			var t=TALES[what]
			if not t.has("den"):
				g.say(cast(g,t.post,int(t.who)),func():told(g,what))
				return
			g.world.set_flag("den")
			g.say(t.post.duplicate(),func():
				g.S.flags["tale:"+what]=2
				if followed(g)=="":follow(g,"")
				refresh(g.world)
				if t.has("join"):
					helped(g,int(t.join)))
static func helped(g,who:int):
	People.meet(g,who,func():refresh(g.world))
## A sister who is found is as strong as those who are already here, and has practiced on the way.
static func welcome(g,who:int):
	if who in g.joined():return
	var best=1
	for i in g.joined():best=maxi(best,int(g.S.party[i].lv))
	var h=g.S.party[who]
	var from=int(h.lv)
	h.lv=maxi(from,best)
	h.pts=int(h.pts)+maxi(0,int(h.lv)-from)
	for b in DB.BRANCH[who]:
		for at in 3:if int(h.lv)>=DB.NEED_LV[at+1]:h.use[str(b[1][at])]=maxi(DB.REVEAL,int(h.use.get(str(b[1][at]),0)))
	for i in g.joined():
		var k=Together.key(i,who)
		g.S.pals[k]=maxi(3,Together.points(g.S,i,who))
	g.S.joined.append(who)
	g.S.team.append(who)
	var s=g.stats(who)
	h.hp=int(s.hp)
	h.mp=int(s.mp)
	g.sound("sfx_perfect")
static func sense(w):
	var g=w.g
	if g.locked():return
	if w.tale_boss!=null and is_instance_valid(w.tale_boss):
		var d=w.here().distance_to(w.tale_boss.position)
		if d>330:w.tale_boss.set_meta("met",false)
		elif d<175 and not w.tale_boss.get_meta("met",false):
			w.tale_boss.set_meta("met",true)
			face(g,w.tale_boss.get_meta("tale"))
static func face(g,key:String):
	if key=="castle":
		Castle.face(g)
		return
	var t=TALES[key]
	g.world.path=[]
	if t.boss.has("keeper"):
		var k=int(t.boss.keeper)
		var rows=cast(g,t.pre,int(t.who))
		if g.difficulty()>0:for n in DB.BOSS_TRAIT[k]:rows.append(["lily","%s. %s"%DB.TRAIT[n]])
		g.say(rows,func():g.begin({"foes":[k],"boss":k,"tale":key,"tier":float(t.tier),"first":0,"arena":"lair_"+str(t.region)}))
		return
	g.say(cast(g,t.pre,int(t.who)),func():g.begin({"foes":[int(t.boss.id)]+t.boss.with,"tale":key,"elite":"tale","leader":t.boss.name,"tier":float(t.get("tier",DB.place_tier(g.S.map)+.2)),"first":0,"arena":g.S.map}))
## The first slime of the game says something before it jumps.
static func meets(g,f)->bool:
	if not f.has_meta("open"):return false
	g.say(Book.OPEN.slime.duplicate(),func():g.begin({"foes":[0],"tale":"slime","tier":0.0,"first":1,"arena":"grove"}))
	return true
## The gatekeeper's part in the opening.
static func talk(g,i:int)->bool:
	if i!=6 or opening(g)!=4:return false
	g.say(Book.OPEN.gate.duplicate(),func():open_step(g,5))
	return true
## Before the last gate, everybody who was helped on the way comes to help in return.
static func voices(g,region:String,scene:String)->Array:
	
	if region!="temple":return []
	var rows=Book.VOICES[region].get(scene,[]).filter(func(q):return People.met(g,int(q[0])))
	return Book.GATHER+rows if scene=="open" and rows.size()>0 else rows
