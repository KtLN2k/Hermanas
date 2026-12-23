extends Node2D
## A fight, seen from the side. Sisters on the right, creatures on the left, everything moves with weight and comes back to its place.
const Scenery=preload("res://src/realm/scenery.gd")
const K=preload("res://src/realm/kit.gd")
const People=preload("res://src/realm/people.gd")
const Together=preload("res://src/realm/together.gd")
const DB=preload("res://src/realm/db.gd")
const L=preload("res://src/realm/lang.gd")
const Doll=preload("res://src/realm/doll.gd")
const Trail=preload("res://src/realm/trail.gd")
const Actor=preload("res://src/realm/actor.gd")
const FX=preload("res://src/realm/fx.gd")
const GOLD=Color("#f3cf7e")
const PALE=Color("#f7efd9")
const SOFT=Color("#b9c3e2")
const W=6
## Where one, two or three of them stand, and one to four creatures. Nobody hides anybody.
const HOME=[[],[Vector2(1060,570)],[Vector2(1140,486),Vector2(990,612)],[Vector2(1118,452),Vector2(946,556),Vector2(1196,636)]]
const PLAIN=["light","rose","light","wind","fire","ice","rose"]+DB.More.PLAIN   # the element of a simple blow
const DEN=[[],[Vector2(430,560)],[Vector2(560,474),Vector2(352,618)],[Vector2(640,448),Vector2(250,500),Vector2(462,640)],[Vector2(655,440),Vector2(400,436),Vector2(560,642),Vector2(214,606)]]
## A larger pack is made of smaller troubles: [life, strength] of each, by how many came.
const PACK=[1.0,1.0,1.0,.80,.66]
const CMD=[["hit","תקיפה"],["skill","כוחות"],["item","תיק"],["guard","הגנה"],["bond","ביחד"],["flee","נסיגה"]]
var call_card=false
signal chosen(act)
signal never                # what a closed fight waits for, so none of its steps can touch what is gone
var g
var spec={}
var units=[]
var stage
var bg
var dim
var floor_
var cast
var sky
var now=null
var menu=""
var act={}
var cursor=0
var aim=null
var ring={}
var words=[]
var call=["",0.0,""]
var token=0
var auto=false
var fast=false
var shake=0.0
var t=0.0
var zoom=1.0
var eye=Vector2(720,405)
var over=""
var prize={}
var last_hero=-1
var last_perfect=false
var fury=null                # [who, whom]: a critical blow has just landed, and there is time for one more
var streak=0
var sim=false
var turn_count=0
var difficulty=1
var charge={}
var bird=Vector2(1300,470)          # Dudido watches from here, and now and then he helps
var bird_high=250.0
var bird_far=true
var helped=0
var bound=[]                 # two of ours tied with one thread
var bound_for=0
var last_el=["",-1]          # the element of our last blow, and the turn it fell in
var apart=0                  # turns of ours without shared powers, after the Scissors passed
var saved=false              # once in a battle a friend stands in the way

func clear():
	token+=1
	Engine.time_scale=1.0
	fury=null
	streak=0
	for c in get_children():c.queue_free()
	units=[]
	stage=null
	now=null
	menu=""
	ring={}
	words=[]
	over=""
func begin(s:Dictionary,pic:Texture2D):
	clear()
	spec=s
	difficulty=g.difficulty()
	charge.clear()
	bound=[]
	apart=0
	saved=false
	last_el=["",-1]
	bird=Vector2(1310,470)
	bird_high=250.0
	bird_far=true
	helped=0
	var me=token
	zoom=1.0
	eye=Vector2(720,405)
	call=["",0.0,""]
	last_hero=-1
	turn_count=0
	stage=Node2D.new()
	stage.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(stage)
	bg=Sprite2D.new()
	bg.texture=pic
	bg.position=Vector2(720,405)
	stage.add_child(bg)
	if s.arena.begins_with("lair_"):bg.set_meta("lair",true)
	Scenery.new().attach(bg,s.arena,g.conf.reduce)
	dim=ColorRect.new()
	dim.color=Color(.03,.02,.14,0)
	fit_stage()
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.add_child(dim)
	floor_=Node2D.new()
	stage.add_child(floor_)
	cast=Node2D.new()
	cast.y_sort_enabled=true
	stage.add_child(cast)
	sky=Node2D.new()
	stage.add_child(sky)
	var crew=g.team()
	var places=HOME[crew.size()]
	for at in crew.size():
		var i=crew[at]
		var spot=places[at]
		var st=g.stats(i)
		var d=Doll.new()
		d.fighting=true
		d.lively=false
		d.dress(i,g.looks(i),int(g.S.party[i].eq[5][1]))
		d.snap_facing(W)
		d.scale=Vector2.ONE*((1.74 if crew.size()<4 else 1.58)+(spot.y-560)*.0008)
		d.position=spot+Vector2(560,0)
		cast.add_child(d)
		var h=g.S.party[i]
		units.append({"side":0,"who":i,"style":DB.STYLE[i],"at":at,"name":DB.SIS[i],"node":d,"home":spot,"hp":float(h.hp),"max":float(st.hp),"mp":float(h.mp),"mmax":float(st.mp),"atk":st.atk,"def":st.def,"spd":st.spd,"crit":st.crit,"stats":st,"st":{},"shield":0.0,"next":0.0,"ghost":1.0,"tall":[250.0,240.0,212.0][DB.STYLE[i]]})
	var boss=spec.has("boss")
	var scale_foe=DB.pressure(spec.tier,boss,difficulty)
	var crowd=DB.CROWD[crew.size()]
	scale_foe*=Vector2(crowd[0],crowd[1])
	if not boss and not spec.has("elite"):scale_foe*=Vector2(PACK[spec.foes.size()],lerpf(1.0,PACK[spec.foes.size()],.75))
	for i in spec.foes.size():
		var id=spec.foes[i]
		var row=DB.BOSS[id] if boss else DB.FOE[id]
		var s2=DB.foe_stats(spec.tier)
		var a=Actor.new()
		a.setup("boss" if boss else "foe",id,.96 if boss else .68,"stand" if boss else "fly" if row[7]=="fly" else "stand")
		var den=DEN[spec.foes.size()][i]
		if boss:den=Vector2(390,640)
		a.position=den-Vector2(600,0)
		a.face=1
		cast.add_child(a)
		var hp=s2.hp*scale_foe.x*(8.0-.36*spec.tier if boss else randf_range(.92,1.08)*(1.22 if row[7]=="stomp" else 1.0))
		if boss and id>8:hp*=DB.BULK.get(id,1.0)
		var leader=spec.has("elite") and i==0      # the head of a region's packs
		if leader:
			hp=s2.hp*scale_foe.x*2.9
			a.scale_to*=1.32
		units.append({"side":1,"id":id,"boss":boss,"name":row[0],"node":a,"home":den,"hp":hp,"max":hp,"mp":0.0,"mmax":1.0,"atk":s2.atk*scale_foe.y*((1.34 if id==13 else 1.2) if boss else 1.0),"def":s2.def*(1.25 if boss else 1.0),"spd":s2.spd*(1.55 if boss else randf_range(.9,1.12)),"crit":.05,"st":{},"shield":0.0,"next":0.0,"ghost":1.0,"weak":row[1],"tough":row[2],"known":int(g.S.kind.get(str(id),0))>0,"trick":row[5],"turns":0,"traits":DB.BOSS_TRAIT[id] if boss and difficulty>0 else [],"tall":370.0 if boss else 250.0 if leader else 190.0})
		if i==0 and spec.has("captain"):captain(units[-1],int(spec.captain))
		if leader:
			units[-1].name=spec.leader if spec.has("leader") else Trail.BOOK[spec.elite].elite.name
			units[-1].atk*=1.12
	for u in units:                            # heart stones that open a battle
		if u.side!=0 or u.hp<=0:continue
		match u.stats.gem.get("open",""):
			"shield":for x in units:if x.side==0:x.shield=maxf(x.shield,x.max*.16)
			"regen":for x in units:if x.side==0:x.st["regen"]=4
			"slow":for x in units:if x.side==1:x.st["slow"]=2 if x.boss else 3
	if People.met(g,3):for u in units:if u.side==0:u.shield=maxf(u.shield,u.max*.07)
	if People.met(g,11):for u in units:if u.side==1:u.known=true
	for u in units:
		u.next=randf_range(.2,1.0)*100.0/u.spd
		if u.side==1 and People.met(g,5):u.next*=1.35
		if u.side==0 and spec.first==1:u.next*=.1
		if u.side==1 and spec.first==-1:u.next*=.1
	enter(me)
## A captain: more life, a ribbon, and one habit of its own.
func captain(u,habit:int):
	u["captain"]=habit
	u.hp*=1.75
	u.max=u.hp
	u.atk*=1.08
	u.tall=222.0
	u.node.scale_to*=1.2
	match habit:
		0:u.spd*=1.42
		1:u.shield=u.max*.38
## One more creature walks in, in the middle of a battle.
func join_in(id:int,den:Vector2):
	var row=DB.FOE[id]
	var s2=DB.foe_stats(spec.tier)
	var crowd=DB.CROWD[g.team().size()]
	var k=DB.pressure(spec.tier,false,difficulty)*Vector2(crowd[0],crowd[1])
	var a=Actor.new()
	a.setup("foe",id,.6,"fly" if row[7]=="fly" else "stand")
	a.position=den-Vector2(700,0)
	a.face=1
	cast.add_child(a)
	var hp=s2.hp*k.x*.62
	var u={"side":1,"id":id,"boss":false,"helper":true,"name":row[0],"node":a,"home":den,"hp":hp,"max":hp,"mp":0.0,"mmax":1.0,"atk":s2.atk*k.y*.8,"def":s2.def,"spd":s2.spd,"crit":.05,"st":{},"shield":0.0,"next":120.0/s2.spd,"ghost":1.0,"weak":row[1],"tough":row[2],"known":int(g.S.kind.get(str(id),0))>0,"trick":row[5],"turns":0,"traits":[],"tall":178.0}
	units.append(u)
	if g.paper and not sim:g.paper.join(u)
	if sim:a.position=den
	else:
		a.walking=true
		var w=a.create_tween()
		w.tween_property(a,"position",den,.6/pace()).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		w.tween_callback(func():a.walking=false)
func has(u,trait_:String)->bool:return trait_ in u.get("traits",[])
func helpers()->Array:return units.filter(func(x):return x.side==1 and x.hp>0 and x.get("helper",false))
func cut_thread(why:=true):
	if bound.is_empty():return
	bound=[]
	if why:
		number_at(Vector2(1040,360),"החוט נחתך!",Color("#9bffbd"),28)
		g.sound("sfx_perfect",-6)
## What a keeper does before the blow, by its nature. Returns after anything worth looking at.
func nature(u,me):
	if u.traits.is_empty():return
	if has(u,"shift") and u.turns%2==0:
		var all=PLAIN.duplicate()
		for h in alive(0):for k in g.S.party[h.who].sk:if DB.SKILL[h.who][int(k)][2]=="hit":all.append(DB.SKILL[h.who][int(k)][8])
		all=all.filter(func(e):return e!=u.weak)
		u.tough=u.weak
		u.weak=all.pick_random()
		u.known=true
		number(u,"חולשה: "+DB.EL_NAME[u.weak],Color(DB.EL_TINT[u.weak]),28)
	if has(u,"tide") and u.turns%3==1 and u.turns>1 or has(u,"tide") and not u.has("high"):
		u["high"]=not u.get("high",true)
		number(u,"גאות" if u.high else "שפל",Color("#8fd0ff"),30)
		FX.play(sky,"foe_5",mid(u),{"size":420,"fps":18*pace()})
	if has(u,"roots") and u.turns>1:
		if not u.get("singed",false) and u.get("drunk",0)<6 and u.hp<u.max:
			u["drunk"]=u.get("drunk",0)+1
			var n=minf(u.max*.035,u.max-u.hp)
			u.hp+=n
			number(u,"+%d"%int(n),Color("#9be57c"),32)
			FX.play(sky,"aid_1",mid(u),{"size":320,"fps":20*pace()})
		u["singed"]=false
	if has(u,"brood") and u.hp<u.max*.55 and not u.get("called",false):
		u["called"]=true
		shout("קריאה לעזרה!","")
		u.node.act("cast")
		var ids=DB.BROOD.get(u.id,[0,0])
		for i in 2:join_in(ids[i],[Vector2(655,470),Vector2(690,664)][i])
		await wait(.9)
		if me!=token:return
	if has(u,"shell") and u.shield<=0 and u.get("shells",0)<2 and u.hp<u.max*(.7 if u.get("shells",0)==0 else .38):
		u["shells"]=u.get("shells",0)+1
		u.shield=u.max*.10
		shout("שריון קרח","")
		FX.play(sky,"foe_7",mid(u),{"size":520,"fps":18*pace()})
		g.sound("sfx_guard",-4)
		await wait(.7)
		if me!=token:return
	if has(u,"thread") and bound.is_empty() and u.turns%3==2 and alive(0).size()>1:
		var two=alive(0)
		two.shuffle()
		bound=two.slice(0,2)
		bound_for=3
		shout("חוט קושר!","")
		g.sound("sfx_shadow",-4)
		await wait(.7)
		if me!=token:return
	elif not bound.is_empty():
		bound_for-=1
		if bound_for<=0:cut_thread(false)
	if has(u,"snip") and u.turns%4==2 and alive(0).size()>1:
		apart=2*alive(0).size()
		shout("גזירה! כל אחד לעצמו","")
		FX.play(sky,"act_8",Vector2(1040,480),{"size":520,"fps":20*pace()})
		g.sound("sfx_slash",-2)
		await wait(.8)
		if me!=token:return
	if has(u,"lock") and u.turns%4==3:
		var any=false
		for h in alive(0):
			if h.has("used") and int(h.used)>=0 and g.S.party[h.who].sk.size()>1:
				h["locked"]=h.used
				h["locked_for"]=2
				any=true
		if any:
			shout("ששש… שוכחים.","")
			for h in alive(0):if h.has("locked"):number(h,"כוח ננעל",Color("#b58cff"),24)
			g.sound("sfx_shadow",-6)
			await wait(.7)
