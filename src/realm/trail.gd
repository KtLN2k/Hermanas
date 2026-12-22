extends RefCounted
## The chapter that opens each region's lair, in five steps:
## 0 hear the trouble, 1 find three torn pages, 2 soothe three packs,
## 3 come back and tell, 4 face the leader on the way to the lair, 5 the lair is open.
## Progress lives in S.flags ("trail:<region>" and one flag per page or pack), so
## older saves stay valid: a region whose seal is already held counts as finished.
const DB=preload("res://src/realm/db.gd")
const K=preload("res://src/realm/kit.gd")
const FX=preload("res://src/realm/fx.gd")
const Actor=preload("res://src/realm/actor.gd")
const BOOK=preload("res://src/realm/trail_book.gd").BOOK
const DONE=5
const INK=Color("#a88bff")

## A torn page of the notebook, turning slowly in its own light.
class Page extends Node2D:
	var t=randf()*6.0
	func _process(dt):
		t+=dt
		queue_redraw()
	func _draw():
		var y=-34.0+sin(t*2.0)*5.0
		draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(-30,-9,60,20),false,Color(.07,.04,.18,.5))
		draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(-62,y-62,124,124),false,Color(1,.86,.5,.42+.12*sin(t*3.0)))
		draw_set_transform(Vector2(0,y),sin(t*1.3)*.16,Vector2(.55+.45*absf(cos(t*.8)),1))
		var edge=PackedVector2Array([Vector2(-17,-23),Vector2(16,-24),Vector2(18,18),Vector2(9,23),Vector2(3,19),Vector2(-5,24),Vector2(-18,20)])
		draw_colored_polygon(edge,Color("#fff1cf"))
		draw_polyline(edge+PackedVector2Array([edge[0]]),Color("#6b4a3a"),2.4,true)
		for i in 3:draw_line(Vector2(-10,7+i*4),Vector2(10-i*3,7+i*4),Color("#b99c7c"),1.4,true)
		draw_arc(Vector2(0,-8),6.5,0,TAU,18,Color("#4a3f63"),2.0,true)
		draw_circle(Vector2(4,-5),5.0,Color("#4a3f63"),true,-1,true)

## The little shadow, seen for a moment.
class Shade extends Node2D:
	var t=0.0
	var leaving=false
	func _ready():
		modulate.a=0
		create_tween().tween_property(self,"modulate:a",.92,.7)
	func _process(dt):
		t+=dt
		queue_redraw()
	func _draw():
		var im=K.pic("npc/shade.webp")
		var w=92.0*(1+.03*sin(t*2.4))
		var h=w*im.get_height()/im.get_width()*(1-.03*sin(t*2.4))
		draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(-44,-12,88,28),false,Color(.07,.04,.18,.6))
		draw_texture_rect(im,Rect2(-w*.5,-h-10-6*sin(t*1.7),w,h),false)
	func leave():
		if leaving:return
		leaving=true
		var w=create_tween()
		w.tween_property(self,"modulate:a",0.0,.8)
		w.tween_callback(queue_free)

# ------------------------------------------------------------------ where the chapter stands
## The region whose chapter is running now, or "" when all nine seals are home.
static func region(g)->String:
	var s=int(g.S.seals)
	return DB.REGION[s] if s<9 else ""
static func step(g,r:String)->int:
	if not BOOK.has(r) or DB.REGION.find(r)<int(g.S.seals):return DONE
	return clampi(int(g.S.flags.get("trail:"+r,0)),0,DONE)
static func lair_open(g,r:String)->bool:return step(g,r)>=DONE
static func got(g,r:String,what:String,i:int)->bool:return g.S.flags.has("trail:%s:%s%d"%[r,what,i])
static func count(g,r:String,what:String)->int:
	var n=0
	for i in 3:if got(g,r,what,i):n+=1
	return n