func enter(me):
	if not sim:await g.steady()          # nobody runs in before the page is ready
	if me!=token:return
	for u in units:
		var n=u.node
		if u.side==0:
			n.play(Doll.RUN,true,14)
			var w=n.create_tween()
			w.tween_interval(.15*u.at/pace())
			w.tween_property(n,"position",u.home,.75/pace()).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			w.tween_callback(func():n.play(Doll.IDLE))
		else:
			n.walking=true
			var w=n.create_tween()
			w.tween_property(n,"position",u.home,.85/pace()).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			w.tween_callback(func():n.walking=false)
	if spec.first!=0:shout(g.crew("תפסת אותם ראשונה!","תפסתן אותם ראשונות!","תפסתם אותם ראשונים!") if spec.first==1 else g.crew("הפתיעו אותך!","הפתיעו אתכן!","הפתיעו אתכם!"),"")
	elif spec.has("boss"):shout(DB.BOSS[spec.boss][0],"")
	elif spec.has("captain"):shout("קפטן עם סרט זהב!","")
	await wait(1.35)
	if me==token:loop(me)
func pace()->float:return 40.0 if sim else 1.7 if fast else 1.0
func wait(s:float):
	var me=token
	if sim:await get_tree().process_frame
	else:await get_tree().create_timer(s/pace()).timeout
	if me!=token:await never
func shout(s:String,icon:String):call=[s,1.7,icon]
# ------------------------------------------------------------------ turns
func eff(u,k:String)->float:
	var v=u[k]
	match k:
		"atk":v*=(1.35 if u.st.has("might") else 1.0)*(.7 if u.st.has("weak") else 1.0)*(1.0+u.get("fury",0)*.01)
		"def":v*=(1.6 if u.st.has("guard") else 1.0)*(.6 if u.st.has("mark") else 1.0)
		"spd":v*=(1.4 if u.st.has("haste") else 1.0)*(.65 if u.st.has("slow") else 1.0)
	return v
func alive(side:int)->Array:return units.filter(func(u):return u.side==side and u.hp>0)
func line(n:int)->Array:
	var q=[]
	for u in units:if u.hp>0:q.append([u.next,u])
	var out=[]
	while out.size()<n and q.size()>0:
		q.sort_custom(func(a,b):return a[0]<b[0])
		out.append(q[0][1])
		q[0][0]+=100.0/eff(q[0][1],"spd")
	return out
func loop(me):
	while me==token:
		if alive(1).is_empty():
			win(me)
			return
		if alive(0).is_empty():
			lose(me)
			return
		var u=line(1)[0]
		var base=u.next
		for v in units:v.next=maxf(0,v.next-base)
		now=u
		turn_count+=1
		var skip=await dawn(u,me)
		if me!=token:return
		if u.hp>0 and not skip:
			if u.side==0:
				var a={}
				if auto or sim:
					await wait(.25)
					a=think(u)
				else:
					menu="main"
					cursor=0
					aim=null
					a=await chosen
				if me!=token:return
				menu=""
				await do(u,a,me)
				if me!=token:return
				if over=="":await feather(me)
			else:await foe_turn(u,me)
			if me!=token:return
		var step=100.0/eff(u,"spd")
		if has(u,"double") and u.hp>0 and u.turns%3==0 and not u.get("again",false) and charge.is_empty():
			u["again"]=true                 # twice in one breath
			step*=.08
			shout("זמן כפול!","")
		else:u["again"]=false
		u.next+=step
		if u.side==0 and apart>0:
			apart-=1
			if apart==0:number_at(Vector2(1040,360),"שוב ביחד!",Color("#9bffbd"),28)
		if u.side==0 and u.has("locked"):
			u.locked_for-=1
			if u.locked_for<0:
				u.erase("locked")
				u.erase("locked_for")
		for k in u.st.keys():
			if k=="veil" and u.get("veiled",false):continue
			u.st[k]-=1
			if u.st[k]<=0:u.st.erase(k)
		now=null
		keep()
		if over!="":return
		await wait(.16)
## Dudido counts turns. Every few of them he has had enough, and does something about it.
## His own stories (S.flags.dudu, 0-3) make him braver.
func feather(me):
	helped+=1
	var level=int(g.S.flags.get("dudu",0))
	if helped<8-level or alive(1).is_empty() or alive(0).is_empty():return
	helped=0
	var from=bird
	var pals=alive(0)
	pals.sort_custom(func(a,b):return a.hp/a.max<b.hp/b.max)
	var weak=pals[0]
	var help=level>=1 and weak.hp<weak.max*.6
	var to=weak.node.position if help else alive(1)[0].node.position
	bird_far=not help
	fly(to+Vector2(30,0),weak.tall if help else 130.0,.45)
	await wait(.45)
	if me!=token:return
	g.sound("sfx_jump",-8)
	if help:
		shout("דודידו מביא תותים!","")
		heal(weak,weak.max*(.14+.04*level))
		if level>=2:
			weak.mp=minf(weak.mmax,weak.mp+weak.mmax*.2)
			for k in ["poison","burn","weak","sleep","stun","slow"]:weak.st.erase(k)
	elif level>=3 and randf()<.5:
		shout("דודידו צורח!","")
		shake=8
		for x in alive(1):
			x.st["weak"]=2
			number(x,DB.TRICK_NAME.weak,Color(DB.TRICK_TINT.weak),24)
	else:
		var x=alive(1)[0]
		shout("דודידו מנקר!","")
		var best=0.0
		for h in alive(0):best=maxf(best,eff(h,"atk"))
		strike({"side":0,"who":alive(0)[0].who,"node":alive(0)[0].node,"atk":best*(.55+.15*level),"st":{},"crit":.1},x,1.0,"wind",1)
		if x.hp>0:x.next+=20.0/eff(x,"spd")*(.5 if x.boss else 1.0)
	await wait(.45)
	if me!=token:return
	bird_far=help
	fly(from,250.0,.5)
	await wait(.25)
	bird_far=true
func fly(to:Vector2,high:float,s:float):
	var w=create_tween().set_parallel()
	w.tween_property(self,"bird",to,s/pace()).set_trans(Tween.TRANS_SINE)
	w.tween_property(self,"bird_high",high,s/pace()).set_trans(Tween.TRANS_SINE)
func by_who(who:int):
	for u in units:if u.side==0 and u.who==who:return u
	return null
func keep():
	for u in units:
		if u.side==0:
			g.S.party[u.who].hp=int(u.hp)
			g.S.party[u.who].mp=int(u.mp)
## What happens by itself when a turn begins.
func dawn(u,me)->bool:
	for k in ["poison","burn"]:
		if u.st.has(k):
			var d=maxf(1,u.max*(.02 if u.get("boss",false) else .07))
			u.hp=maxf(1,u.hp-d)
			number(u,str(int(d)),Color(DB.TRICK_TINT[k]),26)
			FX.play(sky,"act_10" if k=="poison" else "act_7",u.node.position+Vector2(0,-70),{"size":150,"fps":26*pace()})
			await wait(.35)
	if me!=token:return true
	if u.st.has("regen"):heal(u,u.max*.09)
	if u.side==0:
		u.mp=minf(u.mmax,u.mp+2+u.stats.mpregen+u.mmax*.02)
		if u.stats.hpregen>0 and u.hp<u.max:heal(u,u.max*u.stats.hpregen)
	for k in ["sleep","stun"]:
		if u.st.has(k):
			number(u,DB.word(u.who,"ישנה…","ישן…") if k=="sleep" and u.side==0 else "ישן…" if k=="sleep" else "בהלם",Color(DB.TRICK_TINT[k]),26)
			FX.play(sky,"act_8",u.node.position+Vector2(0,-u.tall),{"size":130,"fps":22*pace()})
			await wait(.8)
			return true
	return false
func think(u)->Dictionary:
	var f=alive(1)
	f.sort_custom(func(a,b):return a.hp<b.hp)
	var hurt=alive(0)
	hurt.sort_custom(func(a,b):return a.hp/a.max<b.hp/b.max)
	if g.S.bond>=1:return {"k":"bond"}
	var down=units.filter(func(x):return x.side==0 and x.hp<=0)
	if down.size()>0 and int(g.S.bag.get("b5",0))>0:return {"k":"item","id":"b5","to":down[0]}
	var best={"k":"hit","to":f[0]}
	var score=0.0
	for key in g.S.party[u.who].sk:
		var n=int(key)
		var q=DB.SKILL[u.who][n]
		if g.mana(u.who,n)>u.mp or int(u.get("locked",-1))==n:continue
		if q[6].has("wake") and (down.size()>0 or hurt[0].hp/hurt[0].max<.45):return {"k":"skill","n":n,"to":u}
		if q[6].has("heal") and hurt[0].hp/hurt[0].max<.5:return {"k":"skill","n":n,"to":hurt[0]}
		if q[2]=="hit":
			var v=DB.strength(u.who,n,g.rank(u.who,n))*q[6].get("hits",1)*(f.size() if q[5]=="all" else 1)
			if v>score:
				score=v
				best={"k":"skill","n":n,"to":f[0]}
	for id in shared(u):
		var q=Together.COMBO[id]
		if not ready_together(u,id):continue
		var v=Together.strength(g.S,id)*1.12
		if q[6]=="hit":
			var each=0.0
			for el in q[10]:each+=(1.5 if el==f[0].weak and f[0].known else .65 if el==f[0].tough and f[0].known else 1.0)/q[10].size()
			v*=each*(f.size() if q[7]=="all" else 1)*(2.6 if has(f[0],"lone") else 1.0)
			if v>maxf(score,1.12):
				score=v
				best={"k":"duo","id":id,"to":f[0]}
		elif q[8].has("heal") and hurt[0].hp/hurt[0].max<.45 or q[8].has("shield") and not charge.is_empty() and not charge.broken and not charge.braced:return {"k":"duo","id":id,"to":u}
	if hurt[0].hp/hurt[0].max<.34 and int(g.S.bag.get("b0",0))>0:return {"k":"item","id":"b0","to":hurt[0]}
	return best if score>1.2 else {"k":"hit","to":f[0]}
# ------------------------------------------------------------------ what a sister does
func do(u,a:Dictionary,me):
	if not charge.is_empty():
		charge.skill_turn=turn_count if a.k in ["skill","duo"] else -1
		if a.k=="guard":charge.braced=true
	if a.k in ["hit","skill","duo"] and a.get("to") and a.to.hp<=0 and a.to.side==1 and alive(1).size()>0:a.to=alive(1)[0]
	match a.k:
		"hit":await plain(u,a.to,me)
		"skill":await power(u,a.n,a.to,me)
		"duo":await share(u,a.id,a.to,me)
		"item":await use(u,a.id,a.to,me)
		"guard":
			u.st["guard"]=2
			if bound.any(func(x):return is_same(x,u)):cut_thread()
			u.mp=minf(u.mmax,u.mp+u.mmax*.1)
			FX.play(sky,"aid_3",u.node.position+Vector2(0,-100),{"size":270,"fps":24*pace()})
			g.sound("sfx_guard",-6)
			number(u,DB.word(u.who,"מוכנה להגן","מוכן להגן"),Color("#9fc4e8"),24)
			rest(u)
			await wait(.6)
		"bond":await together(u,me)
		"flee":
			FX.play(sky,"act_12",Vector2(1040,500),{"size":420,"fps":20})
			g.sound("sfx_shadow")
			if randf()<.72:
				over="flee"
				for h in alive(0):
					h.node.dir=2
					h.node.play(Doll.RUN,true,15)
					h.node.create_tween().tween_property(h.node,"position:x",1700.0,.7)
				await wait(.55)
				keep()
				g.fight_over(false,spec,true)
			else:
				number(u,"הדרך חסומה!",Color("#ffb08a"),28)
				await wait(.7)
func tween_t(d,to:float,s:float):
	d.moving=true
	var w=d.create_tween()
	w.tween_property(d,"t",to,s/pace())
func rest(u):
	var d=u.node
	d.moving=false
	d.dir=W
	if u.hp<=0:return
	d.home_clip="guard%d"%u.style if u.st.has("guard") else "tired" if u.hp<u.max*.3 else ""
	if d.home_clip!="":d.act(d.home_clip,1,true)
	else:d.play(Doll.IDLE)
## Runs up, and plants her feet beside the target.
func run_to(u,p:Vector2):
	var d=u.node
	var way=p-d.position
	if way.length()<4:return
	d.dir=Doll.facing(way) if absf(way.y)>absf(way.x)*.45 else W if way.x<0 else 2
	d.moving=false
	d.play(Doll.RUN,true,17*pace())
	var s=clampf(way.length()/1250.0,.16,.5)
	d.create_tween().tween_property(d,"position",p,s/pace()).set_trans(Tween.TRANS_SINE)
	for i in 3:
		FX.play(floor_,"act_0",d.position+way*i/3.0+Vector2(14,-6),{"size":120,"fps":30*pace()})
		await wait(s/3)
	d.position=p
	d.dir=W
## Springs back home facing the creatures, the way a trained fighter would.
func hop_back(u):
	var d=u.node
	d.dir=W
	d.act(["back0","back1","back2"][u.style],1,true)
	d.moving=true
	d.t=0
	var s=.48 if u.style==1 else .44
	var from=d.position
	if sim:
		d.position=u.home
		rest(u)
		return
	var w=d.create_tween()
	w.tween_method(func(q):
		d.position=from.lerp(u.home,q)
		d.air=sin(q*PI)*86
		d.t=q*7.9,0.0,1.0,s/pace())
	g.sound("sfx_jump",-10)
	await wait(s)
	d.air=0
	d.position=u.home
	FX.play(floor_,"act_4",u.home+Vector2(0,-8),{"size":170,"fps":30*pace()})
	rest(u)
## The closing ring. 2 = exactly on time, 1 = close, 0 = missed.
func beat(p:Vector2,s:float,good:bool)->int:
	if sim or auto:
		await wait(s)
		return 1 if randf()<.6 else 0
	ring={"p":p,"t":0.0,"s":s/pace(),"good":good,"hit":-1}
	var me=token
	while me==token and ring.has("t") and ring.t<ring.s:await get_tree().process_frame
	if me!=token:await never
	var r=ring.get("hit",-1)
	ring={}
	if r<=0:return 0
	number_at(p+Vector2(0,-120),"מושלם!" if r==2 else "יפה",Color("#ffe07a") if r==2 else Color("#b9f0d8"),34 if r==2 else 26)
	if r==2:
		g.sound("sfx_perfect",-3)
		g.deed("perfect")
		bond(.07)
	else:bond(.03)
	return r
func bond(v:float):g.S.bond=clampf(g.S.bond+v*(1+g.sum("bond")),0,1)
func tap():
	if over=="win":
		finish()
		return
	if ring.has("t") and ring.hit<0:
		var left=ring.s-ring.t
		var k=[1.5,1.0,.82,.74][difficulty]
		ring.hit=2 if left<.13*k else 1 if left<.3*k else 0
		if ring.hit==0:g.sound("sfx_open",-14)
	elif menu in ["skill","item","duo"]:back()
## What the weapon stone adds to a simple blow.
func stone(u)->Dictionary:
	var s=u.stats.gem
	var e={}
	if s.has("trick") and (s.has("sure") or randf()<.35):e[s.trick]=3
	if s.has("pierce"):e["pierce"]=1
	return e
## What happens after the blow has landed.
func after_blow(u,v,dealt:float):
	var s=u.stats.gem
	if s.has("leech") and dealt>0 and u.hp>0:heal(u,minf(dealt*s.leech,u.max*.12))
	if s.has("splash"):
		for x in alive(1):
			if is_same(x,v):continue
			spark("s%d_0_2"%u.who,x,130)
			strike(u,x,1.12*s.splash,s.el,0)
	if v.hp>0 and dealt>0 and randf()<.16:
		var near=alive(0).filter(func(x):return not is_same(x,u) and x.has("max") and not x.st.has("sleep") and not x.st.has("stun") and Together.hearts(g.S,u.who,x.who)>=3)
		if near.size()>0:
			var x=near.pick_random()
			x.node.act(["cast","slash","shoot"][x.style],pace()*1.4)
			number(x,"גם אני!",Color("#ffb3d4"),26)
			spark("s%d_0_2"%x.who,v,170)
			strike(x,v,.55,PLAIN[x.who],1,{"soft":true})
	if s.has("again") and randf()<s.again:
		u.next-=62.0/eff(u,"spd")
		number(u,"שוב!",Color("#ff9fd0"),28)
func plain(u,v,me):
	var d=u.node
	var el=u.stats.gem.get("el",PLAIN[u.who])
	if u.style==1:
		await run_to(u,v.node.position+Vector2(128 if not v.get("boss",false) else 190,5))
		if me!=token:return
		d.act("slash",pace()*.66)
		var q=await beat(mid(v),.3,true)
		if me!=token:return
		d.speed=pace()
		g.sound("sfx_slash")
		push(d,-34,-.1)
		spark("s%d_0_2"%u.who,v,190)
		var dealt=strike(u,v,.62,el,q,stone(u))
		await wait(.13)
		g.sound("sfx_slash",-3)
		dealt+=strike(u,v,.62,el,q,{"soft":true})
		after_blow(u,v,dealt)
		await wait(.24)
		await again(u,me)
		if me!=token:return
		await chain(u,v,q,me)
		await hop_back(u)
	else:
		d.act("zap" if u.style==0 else "shoot",pace()*(.81 if u.style==0 else 1.4))
		if u.style==0:FX.play(sky,"s%d_0_0"%u.who,d.position+Vector2(-40,-110),{"size":150,"fps":20*pace()})
		var q=await beat(mid(v),.42,true)
		if me!=token:return
		d.speed=pace()
		g.sound("sfx_magic" if u.style==0 else "sfx_arrow")
		push(d,-16 if u.style==0 else 14,-.06 if u.style==0 else .05)
		await shoot("s%d_0_1"%u.who,hand(u),mid(v),150 if u.style==0 else 170)
		if me!=token:return
		spark("s%d_0_2"%u.who,v,200)
		after_blow(u,v,strike(u,v,1.12,el,q,stone(u)))
		await wait(.22)
		await again(u,me)
		if me!=token:return
		await chain(u,v,q,me)
		rest(u)
	last_hero=u.who
## Two sisters in a row, both exactly on time, on the same creature: a joint finish.
func chain(u,v,q:int,me):
	var pair=last_hero
	var good=last_perfect and q==2
	last_perfect=q==2
	if not good or pair<0 or pair==u.who or v.hp<=0:return
	var mate=by_who(pair)
	if mate==null or mate.hp<=0:return
	var k=8
	if pair<3 and u.who<3:
		k=[8,8,10,9][pair+u.who]
		shout(["כוכב וּורד","ורד וחץ","ירח ועלה"][k-8].replace("וּו","וו"),"")
	else:shout("%s ו%s ביחד!"%[u.name,mate.name],"")
	FX.play(sky,"aid_%d"%k,mid(v),{"size":330,"fps":22*pace()})
	mate.node.act(["cast","slash","shoot"][mate.style],pace()*1.4)
	g.sound("sfx_magic")
	await wait(.5)
	if me!=token:return
	if v.hp>0:strike(mate,v,.8,"light",1)
	rest(mate)
	await wait(.25)
## The whole body goes into the blow, then settles back.
func push(d,dx:float,lean:float):
	if sim:return
	var x=d.position.x
	var w=d.create_tween()
	w.tween_property(d,"position:x",x+dx,.07/pace()).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	w.parallel().tween_property(d,"rotation",lean,.07/pace())
	w.tween_property(d,"position:x",x,.18/pace()).set_trans(Tween.TRANS_SINE)
	w.parallel().tween_property(d,"rotation",0.0,.18/pace())
func mid(v)->Vector2:return v.node.position+Vector2(0,-v.tall*.5)
func hand(u)->Vector2:return u.node.transform*u.node.tip(0,52.0 if u.style==0 else 4.0 if u.style==2 else 30.0)
func spark(file:String,v,size:float):FX.play(sky,file,mid(v)+Vector2(randf_range(-12,12),randf_range(-14,14)),{"size":size,"fps":24*pace(),"flip":true})
func shoot(file:String,a:Vector2,b:Vector2,size:float,arc:=0.0):
	var f=FX.play(sky,file,a,{"size":size,"loops":0,"fps":28,"flip":b.x<a.x})
	var s=clampf(a.distance_to(b)/2100.0,.16,.42)/pace()
	var w=f.create_tween()
	w.tween_method(func(q):f.position=a.lerp(b,q)+Vector2(0,-sin(q*PI)*arc),0.0,1.0,s)
	w.tween_callback(f.queue_free)
	await wait(s*pace())
func shade(a:float,s:=.25):create_tween().tween_property(dim,"color:a",a,s/pace())
func look(p:Vector2,z:float,s:=.3):
	if sim:return
	var w=create_tween().set_parallel()
	w.tween_property(self,"eye",p,s/pace()).set_trans(Tween.TRANS_SINE)
	w.tween_property(self,"zoom",z,s/pace()).set_trans(Tween.TRANS_SINE)
func power(u,n:int,v,me):
	var q=DB.SKILL[u.who][n]
	var e=q[6]
	var d=u.node
	var rk=g.rank(u.who,n)
	var pw=DB.strength(u.who,n,maxi(1,rk))*(1.25 if g.mastery(u.who,n)=="pow" else 1.0)
	u["used"]=n
	g.practice(u.who,n)
	if e.has("mimic") and alive(1).any(func(x):return x.known):          # he wears the colour that suits him best
		q=q.duplicate()
		q[8]=(v if v.side==1 and v.known else alive(1).filter(func(x):return x.known)[0]).weak
	var f="s%d_%d_"%[u.who,n]
	u.mp-=g.mana(u.who,n)
	shout(q[0],"skill/%d_%d.webp"%[u.who,n])
	var grand=q[7].begins_with("grand")
	shade(.62 if grand else .34)
	if grand:look(d.position.lerp(Vector2(720,405),.45)+Vector2(-40,-60),1.17)
	elif rk>=3:look(d.position.lerp(Vector2(720,405),.55)+Vector2(-30,-50),1.09)
	d.act(["hold0","fade","aimup" if q[5]=="all" else "aim"][u.style],pace(),true)
	FX.play(floor_,f+"0",d.position+Vector2(0,-96),{"size":330 if grand else 270,"fps":15*pace()})
	if rk>=3:g.sound("sfx_perfect",-8)
	g.sound("sfx_shadow" if q[8]=="shadow" else "sfx_magic",-3)
	await wait(.85 if grand else .52)
	if me!=token:return
	if q[2]=="aid":
		d.act("aid" if u.style==0 else "wish",pace()*1.3)
		await grace(u,n,v,pw,me)
		shade(0)
		await wait(.3)
		rest(u)
		last_perfect=false
		encore(u,n)
		return
	var list=alive(1) if q[5]=="all" else [v]
	var heart=Vector2.ZERO
	for x in list:heart+=mid(x)/list.size()
	if grand:look(heart.lerp(Vector2(720,405),.35),1.12)
	var hits=int(e.get("hits",1))
	var r=0
	var before=0.0
	for x in alive(1):before+=x.hp
	match q[7]:
		"dash":
			if u.who==1 and (n==10 or n==1):                       # she crosses through the shadow
				FX.play(sky,f+"1",d.position+Vector2(0,-100),{"size":240,"fps":34*pace(),"flip":true})
				d.create_tween().tween_property(d,"light:a",.0,.12/pace())
				await wait(.16)
				d.position=v.node.position+Vector2(120 if not v.get("boss",false) else 185,5)
				d.create_tween().tween_property(d,"light:a",1.0,.1/pace())
			else:await run_to(u,v.node.position+Vector2(128 if not v.get("boss",false) else 190,5))
			if me!=token:return
			d.act("dash",pace()*.7)
			r=await beat(mid(v),.32,true)
			if me!=token:return
			for i in hits:
				if i>0:d.act("slash2" if i%2==1 else "slash",pace()*1.2)
				g.sound("sfx_slash")
				push(d,-34,-.1)
				FX.play(sky,f+"1",mid(v),{"size":290,"fps":34*pace(),"flip":true})
				strike(u,v,pw,q[8],r,e)
				await wait(.24)
				if v.hp<=0:break
			spark(f+"2",v,240)
			await wait(.2)
			await again(u,me)
			if me!=token:return
			await chain(u,v,r,me)
			await hop_back(u)
		"spin","grandash":
			await run_to(u,heart+Vector2(150,110))
			if me!=token:return
			r=await beat(heart,.3,true)
			if me!=token:return
			for i in hits:
				FX.play(sky,f+"1",heart,{"size":640 if grand else 500,"fps":(20 if grand else 30)*pace(),"flip":i%2==0})
				d.act("spin",pace()*1.1)
				if not sim:d.create_tween().tween_property(d,"position",heart+Vector2(-150 if i%2==0 else 150,110),.3/pace())
				g.sound("sfx_slash")
				await wait(.5 if grand else .22)
				for x in list:if x.hp>0:
					strike(u,x,pw,q[8],r,e)
					spark(f+"2",x,220)
				shake=14 if grand else 7
				await wait(.22)
			await hop_back(u)
		"shot":
			r=await beat(mid(v) if q[5]=="one" else heart,.4,true)
			if me!=token:return
			d.act("looseup" if u.style==2 else "zap",pace())
			if q[5]=="all":
				g.sound("sfx_arrow")
				for x in list:shoot(f+"1",hand(u),mid(x),190)
				await wait(.36)
				for x in list:
					strike(u,x,pw,q[8],r,e)
					spark(f+"2",x,220)
			else:
				for i in hits:
					var x=v
					if e.has("scatter") and alive(1).size()>0:x=alive(1)[i%alive(1).size()]
					g.sound("sfx_arrow" if u.style==2 else "sfx_magic")
					if i>0:d.act("loose" if u.style==2 else "zap",pace()*1.5)
					await shoot(f+"1",hand(u),mid(x),210 if hits==1 else 160,60 if n==9 and u.who<3 else 0)
					if me!=token:return
					spark(f+"2",x,230)
					if x.hp>0:strike(u,x,pw,q[8],r,e)
					await wait(.08)
			await wait(.25)
			if q[5]=="one":
				await again(u,me)
				if me!=token:return
				await chain(u,v,r,me)
		"beam":
			r=await beat(mid(v),.42,true)
			if me!=token:return
			d.act("hold0" if u.style==0 else "aim",pace()*2,true)
			var a=hand(u)
			var b=mid(v)
			g.sound("sfx_beam")
			FX.play(sky,f+"1",a.lerp(b,.5)+Vector2(20,0),{"size":a.distance_to(b)*1.25,"fps":22*pace(),"flip":true,"stretch":Vector2(1,.8)})
			await wait(.34)
			shake=9
			strike(u,v,pw,q[8],r,e)
			spark(f+"2",v,280)
			d.act("zap" if u.style==0 else "loose",pace())
			await wait(.4)
			await again(u,me)
			if me!=token:return
			await chain(u,v,r,me)
		"at":
			r=await beat(mid(v),.4,true)
			if me!=token:return
			d.act(["cast","throw","loose"][u.style],pace()*1.6)
			FX.play(sky,f+"1",mid(v),{"size":300,"fps":22*pace()})
			await wait(.45)
			strike(u,v,pw,q[8],r,e)
			spark(f+"2",v,230)
			await wait(.35)
		_:                                           # rain, burst, grand, grandshot
			r=await beat(heart,.5,true)
			if me!=token:return
			d.act(["cast","leap","looseup"][u.style],pace()*1.5)
			if q[7]=="grandshot":
				g.sound("sfx_arrow")
				look(Vector2(720,405),1.0,.25)
				await shoot(f+"1",hand(u),heart+Vector2(-60,0),520)
				flash(.7)
			else:FX.play(sky,f+"1",heart+Vector2(0,-30),{"size":760 if grand else 600,"fps":(15 if grand else 19)*pace()})
			g.sound("sfx_burst")
			await wait(.3 if q[7]=="grandshot" else .7 if grand else .5)
			if me!=token:return
			if grand:flash(.8)
			shake=18 if grand else 11
			for x in list:
				if x.hp>0:strike(u,x,pw,q[8],r,e)
				spark(f+"2",x,260)
			await wait(.5)
	if me!=token:return
	var took=before
	for x in alive(1):took-=x.hp
	if e.has("leech") and took>0 and u.hp>0:heal(u,minf(took*e.leech,u.max*.3))
	if e.has("bless"):for h in alive(0):heal(h,h.max*e.bless*(1+u.stats.healing))
	if e.has("might") and q[2]=="hit":for h in alive(0):h.st["might"]=e.might
	if e.has("dodge"):u.st["dodge"]=e.dodge
	if e.has("guard") and q[2]=="hit":u.st["guard"]=e.guard
	if e.has("haste_self"):u.st["haste"]=e.haste_self
	last_hero=u.who
	last_perfect=r==2
	fury=null
	shade(0)
	look(Vector2(720,405),1.0)
	await wait(.2)
	rest(u)
	encore(u,n)