## Friends who joined add their own lines to the chapter.
static func voices(g,r:String,scene:String)->Array:return load("res://src/realm/tales.gd").voices(g,r,scene)
static func active(w)->bool:return w.id!="" and w.id==region(w.g)
## Whether this villager has the next words of the chapter.
static func wants(g,i:int)->bool:
	var r=region(g)
	return r!="" and g.S.map==r and BOOK[r].guide=="npc/%d"%i and step(g,r) in [0,3]

static func hint(g)->String:
	var r=region(g)
	if r=="":return ""
	var b=BOOK[r]
	var who=DB.speaker(b.guide)
	match step(g,r):
		0:return DB.GOAL[int(g.S.seals)] if g.S.map!=r else "לדבר עם %s. קרה כאן משהו."%who
		1:return "למצוא את הדפים הקרועים: %d מתוך 3"%count(g,r,"page")
		2:return "להרגיע חבורות של %s: %d מתוך 3"%[DB.FOE[b.calm][0],count(g,r,"calm")]
		3:return "לחזור אל %s ולספר מה גילינו"%who
		4:return "לפגוש את %s בדרך למאורה"%b.elite.name
	return DB.GOAL[int(g.S.seals)]

## Where the arrow points: [map, point or null], or [] when the lair is next.
static func target(g)->Array:
	var r=region(g)
	if r=="" or lair_open(g,r) or g.S.map=="lair_"+r:return []
	if g.S.map!=r:return [r,null]
	var w=g.world
	var best=null
	for s in w.spots:
		if s.kind=="trail" and not s.get("idle",false) or s.kind=="npc" and wants(g,int(s.i)):
			if best==null or s.p.distance_to(w.here())<best.distance_to(w.here()):best=s.p
	for f in w.foes:
		if f.has_meta("trail") and (best==null or f.position.distance_to(w.here())<best.distance_to(w.here())):best=f.position
	if w.elite!=null:best=w.elite.position
	return [r,best] if best!=null else []

# ------------------------------------------------------------------ putting it on the map
static func populate(w):
	w.chapter=[]
	w.elite=null
	if not BOOK.has(w.id):return
	var g=w.g
	var b=BOOK[w.id]
	var n=step(g,w.id)
	if b.guide.begins_with("foe/"):
		var a=w.person("foe",int(b.guide.substr(4)),w.nearest(Vector2(b.at[0],b.at[1])),.4)
		a.set_meta("home",a.position)
		a.set_meta("roam",false)
		w.people.append(a)
		w.chapter.append(a)
		w.spots.append({"p":a.position+Vector2(0,30),"r":104,"kind":"trail","role":"guide","who":a,"idle":not (active(w) and n in [0,3]),"text":"לדבר עם "+DB.speaker(b.guide)})
	if not active(w):return
	match n:
		1:
			for i in 3:
				if got(g,w.id,"page",i):continue
				var p=Page.new()
				p.position=w.nearest(Vector2(b.find[i][0],b.find[i][1]))
				w.stage.add_child(p)
				w.chapter.append(p)
				w.spots.append({"p":p.position,"r":86,"kind":"trail","role":"page","i":i,"node":p,"text":"להרים את הדף"})
		2:
			for i in 3:
				if got(g,w.id,"calm",i):continue
				var f=w.creature(int(b.calm),w.nearest(Vector2(b.calms[i][0],b.calms[i][1])),2,0)
				f.set_meta("i","t%d"%i)
				f.set_meta("trail",i)
				w.foes.append(f)
				w.chapter.append(f)
		4:
			var e=b.elite
			var a=w.person("foe",int(e.id),w.nearest(Vector2(e.at[0],e.at[1])),.62)
			a.set_meta("home",a.position)
			a.set_meta("roam",false)
			a.wide=1.4
			w.people.append(a)
			w.chapter.append(a)
			w.elite=a

static func refresh(w):
	for n in w.chapter:
		if not is_instance_valid(n):continue
		w.people.erase(n)
		w.foes.erase(n)
		n.queue_free()
	w.spots=w.spots.filter(func(s):return s.kind!="trail")
	w.near=null
	populate(w)

static func advance(g,r:String,n:int):
	g.S.flags["trail:"+r]=n
	if g.S.map==r:refresh(g.world)
	g.store()
	g.sound("sfx_perfect")
	if n<DONE:g.toast(hint(g),"loot/b20.webp")

static func appear(w,p:Vector2):
	var s=Shade.new()
	s.position=w.nearest(p)
	w.stage.add_child(s)
	return s

# ------------------------------------------------------------------ playing it
## A villager who guides the chapter speaks here first. True when the words were used.
static func talk(g,i:int)->bool:
	if not wants(g,i):return false
	guide(g)
	return true
static func guide(g):
	var r=g.S.map
	var b=BOOK[r]
	match step(g,r) if r==region(g) else DONE:
		0:g.say(b.open+voices(g,r,"open"),func():advance(g,r,1))
		3:g.say(b.back+voices(g,r,"back"),func():advance(g,r,4))
		DONE:g.say([[b.guide,"הדף שמצאתן עדיין אצלכן? שמרו עליו. סיפורים טובים צריכים מי שישמור עליהם."]])
		_:g.say([[b.guide,hint(g)+". אני מחכה כאן."]])
static func visit(g,s):
	if s.role=="guide":
		s.who.act("talk")
		guide(g)
		return
	var r=g.S.map
	var b=BOOK[r]
	if got(g,r,"page",s.i):return
	# pages are read in story order, whichever is found first
	var n=count(g,r,"page")
	g.S.flags["trail:%s:page%d"%[r,s.i]]=1
	g.world.spots.erase(s)
	g.world.near=null
	FX.play(g.world.top,"act_17",s.p+Vector2(0,-40),{"size":190})
	s.node.queue_free()
	g.sound("sfx_page")
	g.store()
	var rows=[["0","כתוב כאן: ״%s״"%b.pages[n]]]
	if n<2:
		g.say(rows,func():g.toast(hint(g),"loot/b20.webp"))
		return
	var shade=null
	if b.found.any(func(q):return q[0]=="shade"):shade=appear(g.world,s.p+Vector2(150,-30))
	g.say(rows+b.found,func():
		if is_instance_valid(shade):shade.leave()
		advance(g,r,2))
## Called when a pack went to rest after a won fight.
static func calmed(g,f):
	var r=g.S.map
	if not f.has_meta("trail") or step(g,r)!=2:return
	g.S.flags["trail:%s:calm%d"%[r,int(f.get_meta("trail"))]]=1
	if count(g,r,"calm")>=3:advance(g,r,3)
	else:g.toast(hint(g),"loot/b20.webp")
## Walking up to the leader starts the talk, once per approach.
static func sense(w):
	if w.elite==null or not is_instance_valid(w.elite):return
	var d=w.here().distance_to(w.elite.position)
	if d>320:w.elite.set_meta("met",false)
	elif d<165 and not w.elite.get_meta("met",false) and not w.g.locked():face(w.g)
static func face(g):
	var r=g.S.map
	var b=BOOK[r]
	var e=g.world.elite
	e.set_meta("met",true)
	g.world.path=[]
	g.say(b.pre+voices(g,r,"pre"),func():g.begin({"foes":[int(b.elite.id)]+b.elite.with,"elite":r,"tier":DB.place_tier(r)+.15,"first":0,"arena":r}))
static func leader_calmed(g,r:String):
	var t=DB.place_tier(r)
	advance(g,r,DONE)
	g.S.bond=1.0
	var shade=appear(g.world,g.world.here()+Vector2(130,-20)) if BOOK[r].post.any(func(q):return q[0] in ["shade","nila"]) else null
	g.say(BOOK[r].post+voices(g,r,"post"),func():
		if is_instance_valid(shade):shade.leave()
		g.gift({"b6":70+55*t,"b5":1,"b11":2,"b25":2},"הדרך למאורה פתוחה"))