## An echo: a mastered power sometimes leaves time for one more turn.
func encore(u,n:int):
	if g.mastery(u.who,n)!="ech" or u.hp<=0 or randf()>=.3:return
	u.next-=78.0/eff(u,"spd")
	number(u,"הד!",Color("#ff9fd0"),28)
func flash(a:float):
	if g.conf.reduce:return
	var r=ColorRect.new()
	r.color=Color(1,.92,.79,a*.33)
	r.size=dim.size
	r.position=dim.position
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.add_child(r)
	var w=r.create_tween()
	w.tween_property(r,"color:a",0.0,.4)
	w.tween_callback(r.queue_free)
## Powers that help.
func grace(u,n:int,v,pw:float,me):
	var q=DB.SKILL[u.who][n]
	var e=q[6]
	var f="s%d_%d_"%[u.who,n]
	if e.has("wake"):for x in units:if x.side==0 and x.hp<=0:
		x.hp=x.max*.5
		x.next=40.0/x.spd
		FX.play(sky,"aid_0",x.node.position+Vector2(0,-110),{"size":320,"fps":20*pace()})
		wake(x)
	var list=alive(0) if q[5]=="party" else [u] if q[5]=="self" else [v]
	if q[7]=="dome":
		FX.play(sky,f+"1",Vector2(1030,470),{"size":620,"fps":20*pace()})
		await wait(.5)
	else:
		for x in list:FX.play(sky,f+"1",x.node.position+Vector2(0,-100),{"size":290,"fps":22*pace()})
		await wait(.4)
	if me!=token:return
	g.sound("sfx_heal")
	for x in list:
		FX.play(floor_,f+"2",x.node.position+Vector2(0,-60),{"size":240,"fps":20*pace()})
		if e.has("heal"):heal(x,x.max*pw*(1+u.stats.healing))
		if e.has("shield"):
			x.shield=maxf(x.shield,x.max*pw+eff(u,"atk")*.4)
			number(x,"מגן %d"%int(x.shield),Color("#8fd0ff"),26)
		if e.has("mana") and x!=u:
			x.mp=minf(x.mmax,x.mp+pw+x.mmax*.08)
			number(x,"+%d מאנה"%int(pw),Color("#6fb8ff"),24)
		if e.has("clean"):for k in ["poison","burn","weak","sleep","stun","slow"]:x.st.erase(k)
		for k in ["might","haste","regen","guard","veil","taunt"]:
			if e.has(k):
				x.st[k]=e[k]+(1 if x==u else 0)
				number(x,DB.TRICK_NAME[k],Color(DB.TRICK_TINT[k]),24)
		if e.has("veil"):x.node.create_tween().tween_property(x.node,"light:a",.45,.3)
	await wait(.35)
func use(u,id:String,v,me):
	var e=DB.ITEM[id][4]
	g.spend(id)
	shout(DB.ITEM[id][0],DB.item_icon(id))
	u.node.prop=K.pic(DB.item_icon(id))
	u.node.act("drink",pace()*1.7)
	await wait(.5)
	if me!=token:return
	if e.has("delay"):
		FX.play(sky,"foe_11",Vector2(420,480),{"size":560,"fps":18*pace()})
		g.sound("sfx_shadow")
		for x in alive(1):x.next+=60.0/eff(x,"spd")*(.5 if x.boss else 1.0)
		await wait(.7)
	elif e.has("boom"):                        # a pouch lands among them all
		shade(.35)
		await shoot("s%d_0_1"%u.who,hand(u),Vector2(470,470),120,90.0)
		if me!=token:return
		g.sound("sfx_magic")
		shake=0.0 if g.conf.reduce else 9.0
		FX.play(sky,{"fire":"foe_3","ice":"foe_7","light":"aid_7","nature":"foe_2"}.get(e.boom,"aid_7"),Vector2(460,470),{"size":620,"fps":20*pace()})
		for x in alive(1):strike(u,x,e.pw,e.boom,1,{e.trick:3})
		await wait(.7)
		shade(0)
	else:
		for x in (units.filter(func(k):return k.side==0) if e.has("party") else [v]):
			if x.hp<=0:
				if e.has("revive"):
					x.hp=x.max*e.revive
					x.next=40.0/x.spd
					FX.play(sky,"aid_0",x.node.position+Vector2(0,-110),{"size":320,"fps":20*pace()})
					wake(x)
				continue
			if e.has("heal"):
				FX.play(sky,"aid_1",x.node.position+Vector2(0,-100),{"size":260,"fps":22*pace()})
				heal(x,maxf(e.get("flat",0),x.max*e.heal))
			if e.has("mana"):
				FX.play(sky,"aid_2",x.node.position+Vector2(0,-100),{"size":240,"fps":22*pace()})
				var m=maxf(e.get("flat",0),x.mmax*e.mana)
				x.mp=minf(x.mmax,x.mp+m)
				number(x,"+%d"%int(m),Color("#6fb8ff"),28)
			if e.has("clean"):for k in ["poison","burn","weak","sleep","stun","slow"]:x.st.erase(k)
			for k in ["regen","might","haste","guard"]:if e.has(k):x.st[k]=e[k]
			if e.has("shield"):
				x.shield=maxf(x.shield,x.max*e.shield)
				FX.play(sky,"act_11",mid(x),{"size":240,"fps":20*pace()})
		g.sound("sfx_heal")
		await wait(.6)
	rest(u)
func wake(x):
	var d=x.node
	var w=d.create_tween().set_parallel()
	w.tween_property(d,"light",Color.WHITE,.3)
	d.dir=W
	d.act("rise",1)
## All three at once.
func together(_u,me):
	g.S.bond=0.0
	shout("שלוש אחיות, לב אחד" if g.team().size()==3 and g.team().all(func(i):return i<3) else "לב אחד גדול","")
	shade(.75)
	look(Vector2(860,440),1.14)
	g.sound("sfx_start")
	for h in alive(0):
		h.node.moving=false
		h.node.act(["hold0","fade","aimup"][h.style],pace(),true)
		FX.play(floor_,"s%d_11_0"%h.who,h.node.position+Vector2(0,-96),{"size":290,"fps":14*pace()})
	await wait(.8)
	if me!=token:return
	FX.play(sky,"aid_11",Vector2(1010,360),{"size":620,"fps":15*pace()})
	await wait(.9)
	if me!=token:return
	look(Vector2(600,420),1.1)
	for h in alive(0):
		h.node.act(["grand0","leap","looseup"][h.style],pace()*1.4)
	var c=Vector2(420,480)
	FX.play(sky,"s%d_11_1"%alive(0)[0].who,c,{"size":760,"fps":15*pace()})
	g.sound("sfx_burst")
	await wait(.5)
	if me!=token:return
	FX.play(sky,"s%d_11_1"%alive(0)[-1].who,c,{"size":620,"fps":20*pace()})
	flash(.9)
	shake=22
	for h in alive(0):
		for x in alive(1):strike(h,x,1.5,DB.FINISH[h.who],2,{"soft":true})
		await wait(.22)
	for h in units:if h.side==0:
		if h.hp<=0:
			h.hp=h.max*.3
			wake(h)
		else:heal(h,h.max*.4)
	await wait(.5)
	shade(0)
	look(Vector2(720,405),1.0)
	for h in alive(0):rest(h)
# ------------------------------------------------------------------ powers of two and of three
## The shared powers this one has with whoever stands here now.
func usable_bond()->bool:return g.S.bond>=1 or shared(now).size()>0
func shared(u)->Array:
	var here=units.filter(func(x):return x.side==0).map(func(x):return x.who)
	return Together.COMBO.keys().filter(func(id):
		var who=Together.COMBO[id][2]
		return who.has(u.who) and who.all(func(i):return here.has(i)) and Together.open(g.S,id))
func mates(u,id:String)->Array:
	return Together.COMBO[id][2].filter(func(i):return i!=u.who).map(func(i):return by_who(i))
## Everyone it takes is on their feet and awake, and has the mana.
func ready_together(u,id:String)->bool:
	var cost=int(Together.COMBO[id][4])
	return apart<=0 and u.mp>=cost and mates(u,id).all(func(x):return x!=null and x.hp>0 and x.mp>=cost and not x.st.has("sleep") and not x.st.has("stun"))
## A power whose light suits this element, to borrow its scraps of paper.
func light_of(who:int,el:String,aid:bool)->String:
	var best=0
	for n in 12:
		var q=DB.SKILL[who][n]
		if (q[2]=="aid")==aid and (q[8]==el or best==0):
			best=n
			if q[8]==el:break
	return "s%d_%d_"%[who,best]
func share(u,id:String,v,me):
	var q=Together.COMBO[id]
	var e=q[8].duplicate()
	e["duo"]=1
	var crew=[u]+mates(u,id)
	var pw=Together.strength(g.S,id)
	var next=line(crew.size())                    # friends whose turn comes right after hers move as one
	var row=next.slice(1).all(func(x):return crew.any(func(c):return is_same(c,x)))
	if row:pw*=1.2
	shout(q[0],"duo:"+id)
	shade(.55)
	for x in crew:
		x.mp-=int(q[4])
		if not is_same(x,u):x.next+=100.0/eff(x,"spd")          # it is their turn too
		x.node.act(["hold0","fade","aimup"][x.style],pace(),true)
		FX.play(floor_,light_of(x.who,q[10][q[2].find(x.who)],false)+"0",x.node.position+Vector2(0,-96),{"size":290,"fps":15*pace()})
	g.sound("sfx_start",-6)
	await wait(1.0)
	if me!=token:return
	if row:number_at(Vector2(1040,330),"בדיוק ביחד!",Color("#ffe07a"),32)
	var perfect=0
	if q[6]=="aid":
		for x in crew:
			x.node.act("aid" if x.style==0 else "wish",pace()*1.3)
			FX.play(sky,light_of(x.who,q[10][q[2].find(x.who)],true)+"1",Vector2(1030,470),{"size":620,"fps":20*pace()})
			await wait(.35)
			if me!=token:return
		g.sound("sfx_heal")
		if e.has("wake"):for x in units:if x.side==0 and x.hp<=0:
			x.hp=x.max*.5
			x.next=40.0/x.spd
			FX.play(sky,"aid_0",x.node.position+Vector2(0,-110),{"size":320,"fps":20*pace()})
			wake(x)
		for x in alive(0):
			if e.has("heal"):heal(x,x.max*pw*(1+u.stats.healing))
			if e.has("shield"):
				x.shield=maxf(x.shield,x.max*pw+eff(u,"atk")*.4)
				number(x,"מגן %d"%int(x.shield),Color("#8fd0ff"),26)
			if e.has("mana"):
				x.mp=minf(x.mmax,x.mp+pw+x.mmax*.08)
				number(x,"+%d מאנה"%int(pw),Color("#6fb8ff"),24)
			if e.has("clean"):for k in ["poison","burn","weak","sleep","stun","slow"]:x.st.erase(k)
			for k in ["might","haste","regen","guard"]:if e.has(k):
				x.st[k]=e[k]
				number(x,DB.TRICK_NAME[k],Color(DB.TRICK_TINT[k]),24)
		if e.has("guard") or e.has("shield"):if not charge.is_empty():charge.braced=true
		await wait(.5)
	else:
		for i in crew.size():
			var x=crew[i]
			var el=q[10][q[2].find(x.who)]
			var f=light_of(x.who,el,false)
			var list=alive(1)
			if list.is_empty():break
			if q[7]=="one" and v.hp<=0:v=list[0]
			var heart=Vector2.ZERO
			for y in list:heart+=mid(y)/list.size()
			var aim=heart if q[7]=="all" else mid(v)
			look(aim.lerp(Vector2(720,405),.45),1.0+.05*(i+1))
			if q[9]=="cross":await run_to(x,(heart+Vector2(150,110)) if q[7]=="all" else v.node.position+Vector2(128 if not v.boss else 190,5))
			if me!=token:return
			x.node.act(["zap","dash","loose"][x.style],pace())
			var r=await beat(aim,.34,true)
			if me!=token:return
			if r==2:perfect+=1
			g.sound("sfx_slash" if q[9]=="cross" else "sfx_magic")
			if q[9]=="join":await shoot(f+"1",hand(x),aim,230)
			if me!=token:return
			FX.play(sky,f+("1" if q[9]!="join" else "2"),aim,{"size":560 if q[7]=="all" else 320,"fps":24*pace(),"flip":i%2==0})
			shake=maxf(shake,8)
			for y in (list if q[7]=="all" else [v]):if y.hp>0:
				strike(x,y,pw,el,r,e)
				spark(f+"2",y,220)
			await wait(.22)
			if q[9]=="cross":await hop_back(x)
			if me!=token:return
		if perfect==crew.size() and not alive(1).is_empty():          # every one of them on time: one more, all at once
			number_at(Vector2(520,250),"ביחד!",Color("#ffe07a"),46)
			flash(.8)
			shake=18
			g.sound("sfx_burst")
			for x in crew:for y in (alive(1) if q[7]=="all" else [v]):if y.hp>0:strike(x,y,pw*.4,q[10][q[2].find(x.who)],2,{"duo":1,"soft":true})
			await wait(.4)
		if e.has("bless"):for h in alive(0):heal(h,h.max*e.bless*(1+u.stats.healing))
	if me!=token:return
	Together.used(g,id)
	if q[2].size()>2:g.deed("trio")
	bond(.10)
	last_hero=u.who
	last_perfect=false
	shade(0)
	look(Vector2(720,405),1.0)
	await wait(.25)
	for x in crew:if x.hp>0:rest(x)
## The cards of the shared powers, everyone's face on each.
func shared_cards(u,r:Rect2,list:Array,pick):
	var show=pick
	for i in mini(10,list.size()):
		var x=list[i]
		var id="o%d"%i
		if u.hot(id):show=x
		var up=u.hot(id) or cursor==i and u.over==null
		var at=Vector2(r.end.x-74-(i%5)*114,r.position.y+118+(i/5)*122-(10 if up else 0))
		var ok=usable(x)
		if x=="heart":u.pair_card(at,g.team(),"לב אחד גדול",104,ok,0,12 if up else 5)
		else:
			var q=Together.COMBO[x]
			if ok and not charge.is_empty() and not charge.broken and q[6]=="hit" and q[10].has(alive(1)[0].weak):u.sticker(at,80,Color("#bfe8a6"),t*.4)
			u.pair_card(at,q[2],q[0],104,ok,((i%5)-2)*.02,12 if up else 5,str(q[4]))
		u.zone(id,Rect2(at-Vector2(52,58),Vector2(104,116)),func():choose(x))
	var here=units.filter(func(x):return x.side==0).map(func(x):return x.who)          # what these friends may still find together
	var later=Together.COMBO.keys().filter(func(id):return not id in list and Together.COMBO[id][2].has(now.who) and Together.COMBO[id][2].all(func(i):return here.has(i)))
	for k in mini(10-mini(10,list.size()),later.size()):
		var i=list.size()+k
		var q=Together.COMBO[later[k]]
		var at=Vector2(r.end.x-74-(i%5)*114,r.position.y+118+(i/5)*122)
		var n=int(q[3])
		u.pair_card(at,q[2]," ",104,false,0,3)
		g.scr.hearts(u,at+Vector2((n-1)*8,38),n,7,16,n)
	if show==null:
		if list.is_empty():u.say("עוד קצת קרבות ביחד, ומשהו ייוולד כאן.",Vector2(r.get_center().x,r.end.y-44),19,SOFT,0,540)
		return
	var a="לב אחד גדול"
	var b="כולם יחד, בכל הכוח. ומי שנח קם."
	if show!="heart":
		var q=Together.COMBO[show]
		a=q[0]+"  "+"★".repeat(Together.rank(g.S,show))
		b=q[1]
		if apart>0:b="המספריים הפרידו ביניכם. עוד רגע זה יעבור."
		elif not ready_together(now,show):b="מישהו מהם צריך מאנה או לקום. מאנה לכל אחד: %d"%int(q[4])
	u.say(a,Vector2(r.end.x-36,r.end.y-60),21,GOLD,1)
	u.say(b,Vector2(r.end.x-36,r.end.y-32),17,PALE,1,540)
# ------------------------------------------------------------------ hits and healing
func resistance(who:int)->int:
	if difficulty==0 or not spec.has("boss"):return 0
	return DB.armour(int(spec.tier),g.S.party[who].eq[5])
func strike(a,v,pw:float,el:String,q:int,e:={})->float:
	if v.hp<=0:return 0.0
	if v.side==0 and randf()<v.stats.dodge+(.35 if v.st.has("dodge") else 0.0):
		number(v,DB.word(v.who,"התחמקה!","התחמק!"),Color("#ff9fd0"),28)
		return 0.0
	var def=eff(v,"def")*(0.25 if e.has("pierce") else 1.0)
	var d=eff(a,"atk")*pw*randf_range(.94,1.07)*62.0/(62.0+def*(1.15 if v.side==1 else 1.0))
	var crit=randf()<a.crit+e.get("crit",0.0) or a.st.has("veil") and a.side==0
	if crit:d*=1.6
	if a.side==0:
		d*=[1.0,1.15,1.35][q]
		if a.st.has("veil"):
			a.st.erase("veil")
			a.node.light.a=1.0
		var soft=1.0
		if v.boss:
			if not charge.is_empty():counter_charge(v,el,q)
			if el!=v.weak and not e.has("pierce") and not v.st.has("mark"):
				d*=1.0-resistance(a.who)*.01
		if el==v.weak:
			soft=1.5
			if not v.known:v.known=true
		elif el==v.tough:soft=.65
		if has(v,"echo"):                          # one element after itself is only an echo
			if last_el[0]==el and last_el[1]!=turn_count:
				soft*=.6
				if not words.any(func(w):return w.s=="הד" and w.t<.9):number_at(mid(v)+Vector2(0,-v.tall*.5-40),"הד",Color("#cfd8ea"),24)
			if last_el[0]!=el or last_el[1]!=turn_count:last_el=[el,turn_count]
		if v.has("high"):soft*=.68 if v.high else 1.22
		if has(v,"lone"):
			soft*=1.5 if e.has("duo") else .55
			if not e.has("duo") and not words.any(func(w):return w.s=="לבד זה לא מספיק" and w.t<.9):number_at(mid(v)+Vector2(0,-v.tall*.5-40),"לבד זה לא מספיק",Color("#cfd8ea"),24)
		if has(v,"brood") and not helpers().is_empty():soft*=.45
		if v.shield>0 and has(v,"shell") and el==v.weak:soft*=2.0
		if el==v.weak:v["singed"]=true
		if q==2 and has(v,"thread"):cut_thread()
		d*=soft
		if soft>1 and not words.any(func(w):return w.s=="נקודת חולשה!" and w.t<.9):number_at(mid(v)+Vector2(0,-v.tall*.5-70),"נקודת חולשה!",Color("#ffcf68"),24)
	else:
		d*=[1.0,.62,.34-.1*minf(1,v.stats.block)][q]
		if difficulty==0:d*=.6
		# A full party at the regional baseline can survive one missed charge.
		if a.get("discharging",false):d=minf(d,v.max*.86)
		if g.S.flags.get("bless",0)>0:d*=.97
	d=maxf(1,d)
	if a.side==0 and q==0 and has(v,"counter") and not e.has("soft") and not e.has("back") and a.get("st",{}).size()>=0 and a.has("max"):
		var back=minf(a.max*.09,a.hp-1)
		if back>=1:
			a.hp-=back
			number(a,str(int(back)),Color("#ff9d9d"),28)
	if v.side==0 and not e.has("tied") and bound.any(func(x):return is_same(x,v)):
		for x in bound:if not is_same(x,v) and x.hp>1:
			var pull=minf(d*.4,x.hp-1)
			x.ghost=x.hp/x.max
			x.hp-=pull
			number(x,str(int(pull)),Color("#ff7f9f"),28)
	if v.shield>0:
		var s=minf(v.shield,d)
		v.shield-=s
		d-=s
		if v.shield<=0:FX.play(sky,"act_11",mid(v),{"size":240,"fps":24*pace()})
	v.ghost=v.hp/v.max
	if v.side==0 and d>=v.hp and not saved and v.has("max") and v.has("next"):          # together to the end
		var near=alive(0).filter(func(x):return not is_same(x,v) and x.has("next") and Together.hearts(g.S,x.who,v.who)>=5)
		if near.size()>0:
			saved=true
			d=maxf(0,v.hp-1)
			near[0].hp=maxf(1,near[0].hp-near[0].max*.12)
			near[0].node.act("cheer%d"%near[0].style,pace())
			number(near[0],"לא היום!",Color("#ffb3d4"),32)
			g.sound("sfx_perfect")
	v.hp=maxf(0,v.hp-d)
	if d>=1:blow(v,int(d),"crit" if crit else "strong" if a.side==0 and (q==2 or el==v.weak) or d>v.max*.4 else "",a.side==0,el)
	elif v.side==0:number(v,"נספג",Color("#8fd0ff"),26)
	if crit:
		FX.play(sky,"act_7",mid(v),{"size":340,"fps":28*pace()})
		FX.play(sky,"act_5",mid(v),{"size":300,"fps":24*pace()})
		shake=maxf(shake,15)
		g.sound("sfx_burst",-6)
		if a.side==0 and a.has("who") and v.hp>0 and not e.has("tied"):fury=[a,v]
		if not sim:hold(.09)
	if not sim:
		if not g.conf.reduce and d>=1:
			var hue=Color(DB.EL_TINT.get(el,"#ffc584" if v.side==0 else "#ffe3a6"))
			Scenery.contact(sky,mid(v),hue,crit or q==2,v.side==1,pace())
		recoil(v,d/v.max)
	if a.side==0:
		for k in ["weak","slow","poison","mark","sleep","burn","stun"]:
			if e.has(k) and v.hp>0 and (not k in ["sleep","stun"] or not v.boss or randf()<.35):
				v.st[k]=e[k]
				number(v,DB.TRICK_NAME[k],Color(DB.TRICK_TINT[k]),24)
		if e.has("delay"):v.next+=45.0/eff(v,"spd")*(.5 if v.boss else 1.0)
		if e.has("steal") and not v.get("robbed",false):
			v["robbed"]=true
			var c=int(6+6*spec.tier+randi()%8)
			g.S.coins+=c
			number_at(mid(v)+Vector2(60,-40),"+%d מטבעות"%c,Color("#ffe07a"),24)
			g.sound("sfx_coin",-6)
	if v.side==1 and v.get("captain",-1)==2 and v.hp>0 and v.hp<v.max*.5 and not v.st.has("might"):v.st["might"]=9
	if v.hp<=0:fall(v)
	return d
## The whole page holds its breath for a moment.
func hold(s:float):
	if g.conf.reduce:return
	Engine.time_scale=.12
	await get_tree().create_timer(s,true,false,true).timeout
	Engine.time_scale=1.0
## After a critical blow there is a short moment in which one more press adds another blow, up to three in a row.
func again(u,me):
	streak=0
	while fury!=null and me==token:
		var v=fury[1]
		var mine=is_same(fury[0],u)
		fury=null
		if not mine or v.hp<=0 or u.hp<=0 or streak>=3:break
		streak+=1
		shout("קריטי! עוד מכה" if streak==1 else "רצף קריטי ×%d"%streak,"")
		look(mid(v).lerp(Vector2(720,405),.45),1.16,.14)
		var r=await beat(mid(v),[.62,.50,.42][streak-1],true)
		if me!=token:return
		if r==0:break
		u.node.act([["zap","slash","shoot"],["cast","slash2","loose"],["zap","spin","shoot"]][streak-1][u.style],pace()*1.5)
		g.sound(["sfx_magic","sfx_slash","sfx_arrow"][u.style],-2)
		spark("s%d_0_2"%u.who,v,230+streak*50)
		strike(u,v,[.62,.80,1.10][streak-1],PLAIN[u.who],r,{"soft":true,"crit":[.5,.35,0.0][streak-1]})
		g.deed("streak")
		bond(.03)
		await wait(.26)
	fury=null
	streak=0
	look(Vector2(720,405),1.0,.2)
func recoil(v,k:float):
	var n=v.node
	var push=clampf(14+k*60,14,46)*(1 if v.side==0 else -1)
	if v.side==1:
		n.flash(.22)
		n.act("hit")
		var b=n.body
		var w=b.create_tween()
		w.tween_property(b,"scale",Vector2(.86,1.1),.05)
		w.tween_property(b,"scale",Vector2(1.08,.92),.08)
		w.tween_property(b,"scale",Vector2.ONE,.16)
	else:
		n.flash(.25)
		if v.hp>0:n.act("hit",pace())
		n.light=Color(1.7,1.0,1.0,n.light.a)
		n.create_tween().tween_property(n,"light",Color(1,1,1,n.light.a),.35)
	var h=n.position
	var w2=n.create_tween()
	w2.tween_property(n,"position:x",h.x+push,.06)
	w2.tween_property(n,"position:x",h.x,.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	g.sound("sfx_hit",-5)
func fall(v):
	if has(v,"rebirth") and not v.get("risen",false):
		v["risen"]=true
		v.hp=v.max*.32
		v.st={}
		charge.clear()
		number_at(mid(v)+Vector2(0,-60),"קם מהאפר!",Color("#ffb079"),36)
		FX.play(sky,"foe_3",mid(v),{"size":560,"fps":16*pace()})
		g.sound("sfx_burst")
		shake=0.0 if g.conf.reduce else 14.0
		return
	if v.get("boss",false):                    # without their keeper the helpers go home
		cut_thread(false)
		for x in helpers():
			x.hp=0.0
			x.st={}
			if sim:x.node.visible=false
			else:x.node.vanish(.7)
	v.st={}
	v.shield=0
	if v.side==1:
		g.note_foe(v.id) if not v.boss else null
		number_at(mid(v)+Vector2(0,-30),"נרגע!",Color("#b9f0d8"),32)
		FX.play(sky,"act_17",mid(v),{"size":300,"fps":20*pace()})
		if sim:v.node.visible=false
		else:v.node.vanish(.9)
	else:
		var d=v.node
		number(v,DB.word(v.who,"נחה רגע","נח רגע"),SOFT,28)
		d.moving=false
		d.act("down",1,true)
		d.create_tween().tween_property(d,"light",Color(.62,.64,.82),.4)
func heal(v,n:float):
	if v.hp<=0:return
	n=minf(n,v.max-v.hp)
	if n<1:return
	v.hp+=n
	number(v,"+%d"%int(n),Color("#9be57c"),32)
func number(v,s:String,c:Color,size:int):
	var k=0
	for w in words:if w.u==v and w.t<.6:k+=1
	words.append({"u":v,"p":mid(v)+Vector2([0,62,-62,34,-34][k%5],-v.tall*.16-k*6),"s":s,"c":c,"z":size,"t":0.0,"k":""})
## What a blow is worth, by how good it was: "" plain, "strong" for a weak spot or a perfect moment, "crit".
func blow(v,n:int,kind:String,ours:bool,el:String):
	number(v,str(n),Color("#fff1d0") if ours else Color("#ff8f8f"),{"":38,"strong":48,"crit":66}[kind])
	words[-1].k=kind if kind!="" else "blow"
	words[-1]["el"]=el
	words[-1]["life"]={"":1.15,"strong":1.3,"crit":1.6}[kind]
	if kind=="crit":words[-1]["n"]=streak
func number_at(p:Vector2,s:String,c:Color,size:int):words.append({"u":null,"p":p,"s":s,"c":c,"z":size,"t":0.0,"k":""})
# ------------------------------------------------------------------ what a creature does
func foe_turn(u,me):
	u.turns+=1
	var herd=alive(0).filter(func(h):return not h.st.has("veil"))
	if herd.is_empty():herd=alive(0)
	var shield=herd.filter(func(h):return h.st.has("taunt"))
	var v=shield[0] if not shield.is_empty() and randf()<.85 else herd.pick_random()
	if shield.is_empty() and randf()<[0.0,.22,.42,.6][difficulty]:       # they learn to look for whoever is tired
		for h in herd:if h.hp/h.max<v.hp/v.max:v=h
	if u.get("captain",-1)==3 and u.turns%2==0 and u.hp<u.max:
		var n=u.max*.08
		u.hp=minf(u.max,u.hp+n)
		number(u,"+%d"%int(n),Color("#9be57c"),28)
	if u.boss:await boss_turn(u,v,me)
	else:
		var row=DB.FOE[u.id]
		if row.size()>8 and u.turns%3==2 and await pack_help(u,row[8],herd,row,me):return
		if me!=token:return
		var trick=u.turns%3==0 and u.trick!=""
		if trick:shout(row[4],"")
		await foe_hit(u,[v],row[3],1.35 if trick else 1.0,u.trick if trick else "",row[7]!="fly" or not trick,me)
## What the second family does for its pack. False when there is nothing useful to do this turn.
func pack_help(u,role:String,herd:Array,row:Array,me)->bool:
	var pack=alive(1)
	match role:
		"mend":
			pack.sort_custom(func(a,b):return a.hp/a.max<b.hp/b.max)
			var v=pack[0]
			if v.hp>v.max*.7 or u.get("helped",0)>=2:return false
			u["helped"]=u.get("helped",0)+1
			shout("מרפא את החבורה","")
			u.node.act("cast")
			await wait(.5)
			if me!=token:return true
			var n=v.max*.2
			v.hp=minf(v.max,v.hp+n)
			number(v,"+%d"%int(n),Color("#9be57c"),30)
			FX.play(sky,"aid_1",mid(v),{"size":230,"fps":20*pace()})
			g.sound("sfx_heal",-6)
			await wait(.5)
			return true
		"ward":
			if u.get("helped",0)>=2 or pack.any(func(v):return v.shield>0):return false
			u["helped"]=u.get("helped",0)+1
			shout("מגן על החבורה","")
			u.node.act("cast")
			await wait(.5)
			if me!=token:return true
			for v in pack:
				v.shield=u.atk*.55
				number(v,"מגן %d"%int(v.shield),Color("#8fd0ff"),26)
				FX.play(sky,"aid_2",mid(v),{"size":230,"fps":20*pace()})
			g.sound("sfx_guard",-6)
			await wait(.5)
			return true
		"twin":
			if herd.size()<2:return false
			herd.shuffle()
			shout(row[4],"")
			await foe_hit(u,herd.slice(0,2),row[3],.72,"",false,me)
			return true
		"rage":
			if u.hp>u.max*.6 or u.st.has("might"):return false
			u.st["might"]=3
			shout("%s זועם!"%u.name,"")
			number(u,DB.TRICK_NAME.might,Color(DB.TRICK_TINT.might),26)
			u.node.act("attack")
			await wait(.5)
	return false
## A wind-up stays on screen through target and skill selection. Count decisions,
## not individual hits, so a pair of daggers cannot double a single timing input.
func arm_charge(u):
	# A soft limit on stalling the final three fights on Challenge. Count
	# wind-ups, even interrupted ones. Only this keeper gets the bonus.
	if difficulty>=2 and spec.tier>=6 and u.has("prepare_at"):
		u["fury"]=mini(45,u.get("fury",0)+15)
	charge={"skill_turn":-1,"last":-1,"precise":0,"broken":false,"braced":false}
	# At least one non-incapacitated sister gets a turn before the blow.
	var next_hero=INF
	for h in alive(0):
		var skip=maxi(int(h.st.get("sleep",0)),int(h.st.get("stun",0)))
		next_hero=minf(next_hero,h.next+skip*100.0/eff(h,"spd"))
	if next_hero<INF:u.next=maxf(u.next,next_hero+.05-100.0/eff(u,"spd"))
	shout("השומר טוען מתקפה קבוצתית","")
func needs_timing()->bool:return difficulty>=2 and spec.tier>=4
func counter_charge(v,element:String,timing:int):
	if charge.broken:return
	if timing==2 and charge.last!=turn_count:
		charge.last=turn_count
		charge.precise+=1
	if charge.precise>=2 or (charge.skill_turn==turn_count and element==v.weak and (timing>0 or not needs_timing())):
		charge.broken=true
		number_at(mid(v)+Vector2.UP*150,"הטעינה נשברה!",Color("#9bffbd"),28)
		g.sound("sfx_perfect",-6)
func charged_power()->float:
	if charge.broken:return 0.0
	var power=1.48+.108*floorf(spec.tier)+(.17 if difficulty>=2 else 0.0)
	if not charge.braced:return power
	return power*(.65 if needs_timing() else .4)
func boss_turn(u,v,me):
	var row=DB.BOSS[u.id]
	var mad=u.hp<u.max*.5
	if mad and not u.get("mad",false):
		u["mad"]=true
		u.atk*=1.14
		if difficulty>=2 and spec.tier>=4:shout("חצי חיים! התקפות רחבות בין הטעינות","")
		else:shout("%s מתעורר!"%row[0] if not u.id in [2,6,11,13,15,18] else "%s מתעוררת!"%row[0],"")
		FX.play(sky,"foe_%d"%row[3][0],mid(u),{"size":520,"fps":18*pace()})
		shake=16
		await wait(.9)
		if me!=token:return
	await nature(u,me)
	if me!=token or alive(0).is_empty():return
	if difficulty>0 and spec.tier>=2:
		if not charge.is_empty():
			var power=charged_power()
			var protected_party=charge.braced
			charge.clear()
			if power==0:
				shout("המתקפה נעצרה","")
				await wait(.65)
			else:
				shout(row[4][1],"")
				u["discharging"]=true
				await foe_hit(u,alive(0),row[3][1],power,"" if protected_party else row[5],false,me)
				u["discharging"]=false
			return
		var period=3 if mad or spec.tier>=6 or difficulty>=2 else 4
		if u.turns>=2 and u.turns>=u.get("prepare_at",2):
			await foe_hit(u,[v],row[3][0],.9,"",true,me)
			if me==token and not alive(0).is_empty():
				arm_charge(u)
				u["prepare_at"]=u.turns+period
		elif difficulty>=2 and spec.tier>=4 and mad:
			# Below half life the last keepers sweep the party between charges.
			# No control effect here: players still need a chance to counter.
			shout(row[4][0],"")
			await foe_hit(u,alive(0),row[3][0],1.10,"",false,me)
		elif u.turns%2==0:
			shout(row[4][0],"")
			await foe_hit(u,[v],row[3][0],1.3,row[5],false,me)
		else:await foe_hit(u,[v],row[3][0],1.0,"",true,me)
		return
	if u.turns%4==0 or mad and u.turns%3==0:
		shout(row[4][1],"")
		await foe_hit(u,alive(0),row[3][1],.92,row[5] if randf()<.5 else "",false,me)
	elif u.turns%2==0:
		shout(row[4][0],"")
		await foe_hit(u,[v],row[3][0],1.4,row[5],false,me)
	else:await foe_hit(u,[v],row[3][0],1.0,"",true,me)
func foe_hit(u,list:Array,sheet:int,pw:float,trick:String,close:bool,me):
	var n=u.node
	var from=u.home
	var hold=.62
	for v in list:FX.play(floor_,"warn_%d"%(sheet%12),v.node.position+Vector2(0,-8),{"size":250,"fps":16/hold*pace()*.9,"stretch":Vector2(1,.9)})
	if not sim:                                       # gathers itself, then springs
		var b=n.body.create_tween()
		b.tween_property(n.body,"scale",Vector2(1.14,.84),.22/pace())
		b.tween_property(n.body,"scale",Vector2(.9,1.12),.1/pace())
		b.tween_property(n.body,"scale",Vector2.ONE,.18/pace())
	await wait(.24)
	if me!=token:return
	var to=from
	if close:to=list[0].node.position-Vector2(150 if not u.boss else 235,-4)
	else:to=from+Vector2(70,0)
	if sim:n.position=to
	else:
		n.walking=true
		var g0=n.gait
		var w=n.create_tween()
		if close:
			n.gait="jump"
			w.tween_method(func(q):
				n.position=from.lerp(to,q)
				n.air=sin(q*PI)*(120 if g0!="fly" else 60),0.0,1.0,.42/pace()).set_trans(Tween.TRANS_SINE)
			w.tween_callback(func():
				n.gait=g0
				n.walking=false
				shake=maxf(shake,5))
		else:w.tween_property(n,"position",to,.3/pace())
	var c=Vector2.ZERO
	for v in list:c+=mid(v)/list.size()
	var q=await beat(c,.56,false)
	if me!=token:return
	n.act("attack")
	g.sound("sfx_shadow" if sheet in [6,9,11] else "sfx_burst" if not close else "sfx_hit",-3)
	var big=list.size()>1
	if not close and not big:shoot("foe_%d"%sheet,mid(u),c,240)
	if not close:await wait(.12)
	if big:
		FX.play(sky,"foe_%d"%sheet,c,{"size":560,"fps":19*pace()})
		shake=12
	for v in list:
		if not big:FX.play(sky,"foe_%d"%sheet,mid(v),{"size":270,"fps":23*pace()})
		if q>0:
			FX.play(sky,"act_6",mid(v),{"size":220,"fps":26*pace()})
			g.sound("sfx_guard",-4)
		strike(u,v,pw,"",q)
		if trick!="" and q<2 and v.hp>0 and randf()<.75-.3*q:
			v.st[trick]=2 if trick in ["poison","burn","weak","slow"] else 1
			number(v,DB.TRICK_NAME[trick],Color(DB.TRICK_TINT[trick]),24)
	await wait(.34)
	if me!=token:return
	if sim:n.position=from
	else:
		n.walking=true
		var at=n.position
		var g1=n.gait
		n.gait="jump"
		var w=n.create_tween()
		w.tween_method(func(k):
			n.position=at.lerp(from,k)
			n.air=sin(k*PI)*(60 if close else 0),0.0,1.0,.34/pace())
		await wait(.36)
		n.walking=false
		n.gait=g1
		n.air=0
# ------------------------------------------------------------------ the end
func lose(me):
	over="lose"
	await wait(1.1)
	if me==token:g.fight_over(false,spec)
func win(me):
	over="won"
	keep()
	var boss=spec.has("boss")
	var base=DB.rewards(spec.tier,int(g.S.seals),boss,roundi(minf(spec.foes.size(),2)+maxf(0,spec.foes.size()-2)*.6)+(2 if spec.has("elite") else 0)+(2 if spec.has("captain") else 0))
	var brave=1.25 if difficulty==3 else 1.0
	var xp=int(base.xp*brave)
	var gold=int(base.coins*brave*(1+g.sum("coins"))*randf_range(.9,1.15))
	var loot={}
	for id in spec.foes:
		if boss:
			loot["b10"]=2
			loot["b11"]=3
			if spec.tier>=2:loot["b28"]=1
		elif randf()<.5+g.sum("luck"):
			var k=DB.FOE[id][6].pick_random()
			loot[k]=loot.get(k,0)+1
	if not boss:g.track_feather(spec.foes,loot)
	if spec.has("captain"):
		g.deed("captain")
		for i in 2:
			var k=DB.FOE[spec.foes[0]][6].pick_random()
			loot[k]=loot.get(k,0)+1
	var gear=[]
	if not boss and randf()<(.30 if spec.has("captain") else .08)+g.sum("luck")*.2:
		var set_=DB.TIER[mini(9,int(spec.tier)+1)]
		var i=g.team().pick_random()
		var slot=randi()%5
		if not g.has_gear(i,set_,slot):gear.append([i,set_,slot])
	g.S.coins+=gold
	for k in loot:g.add(k,loot[k])
	for q in gear:g.S.gear.append([q[0],q[1],q[2],0])
	var ups={}
	for i in g.joined():
		var h=g.S.party[i]
		if int(h.hp)<=0:h.hp=int(g.stats(i).hp*.25)
		ups[i]=g.gain(h,xp)
		if not i in g.team():g.rehearse(i)
	Together.grow(g,g.team(),4 if boss else 1)
	if g.S.flags.get("bless",0)>0:g.S.flags["bless"]-=1
	prize={"xp":xp,"gold":gold,"loot":loot,"gear":gear,"ups":ups,"t":0.0}
	if sim:
		over="win"
		finish()
		return
	await wait(.7)
	if me!=token:return
	g.music("victory")
	FX.play(sky,"aid_4",Vector2(1010,250),{"size":360,"fps":16})
	for u in units:if u.side==0:
		if u.hp<=0:wake(u)
		u.node.moving=false
		u.node.dir=1
		u.node.act("cheer%d"%u.style,1,true)
		if ups[u.who]>0:FX.play(sky,"aid_5",u.node.position+Vector2(0,-110),{"size":330,"fps":17})
	await wait(.9)
	for u in units:if u.side==0 and is_instance_valid(u.node):u.node.play(Doll.IDLE)
	if me==token:over="win"
func finish():
	if over!="win" or prize.t<.5 and not sim:return
	over="done"
	g.fight_over(true,spec)
# ------------------------------------------------------------------ hands
func key(k:int,go:bool):
	if over=="win":
		if go:finish()
		return
	if ring.has("t"):
		if go:tap()
		return
	if menu=="":return
	if k==KEY_ESCAPE or k==KEY_BACKSPACE:
		back()
		return
	var list=options()
	if list.is_empty():return
	if L.on and not menu in ["foe","ally"]:k={KEY_LEFT:KEY_RIGHT,KEY_RIGHT:KEY_LEFT,KEY_A:KEY_D,KEY_D:KEY_A}.get(k,k)
	if k in [KEY_LEFT,KEY_UP,KEY_A,KEY_W]:cursor=posmod(cursor+(1 if k in [KEY_LEFT,KEY_A] else -1),list.size())
	elif k in [KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S]:cursor=posmod(cursor+(-1 if k in [KEY_RIGHT,KEY_D] else 1),list.size())
	elif go:choose(list[clampi(cursor,0,list.size()-1)])
	elif k>=KEY_1 and k<=KEY_6 and menu=="main" and k-KEY_1<CMD.size():choose(CMD[k-KEY_1][0])
func options()->Array:
	match menu:
		"main":return CMD.map(func(c):return c[0])
		"skill":return known()
		"duo":return shared(now)+(["heart"] if g.S.bond>=1 else [])
		"item":return pack()
		"foe":return alive(1)
		"ally":return units.filter(func(u):return u.side==0 and (u.hp<=0)==(act.k=="item" and DB.ITEM[act.id][4].has("revive")))
	return []
func known()->Array:
	var out=[]
	for b in DB.BRANCH[now.who]:for n in b[1]:if g.rank(now.who,n)>0:out.append(n)
	if g.rank(now.who,DB.CROWN)>0:out.append(DB.CROWN)
	return out
func pack()->Array:return DB.ITEM.keys().filter(func(id):return DB.ITEM[id][2]=="use" and int(g.S.bag.get(id,0))>0)
func usable(x)->bool:
	match menu:
		"main":
			if x=="bond":return g.S.bond>=1 or shared(now).size()>0 or alive(0).size()>1
			if x=="flee":return not spec.has("boss")
			if x=="item":return pack().size()>0
		"skill":return g.mana(now.who,x)<=now.mp and int(now.get("locked",-1))!=x
		"duo":return x=="heart" or ready_together(now,x)
	return true
func back():
	if menu in ["skill","item","duo"]:menu="main"
	elif menu in ["foe","ally"]:menu="main" if act.k=="hit" else act.k
	cursor=0
func choose(x):
	if menu=="" or not usable(x):
		g.sound("sfx_guard",-14)
		return
	g.sound("sfx_open",-8)
	match menu:
		"main":
			cursor=0
			if x=="hit":
				act={"k":"hit"}
				aim_foe()
			elif x in ["skill","item"]:menu=x
			elif x=="bond":menu="duo"
			else:chosen.emit({"k":x})
		"skill":
			act={"k":"skill","n":x}
			match DB.SKILL[now.who][x][5]:
				"one":aim_foe()
				"ally":
					menu="ally"
					cursor=maxi(0,options().find(now))
				_:
					act["to"]=alive(1)[0]
					chosen.emit(act)
		"duo":
			if x=="heart":
				chosen.emit({"k":"bond"})
				return
			act={"k":"duo","id":x}
			if Together.COMBO[x][7]=="one":aim_foe()
			else:
				act["to"]=alive(1)[0]
				chosen.emit(act)
		"item":
			act={"k":"item","id":x}
			var e=DB.ITEM[x][4]
			if e.has("party") or e.has("delay") or e.has("boom"):
				act["to"]=now
				chosen.emit(act)
			else:
				menu="ally"
				cursor=0
				if options().is_empty():
					number_at(Vector2(1030,360),"אין צורך בזה עכשיו",Color("#ffb08a"),24)
					menu="item"
		"foe","ally":
			act["to"]=x
			chosen.emit(act)
func aim_foe():
	if alive(1).size()==1:
		act["to"]=alive(1)[0]
		chosen.emit(act)
		return
	menu="foe"
	cursor=0
func _process(dt):
	if stage==null:return
	dt=minf(dt,.05)                    # a slow frame never eats the moment to press
	t+=dt
	shake=0.0 if g.conf.reduce else move_toward(shake,0,dt*36)
	call[1]=maxf(0,call[1]-dt*pace())
	if ring.has("t"):ring.t+=dt
	if over=="win":prize.t+=dt
	for u in units:u.ghost=move_toward(u.ghost,u.hp/u.max,dt*.5)
	for w in words:w.t+=dt*(1.0 if pace()<30 else 9.0)
	words=words.filter(func(w):return w.t<w.get("life",1.15))
	stage.scale=Vector2.ONE*zoom
	stage.position=Vector2(720,405)-eye*zoom+Vector2(sin(t*83),cos(t*67))*shake
	var lim=((bg.texture.get_size()*bg.scale*zoom-g.screen.size)*.5).max(Vector2.ZERO)
	var c=(Vector2(720,405)*zoom+stage.position)-Vector2(720,405)
	stage.position+=c.clamp(-lim,lim)-c
func fit_stage():
	var fill=g.screen.size/bg.texture.get_size()
	bg.scale=Vector2.ONE*maxf(.93,maxf(fill.x,fill.y)*1.035)
	dim.size=bg.texture.get_size()*bg.scale+Vector2(100,100)
	dim.position=Vector2(720,405)-dim.size*.5
func glass(p:Vector2)->Vector2:return g.paper.glass(p)
# ------------------------------------------------------------------ the glass over the fight
## The two notes of a keeper battle stand in a row to the right of the keeper's name, whatever the screen is.
## On a small screen there is one row only, and it waits while something is being called out there.
func covered()->bool:return g.hud>1 and call[1]>0
func beside(n:int)->Rect2:
	var from=556-g.extra.x
	var room=1440+g.extra.x-16-from
	var y=168-g.extra.y if g.hud<=1.0 else 92-g.extra.y
	return Rect2(from,y,room*.58,72) if n==0 else Rect2(from+room*.58+12,y,room*.42-12,72)
func paint(u):
	if stage==null:return
	var list=options() if menu!="" else []
	var pick=list[clampi(cursor,0,list.size()-1)] if list.size()>0 else null
	for v in alive(1):
		var p=glass(v.node.position+Vector2(0,-v.tall-18))
		var w=250.0 if v.boss else 132.0
		if v.boss:
			u.lens(true)
			p=Vector2(300,150)-g.extra
		if v.boss:w=440
		if not v.boss:
			var l=maxf(w,u.width(v.name,17))+26
			u.card(Rect2(p.x-l*.5,p.y-33,l,46),Color(.04,.05,.17,.74),Color("#6d6488"),1,14)
		else:u.card(Rect2(p.x-w*.5-18,p.y-42,w+36,62),Color(.04,.05,.17,.95),Color("#d9b46c"),2,8)
		u.say(v.name,p+Vector2(0,-23 if v.boss else -19),26 if v.boss else 17,PALE)
		u.bar(Rect2(p.x-w*.5,p.y-5,w,16 if v.boss else 10),v.hp/v.max,Color("#f0566c"),"",v.ghost)
		if v.has("captain"):
			u.star(p+Vector2(w*.5+15,-20),11,Color("#ffd65c"),sin(t*2)*.2)
			chip(u,DB.CAPTAIN[v.captain],Color("#d9a13c"),p+Vector2(-w*.5,22),-1)
		if v.known:
			u.draw_circle(p+Vector2(-w*.5-16,0),10,Color("#0a1136"))
			u.draw_circle(p+Vector2(-w*.5-16,0),7,Color(DB.EL_TINT[v.weak]))
		tricks(u,v,p+Vector2(w*.5,22),1)
		if v.boss:
			var x=p.x-w*.5
			if v.known:x=chip(u,"חולשה: "+DB.EL_NAME[v.weak],Color(DB.EL_TINT[v.weak]),Vector2(x,p.y+22),-1)
			for k in v.traits:x=chip(u,("גאות" if v.high else "שפל") if k=="tide" and v.has("high") else DB.TRAIT[k][0],Color("#a9d0ff") if k=="tide" else Color("#d9b8ff"),Vector2(x,p.y+22),-1)
		if v.boss and not charge.is_empty() and not covered():
			var tint=Color("#9be57c") if charge.broken else Color("#9fc4e8") if charge.braced else Color("#ffb079")
			var title="הטעינה נשברה" if charge.broken else "הגנה קבוצתית פעילה" if charge.braced else "בתור הבא  ·  "+DB.BOSS[v.id][4][1]
			var counter="כוח %s"%DB.EL_NAME[v.weak]+(" בתזמון טוב" if needs_timing() else "")
			var hint="השומר יאבד את התור הבא" if charge.broken else counter+(" או פגיעה מושלמת נוספת" if charge.precise else " או שתי פגיעות מושלמות")
			var block_="הגנה קבוצתית "+("35%" if needs_timing() else "60%")
			var two=not charge.broken and not charge.braced
			# beside the keeper and not on its face
			var b=beside(0)
			b.size.y=88 if two else 72
			var c=b.get_center().x
			var w_=b.size.x-30
			u.card(b,Color(.04,.055,.17,.93),tint,2,14)
			u.say(title,Vector2(c,b.position.y+22),21,tint,0,w_)
			u.say(hint,Vector2(c,b.position.y+(47 if two else 51)),17,PALE,0,w_)
			if two:u.say(block_,Vector2(c,b.position.y+70),16,SOFT,0,w_)
		if v.boss:u.lens(false)
	if bound.size()==2 and is_instance_valid(bound[0].node) and is_instance_valid(bound[1].node):
		var a=glass(mid(bound[0]))
		var b=glass(mid(bound[1]))
		var line_=PackedVector2Array()
		for i in 21:line_.append(a.lerp(b,i/20.0)+Vector2(sin(t*3+i*.6)*2,sin(i/20.0*PI)*34))
		u.draw_polyline(line_,Color(.25,.05,.12,.55),9,true)
		u.draw_polyline(line_,Color("#e2354f"),5,true)
		for q in [a,b]:u.draw_circle(q,8,Color("#e2354f"))
	for v in units:
		var sel=menu in ["foe","ally"] and v in list
		if not sel:continue
		var p=glass(mid(v))
		var on=u.hot("u%d"%units.find(v)) or is_same(pick,v) and u.over==null
		u.pic("res://art/ui/fx_ring.png",u.square(glass(v.node.position+Vector2(0,-6)),10))
		var c=glass(v.node.position+Vector2(0,-8))
		u.turned(c,0,Vector2(1,.36))
		u.draw_arc(Vector2.ZERO,(86 if not v.get("boss",false) else 150)+4*sin(t*6),0,TAU,48,Color(1,.85,.4,1 if on else .5),7 if on else 4,true)
		u.rest()
		if on:
			var y=p.y-v.tall*.62+sin(t*6)*6
			u.draw_colored_polygon(PackedVector2Array([Vector2(p.x-17,y-22),Vector2(p.x+17,y-22),Vector2(p.x,y+4)]),Color("#ffd65c"))
		u.zone("u%d"%units.find(v),Rect2(p-Vector2(100,v.tall*.56),Vector2(200,v.tall*1.15)),func():choose(v))
	if ring.has("t"):
		var p=glass(ring.p)
		var k=clampf(ring.t/ring.s,0,1)
		var col=Color("#ffd65c") if ring.good else Color("#7fd0ff")
		u.draw_arc(p,40,0,TAU,48,Color(0,0,.1,.6),11,true)
		u.draw_arc(p,40,0,TAU,48,col,5,true)
		var hit=ring.hit
		u.draw_arc(p,40+(1-k)*120,0,TAU,56,Color(1,1,1,.95) if hit<0 else Color(GOLD,.9) if hit>0 else Color(1,.5,.5,.6),6,true)
		if k>.6 and hit<0:u.draw_circle(p,34,Color(col,.35*(k-.6)/.4))
		if int(g.S.fights)<4:u.strip(Rect2(p.x-150,p.y+74,300,38),Color("#fff3cf"))
		if int(g.S.fights)<4:u.say("ללחוץ כשהטבעות נפגשות" if ring.good else "ללחוץ כדי לחסום",p+Vector2(0,92),22,PALE)
	for w in words:
		var k=w.t/w.get("life",1.15)
		var at=glass(w.p)+Vector2(0,-64*(1-pow(1-k,2.2)))
		var a=minf(1,(1-k)*3)
		if w.k!="":
			u.tally(at,w.s,w.z,w.c,w.k,w.t,a,Color(DB.EL_TINT.get(w.el,"#ffc584")),int(w.get("n",0)))
			continue
		var size=int(w.z*(1.0+.5*maxf(0,1-w.t*7))*.92)
		u.sheet(Rect2(at-Vector2(u.width(w.s,size)*.5+13,size*.72),Vector2(u.width(w.s,size)+26,size*1.44)),Color(1,.98,.92,a),6,5)
		u.say(w.s,at,size,Color(w.c if w.c.s>.1 else Color("#e0486a"),a))
	u.lens(true)
	u.mirror()
	order(u)
	u.unmirror()
	cards(u)
	u.lens(false)
	if call[1]>0:
		var keeper=alive(1).any(func(q):return q.boss) and not call[2].begins_with("skill/") and not call[2].begins_with("duo:")
		u.lens(keeper)
		var a=minf(1,call[1]*3)*minf(1,(1.7-call[1])*8)
		if call[2].begins_with("duo:"):          # their own card, with everyone on it
			u.pair_card(Vector2(720,lerpf(-60,176,a)),Together.COMBO[call[2].substr(4)][2],call[0],150,true,lerpf(-.3,-.05,a),11)
			call_card=true
		elif call[2].begins_with("skill/"):       # the card she plays, laid on the table
			var card=Vector2(720,lerpf(-60,176,a))
			var id=call[2].trim_prefix("skill/").trim_suffix(".webp").split("_")
			var peak=g.rank(int(id[0]),int(id[1]))>=3
			if peak:u.halo(card,430,Color(DB.EL_TINT[DB.SKILL[int(id[0])][int(id[1])][8]]))
			u.power_card(card,call[2],call[0],132,true,lerpf(-.3,-.05,a),11)
			if peak:
				u.strip(Rect2(card.x-84,card.y+86,168,36),Color("#f4b73f"))
				u.night=true
				u.say("כוח בשיאו",card+Vector2(0,104),19,Color.WHITE,0,0,false)
				u.night=false
			call_card=true
		else:call_card=false
		var w=u.width(call[0],32)+(170 if call[2]!="" else 120)
		var r=Rect2(720-w*.5,92,w,70)
		if keeper:                                   # next to the keeper's name
			var from=beside(0).position.x
			w=minf(w,1440+g.extra.x-14-from)
			r=Rect2(maxf(720-w*.5,from),92-g.extra.y,w,70)
		if not call_card:u.nine("pill",r,a)
		if call[2]!="" and not call_card:u.pic(call[2],u.square(Vector2(r.end.x-58,r.get_center().y),56),Color(1,1,1,a))
		if not call_card:u.say(call[0],r.get_center()-Vector2(26 if call[2]!="" else 0,0),32,Color(1,.93,.7,a),0,w-60)
	u.lens(true)
	if menu!="" and now!=null:
		commands(u,list,pick)
		u.unmirror()
		var block=resistance(now.who)
		if block>0 and not covered() and not alive(1).is_empty() and not alive(1)[0].st.has("mark"):
			var el=DB.EL_NAME[alive(1)[0].weak]
			var b=beside(1)
			u.card(b,Color(.04,.055,.17,.9),Color("#9fc4e8"),1,12)
			u.say("שריון השומר סופג %d%% מול הנשק של %s"%[block,now.name],b.get_center()-Vector2(0,15),18,GOLD,0,b.size.x-22)
			u.say("כוח %s, סימון או חדירה עוקפים את השריון"%el,b.get_center()+Vector2(0,15),17,PALE,0,b.size.x-22)
	u.slot("auto",Rect2(22-g.extra.x,20-g.extra.y,58,58),"loot/b22.webp",Color("#ffd65c") if auto else Color("#6a7098"),func():
		auto=not auto
		if auto and menu!="":chosen.emit(think(now)),{"sel":auto,"tip":["קרב אוטומטי","החבורה תחליט לבד. לחיצה נוספת מחזירה לך את השליטה."]})
	u.slot("fast",Rect2(88-g.extra.x,20-g.extra.y,58,58),"loot/c17.webp",Color("#ffd65c") if fast else Color("#6a7098"),func():fast=not fast,{"sel":fast,"tip":["קצב מהיר","הקרב רץ מהר יותר."]})
	u.lens(false)
	if over=="win":
		u.mirror()
		spoils(u)
		u.unmirror()
func tricks(u,v,at:Vector2,side:int):
	var x=at.x
	if v.shield>0:
		var s="מגן %d"%int(v.shield)
		x=chip(u,s,Color("#6fb8ff"),Vector2(x,at.y),side)
	if v.get("fury",0)>0:x=chip(u,"זעם +%d%%"%v.fury,Color("#ff865c"),Vector2(x,at.y),side)
	for k in v.st:x=chip(u,DB.TRICK_NAME[k],Color(DB.TRICK_TINT[k]),Vector2(x,at.y),side)
func chip(u,s:String,c:Color,at:Vector2,side:int)->float:
	var w=u.width(s,13)+14
	var r=Rect2(at.x-(w if side==1 else 0.0),at.y-9,w,18)
	u.card(r,Color(c.darkened(.62),.92),c,1,9)
	u.say(s,r.get_center(),13,Color.WHITE)
	return at.x-(w+4)*side
func order(u):
	var q=line(8)
	if now!=null and not q.is_empty() and not is_same(q[0],now):q.push_front(now)
	var w=q.size()*54+26
	var top=-g.extra.y
	u.card(Rect2(720-w*.5,14+top,w,62),Color(.04,.06,.2,.78),Color("#b8935a"),1,31)
	for i in mini(8,q.size()):
		var v=q[i]
		var p=Vector2(720+w*.5-40-i*54,45+top)
		var r=24.0 if i>0 else 27.0
		if v.side==0:u.face(v.who,p,r-3,i==0)
		else:
			u.sheet(u.square(p,r*2-2),Color.WHITE,3,5)
			u.draw_rect(u.square(p,r*2-9),Color("#f3d9de"))
			u.tex(v.node.tex,u.square(p,r*2-7))
			if i==0:u.draw_rect(u.square(p,r*2-2),Color("#f4b73f"),false,3)
func cards(u):
	var crew=units.filter(func(x):return x.side==0)
	var wide=252.0 if crew.size()<4 else 194.0
	for at in crew.size():
		var v=crew[at]
		var i=v.who
		var r=Rect2(1420-(at+1)*(wide+(10 if crew.size()<4 else 6))+g.extra.x,706+g.extra.y,wide,92)
		var on=is_same(now,v)
		u.card(r,Color(.05,.07,.22,.9),Color("#ffd65c") if on else Color("#7a6a52"),3 if on else 1,18,Color(1,.8,.4,.35) if on else Color(0,0,0,.4),12 if on else 5)
		u.face(i,Vector2(r.end.x-44,r.get_center().y),34,on,v.hp<=0)
		u.say(v.name,Vector2(r.end.x-88,r.position.y+18),18,GOLD if on else PALE,1)
		u.say(("דרגה %d" if crew.size()<4 else "%d")%int(g.S.party[i].lv),Vector2(r.position.x+14,r.position.y+18),14,SOFT,-1)
		u.bar(Rect2(r.position.x+14,r.position.y+33,wide-104,15),v.hp/v.max,Color("#f0566c"),"%d / %d"%[int(v.hp),int(v.max)],v.ghost)
		u.bar(Rect2(r.position.x+14,r.position.y+56,wide-104,12),v.mp/v.mmax,Color("#4d9cf0"),"%d / %d"%[int(v.mp),int(v.mmax)])
		tricks(u,v,Vector2(r.position.x+wide-90,r.position.y+82),1)
	var full=g.S.bond>=1
	u.bar(Rect2(1158+g.extra.x,682+g.extra.y,250,11),g.S.bond,Color("#ff7fb8") if not full else Color(1,.75+.2*sin(t*8),.4))
	u.strip(Rect2(1050+g.extra.x,672+g.extra.y,104,28),Color("#fff3cf"))
	u.say("קשר הלב",Vector2(1148+g.extra.x,687+g.extra.y),16,Color("#ffb3d4") if not full else GOLD,1)
func commands(u,list:Array,pick):
	var who=now.who
	var icons=["gear/%d_%d_5.webp"%[who,int(g.S.party[who].eq[5][0])],"skill/%d_0.webp"%who,"loot/b21.webp","loot/b30.webp","res://art/star.webp","loot/a14.webp"]
	if menu=="main" or menu in ["foe","ally"]:
		var two=1440+g.extra.x*2<1410          # on a phone the six stand in two rows
		var o=Vector2(-g.extra.x-(300 if two else 0),g.extra.y-(10 if two else 0))
		u.mirror(o.x+(472 if two else 322))
		for i in CMD.size():
			var c=CMD[i]
			var ok=c[0]!="bond" or usable_bond()
			if c[0]=="flee" and spec.has("boss"):ok=false
			if c[0]=="item" and pack().is_empty():ok=false
			var r=Rect2(o.x+530-(i%3 if two else i)*100,o.y+690-(116 if two and i<3 else 0),84,84)
			var on=menu=="main" and cursor==i and u.over==null
			u.slot("cmd%d"%i,r,icons[i],Color(DB.TINT[who]) if ok else Color("#555a78"),func():
				menu="main"
				choose(c[0]),{"sel":on or u.hot("cmd%d"%i) or menu!="main" and act.get("k","")==c[0],"a":1.0 if ok else .35})
			u.badge(Vector2(r.get_center().x,r.end.y+13),c[1],21,Color("#fffaed") if ok else Color("#e6dccb"))
		var s="מה %s עושה?"%now.name if menu=="main" else "על מי?" if menu=="foe" else "למי?"
		if two:o.y-=116
		u.strip(Rect2(o.x+(620 if two else 596)-u.width(s,21)-34,o.y+646,u.width(s,21)+34,38),Color("#fff3cf"))
		u.say(s,Vector2(o.x+(603 if two else 579),o.y+664),21,GOLD,1)
		if menu!="main":u.button("undo",Rect2(o.x+(326 if two else 60),o.y+(640 if two else 648),130,48 if two else 40),"חזרה",func():back(),{"size":17})
		u.unmirror()
		return
	var r=Rect2(26,412,612,382) if menu in ["skill","duo"] else Rect2(26,440,612,352)
	r.position+=Vector2(-g.extra.x,g.extra.y)
	u.mirror(r.get_center().x)
	u.window(r,"הכוחות של "+now.name if menu=="skill" else "ביחד עם "+now.name if menu=="duo" else "התיק")
	u.button("undo",Rect2(r.position.x+18,r.position.y+16,118,46),"חזרה",func():back(),{"size":16})
	var show=pick
	if menu=="duo":
		shared_cards(u,r,list,pick)
		return
	var per=7 if menu=="skill" and list.size()>12 else 6      # the crowning power is a thirteenth card
	for i in mini(per*2,list.size()):
		var x=list[i]
		var c=Rect2(r.end.x-32-(i%6+1)*90,r.position.y+72+(i/6)*96,82,82)
		var id="o%d"%i
		if u.hot(id):show=x
		if menu=="skill":
			var ok=usable(x)
			var skill=DB.SKILL[who][x]
			var counter=not charge.is_empty() and not charge.broken and skill[2]=="hit" and skill[8]==alive(1)[0].weak
			var up=u.hot(id) or cursor==i and u.over==null
			var at=Vector2(r.end.x-(68 if per==6 else 58)-(i%per)*(95 if per==6 else 82.5),r.position.y+118+(i/per)*122-(10 if up else 0))
			if ok and counter:u.sticker(at,74,Color("#bfe8a6"),t*.4)
			u.power_card(at,"skill/%d_%d.webp"%[who,x],DB.SKILL[who][x][0],84 if per==6 else 76,ok,((i%per)-2.5)*.022,12 if up else 5,str(g.mana(who,x)))
			if int(now.get("locked",-1))==x:for k in 4:                 # sewn shut for now
				u.draw_line(at+Vector2(-30+k*18,-14),at+Vector2(-24+k*18,10),Color("#e2354f"),4,true)
			u.zone(id,Rect2(at-Vector2(44 if per==6 else 40,58),Vector2(88 if per==6 else 80,116)),func():choose(x))
		else:u.slot(id,c,DB.item_icon(x),DB.item_tint(x),func():choose(x),{"sel":cursor==i and u.over==null,"n":int(g.S.bag[x])})
	if show!=null:
		var a=DB.SKILL[who][show][0] if menu=="skill" else DB.ITEM[show][0]
		var b=DB.SKILL[who][show][1] if menu=="skill" else DB.ITEM[show][1]
		if menu=="skill":b+=" (%s)"%DB.EL_NAME[DB.SKILL[who][show][8]]
		u.say(a,Vector2(r.end.x-36,r.end.y-(60 if menu=="skill" else 72)),21,GOLD,1)
		u.say(b,Vector2(r.end.x-36,r.end.y-(32 if menu=="skill" else 42)),17,PALE,1,540)
func spoils(u):
	var e=1-pow(1-clampf(prize.t*3,0,1),3)
	u.draw_rect(g.screen,Color(.02,.02,.1,.5*e))
	var r=Rect2(60,130+30*(1-e),640,540)
	u.window(r,"ניצחון!",e)
	if e<.9:return
	var crew=g.team()
	var step=84 if crew.size()<4 else 62
	for at in crew.size():
		var i=crew[at]
		var h=g.S.party[i]
		var y=r.position.y+(84 if crew.size()<4 else 74)+at*step
		u.face(i,Vector2(r.end.x-74,y),32 if crew.size()<4 else 23,prize.ups[i]>0)
		u.say(DB.SIS[i],Vector2(r.end.x-122,y-14),21,PALE,1)
		if prize.ups[i]>0:u.say("%s לדרגה %d! נקודת כוח חדשה"%[DB.word(i,"עלתה","עלה"),int(h.lv)],Vector2(r.position.x+40,y-14),18,Color("#ffd65c"),-1)
		else:u.say("דרגה %d"%int(h.lv),Vector2(r.position.x+40,y-14),17,SOFT,-1)
		u.bar(Rect2(r.position.x+40,y+6,480,12),float(h.xp)/DB.xp_need(int(h.lv))*clampf(prize.t*1.2,0,1),Color("#ffd65c"))
	u.divider(Vector2(r.get_center().x,r.position.y+318),480)
	u.say("+%d ניסיון"%prize.xp,Vector2(r.end.x-60,r.position.y+350),23,Color("#b9f0d8"),1)
	u.coins(Vector2(r.position.x+190,r.position.y+350),int(prize.gold*clampf(prize.t*1.4,0,1)),26)
	var x=r.end.x-90
	for q in prize.gear:
		u.slot("",u.square(Vector2(x,r.position.y+428),78),DB.gear_icon(q[0],q[2],q[1]),Color(DB.RARITY[DB.tier_of(q[1])]))
		x-=92
	for k in prize.loot:
		u.slot("",u.square(Vector2(x,r.position.y+428),78),DB.item_icon(k),DB.item_tint(k),Callable(),{"n":prize.loot[k]})
		x-=92
	if prize.loot.is_empty() and prize.gear.is_empty():u.say("הפעם בלי שלל, אבל עם חיוך",Vector2(r.get_center().x,r.position.y+428),20,SOFT)
	u.say("לחצו להמשך",Vector2(r.get_center().x,r.end.y-28),19,Color(SOFT,.6+.4*sin(t*4)))
