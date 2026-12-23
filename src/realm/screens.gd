extends RefCounted
## Every window of the game. Each one is painted from the state, so nothing can go stale.
const K=preload("res://src/realm/kit.gd")
const Chimes=preload("res://src/realm/chimes.gd")
const Trail=preload("res://src/realm/trail.gd")
const Tales=preload("res://src/realm/tales.gd")
const Craft=preload("res://src/realm/craft.gd")
const Tower=preload("res://src/realm/tower.gd")
const White=preload("res://src/realm/white_book.gd")
const People=preload("res://src/realm/people.gd")
const Together=preload("res://src/realm/together.gd")
const DB=preload("res://src/realm/db.gd")
const L=preload("res://src/realm/lang.gd")
const Doll=preload("res://src/realm/doll.gd")
const GOLD=Color("#f3cf7e")
const PALE=Color("#f7efd9")
const SOFT=Color("#b9c3e2")
const GOOD=Color("#9be57c")
const BAD=Color("#ff8f8f")
var g
var name=""
var arg=""
var page=0
var menu_page=-1
var menu_at=0.0
var tab=0
var pick=-1
var who=0
const FOUND_GEAR=Rect2(548,552,344,64)
var found_at=-1
var slot_pick=5
var scroll=0
var scroll_max=0
var count=1
var spin=0
var since=0.0
var flash=0.0
var drag=Callable()
var question=[]
var safe_choice=0
var under=""
var saved_slots=[]
func load_slots():
	saved_slots=[g.slot_info(0),g.slot_info(1),g.slot_info(2)]
func open(n:String,a:=""):
	found_at=-1
	g.release_stick()
	g.ui.clear_focus()
	scroll_max=0
	if n=="slots":load_slots()
	if n=="transfer":g.transfer.reset()
	if g.mode=="field":g.world.halt()
	name=n
	arg=a
	tab=0
	pick=-1
	scroll=0
	count=1
	spin=0
	who=int(g.S.lead)
	since=g.ui.t
	g.sound("sfx_open",-8)
	if n=="shop" and a=="smith":tab=0
func close():
	g.ui.clear_focus()
	g.drag_id=-1
	if name!="":g.sound("sfx_open",-14)
	if name=="finale":g.toast("כל האזורים פתוחים. אפשר להמשיך לטייל, לאסוף ולהשתכלל.")
	name=""
	question=[]
	drag=Callable()
	g.S.fresh=[]
func ask(q:String,answers:Array,initial:=0):
	safe_choice=initial
	g.release_stick()
	g.ui.clear_focus()
	question=[q,answers]
	name="ask"
	since=g.ui.t
func roll(d:int):scroll=clampi(scroll+d,0,scroll_max)
func go(t:int):
	scroll_max=0
	tab=t
	pick=-1
	scroll=0
	count=1
# ================================================================== title
func title(u):
	var t=g.intro
	if page!=menu_page:                  # remember when the menu opened, to slide it in
		menu_page=page
		menu_at=t
	for i in 16:u.draw_rect(Rect2(g.screen.position.x,g.screen.end.y-(i+1)*12,g.screen.size.x,12),Color(.02,.02,.12,.55*(1-i/16.0)))
	if page==0:
		var a=clampf((t-2.2)/1.1,0,1)*(.8+.2*sin(t*2.4-1.2))
		var y=g.screen.end.y-70
		var plate="געו במסך כדי להמשיך" if g.touch_mode else "לחצו כדי להמשיך"
		var wide=u.width(plate,32)+120
		u.strip(Rect2(720-wide*.5,y-34,wide,68),Color(u.PINK,a))
		u.night=true
		u.say(plate,Vector2(720,y),32,Color(1,1,1,a),0,0,false)
		u.night=false
	elif name=="":
		var m=1.0 if g.conf.reduce else clampf((t-menu_at)/.6,0,1)
		var active=saved_slots[int(g.conf.slot)]
		var rows=[]
		if not active.is_empty():rows.append(["המשך המסע",func():g.start(true),"loot/b19.webp"])
		rows.append(["מסע חדש",func():open("slots","new"),"loot/b18.webp"])
		if saved_slots.any(func(d):return not d.is_empty()):rows.append(["מסעות שמורים",func():open("slots","load"),"loot/c20.webp"])
		rows.append(["איך משחקים",func():open("controls"),"loot/b21.webp"])
		rows.append(["הגדרות",func():open("menu"),"res://art/ui/gear.png"])
		rows.append(["ייבוא מסע",func():open("transfer"),"loot/b22.webp"])
		var gap=minf(76,430.0/rows.size())
		for i in rows.size():                # each plate slides in from the left, one after another
			var k=1.0 if g.conf.reduce else clampf((t-menu_at-i*.08)/.45,0,1)
			k=1-pow(1-k,3)                    # drawn from the first frame, so a quick key press finds every row
			var x=g.screen.position.x+90-(1-k)*260
			u.button("t%d"%i,Rect2(x,300+i*gap,330,gap-12),rows[i][0],rows[i][1],{"icon":rows[i][2],"size":25 if i==0 else 23,"sel":i==0 and not u.keyboard})
		language(u)
		u.night=true
		if not g.touch_mode:u.say("חצים לבחירה   ·   Enter לאישור   ·   Esc לחזרה",Vector2(g.screen.position.x+255,300+rows.size()*gap+14),15,Color(SOFT,m))
		u.night=false
## The language, on the title: always written in the letters of the other one.
func language(u):
	var y=g.screen.position.y+26
	var other="he" if L.on else "en"
	u.button("lang",Rect2(g.screen.end.x-190,y,164,54),"​עברית" if L.on else "English",func():
		g.speak_in(other)
		load_slots(),{"size":24,"icon":"loot/b18.webp"})
# ================================================================== the field
func at_screen(p:Vector2,high:=0.0)->Vector2:return g.glass.affine_inverse()*g.paper.project(p,high)
func hud(u):
	var w=g.world
	for a in w.people:
		var mk=g.marker(a.id)
		if mk!="":
			var p=at_screen(a.position,168+absf(sin(u.t*3))*9)
			var fresh=mk=="!"
			u.draw_circle(p+Vector2(2,4),20,Color(.2,.09,.2,.25))
			u.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,14),p+Vector2(8,14),p+Vector2(0,30)]),Color("#fffaf0"))
			u.draw_circle(p,20,Color("#fffaf0"))
			u.draw_circle(p,16,Color("#ee7f9f") if fresh else Color("#f4b73f") if mk=="?" else Color("#cdbfd6"))
			u.night=true
			u.say(mk,p+Vector2(0,1),25 if mk!="…" else 18,Color.WHITE,0,0,false)
			u.night=false
	for f in w.foes:
		if f.seen>0:u.say("!",at_screen(f.position,140+f.seen*20),52,Color("#ff6a6a"))
	if name!="":return
	if g.talk.size()>0:
		arrival(u,Vector2(720,58))             # somebody speaks at the bottom of the page already
		sign_a=0.0
		return
	pinned(u)
	way(u)
	u.lens(true)
	if g.touch_mode:
		touch_pad(u,w)
	elif not w.m.safe and w.m.biome!="room":
		u.slot("swing",Rect2(1334+g.extra.x,714+g.extra.y,80,80),"gear/%d_%d_5.webp"%[int(g.S.lead),int(g.S.party[g.S.lead].eq[5][0])],Color("#ff9f7a"),func():w.swing(),{"tip":["תקיפה בשדה","מקש X. מי שפוגעת קודם, פותחת את הקרב."]})
	if w.near and w.strike<0:
		var s=w.near.text
		var l=u.width(s,24)+150
		var r=Rect2(720-l*.5,(603 if g.touch_mode else 694)+g.extra.y,l,74 if g.touch_mode else 56)
		u.button("near",r,s,func():w.touch(w.near) if w.near else null,{"size":24,"sel":true})
		if not g.touch_mode:u.say("רווח",Vector2(720,762+g.extra.y),15,SOFT)
	places(u)
	u.lens(false)
	if flash>0:
		flash=0.0 if g.conf.reduce else maxf(0,flash-.035)
		u.draw_rect(g.screen,Color(1,1,1,flash*.7))
## Names of places never hang on the doors. Close to a way out its name comes up quietly at the foot of the page,
## and whoever has just arrived somewhere sees where, for a moment.
var sign_to=""
var sign_need=0
var sign_a=0.0
var sign_y=0.0
var sign_quiet=""              # the way one has just come through: it says nothing until she has walked away from it
func places(u):
	var w=g.world
	var best=null
	var least=1e9
	for s in w.spots:
		if not s.kind in ["door","exit","lair"]:continue
		var d=s.p.distance_to(w.here())
		var far=(280.0 if s.get("side","") in ["n","s","e","w"] else 215.0)+(45.0 if str(s.to)==sign_to and sign_a>0 else 0.0)
		if str(s.to)==sign_quiet:
			if d>far+40:sign_quiet=""
			continue
		if d<far and d<least:
			least=d
			best=s
	var dt=minf(u.get_process_delta_time(),.05)
	var rest=(560.0 if g.touch_mode else 650.0) if w.near and w.strike<0 else 636.0 if g.touch_mode else 738.0       # above whatever can be pressed there
	sign_y=rest if sign_y==0 or g.conf.reduce else lerpf(sign_y,rest,1.0-exp(-dt*12.0))
	var show=best!=null and g.banner[1]<=0 and not g.busy
	if show and str(best.to)!=sign_to and sign_a>0:show=false              # one name leaves before the next one comes
	elif show:
		sign_to=str(best.to)
		sign_need=int(best.get("need",0))
	sign_a=move_toward(sign_a,1.0 if show else 0.0,dt*(3.2 if show else 4.2))
	var at=Vector2(720,sign_y+g.extra.y)
	if sign_a>0:
		var k=sign_a*sign_a*(3-2*sign_a)
		var lock=sign_need>int(g.S.seals)
		var n=JSON_name(sign_to)
		var l=minf(u.width(n,21),440)+48+(62 if lock else 0)
		var y=at.y+(1-k)*10
		u.sheet(Rect2(at.x-l*.5,y-20,l,40),Color("#fffaf0",.94*k),5,4)
		u.say(n,Vector2(at.x+(31 if lock else 0),y),21,Color(GOLD if not lock else SOFT,k),0,440,false)
		if lock:
			u.star(Vector2(at.x-l*.5+46,y),10,Color("#ffd65c",k))
			u.say(str(sign_need),Vector2(at.x-l*.5+24,y),19,Color(GOLD,k),0,0,false)
	arrival(u,at)
func arrival(u,at:Vector2):
	if g.banner[1]<=0 or g.busy:return
	var a=minf(clampf((3.2-g.banner[1])/.55,0,1),clampf(g.banner[1]/.8,0,1))
	a=a*a*(3-2*a)
	var l=u.width(g.banner[0],31)+96
	var y=at.y+(1-a)*8
	u.strip(Rect2(at.x-l*.5,y-27,l,54),Color("#8a78d8",.95*a))    # pink is for what can be pressed
	u.night=true
	u.say(g.banner[0],Vector2(at.x,y),31,Color(1,1,1,a),0,0,false)
	u.night=false
## The pieces pinned round the page change slowly. They are painted a few times a second on a
## sheet of their own, and that sheet is laid over the world every frame.
func pinned(u):
	var b=g.board
	var v=g.board_view
	if b.zones.is_empty() or Engine.get_process_frames()%5==0 or b.over!=u.over:
		b.over=u.over
		b.t=u.t
		var full=Vector2i(g.get_viewport().get_screen_transform().get_scale().abs()*g.view_size)
		if v.size!=full and full.x>8:v.size=full
		b.transform=Transform2D(0,Vector2.ONE*(float(v.size.x)/g.view_size.x),0,Vector2.ZERO)*g.glass
		v.oversampling_override=b.transform.x.x*g.hud
		b.queue_redraw()
		v.render_target_update_mode=SubViewport.UPDATE_ONCE
	u.draw_texture_rect(v.get_texture(),g.screen,false)
	u.zones.append_array(b.zones)
	if b.tip:u.tip=b.tip
	u.lens(true)                       # the little map moves with every step, so it is painted every frame
	minimap(u)
	u.lens(false)
func board_of(u):
	var w=g.world
	if w.dolls.is_empty():return
	party(u)
	goal(u)
	var b=[["menu","res://art/ui/gear.png","תפריט","Esc"],["journal","loot/c20.webp","יומן","J"],["map","loot/b18.webp","מפה","M"],["tree","skill/%d_11.webp"%int(g.S.lead),"עץ כוחות","K"],["hero","gear/%d_%d_1.webp"%[int(g.S.lead),maxi(0,int(g.S.party[g.S.lead].eq[1][0]))],"ציוד","C"],["bag","loot/b21.webp","תיק","I"]]
	for i in b.size():
		var r=Rect2(412+i*101,696+g.extra.y,86,86) if g.touch_mode else Rect2(26+i*76-g.extra.x,726+g.extra.y,66,66)
		var q=b[i]
		u.slot("m"+q[0],r,q[1],GOLD,func():open(q[0]),{"tip":[q[2],"קיצור במקלדת: "+q[3]]})
		if q[0]=="tree" and g.joined().any(func(i):return int(g.S.party[i].pts)>0):badge(u,r)
		if q[0]=="bag" and g.S.fresh.size()>0:badge(u,r)
func touch_pad(u,w):
	var center=g.stick_from if g.stick_id>=0 else Vector2(174,640)+g.left_pad
	var thumb=center+g.stick*74.0
	var color=Color("#a3e6ff") if g.stick.length()>.58 else GOLD
	u.draw_circle(center,102,Color(.035,.05,.16,.54))
	u.draw_arc(center,100,0,TAU,64,Color(color,.82),3,true)
	for i in 8:
		var v=Vector2.from_angle(i*PI*.25)
		u.draw_line(center+v*77,center+v*90,Color(color,.84),4,true)
	u.draw_circle(thumb,44,Color(.14,.23,.49,.95))
	u.draw_arc(thumb,44,0,TAU,48,color,4,true)
	u.star(thumb,21,color)
	u.button("jump",Rect2(1180+g.extra.x,682+g.extra.y,211,88),"קפיצה",func():w.jump(),{"size":27,"snd":""})
	if not w.m.safe:
		var i=int(g.S.lead)
		u.button("swing",Rect2(1110+g.extra.x,560+g.extra.y,245,96),"פעולה",func():w.swing(),{"icon":DB.gear_icon(i,5,int(g.S.party[i].eq[5][0])),"size":26,"snd":""})

func badge(u,r:Rect2):
	u.draw_circle(Vector2(r.end.x-6,r.position.y+6),9,Color("#ff5f7d"))
	u.draw_arc(Vector2(r.end.x-6,r.position.y+6),9,0,TAU,20,Color.WHITE,2,true)
var names={}
func JSON_name(id:String)->String:
	if not names.has(id):names[id]=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json"%id)).name
	return names[id]
func party(u):
	var crew=g.team()
	for at in crew.size():
		var i=crew[at]
		var h=g.S.party[i]
		var s=g.stats(i)
		var y=58+at*88-g.extra.y
		var on=i==int(g.S.lead)
		u.card(Rect2(1146+g.extra.x,y-34,222,68),Color(.04,.06,.2,.74),Color("#d9b46c") if on else Color("#5c5a78"),2 if on else 1,16)
		u.say(DB.SIS[i],Vector2(1318+g.extra.x,y-18),18,GOLD if on else PALE,1)
		u.say("דרגה %d"%int(h.lv),Vector2(1164+g.extra.x,y-18),15,SOFT,-1)
		u.bar(Rect2(1164+g.extra.x,y-5,154,13),h.hp/s.hp,Color("#f0566c"),"%d / %d"%[int(h.hp),int(s.hp)])
		u.bar(Rect2(1164+g.extra.x,y+15,154,11),h.mp/s.mp,Color("#4d9cf0"),"%d / %d"%[int(h.mp),int(s.mp)])
		u.face(i,Vector2(1378+g.extra.x,y),36,on)
		u.zone("p%d"%i,Rect2(1146+g.extra.x,y-38,270,76),func():g.swap(i) if i!=int(g.S.lead) else open("hero"))
func minimap(u):
	var c=Vector2(112,114)-g.extra
	var rad=80.0
	var w=g.world
	var tex=K.pic("map/%s.webp"%w.id)
	var size=Vector2(w.m.w,w.m.h)
	var span=1500.0 if w.m.biome!="room" else 1440.0
	var mid=w.here() if w.m.biome!="room" else size*.5
	var box=u.square(c,rad*2.0)
	u.sheet(box.grow(8),u.CREAM,4,7)
	u.draw_rect(box,Color("#e9dabb"))
	var want=Rect2(mid-Vector2(span,span)*.5,Vector2(span,span))
	var have=want.intersection(Rect2(Vector2.ZERO,size))
	if have.has_area():
		var k=tex.get_size()/size
		u.draw_texture_rect_region(tex,Rect2(box.position+(have.position-want.position)/span*box.size,have.size/span*box.size),Rect2(have.position*k,have.size*k))
	for q in [1,2]:                                   # the folds
		u.draw_rect(Rect2(box.position+Vector2(box.size.x*q/3.0,0),Vector2(2,box.size.y)),Color(1,1,1,.22))
		u.draw_rect(Rect2(box.position+Vector2(0,box.size.y*q/3.0),Vector2(box.size.x,2)),Color(.3,.15,.2,.13))
	u.tape(box.position+Vector2(6,2),52,-.7,Color("#f08fb4"),17)
	u.tape(Vector2(box.end.x-6,box.position.y+2),52,.7,Color("#7fb2e6"),17)
	var dot=func(p:Vector2,r:float,col:Color):
		var q=(p-mid)/(span*.5)*rad
		if absf(q.x)<rad-4 and absf(q.y)<rad-4:
			u.draw_circle(c+q,r+1.8,Color("#fffaf0"))
			u.draw_circle(c+q,r,col)
	for s in w.spots:
		match s.kind:
			"exit","door","lair":dot.call(s.p,4,Color("#ffffff"))
			"chime","return":dot.call(s.p,5.2,Chimes.SEA)
			"portal":dot.call(s.p,4.5,Color("#c58bff"))
			"shrine":dot.call(s.p,4.5,Color("#6fd0ff"))
			"npc":dot.call(s.p,3.6,Color("#ffd65c") if g.marker(s.i) in ["!","?"] else Color("#8fe07a"))
			"chest":if w.reveal>0 or s.p.distance_to(w.here())<520:dot.call(s.p,3.8,Color("#ffb54a"))
	if w.lanterns and w.lanterns.active:
		for i in w.lanterns.positions.size():
			if str(i) not in g.S.lights:
				var v=w.lanterns.positions[i]-mid
				dot.call(mid+v.limit_length(span*.44),5.4,Color("#fff590"))
		u.card(Rect2(22-g.extra.x,309-g.extra.y,182,38),Color(.04,.06,.2,.82),GOLD,1,18)
		u.say("גחליליות   %d / 5"%g.S.lights.size(),Vector2(113-g.extra.x,328-g.extra.y),19,GOLD)
	for f in w.foes:if f.position.distance_to(w.here())<620:dot.call(f.position,3,Color("#ff6a6a"))
	if w.boss and not w.flag("boss"):dot.call(w.boss.position,6,Color("#ff4fa0"))
	var a=Vector2.from_angle(PI*.5-w.lead().dir*PI*.25) if w.dolls.size()>0 else Vector2.DOWN
	u.draw_colored_polygon(PackedVector2Array([c+(w.here()-mid)/(span*.5)*rad+a*10,c+(w.here()-mid)/(span*.5)*rad+a.rotated(2.5)*8,c+(w.here()-mid)/(span*.5)*rad+a.rotated(-2.5)*8]),Color.WHITE)
	u.zone("mini",u.square(c,rad*2),func():open("map"))
	u.card(Rect2(26-g.extra.x,220-g.extra.y,172,36),Color(.04,.06,.2,.78),Color("#b8935a"),1,18)
	u.coins(Vector2(184-g.extra.x,238-g.extra.y),int(g.S.coins),21)
	var weather=g.sky.status()
	if weather!="":
		u.card(Rect2(22-g.extra.x,264-g.extra.y,182,38),Color(.04,.06,.2,.77),Color("#819fc7"),1,18)
		u.say(weather,Vector2(113-g.extra.x,283-g.extra.y),19,PALE,0,158)
## The way: a small golden arrow at the leader's feet that points where the story goes next —
## to a friend waiting for what was asked, to a lost cat, or on to the next star seal.
var links={}
var homes={}
func learn_ways():
	if not links.is_empty():return
	for id in DB.REGION+DB.DEN.keys()+["village","home","bakery","smithy","observatory","inn","potions","market","hall","bedroom"]+DB.REGION.map(func(r):return "lair_"+r):
		var m=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json"%id))
		if not m is Dictionary:continue
		var l=[]
		for d in m.doors:l.append([d.to,Vector2(d.at[0],d.at[1]),0])
		for e in m.exits:l.append([e.to,Vector2(e.at[0],e.at[1]),int(e.get("need",0))])
		if m.lair:l.append(["lair_"+id,Vector2(m.lair[0],m.lair[1]+14),0])
		for d in DB.DEN:if DB.DEN[d][2]==id:l.append([d,Vector2(DB.DEN[d][3][0],DB.DEN[d][3][1]+16),0])
		links[id]=l
		for n in m.npcs:homes[int(n[0])]=[id,Vector2(n[1],n[2])]
func way_goal()->Array:
	learn_ways()
	var tale=Tales.target(g)
	if not tale.is_empty() or Tales.opening(g)>0:return tale
	if g.S.map=="bedroom" and int(g.S.seals)>=9:return ["bedroom",Vector2(760,720)]
	if g.S.track_song and Chimes.ready(g):
		var chime=Chimes.target(g.world)
		if not chime.is_empty():return chime
	if g.S.map==Trail.region(g):              # inside the running chapter the arrow follows the goal on screen
		var chapter=Trail.target(g)
		if not chapter.is_empty():return chapter
	for k in g.S.quests:
		if int(g.S.quests[k])>=0 and g.quest_ready(k) and homes.has(int(DB.QUEST[k][0])):return homes[int(DB.QUEST[k][0])]
	if int(g.S.quests.get("cat",-1))==0:
		return ["grove",g.world.cat.position if g.S.map=="grove" and g.world.cat else Vector2(2050,1560)]
	var s=int(g.S.seals)
	if s>=9:return ["bedroom",null] if g.S.flags.get("end",0)==0 else []
	var next_=Trail.target(g)
	if not next_.is_empty():return next_
	var r=DB.REGION[s]
	if g.S.map=="lair_"+r:
		if not g.world.flag("gate"):
			var nearest=null
			for q in g.world.spots:
				if q.kind=="lever" and (nearest==null or q.p.distance_to(g.world.here())<nearest.distance_to(g.world.here())):nearest=q.p
			if nearest!=null:return [g.S.map,nearest]
		return [g.S.map,g.world.boss.position] if g.world.boss and not g.world.flag("boss") else []
	return ["lair_"+r,null]
func way_step(from:String,to:String):
	if not links.has(from):return null
	var seen={from:true}
	var q=[]
	for l in links[from]:
		if l[2]<=int(g.S.seals) and not seen.has(l[0]) and not (DB.DEN.has(l[0]) and not Tales.den_open(g,l[0])):
			seen[l[0]]=true
			q.append([l[0],l[1]])
	while q.size()>0:
		var c=q.pop_front()
		if c[0]==to:return c[1]
		for l in links.get(c[0],[]):
			if l[2]<=int(g.S.seals) and not seen.has(l[0]) and not (DB.DEN.has(l[0]) and not Tales.den_open(g,l[0])):
				seen[l[0]]=true
				q.append([l[0],c[1]])
	return null
var route_map=null
var route_target=Vector2.ZERO
var route_start=Vector2.ZERO
var route_points=[]
var route_tick=-1.0
func direction_point(w,p:Vector2,t:float)->Vector2:
	var here=w.here()
	if route_map!=w.grid or p.distance_to(route_target)>40 or (t>route_tick and route_start.distance_to(here)>45):
		route_map=w.grid
		route_target=p
		route_start=here
		route_tick=t+.24
		route_points=w.route(here,p)
	while not route_points.is_empty() and route_points[0].distance_to(here)<42:route_points.pop_front()
	if not route_points.is_empty():return route_points[0]
	return p
func way(u):
	var w=g.world
	if w.dolls.is_empty():return
	var aim=way_goal()
	if aim.is_empty():return
	var p=aim[1] if aim[0]==g.S.map else way_step(g.S.map,aim[0])
	if p==null:return
	var me=w.here()
	if me.distance_to(p)<(74 if g.S.track_song or w.id=="bedroom" or w.id.begins_with("lair_") else 150):return
	var marker=direction_point(w,p,u.t)
	var a=(marker-me).angle()
	var tracking=g.S.track_song and Chimes.ready(g)
	var hue=Chimes.SEA if tracking else Color("#ffdb6b")
	var c=at_screen(me+Vector2(0,-6))
	var calm=clampf(w.still-.6,0,1)
	var al=.55+.45*calm
	var f=Vector2.from_angle(a)
	var side=Vector2.from_angle(a+PI*.5)
	var o=c+f*(64.0+5*sin(u.t*3.0))
	var k=1.35
	var outer=PackedVector2Array([o+f*30*k,o+side*20*k-f*6*k,o-f*1*k,o-side*20*k-f*6*k])
	var low=PackedVector2Array()
	for q in outer:low.append(q+Vector2(2,5))
	u.draw_colored_polygon(low,Color(.2,.09,.2,.28*al))
	u.draw_colored_polygon(outer,Color(1,.976,.918,al))
	var inner=PackedVector2Array([o+f*25*k,o+side*15*k-f*3*k,o+f*3*k,o-side*15*k-f*3*k])
	u.draw_colored_polygon(inner,Color(hue,al))
	u.draw_polyline(PackedVector2Array([o+side*15*k-f*3*k,o+f*25*k]),Color(1,.97,.8,al*.8),2.0,true)
func objective()->String:
	if Tales.opening(g)>0:return Tales.open_goal(g)
	if Tales.Castle.active(g):return Tales.Castle.goal(g)
	var key=Tales.followed(g)
	for k in Tales.running(g):if Tales.TALES[k].get("den","")==g.S.map:key=k
	if key!="":return Tales.hint(g,key) if Tales.state(g,key)==1 else "%s: מישהו מחכה ב%s"%[Tales.TALES[key].name,DB.REGION_NAME[Tales.TALES[key].region]]
	if g.S.map=="bedroom" and int(g.S.seals)>=9:return "גשו לאור שבקצה השטיח כדי לחזור לכפר"
	if g.S.track_song and Chimes.ready(g):return Chimes.hint(g)
	if g.S.map.begins_with("lair_") and not g.world.flag("gate") and g.world.spots.any(func(s):return s.kind=="lever"):
		return "משכו בשתי הידיות כדי לפתוח את שער המאורה"
	return Trail.hint(g) if int(g.S.seals)<9 else DB.GOAL[9]

func goal(u):
	var r=Rect2(214-g.extra.x,30-g.extra.y,330,92)
	u.mirror(r.get_center().x)
	u.card(r,Color(.04,.06,.2,.7),Color("#6d6488"),1,14)
	var tale=Tales.followed(g)
	u.say("אביה לבד בדרך" if Tales.opening(g)>0 else Tales.TALES[tale].name if tale!="" else "פעמון הבוקר" if g.S.track_song and Chimes.ready(g) else "המסע הגדול",Vector2(r.end.x-16,r.position.y+18),17,GOLD,1,146)
	u.stars(Vector2(r.position.x+152,r.position.y+18),int(g.S.seals),11)
	u.lines(objective(),Vector2(r.end.x-16,r.position.y+44),16,300,PALE,1,1.4,2)
	u.zone("goal",r,func():
		open("journal")
		if tale!="":go(5)
		elif g.S.track_song:go(3))
	var y=r.end.y+8
	var n=0
	for k in g.S.quests:
		if int(g.S.quests[k])<0 or n>=2:continue
		var q=DB.QUEST[k]
		var ok=g.quest_ready(k)
		u.card(Rect2(r.position.x,y,330,32),Color(.04,.06,.2,.6),Color("#8fe07a") if ok else Color("#4c4a6a"),1,12)
		u.say(q[1],Vector2(r.end.x-16,y+16),16,PALE,1,200)
		u.say("לחזור אל "+DB.NPC[q[0]][0].split(" ")[0] if ok else "%d / %d"%[g.quest_have(k),q[5]],Vector2(r.position.x+14,y+16),15,GOOD if ok else SOFT,-1)
		y+=38
		n+=1
	u.unmirror()
# ================================================================== talking
func talking(u):
	u.mirror()
	speech(u)
	u.unmirror()
func speech(u):
	var row=g.talk[g.talk_at]
	var sp=row[0]
	var e=1-pow(1-clampf(g.talk_t*5,0,1),3)
	u.draw_rect(g.screen,Color(.02,.02,.1,.28))
	for i in 10:u.draw_rect(Rect2(g.screen.position.x,g.screen.end.y-(i+1)*38,g.screen.size.x,38),Color(.02,.02,.1,.5*(1-i/10.0)))
	var r=Rect2(110,584,1220,196)
	var known_=sp.is_valid_int()
	var sis=known_ and int(sp)<3
	var mid=1150.0 if sis else 290.0
	if known_:
		if sis:
			var others=g.team().filter(func(k):return k!=int(sp)).slice(0,2)
			for k in others.size():bust(u,others[k],Vector2(1010 if k==0 else 1290,640),.82,7 if k==0 else 0,Color(.42,.45,.62))
		if sis:bust(u,int(sp),Vector2(mid,652-8*(1-e)),1.12,0)
		else:guest(u,int(sp),Vector2(mid,652+sin(u.t*1.6)*1.5-8*(1-e)),430)
	else:
		var tex=K.pic(DB.portrait(sp))
		if tex:
			var s=minf(400.0/tex.get_height(),430.0/tex.get_width())*(.96+.04*e)
			var bob=sin(u.t*2)*5 if sp in ["lily","dudido"] else sin(u.t*1.6)*1.5
			if sp=="lily":u.halo(Vector2(mid,430),560,Color("#ffd873"))
			u.pic(DB.portrait(sp),Rect2(mid-tex.get_width()*s*.5,620-tex.get_height()*s+bob,tex.get_width()*s,tex.get_height()*s),Color.WHITE,sp.begins_with("boss"))
	u.card(r.grow(-5),Color(.03,.045,.15,.95),Color.TRANSPARENT,0,24,Color(0,0,.06,.6),20)
	u.speech(r,sis)
	var nm=DB.speaker(sp)
	var nw=maxf(170,u.width(nm,25)+90)
	u.strip(Rect2(r.end.x-70-nw if sis else r.position.x+70,r.position.y-27,nw,50),[Color("#6d9fdc"),Color("#ee7f9f"),Color("#7fb868"),Color("#6f86d6"),Color("#ec7a45"),Color("#5fb2d8"),Color("#46ad97")][int(sp)] if known_ and int(sp)<7 else Color(DB.More.WASHI[int(sp)-7]).darkened(.08) if known_ else Color("#a886c9") if sp in ["shade","nila"] else Color("#e59a4e"))
	u.night=true
	u.say(nm,Vector2(r.end.x-70-nw*.5 if sis else r.position.x+70+nw*.5,r.position.y-2),25,Color.WHITE,0,0,false)
	u.night=false
	var shown=row[1].substr(0,int(g.talk_t*42))
	var rows=u.rows_of(row[1],28,1060)
	var left=shown.length()
	var y=r.position.y+62+(22 if rows.size()==1 else 0)
	for q in rows:
		if left<=0:break
		u.say(q.substr(0,left),Vector2(r.end.x-78,y),28,PALE,1)
		left-=q.length()+1
		y+=42
	if shown.length()>=row[1].length():u.star(Vector2(r.position.x+64,r.end.y-38+sin(u.t*5)*4),12,GOLD)
	u.zone("talk",g.screen,func():g.next_line(),"")
## Use the exact equipment and pose renderer from the world, even with mixed sets.
## Someone of the company as they stand in a conversation: the sisters from the waist up.
## Somebody met on the way, as a cut-out standing at `foot`.
func guest(u,i:int,foot:Vector2,tall:float,tint:=Color.WHITE):
	var path="npc/shade.webp" if i==12 else "friend/%d_0.webp"%i
	if i==12:tall*=.62
	var r=Rect2(foot-Vector2(tall*.5,tall*.985),Vector2(tall,tall))
	u.pic(path,Rect2(r.position+Vector2(3,6),r.size),Color(.2,.09,.2,.28*tint.a))
	u.pic(path,r,tint)
func bust(u,i:int,foot:Vector2,s:float,dir:=0,tint:=Color.WHITE):
	var line=g.talk[g.talk_at]
	var busy=line[0]==str(i) and g.talk_t*42<line[1].length()
	var joy=busy and "!" in line[1]
	var at=foot+Vector2(0,146 if i<2 else 118)*s+Vector2(0,-absf(sin(u.t*5))*10 if joy else 0.0)
	u.painted(i,at,s*2.5,dir,tint,joy,sin(u.t*6)*.022 if busy else 0.0,.8)
func hd(u,i:int,foot:Vector2,s:float,dir:=0,tint:=Color.WHITE):
	u.model(i,foot,s*2.05,dir,tint)
# ================================================================== small notes
func notes(u):
	u.mirror()
	slips(u)
	u.unmirror()
func slips(u):
	var compact=name in ["hero","sisters","tree","shop","ask","bag"]
	var y=754.0 if compact else 170.0 if g.mode=="field" else 120.0
	var pull=1.0-exp(-minf(u.get_process_delta_time(),.05)*14.0)
	for q in (g.toasts.slice(-1) if compact else g.toasts):
		var a=minf(1,q[1]*2)*minf(1,(3.4-q[1])*5)
		var w=u.width(q[0],21)+(96 if q[2]!="" else 60)
		w=minf(w,980)
		if q.size()<4:q.append(y+14.0)       # a new slip slides in, and the others make room
		q[3]=y if compact or g.conf.reduce else lerpf(q[3],y,pull)
		var r=Rect2(720-w*.5,q[3],w,50)
		u.card(r,Color(.04,.06,.2,.93*a),Color(GOLD,a),2,25,Color(0,0,0,.4*a),8)
		if q[2]!="":
			u.pic(q[2],u.square(Vector2(r.end.x-34,r.get_center().y),42),Color(1,1,1,a))
			u.say(q[0],Vector2(r.end.x-64,r.get_center().y),21,Color(PALE,a),1,w-90)
		else:u.say(q[0],r.get_center(),21,Color(PALE,a),0,w-40)
		y+=58
func found(u):
	u.mirror()
	treasure(u)
	u.unmirror()
func treasure(u):
	var p=g.popup
	var e=1-pow(1-clampf((u.t-p[2])*3.4,0,1),3)
	u.draw_rect(g.screen,Color(.02,.02,.1,.62*e))
	var n=p[1].size()
	var w=clampf(n*150+140,460,1180)
	var c=Vector2(720,390)
	for i in 14:
		var a=u.t*.16+i*TAU/14
		u.draw_colored_polygon(PackedVector2Array([c,c+Vector2.from_angle(a-.07)*640,c+Vector2.from_angle(a+.07)*640]),Color(1,.84,.45,.09*e))
	var r=Rect2(720-w*.5,390-150*e,w,300*e)
	u.window(r,"",e)
	if e<.8:return
	u.nine("pill",Rect2(720-210,212,420,62))
	u.say(p[0],Vector2(720,243),28,GOLD,0,350)
	for i in n:
		var q=p[1][i]
		var x=720+(n-1)*75-i*150
		var d=clampf((u.t-p[2]-.25-i*.12)*5,0,1)
		if d<=0:continue
		var s=104*(1.25-.25*d)
		u.halo(Vector2(x,362),230,Color(q[2],d))
		u.slot("",u.square(Vector2(x,362),s),q[0],q[2],Callable(),{"n":int(q[3])})
		var rows=u.rows_of(q[1],18,140)
		for k in rows.size():u.say(rows[k],Vector2(x,442+k*24),18,Color(PALE,d))
	if p.size()>4:
		var owner=int(g.S.gear[p[4]][0])
		u.button("inspect_drop",FOUND_GEAR,"להשוות עם הציוד של "+DB.SIS[owner],func():g.inspect_found(),{"size":21,"sel":true})
		u.say("לחיצה בחוץ להמשך" if g.touch_mode else "C להשוואה  ·  Enter להמשך",Vector2(720,650),18,PALE)
	else:u.say("לחצו להמשך",Vector2(720,574),19,Color(SOFT,.6+.4*sin(u.t*4)))
	u.zone("pop",g.screen,func():g.close_popup(),"")
# ================================================================== windows
func paint(u):
	if name=="":return
	var e=1-pow(1-clampf((u.t-since)*5,0,1),3)
	u.draw_rect(g.screen,Color(.02,.02,.1,.6*e))
	u.zone("veil",g.screen,Callable(),"")
	if e<.35:return
	if not name in ["map","travel"]:u.mirror()      # a map keeps its east and its west
	match name:
		"ask":asking(u)
		"bag":bag(u)
		"hero":hero(u)
		"sisters":sisters(u)
		"tree":tree(u)
		"map":atlas(u,false)
		"travel":atlas(u,true)
		"journal":journal(u)
		"board":board(u)
		"shop":shop(u)
		"hall":hall(u)
		"words":words(u)
		"menu":menu(u)
		"controls":controls(u)
		"slots":slots(u)
		"transfer":transfer(u)
		"finale":finale(u)
		"camp":camp(u)
		"tower":tower(u)
		"drawing":drawing(u)
		"string":string(u)
		"chain":chain(u)
		"pals":pals(u)
	u.unmirror()
	if not name in ["ask","finale","drawing","string","chain",""]:cross(u)
func cross(u,p:=Vector2(1376,60)):
	var h=u.hot("close")
	u.draw_circle(p+Vector2(2,4),25,Color(.2,.09,.2,.22))
	u.draw_circle(p,26 if h else 24,Color("#ee7f9f"))
	for a in [PI*.25,PI*.75]:u.draw_line(p-Vector2.from_angle(a)*9,p+Vector2.from_angle(a)*9,Color.WHITE,4.5,true)
	u.zone("close",u.square(p,64),func():close())
func asking(u):
	var rows=u.rows_of(question[0],25,560)
	var h=170+rows.size()*38
	var r=Rect2(390,405-h*.5,660,h)
	u.window(r)
	for i in rows.size():u.say(rows[i],Vector2(720,r.position.y+58+i*38),25)
	var n=question[1].size()
	for i in n:
		var a=question[1][i]
		u.button("a%d"%i,Rect2(720+(n*.5-i-1)*250+8,r.end.y-92,234,58),a[0],func():
			close()
			if a[1].is_valid():a[1].call(),{"size":23})
func tabs(u,rows:Array,x:float,y:float,w:=170.0):
	var size=20
	for r in rows:size=mini(size,u.even(r,20,w-44))
	for i in rows.size():u.button("tab%d"%i,Rect2(x-(i+1)*(w+6),y,w,48),rows[i],func():go(i),{"sel":tab==i,"size":size})
## Everyone who has joined, as bookmarks along the edge of the page.
func faces(u,x:=1380.0,y:=150.0):
	var all=g.joined()
	if all.size()<2:return
	var step=minf(78.0,(716.0-y)/(all.size()-1))            # thirteen of them stand closer together
	for k in all.size():
		var i=all[k]
		var p=Vector2(x+(18 if i!=who else 10),y+k*step)
		u.face(i,p,minf(26,step*.44),i==who)
		u.zone("f%d"%i,Rect2(p-Vector2(37,minf(74,step)*.5),Vector2(74,minf(74,step))),func():
			who=i
			pick=-1
			scroll=0)
func scroller(u,r:Rect2,rows:int,seen:int):
	scroll_max=maxi(0,rows-seen)
	scroll=clampi(scroll,0,scroll_max)
	if scroll_max==0:return
	u.card(r,Color("#0a1136"),Color("#5c5a78"),1,6)
	var h=maxf(34,r.size.y*seen/float(rows))
	var y=r.position.y+(r.size.y-h)*scroll/float(scroll_max)
	u.card(Rect2(r.position.x+2,y,r.size.x-4,h),GOLD,Color.TRANSPARENT,0,5)
	u.zone("scroll",r.grow(8),func():
		drag=func(p):scroll=clampi(int(roundf((p.y-r.position.y-h*.5)/maxf(1,r.size.y-h)*scroll_max)),0,scroll_max)
		drag.call(u.mouse),"")
func grid(u,list:Array,box:Rect2,colsn:int,size:float,gap:=10.0):
	var seen=int((box.size.y+gap)/(size+gap))
	var rows=ceili(list.size()/float(colsn))
	scroller(u,Rect2(box.position.x-22,box.position.y,12,box.size.y),rows,seen)
	for k in seen*colsn:
		var i=k+scroll*colsn
		var r=Rect2(box.end.x-(k%colsn+1)*(size+gap)+gap,box.position.y+(k/colsn)*(size+gap),size,size)
		if i<list.size():
			var q=list[i]
			u.slot("g%d"%i,r,q.icon,q.tint,func():
				pick=i
				count=1,{"sel":pick==i,"n":q.get("n",1),"up":q.get("up",0),"tip":[q.name,q.get("sub",""),q.tint],"new":q.get("id","") in g.S.fresh})
		else:u.card(r,Color(.06,.09,.25,.55),Color("#3c4270"),1,12)
func goods(filter:int)->Array:
	var out=[]
	if filter in [0,3]:
		for i in g.S.gear.size():
			var q=g.S.gear[i]
			var t=DB.tier_of(int(q[1]))
			out.append({"k":"gear","at":i,"who":int(q[0]),"slot":int(q[2]),"set":int(q[1]),"up":int(q[3]),"icon":DB.gear_icon(int(q[0]),int(q[2]),int(q[1])),"tint":Color(DB.RARITY[t]),"name":DB.gear_name(int(q[0]),int(q[2]),int(q[1])),"sub":"%s, ל%s\n%s"%[DB.RARITY_NAME[t],DB.SIS[int(q[0])],stat_line(DB.gear_stats(int(q[2]),int(q[1]),int(q[3])))],"price":int(DB.gear_price(int(q[2]),int(q[1]),int(q[3]))*.4)})
	for id in DB.ITEM:
		if int(g.S.bag.get(id,0))<1:continue
		var d=DB.ITEM[id]
		var f=1 if d[2] in ["use","field","key"] else 2 if d[2]=="mat" else 3
		if filter==0 or filter==f:out.append({"k":"item","id":id,"n":int(g.S.bag[id]),"icon":DB.item_icon(id),"tint":DB.item_tint(id),"name":d[0],"sub":d[1],"price":DB.sell_price(id)})
	return out
func stat_line(d:Dictionary)->String:
	var out=[]
	for k in d:if DB.STAT_NAME.has(k) and d[k]!=0:out.append("%s +%s"%[DB.STAT_NAME[k],"%d%%"%roundi(d[k]*100) if k=="crit" else str(int(d[k]))])
	return ", ".join(out)
func detail(u,r:Rect2,q,deep:=true)->float:
	u.card(r,Color(.04,.06,.2,.88),Color("#6d6488"),1,16)
	if q==null:return r.position.y
	var c=r.get_center().x
	u.halo(Vector2(c,r.position.y+84),206,Color(q.tint))
	u.slot("",u.square(Vector2(c,r.position.y+86),118),q.icon,q.tint,Callable(),{"up":q.get("up",0)})
	u.say(q.name,Vector2(c,r.position.y+170),26,q.tint,0,r.size.x-30)
	var y=r.position.y+206
	if q.k=="gear":
		u.say("%s, מתאים ל%s"%[DB.RARITY_NAME[DB.tier_of(q.set)],DB.SIS[q.who]],Vector2(c,y),18,Color(DB.TINT[q.who]))
		y=compare(u,Rect2(r.position.x+26,y+20,r.size.x-52,0),q)
	else:
		y=u.lines(DB.ITEM[q.id][1],Vector2(c,y),19,r.size.x-50,PALE,0)
		u.say(DB.KIND_NAME[DB.ITEM[q.id][2]],Vector2(c,y+2),16,SOFT)
		y+=26
	return y
func compare(u,r:Rect2,q)->float:
	var new=DB.gear_stats(q.slot,q.set,q.get("up",0))
	var e=g.S.party[q.who].eq[q.slot]
	var old=DB.gear_stats(q.slot,int(e[0]),int(e[1]))
	var y=r.position.y+14
	for k in new:
		var pc=k=="crit"
		var d=new[k]-old.get(k,0)
		u.say(DB.STAT_NAME[k],Vector2(r.end.x,y),19,Color(DB.STAT_TINT[k]),1)
		u.say("%d%%"%roundi(new[k]*100) if pc else str(int(new[k])),Vector2(r.get_center().x-6,y),19,PALE)
		if absf(d)>.0001:u.say(("▲ " if d>0 else "▼ ")+("%.1f%%"%absf(d*100) if pc else str(int(absf(d)))),Vector2(r.position.x,y),18,GOOD if d>0 else BAD,-1)
		else:u.say("שווה",Vector2(r.position.x,y),16,SOFT,-1)
		y+=28
	u.say("לעומת %s%s"%["בגדי יום־יום" if int(e[0])<0 else DB.SET_NAME[int(e[0])]," +%d"%int(e[1]) if int(e[1])>0 else ""],Vector2(r.get_center().x,y),16,SOFT)
	var before=g.stats(q.who)
	var after=g.stats(q.who,q)
	if before.set!=after.set:
		y+=26
		u.say("בונוס סט מ־%d%% ל־%d%%"%[before.set*5,after.set*5],Vector2(r.get_center().x,y),17,GOOD if after.set>before.set else BAD)
	return y+24
# ------------------------------------------------------------------ bag
func bag(u):
	u.window(Rect2(60,60,1320,700),"התיק המשותף")
	tabs(u,["הכול","שימוש","סחורה","ציוד"],1340,100,158)
	u.coins(Vector2(250,126),int(g.S.coins),28,Color("#ffe07a"),1)
	var list=goods(tab)
	if pick>=list.size():pick=list.size()-1
	if pick<0 and list.size()>0:pick=0
	grid(u,list,Rect2(530,172,800,560),8,91,10)
	if list.is_empty():u.say("עוד אין כאן כלום. תיבות, קרבות וחנויות ימלאו אותו.",Vector2(930,420),22,SOFT)
	var r=Rect2(96,172,384,560)
	var q=list[pick] if pick>=0 and pick<list.size() else null
	var y=detail(u,r,q)
	if q==null:return
	u.say("שווי מכירה: %d"%q.price,Vector2(r.get_center().x,r.end.y-24),16,SOFT)
	if q.k=="gear":
		u.button("wear",Rect2(r.position.x+42,r.end.y-112,300,60),"להלביש את "+DB.SIS[q.who],func():g.wear(q.who,q.at),{"size":22})
		return
	var kind=DB.ITEM[q.id][2]
	if kind in DB.ACC or kind=="use" and not DB.ITEM[q.id][4].has("party") and not DB.battle_only(q.id):
		u.say("למי?",Vector2(r.get_center().x,r.end.y-196),19,GOLD)
		var all=g.joined().filter(func(i):return DB.fits(q.id,i))
		var gap=108.0 if all.size()<4 else 54.0
		var rad=38.0 if all.size()<4 else 22.0
		for at in all.size():
			var i=all[at]
			var p=Vector2(r.get_center().x+((all.size()-1)*.5-at)*gap,r.end.y-134)
			u.face(i,p,rad,u.hot("to%d"%i),int(g.S.party[i].hp)<=0)
			if kind=="use":
				var s=g.stats(i)
				u.bar(Rect2(p.x-rad,p.y+rad+8,rad*2,8),g.S.party[i].hp/s.hp,Color("#f0566c"))
				u.bar(Rect2(p.x-rad,p.y+rad+20,rad*2,7),g.S.party[i].mp/s.mp,Color("#4d9cf0"))
			elif g.S.party[i].acc[kind]!="":u.pic(DB.item_icon(g.S.party[i].acc[kind]),u.square(p+Vector2(rad,rad)*.85,34 if rad>30 else 24))
			u.zone("to%d"%i,u.square(p,minf(90,gap)),func():
				if kind=="use":g.use_item(q.id,i)
				else:g.wear_acc(i,q.id),"")
	elif kind in ["use","field"] and not DB.battle_only(q.id):u.button("use",Rect2(r.position.x+62,r.end.y-112,260,60),"להשתמש",func():g.use_item(q.id,0),{"size":23,"snd":""})
	elif kind=="use":u.say("שימושי בתוך קרב",Vector2(r.get_center().x,r.end.y-84),18,SOFT)
# ------------------------------------------------------------------ the fire beside a shrine
var made_at=-9.0
func camp(u):
	u.window(Rect2(60,60,1320,700),"מדורה ליד המקדש")
	tabs(u,["לבשל","ליצור","לשבת ליד האש"],1340,100,186)
	if tab==2:
		fireside(u)
		return
	var book=Craft.COOK if tab==0 else Craft.MAKE
	var list=[]
	for r in book:
		var d=DB.ITEM[r[0]]
		var ok=Craft.open(r,g.S)
		list.append({"k":"item","id":r[0],"n":r[1],"r":r,"icon":DB.item_icon(r[0]),"tint":DB.item_tint(r[0]) if Craft.times(r,g.S)>0 else Color("#8d8aa4"),"name":d[0] if ok else "מתכון סגור","sub":d[1] if ok else "נפתח אחרי %d חותמות"%int(r[3])})
	pick=clampi(pick,0,list.size()-1)
	grid(u,list,Rect2(530,172,800,560),6,122,12)
	for k in list.size():                      # what cannot be made yet stays pale
		var row=k/6-scroll
		if row>=0 and row<4 and Craft.times(list[k].r,g.S)==0:u.draw_rect(Rect2(1330-(k%6+1)*134+12,172+row*134,122,122),Color(.96,.92,.84,.42))
	var q=list[pick]
	var r=Rect2(96,172,384,560)
	var ready_=Craft.open(q.r,g.S)
	var can=Craft.times(q.r,g.S)
	detail(u,r,q)
	if not ready_:
		u.say("המתכון ייפתח אחרי %d חותמות"%int(q.r[3]),Vector2(r.get_center().x,r.end.y-120),19,SOFT)
		return
	var y=r.end.y-238
	u.say("צריך",Vector2(r.end.x-28,y),18,GOLD,1)
	u.say("יש לכן: %d"%int(g.S.bag.get(q.id,0)),Vector2(r.position.x+28,y),16,SOFT,-1)
	var at=0
	var gap=minf(92,330.0/q.r[2].size())
	for k in q.r[2]:
		var need=int(q.r[2][k])
		var have=int(g.S.bag.get(k,0))
		var c=Vector2(r.get_center().x+((q.r[2].size()-1)*.5-at)*gap,y+58)
		u.slot("need%d"%at,u.square(c,66),DB.item_icon(k),DB.item_tint(k),Callable(),{"tip":[DB.ITEM[k][0],DB.ITEM[k][1]]})
		u.say("%d / %d"%[have,need],c+Vector2(0,48),17,GOOD if have>=need else BAD)
		at+=1
	count=clampi(count,1,maxi(1,can))
	if can>1:
		u.button("less",Rect2(r.position.x+300,r.end.y-74,54,58),"−",func():count=maxi(1,count-1),{"size":26})
		u.button("more",Rect2(r.position.x+30,r.end.y-74,54,58),"+",func():count=mini(can,count+1),{"size":26})
	u.button("make",Rect2(r.position.x+94,r.end.y-74,196,58),("לבשל" if tab==0 else "ליצור")+(" ×%d"%(count*int(q.r[1])) if count*int(q.r[1])>1 else ""),func():
		if not Craft.make(g,q.r,count):return
		made_at=u.t
		count=1
		g.sound("sfx_forge" if tab==1 else "sfx_heal")
		g.toast(q.name+(" מוכן בתיק"),q.icon),{"size":23,"sel":can>0,"on":can>0,"snd":""})
	var glow_=1.0-(u.t-made_at)*1.4
	if glow_>0:u.halo(Vector2(r.get_center().x,r.position.y+86),220+120*glow_,Color(1,.85,.45,glow_))
## Small talks. Each can be heard once everyone in it has joined; the first time brings them closer.
func fireside(u):
	var all=range(Craft.NIGHT.size())
	all.sort_custom(func(a,b):return [1,0,2].find(Craft.night(g,a))<[1,0,2].find(Craft.night(g,b)) if Craft.night(g,a)!=Craft.night(g,b) else a<b)
	all=all.filter(func(i):return Craft.night(g,i)==1)+all.filter(func(i):return Craft.night(g,i)==2)+all.filter(func(i):return Craft.night(g,i)==0)
	scroller(u,Rect2(94,170,12,552),ceili(all.size()/2.0),6)
	for k in 12:
		if k+scroll*2>=all.size():break
		var i=all[k+scroll*2]
		var q=Craft.NIGHT[i]
		var n=Craft.night(g,i)
		var r=Rect2(730-(k%2)*614,170+(k/2)*93,602,85)
		u.card(r,Color("#141d4e") if n==1 else Color(.05,.07,.2,.6),GOLD if n==1 else Color("#5c5a78"),2 if n==1 else 1,14)
		for f in q.who.size():u.face(int(q.who[f]),Vector2(r.end.x-42-f*50,r.get_center().y+2),21,false,n==0)
		var x=r.end.x-76-(q.who.size()-1)*50
		u.say(q.name if n>0 else "עוד לא",Vector2(x,r.position.y+28),21,GOLD if n==1 else SOFT,1,300)
		u.say("שיחה חדשה" if n==1 else "אפשר לשמוע שוב" if n==2 else ("אחרי %d חותמות"%int(q.need) if int(g.S.seals)<int(q.need) else "מחכים למי שעוד לא הצטרף"),Vector2(x,r.position.y+59),17,PALE if n==1 else SOFT,1,300)
		if n>0:u.button("night%d"%i,Rect2(r.position.x+14,r.position.y+18,112,50),"להקשיב",func():Craft.listen(g,i),{"size":18,"sel":n==1})
# ------------------------------------------------------------------ the tower of folds
func tower(u):
	u.window(Rect2(60,60,1320,700),"מגדל הקיפולים")
	var best=Tower.best(g)
	var all=Tower.limit(g)
	var rise=18.6*30/all
	var top=mini(all,best+1)
	var n=clampi(pick if pick>0 else top,1,top)
	u.say("הקומה הגבוהה שלכם: %d מתוך %d"%[best,all],Vector2(720,122),21,GOLD)
	for i in all:                         # the tower itself, a folded strip for each floor
		var f=i+1
		var w=250.0-i*4.2*30/all
		var y=728.0-i*rise
		var c=Vector2(1180,y)
		var hue=Color(["#ee7f9f","#7fb868","#f0b54a","#5fa8dc","#a886c9","#8fd0e8","#f08a4c","#8b93b8","#d9a7e0"][i%9])
		var fold=7.0*(1 if i%2==0 else -1)
		if f>top:hue=Color("#d8cdbb")
		u.draw_colored_polygon(PackedVector2Array([c+Vector2(-w*.5+fold,1.6-rise),c+Vector2(w*.5+fold,1.6-rise),c+Vector2(w*.5-fold,0),c+Vector2(-w*.5-fold,0)]),hue if f!=n else Color("#ffd65c"))
		u.draw_line(c+Vector2(-w*.5-fold,0),c+Vector2(w*.5-fold,0),Color(1,.98,.92,.9),2.0,true)
		if f%5==0:u.say(str(f),c+Vector2(-w*.5-26,-8),16,GOLD if f<=best else SOFT)
		if f<=top:u.zone("floor%d"%f,Rect2(c.x-w*.5,y-rise,w,rise),func():pick=f)
	var r=Rect2(96,166,890,560)
	u.card(r,Color("#141d4e"),Color("#6d6488"),1,16)
	var s=Tower.spec(n)
	u.button("floor_down",Rect2(r.end.x-90,r.position.y+18,64,52),"›",func():pick=maxi(1,n-1),{"size":28,"on":n>1})
	u.button("floor_up",Rect2(r.position.x+26,r.position.y+18,64,52),"‹",func():pick=mini(top,n+1),{"size":28,"on":n<top})
	u.say("קומה %d"%n,Vector2(r.get_center().x,r.position.y+34),34,GOLD)
	u.say(Tower.NAME[9] if n%10==0 else Tower.NAME[(n-1)%9],Vector2(r.get_center().x,r.position.y+72),20,SOFT)
	for i in s.foes.size():
		var boss=s.has("boss")
		var row=DB.BOSS[s.foes[i]] if boss else DB.FOE[s.foes[i]]
		var c=Vector2(r.get_center().x+((s.foes.size()-1)*.5-i)*200,r.position.y+196)
		var size=210.0 if boss else 176.0 if i==0 and s.has("elite") else 146.0
		u.pic("%s/%d.webp"%["boss" if boss else "foe",s.foes[i]],Rect2(c-Vector2(size,size)*.5,Vector2(size,size)))
		u.say(row[0],c+Vector2(0,112),19,PALE,0,190)
		u.say("רגיש ל"+DB.EL_NAME[row[1]],c+Vector2(0,138),16,Color(DB.EL_TINT[row[1]]))
	u.divider(Vector2(r.get_center().x,r.position.y+362),620)
	var prize=Tower.prize(n)
	u.say("הפרס כבר אצלכם" if n<=best else "פרס על הניצחון הראשון",Vector2(r.get_center().x,r.position.y+390),19,SOFT if n<=best else GOLD)
	var at=0
	for k in prize:
		var c=Vector2(r.get_center().x+((prize.size()-1)*.5-at)*108,r.position.y+440)
		u.slot("prize%d"%at,u.square(c,70),DB.item_icon(k),Color("#ffe07a") if k=="b6" else DB.item_tint(k),Callable(),{"n":prize[k],"tip":["מטבעות",""] if k=="b6" else [DB.ITEM[k][0],DB.ITEM[k][1]]})
		at+=1
	u.button("climb",Rect2(r.get_center().x-140,r.end.y-74,280,60),"לעלות לקומה",func():Tower.climb(g,n),{"size":25,"sel":true})
# ------------------------------------------------------------------ equipment
## The three sisters, each on a sheet of her own. Whoever is not found yet leaves an empty place.
func sisters(u):
	u.window(Rect2(60,60,1320,700),"שלוש אחיות")
	var all=g.joined()
	if not who in all:who=int(g.S.lead)
	for k in 3:
		var x=1130.0-k*410
		var i=k
		var r=Rect2(x-168,112,336,398)
		var turn=[-.012,.009,-.007][k]
		if not i in all:
			u.sheet(r,Color("#f3e6c8"),4,3,turn)
			for q in 46:u.draw_circle(Vector2(x,300)+Vector2.from_angle(TAU*q/46)*Vector2(98,128),2.6,Color("#d3b78c"))
			u.say("איפה %s?"%DB.SIS[i],Vector2(x,300),24,SOFT)
			continue
		var h=g.S.party[i]
		var c=Color(DB.TINT[i])
		var warm=u.warmth("place%d"%k,who==i)
		u.zone("place%d"%k,Rect2(x-176,100,352,520),func():who=i)
		if who==i:u.sheet(r.grow(8),GOLD,6,9,turn)
		u.sheet(r,Color(u.PAPER[i]).lerp(Color.WHITE,.25),4,7,turn)
		u.turned(r.get_center(),turn)
		for q in 2:                            # two torn hills behind the feet
			var hill=PackedVector2Array()
			for m in 13:hill.append(Vector2(-168+m*28,110+q*36+sin(m*.62+k*1.7+q*2.4)*12))
			u.draw_polyline(hill,Color("#fffaf0"),6,true)
			hill.append_array([Vector2(168,199),Vector2(-168,199)])
			u.draw_colored_polygon(hill,Color(u.PAPER[i]).lerp(c,.24+q*.2))
		u.rest()
		u.tape(Vector2(x,112),110,-.05+k*.04,Color(u.WASHI[i]))
		u.model(i,Vector2(x,482-warm*8),2.25,0,Color.WHITE)
		var lead=i==int(g.S.lead)
		var nw=maxf(180,u.width(DB.SIS[i],28)+(100 if lead else 64))
		u.strip(Rect2(x-nw*.5,494,nw,52),Color(u.PINK) if who==i else Color(u.NOTE))
		u.night=who==i
		u.say(DB.SIS[i],Vector2(x+(15 if lead else 0),520),28,Color.WHITE if who==i else GOLD,0,0,false)
		u.night=false
		if lead:u.star(Vector2(x-nw*.5+28,519),12,Color("#ffd65c"))
		u.say("%s  ·  דרגה %d"%[DB.JOB[i],int(h.lv)],Vector2(x,566),19,c,0,330)
		var st=g.stats(i)
		u.bar(Rect2(x-130,586,260,14),float(h.hp)/st.hp,Color("#ee6f86"),"%d / %d"%[int(h.hp),int(st.hp)])
		u.bar(Rect2(x-130,606,260,14),float(h.mp)/st.mp,Color("#5fa8e6"),"%d / %d"%[int(h.mp),int(st.mp)])
		if int(h.pts)>0:u.badge(Vector2(x+140,480),str(int(h.pts)),20,Color("#ee5f7f"))
	var n=all.size()
	u.button("inspect",Rect2(1090,656,230,62),"ציוד",func():inspect("hero"),{"size":23})
	u.button("powers",Rect2(846,656,230,62),"עץ הכוחות",func():inspect("tree"),{"size":23})
	u.button("lead",Rect2(538,652,294,68),"להוביל עם "+DB.SIS[who],func():
		close()
		g.swap(who),{"size":23,"sel":true,"on":n>1 and who!=int(g.S.lead)})
	u.button("pals",Rect2(294,656,230,62),"כוחות ביחד",func():inspect("pals"),{"size":22,"on":n>1})
	u.button("met",Rect2(84,656,196,62),"מי שפגשנו",func():
		inspect("pals")
		tab=1,{"size":21})
func inspect(screen:String):
	var chosen=who
	open(screen)
	who=chosen
func hero(u):
	u.window(Rect2(60,60,1320,700),"הציוד של "+DB.SIS[who])
	faces(u)
	var h=g.S.party[who]
	var s=g.stats(who)
	var c=Vector2(905,600)
	u.sheet(Rect2(c.x-134,c.y-404,268,434),Color(u.PAPER[who]).lerp(Color.WHITE,.4),3,6,-.018)
	u.tape(c+Vector2(0,-406),96,-.05,Color(u.WASHI[who]))
	for j in 8:
		var at=c+Vector2(sin(j*PI*.25)*126,cos(j*PI*.25)*36)
		u.draw_circle(at,4 if j==spin else 2.4,GOLD if j==spin else SOFT)
	hd(u,who,c,([1.13,1.18,1.28,1.13,1.08,1.18,1.18][who] if who<7 else 1.14),spin)
	u.zone("spin",Rect2(c.x-110,c.y-380,220,400),func():spin=(spin+1)%8)
	u.button("spin_back",Rect2(c.x-146,636,52,46),"‹",func():spin=posmod(spin-1,8),{"size":30})
	u.button("spin_next",Rect2(c.x+94,636,52,46),"›",func():spin=posmod(spin+1,8),{"size":30})
	u.say("סיבוב הדמות",Vector2(c.x,659),17,SOFT)
	u.say("%s, דרגה %d"%[DB.JOB[who],int(h.lv)],Vector2(c.x,118),22,Color(DB.TINT[who]))
	u.bar(Rect2(c.x-130,142,260,10),float(h.xp)/DB.xp_need(int(h.lv)),Color("#ffd65c"))
	var at=[[1098,214],[1098,320],[1098,426],[712,426],[712,532],[712,320]]
	var body=[Vector2(c.x+18,250),Vector2(c.x+40,372),Vector2(c.x+26,470),Vector2(c.x-62,410),Vector2(c.x-24,560),Vector2(c.x-58,350)]
	for k in 6:                                # stitches from every piece to where it is worn
		var from=Vector2(at[k][0],at[k][1])
		var n=int(from.distance_to(body[k])/12)
		for i in range(4,n):u.draw_circle(from.lerp(body[k],float(i)/n),1.9,Color("#d3a98c"))
	for k in 6:
		var e=h.eq[k]
		for d in [Vector2(-36,-42),Vector2(36,-42)]:u.sheet(Rect2(Vector2(at[k][0],at[k][1])+d-Vector2(12,12),Vector2(24,20)),Color.WHITE,2,3,d.x*.006)
		var t=DB.tier_of(int(e[0]))
		if t<0:
			var empty_slot=u.square(Vector2(at[k][0],at[k][1]),92)
			u.slot("e%d"%k,empty_slot,"",SOFT,func():
				slot_pick=k
				scroll=0,{"sel":slot_pick==k,"tip":[DB.SLOT_NAME[k],"אפשר למצוא בתיבות או לקנות בשוק."]})
			u.say(DB.SLOT_NAME[k],empty_slot.get_center(),17,SOFT,0,84)
			continue
		u.slot("e%d"%k,u.square(Vector2(at[k][0],at[k][1]),92),DB.gear_icon(who,k,int(e[0])),Color(DB.RARITY[t]),func():
			slot_pick=k
			scroll=0,{"sel":slot_pick==k,"up":int(e[1]),"tip":[DB.gear_name(who,k,int(e[0])),stat_line(DB.gear_stats(k,int(e[0]),int(e[1]))),Color(DB.RARITY[t])]})
	for k in 5:
		var a=DB.ACC[k]
		var id=h.acc[a]
		var r=u.square(Vector2(1230,196+k*99),80)
		u.slot("c%d"%k,r,DB.item_icon(id) if id!="" else "",DB.item_tint(id) if id!="" else Color("#5c6699"),func():
			slot_pick=10+k
			scroll=0,{"sel":slot_pick==10+k,"tip":[DB.ITEM[id][0],DB.ITEM[id][1]] if id!="" else [DB.KIND_NAME[a],"המקום פנוי"]})
		if id=="":u.say(DB.KIND_NAME[a],r.get_center(),17,Color("#8d97c8"))
	var names_=["בונוס סט מתחיל בארבעה חלקים","ארבעה חלקים תואמים  ·  בונוס 5%","סט מלא  ·  בונוס 10%  ·  "+DB.SET_WORDS[clampi(int(h.eq[1][0]),0,9)]]
	u.say(names_[int(s.set)],Vector2(c.x,c.y+103),18,GOLD if s.set>0 else SOFT)
	u.say("ניסיון  %d / %d"%[int(h.xp),DB.xp_need(int(h.lv))] if int(h.lv)<DB.MAX_LV else "דרגה מרבית",Vector2(c.x,171),16,SOFT)
	var r=Rect2(96,106,500,250)
	u.card(r,Color(.04,.06,.2,.85),Color("#6d6488"),1,16)
	var i=0
	for k in DB.STAT_NAME:
		var x=r.end.x-24-(i%2)*240
		var y=r.position.y+46+(i/2)*62
		u.say(DB.STAT_NAME[k],Vector2(x,y-12),17,Color(DB.STAT_TINT[k]),1)
		u.say("%d%%"%roundi(s[k]*100) if k=="crit" else str(int(s[k])),Vector2(x,y+14),26,PALE,1)
		i+=1
	u.say("נקודות כוח פנויות: %d"%int(h.pts),Vector2(r.get_center().x,r.end.y-22),18,GOLD if int(h.pts)>0 else SOFT)
	var b=Rect2(96,372,500,360)
	u.card(b,Color(.04,.06,.2,.85),Color("#6d6488"),1,16)
	var list=[]
	if slot_pick<10:
		var action="ללבוש " if int(h.eq[slot_pick][0])<0 else "להחליף "
		u.say(action+(DB.WEAPON[who] if slot_pick==5 else DB.SLOT_NAME[slot_pick]),Vector2(b.end.x-22,b.position.y+26),20,GOLD,1)
		for q in goods(3):
			if q.k!="gear" or q.who!=who or q.slot!=slot_pick:continue
			if q.at==found_at:list.push_front(q)
			else:list.append(q)
	else:
		var a=DB.ACC[slot_pick-10]
		u.say("להחליף "+DB.KIND_NAME[a],Vector2(b.end.x-22,b.position.y+26),20,GOLD,1)
		for q in goods(3):if q.k=="item" and DB.ITEM[q.id][2]==a and DB.fits(q.id,who):list.append(q)
		if h.acc[a]!="":u.button("off",Rect2(b.position.x+16,b.position.y+8,130,40),"להסיר",func():g.unwear_acc(who,a),{"size":17,"snd":""})
	if list.is_empty():u.lines("נשק חדש אפשר לקנות אצל הנפח. אפשר גם לחזק אצלו את הנשק הזה." if slot_pick==5 else "חפשו ציוד בתיבות, בשוק ובשלל הקרבות." if slot_pick<10 else "אבני נשק יוצרים ליד המדורה, או קונים אצל צורפת אבני החן." if slot_pick==14 else "חפשו אביזרים אצל הסוחרים.",b.get_center()-Vector2(0,14),20,392,SOFT,0)
	var seen=4
	scroller(u,Rect2(b.position.x+10,b.position.y+54,10,290),list.size(),seen)
	for k in mini(seen,list.size()):
		var q=list[k+scroll]
		var r2=Rect2(b.position.x+28,b.position.y+54+k*74,456,68)
		var hh=u.hot("w%d"%k) or (q.k=="gear" and q.at==found_at)
		u.card(r2,Color("#1d2a63") if hh else Color("#101a45"),q.tint if hh else Color("#48507c"),2,12)
		u.slot("",Rect2(r2.end.x-64,r2.position.y+5,58,58),q.icon,q.tint,Callable(),{"up":q.get("up",0)})
		u.say(q.name,Vector2(r2.end.x-76,r2.position.y+20),19,q.tint,1,200)
		if q.k=="gear":
			var trial=g.stats(who,q)
			var new=DB.gear_stats(q.slot,q.set,q.up)
			if trial.set!=s.set:
				u.say("סט %d%%"%(trial.set*5),Vector2(r2.position.x+108,r2.position.y+20),14,GOOD if trial.set>s.set else BAD)
			var x=r2.end.x-76
			for z in new:
				var d=trial[z]-s[z]
				var str_=DB.STAT_NAME[z]+" "+("+" if d>=0 else "−")+("%.1f%%"%absf(d*100) if z=="crit" else str(int(absf(d))))
				u.say(str_,Vector2(x,r2.position.y+47),15,GOOD if d>0 else BAD if d<0 else SOFT,1)
				x-=u.width(str_,15)+14
		else:u.say(q.sub,Vector2(r2.end.x-76,r2.position.y+47),16,GOOD,1)
		u.say("ללבוש",Vector2(r2.position.x+44,r2.get_center().y),17,GOLD if hh else SOFT)
		u.zone("w%d"%k,r2,func():
			if q.k=="gear":
				found_at=-1
				g.wear(who,q.at)
			else:g.wear_acc(who,q.id),"")
# ------------------------------------------------------------------ the tree of powers
func q_name(n:int)->String:return DB.SKILL[who][n][0]
func tree(u):
	u.window(Rect2(60,60,1320,700),"עץ הכוחות של "+DB.SIS[who])
	faces(u)
	var h=g.S.party[who]
	u.say(DB.JOB[who],Vector2(950,108),22,Color(DB.TINT[who]))
	u.say("נקודות כוח: %d"%int(h.pts),Vector2(950,138),21,Color("#ffd65c") if int(h.pts)>0 else SOFT)
	if pick<0:pick=DB.BRANCH[who][0][1][0]
	u.sheet(Rect2(612,166,750,576),[Color("#2f3a72"),Color("#5b2f5e"),Color("#24504a"),Color("#33407c"),Color("#6a3230"),Color("#2c5474"),Color("#225a58"),Color("#1f5068"),Color("#5f4a22"),Color("#5e3f2a"),Color("#46392f"),Color("#5a2c5a"),Color("#352a68")][who],5,4)
	for i in 80:u.draw_circle(Vector2(626+fposmod(i*173.3,722),178+fposmod(i*97.7,550)),1.0+i%3*.6,Color(1,.95,.75,.2+.14*absf(sin(u.t*.9+i))))
	u.night=true
	for b in 3:
		var x=1160-b*210
		u.say("ענף ה"+DB.BRANCH[who][b][0],Vector2(x,186),21,GOLD)
		for k in 4:
			var n=DB.BRANCH[who][b][1][k]
			var y=262+k*130
			var lit=g.rank(who,n)>0
			if k>0:
				var thread=Color("#f08fa8") if lit else Color(1,1,1,.55) if g.rank(who,DB.BRANCH[who][b][1][k-1])>0 else Color(1,1,1,.2)
				u.draw_line(Vector2(x+(7 if k%2==0 else -7),y-72),Vector2(x+(-7 if k%2==0 else 7),y-54),thread,3,true)
			var free=g.learn_block(who,n)==""
			var s=100.0 if k==3 else 90.0
			var at=Vector2(x+(-7 if k%2==0 else 7),y)
			var here=pick==n or u.hot("k%d"%n)
			if lit or free:
				if free and not lit:u.sticker(at,72+3*sin(u.t*4+b),Color(1,.86,.45,.30))
				u.power_card(at-Vector2(0,4 if here else 0),"skill/%d_%d.webp"%[who,n],q_name(n),82,lit,(-.03 if k%2==0 else .03),13 if here else 6)
			else:                                  # not learnt yet: a dashed outline on the sky
				for q in 30:
					var a=TAU*q/30.0
					var d=Vector2(cos(a),sin(a))
					u.draw_circle(at+d*minf(41/maxf(.001,absf(d.x)),55/maxf(.001,absf(d.y))),1.9,Color(1,1,1,.62 if here else .36))
				if g.shown(who,n):u.pic("skill/%d_%d.webp"%[who,n],u.square(at,54),Color(1,1,1,.30))
				else:u.say("?",at-Vector2(0,4),40,Color(1,1,1,.8 if here else .45))
			u.pin(at+Vector2(0,-55),Color("#ee5f7f") if lit else Color("#8d95c4"))
			u.zone("k%d"%n,Rect2(at-Vector2(46,60),Vector2(92,120)),func():pick=n)
			if lit:
				for q in DB.MAX_RANK:u.star(at+Vector2(54,-24+q*20),7.6,Color("#ffd65c") if q<g.rank(who,n) else Color(1,1,1,.22))
			if not lit and g.shown(who,n) and int(h.lv)<DB.NEED_LV[k]:
				u.say("דרגה %d"%DB.NEED_LV[k],at+Vector2(0,38),16,Color(1,1,1,.8))
	var top=Vector2(1294,470)
	var lit_=g.rank(who,DB.CROWN)>0
	var open_=g.learn_block(who,DB.CROWN)==""
	var over_=pick==DB.CROWN or u.hot("k%d"%DB.CROWN)
	u.say("כוח שיא",top+Vector2(0,-104),21,GOLD,0,130)
	if lit_ or open_:
		if open_ and not lit_:u.sticker(top,84+4*sin(u.t*3),Color(1,.86,.45,.34),u.t*.1)
		u.power_card(top-Vector2(0,4 if over_ else 0),"skill/%d_12.webp"%who,q_name(DB.CROWN),98,lit_,.02,14 if over_ else 8)
	else:
		for q in 34:
			var a=TAU*q/34.0
			var d=Vector2(cos(a),sin(a))
			u.draw_circle(top+d*minf(49/maxf(.001,absf(d.x)),66/maxf(.001,absf(d.y))),2.1,Color(1,.9,.6,.8 if over_ else .5))
		if g.shown(who,DB.CROWN):u.pic("skill/%d_12.webp"%who,u.square(top,66),Color(1,1,1,.30))
		else:u.say("?",top-Vector2(0,6),48,Color(1,.9,.6,.9 if over_ else .55))
		if int(h.lv)<DB.CROWN_LV:u.say("דרגה %d"%DB.CROWN_LV,top+Vector2(0,46),16,Color(1,1,1,.8))
	u.pin(top+Vector2(0,-66),Color("#ffd65c") if lit_ else Color("#8d95c4"))
	if lit_:for q in DB.MAX_RANK:u.star(top+Vector2(-20+q*20,80),7.6,Color("#ffd65c") if q<g.rank(who,DB.CROWN) else Color(1,1,1,.22))
	u.zone("k%d"%DB.CROWN,Rect2(top-Vector2(54,70),Vector2(108,140)),func():pick=DB.CROWN)
	u.night=false
	var r=Rect2(96,106,480,626)
	u.card(r,Color(.04,.06,.2,.88),Color("#6d6488"),1,16)
	if not g.shown(who,pick):
		hidden(u,r)
		return
	var q=DB.SKILL[who][pick]
	var rk=g.rank(who,pick)
	var c=r.get_center().x
	u.sheet(Rect2(c-86,r.position.y+10,172,158),Color(DB.EL_TINT[q[8]]).lerp(Color.WHITE,.45),4,5,.03)
	u.pic("skill/%d_%d.webp"%[who,pick],u.square(Vector2(c,r.position.y+90),134))
	u.tape(Vector2(c,r.position.y+12),84,-.06,Color("#f2c063"))
	u.say(q[0],Vector2(c,r.position.y+190),30,GOLD)
	var y=u.lines(q[1],Vector2(c,r.position.y+228),21,420,PALE,0)+8
	var rows=[["יסוד",DB.EL_NAME[q[8]],Color(DB.EL_TINT[q[8]])],["מאנה",str(g.mana(who,pick)),Color("#6fb8ff")],["מטרה",{"one":"יצור אחד","all":"כל היצורים","ally":"אחת האחיות","party":"שלוש האחיות","self":DB.word(who,"היא עצמה","הוא עצמו")}[q[5]],PALE]]
	if q[4]>0:
		var now=DB.strength(who,pick,maxi(1,rk))*(1 if q[4]<10 else .01)
		var nx=DB.strength(who,pick,rk+1)*(1 if q[4]<10 else .01)
		rows.append(["עוצמה","%d%%"%roundi(now*100*q[6].get("hits",1))+("  ←  %d%%"%roundi(nx*100*q[6].get("hits",1)) if rk>0 and rk<DB.MAX_RANK else ""),Color("#ffb54a")])
	var ef=[]
	for k in q[6]:if DB.TRICK_NAME.has(k) and k!="shield":ef.append(DB.TRICK_NAME[k])
	if ef.size()>0:rows.append(["השפעה",", ".join(ef),Color("#d5b3ff")])
	for k in rows:
		u.say(k[0],Vector2(r.end.x-60,y),19,SOFT,1)
		u.say(k[1],Vector2(r.position.x+60,y),20,k[2],-1)
		y+=31
	var why=g.learn_block(who,pick)
	u.say("דרגה %d מתוך %d"%[rk,DB.MAX_RANK],Vector2(c,r.end.y-(146 if rk>0 and rk<DB.MAX_RANK else 124)),19,SOFT)
	if rk>0 and rk<DB.MAX_RANK:                 # practice on the way to the next rank
		var need=DB.PRACTICE[rk+1]
		var did=mini(need,g.drilled(who,pick))
		u.bar(Rect2(c-110,r.end.y-128,220,14),did/float(need),Color("#8fe07a") if did>=need else Color("#6fb8ff"),"תרגול %d / %d"%[did,need])
	if why=="":u.button("learn",Rect2(c-150,r.end.y-100,300,64),"לחזק את הכוח" if rk>0 else "ללמוד את הכוח",func():g.learn(who,pick),{"size":25,"sel":true,"snd":""})
	elif rk>=DB.MAX_RANK:                       # the highest rank: now it gets a character of its own
		var has=g.mastery(who,pick)
		var cost=g.mastery_price(who,pick)
		var tell=DB.MASTERY[has][1] if has!="" else "בחרו לכוח התמחות. היא עולה 2 נקודות."
		var at=0
		for k in DB.MASTERY:
			if u.hot("mas_"+k):tell=DB.MASTERY[k][1]+(" · עולה %d"%cost if k!=has else "")
			u.button("mas_"+k,Rect2(r.end.x-22-(at+1)*146,r.end.y-100,140,54),DB.MASTERY[k][0],func():g.master(who,pick,k),{"size":21,"sel":has==k,"on":has==k or int(h.pts)>=cost,"snd":""})
			at+=1
		u.say(tell,Vector2(c,r.end.y-26),17,GOOD if has!="" else GOLD,0,440)
	else:u.say(why,Vector2(c,r.end.y-70),20,Color("#ffb08a"),0,430)
## A power nobody has seen yet: what to do so that it shows itself.
func hidden(u,r:Rect2):
	var c=r.get_center().x
	u.sheet(Rect2(c-86,r.position.y+10,172,158),Color("#d9d3e6"),4,5,.03)
	u.say("?",Vector2(c,r.position.y+88),92,Color("#8d84a8"))
	u.tape(Vector2(c,r.position.y+12),84,-.06,Color("#a7a0bd"))
	u.say("כוח נסתר",Vector2(c,r.position.y+190),30,GOLD)
	if pick==DB.CROWN:
		u.lines("כוח השיא מתגלה אחרי שמסיימים ענף שלם. אף אחד עוד לא ראה אותו.",Vector2(c,r.position.y+240),21,400,PALE,0)
		return
	var p=g.before(who,pick)
	if g.rank(who,p)==0:
		u.lines("הוא מחכה מאחורי כוח אחר. קודם צריך ללמוד את הכוח שלפניו בענף.",Vector2(c,r.position.y+240),21,400,PALE,0)
		return
	var y=u.lines("כדי לגלות אותו, משתמשים בקרב בכוח שלפניו:",Vector2(c,r.position.y+240),21,400,PALE,0)
	u.power_card(Vector2(c,y+70),"skill/%d_%d.webp"%[who,p],DB.SKILL[who][p][0],92,true,-.03,7)
	var did=mini(DB.REVEAL,g.drilled(who,p))
	u.bar(Rect2(c-130,y+158,260,18),did/float(DB.REVEAL),Color("#6fb8ff"),"%d / %d"%[did,DB.REVEAL])
	u.lines("גם מי שנח לומד קצת מכל ניצחון.",Vector2(c,y+206),17,400,SOFT,0)
# ------------------------------------------------------------------ friendship
func hearts(u,at:Vector2,n:int,size:=9.0,gap:=23.0,of:=5):
	for i in of:
		var c=at-Vector2(i*gap,0)
		var col=Color("#ee5f7f") if i<n else Color("#e2d3c4")
		for s in [-1,1]:u.draw_circle(c+Vector2(s*size*.48,-size*.2),size*.56,col)
		u.draw_colored_polygon(PackedVector2Array([c+Vector2(-size*1.0,0),c+Vector2(size*1.0,0),c+Vector2(0,size*1.05)]),col)
func pals(u):
	u.window(Rect2(60,60,1320,700),"כוחות ביחד" if tab==0 else "מי שפגשנו בדרך")
	tabs(u,["האחיות","מי שפגשנו"],1340,96,190)
	if tab==1:
		people(u)
		return
	var pairs=[[0,1],[1,2],[0,2]].filter(func(q):return q.all(func(i):return i in g.joined()))
	if pairs.is_empty():
		u.say("אביה עדיין לבד. זה ישתנה.",Vector2(720,400),24,SOFT)
		return
	u.say("נלחמות יחד, מדברות ליד המדורה ואוכלות פיקניק. ככה נולדים כוחות משותפים.",Vector2(520,120),18,SOFT,0,760)
	for k in pairs.size():
		var q=pairs[k]
		var c=1133.0-k*413
		var box=Rect2(c-196,160,392,476 if g.joined().size()>2 else 566)
		u.card(box,Color(.04,.06,.2,.88),Color("#6d6488"),1,16)
		var n=Together.hearts(g.S,q[0],q[1])
		u.face(q[0],Vector2(c+150,206),27)
		u.face(q[1],Vector2(c-150,206),27)
		u.say(Together.LEVEL_NAME[n],Vector2(c,190),20,GOLD,0,200)
		hearts(u,Vector2(c+46,216),n)
		if n<5:
			var from=Together.LEVEL[n]
			u.bar(Rect2(c-90,236,180,9),(Together.points(g.S,q[0],q[1])-from)/float(Together.LEVEL[n+1]-from),Color("#ff7fb8"))
			u.say("בלב הבא: %s"%Together.LEVEL_GIFT[n+1],Vector2(c,262),15,SOFT,0,366)
		else:u.say(Together.LEVEL_GIFT[5],Vector2(c,262),15,GOOD,0,366)
		var list=Together.COMBO.keys().filter(func(id):return Together.COMBO[id][2]==[mini(q[0],q[1]),maxi(q[0],q[1])])
		for m in list.size():shared(u,list[m],Rect2(c-184,284+m*86,368,80))
	if g.joined().size()<3:return
	var trio=Together.COMBO.keys().filter(func(id):return Together.COMBO[id][2].size()==3)
	for m in trio.size():shared(u,trio[m],Rect2(1329-(m+1)*413,648,392,84))
## One shared power on its slip: what it is, or how many hearts it still waits for.
func shared(u,id:String,r:Rect2):
	var q=Together.COMBO[id]
	var ok=Together.open(g.S,id)
	u.card(r,Color("#141d4e") if ok else Color(.05,.07,.2,.5),Color("#f08fb4") if ok else Color("#5c5a78"),1,12)
	u.pair_card(Vector2(r.end.x-44,r.get_center().y),q[2],"",70,ok,.02,3)
	var x=r.end.x-90
	u.say(q[0] if ok else "?",Vector2(x,r.position.y+20),18,GOLD if ok else SOFT,1,r.size.x-170)
	if ok:
		u.lines(q[1],Vector2(x,r.position.y+43),14,r.size.x-104,PALE,1,1.25,2)
		for m in 3:u.star(Vector2(r.position.x+56-m*19,r.position.y+20),7,Color("#ffd65c") if m<Together.rank(g.S,id) else Color("#dccfbf"))
	else:
		u.say("צריך:" if q[2].size()<3 else "כל השלוש צריכות:",Vector2(x,r.position.y+52),15,SOFT,1)
		hearts(u,Vector2(x-(58 if q[2].size()<3 else 140),r.position.y+51),int(q[3]),7,18)
## Everyone who was helped on the way: what they gave, and where to find them.
func people(u):
	var all=People.ALL+People.GUEST.keys()
	var n=all.filter(func(i):return People.met(g,i)).size()
	scroller(u,Rect2(76,152,12,572),ceili(all.size()/2.0),5)
	for k in mini(10,all.size()-scroll*2):
		var i=all[k+scroll*2]
		var ok=People.met(g,i)
		var r=Rect2(1332-(k%2+1)*618+(k%2)*4,152+(k/2)*116,608,108)
		u.card(r,Color("#141d4e") if ok else Color(.05,.07,.2,.5),People.tint(i) if ok else Color("#5c5a78"),1,14)
		var at=Vector2(r.end.x-60,r.get_center().y+4)
		if not ok:
			u.sheet(u.square(at,74),Color("#e9dfcd"),3,3,.03)
			u.say("?",at,34,SOFT)
			u.say("עוד לא נפגשנו",Vector2(r.end.x-118,r.get_center().y),18,SOFT,1)
			continue
		u.face(i,at,38)
		var q=People.card(i)
		var name_=People.name_of(i)
		u.say(name_,Vector2(r.end.x-118,r.position.y+25),22,GOLD,1,240)
		u.say(q[3],Vector2(r.end.x-134-minf(240,u.width(name_,22)),r.position.y+26),15,SOFT,1,330-minf(240,u.width(name_,22))+30)
		u.say(q[0],Vector2(r.end.x-118,r.position.y+56),17,PALE,1,350)
		u.say(q[1],Vector2(r.end.x-118,r.position.y+82),16,GOOD,1,370)
		u.slot("",u.square(Vector2(r.position.x+54,r.get_center().y),66),q[2],People.tint(i))
	u.say("%d מתוך %d. מי שעזרתן לו, משאיר לכן משהו."%[n,all.size()],Vector2(560,120),18,SOFT,0,640)
# ------------------------------------------------------------------ the painted map
func atlas(u,travel:bool):
	u.window(Rect2(60,46,1320,732),"לאן פותחים את השער?" if travel else "ממלכת החלומות")
	var o=Vector2(100,78)
	u.sheet(Rect2(o,Vector2(1240,700)*.955).grow(9),Color("#fffaf0"),6,7)
	u.pic("arena/atlas.webp",Rect2(o,Vector2(1240,700)*.955))
	for q in [[Vector2(o.x+6,o.y+8),-.7,"#f08fb4"],[Vector2(o.x+1178,o.y+8),.7,"#7fb2e6"]]:u.tape(q[0],104,q[1],Color(q[2]))
	var now=g.S.map.trim_prefix("lair_")
	if DB.DEN.has(now):now=DB.DEN[now][2]
	if not DB.PIN.has(now):now="village"
	learn_ways()
	var painted=[]
	for k in DB.PIN:
		for link in links[k]:
			var neighbor=link[0]
			if neighbor not in DB.PIN or neighbor in painted or not k in g.S.portals:continue
			var start=o+Vector2(DB.PIN[k][0],DB.PIN[k][1]+26)*.955
			var end=o+Vector2(DB.PIN[neighbor][0],DB.PIN[neighbor][1]+26)*.955
			var passable=link[2]<=int(g.S.seals)
			var color=Color("#ffe6a1") if passable else Color("#9692ae")
			u.draw_dashed_line(start,end,Color("#282543"),7,10,true,true)
			u.draw_dashed_line(start,end,color,3,10,true,true)
			if not passable:
				var middle=start.lerp(end,.52)
				u.draw_circle(middle,17,Color("#282543"))
				u.say(str(link[2]),middle,18,GOLD)
		painted.append(k)
	for k in DB.PIN:
		var p=o+Vector2(DB.PIN[k][0],DB.PIN[k][1]+26)*.955
		var seen=k in g.S.portals
		var done=k!="village" and DB.REGION.find(k)<int(g.S.seals)
		var h=u.hot("go"+k)
		if g.S.track_song and Chimes.ready(g) and k==("village" if Chimes.step(g)==18 else Chimes.destination(g)):
			u.star(p+Vector2(0,-34),13,Chimes.SEA)
		if k==now:
			u.draw_arc(p,21+3*sin(u.t*4),0,TAU,32,Color.WHITE,3,true)
		u.draw_circle(p,15,Color("#0a1136"))
		u.draw_circle(p,12,Color("#ffd65c") if done else Color("#7fd0ff") if seen else Color("#5a5f80"))
		if done:u.star(p,10,Color("#7a4a10"))
		var n=DB.REGION_NAME[k] if seen or k==DB.REGION[mini(8,int(g.S.seals))] else "?"
		var w=u.width(n,19)+30
		var r=Rect2(p.x-w*.5,p.y+18,w,32)
		u.card(r,Color("#22307a") if h and travel else Color(.04,.06,.2,.88),GOLD if seen else Color("#6d6488"),2 if h and travel else 1,16)
		u.say(n,r.get_center(),19,PALE if seen else SOFT)
		if travel and seen:u.zone("go"+k,r.merge(u.square(p,44)).grow(6),func():
			if k==g.S.map:
				g.toast("אתן כבר כאן.")
				return
			close()
			g.travel(k,""))
	if travel:
		u.card(Rect2(500,728,440,38),Color(.04,.06,.2,.9),Color("#b8935a"),1,19)
		u.say("אפשר לקפוץ לכל מקום שכבר ביקרתן בו",Vector2(720,747),19,PALE)
	else:
		u.card(Rect2(400,726,640,40),Color(.04,.06,.2,.85),Color("#6d6488"),1,20)
		u.say(objective(),Vector2(720,746),18,PALE,0,600)
# ------------------------------------------------------------------ journal
func journal(u):
	u.window(Rect2(60,60,1320,700),"יומן המסע")
	tabs(u,["משימות","יצורים","חותמות","פעמון הבוקר","המחברת","סיפורים"],1340,100,196)
	if tab==3:
		songbook(u)
		return
	if tab==4:
		notebook(u)
		return
	if tab==5:
		stories(u)
		return
	if tab==0:
		var r=Rect2(96,166,1248,104)
		u.card(r,Color("#1c2458"),GOLD,2,16)
		u.say("המסע הגדול",Vector2(r.end.x-26,r.position.y+30),24,GOLD,1)
		u.say(objective(),Vector2(r.end.x-26,r.position.y+68),22,PALE,1,1150)
		u.stars(Vector2(r.position.x+250,r.position.y+32),int(g.S.seals),17)
		quests(u,g.S.quests.keys().filter(func(k):return int(g.S.quests[k])>=0)+g.S.quests.keys().filter(func(k):return int(g.S.quests[k])<0),Rect2(96,286,1248,450),false)
	elif tab==1:
		var kinds=DB.FOE.size()
		scroller(u,Rect2(92,166,12,560),ceili((kinds+DB.BOSS.size())/9.0),3)
		for at in 27:
			var i=at+scroll*9
			if i>=kinds+DB.BOSS.size():break
			var boss=i>=kinds
			var n=i-kinds if boss else i
			var r=Rect2(1344-(at%9+1)*136,166+(at/9)*190,128,180)
			var seen=int(g.S.kind.get(str(i),0)) if not boss else (1 if g.S.flags.has("lair_%s:boss"%DB.BOSS_OF.find_key(n)) or n>8 and Tales.TALES.keys().any(func(k):return int(Tales.TALES[k].get("boss",{}).get("keeper",-1))==n and Tales.state(g,k)==2) else 0)
			var d=DB.BOSS[n] if boss else DB.FOE[n]
			u.card(r,Color(.06,.09,.27,.9),GOLD if boss and seen else Color("#5c5a78"),1,14)
			u.pic("%s/%d.webp"%["boss" if boss else "foe",n],Rect2(r.position+Vector2(12,6),Vector2(104,104)),Color.WHITE if seen else Color(.27,.17,.3,.8))
			u.say(d[0] if seen else "?",Vector2(r.get_center().x,r.position.y+122),16,PALE,0,118)
			if seen:
				u.say("רגיש ל"+DB.EL_NAME[d[1]],Vector2(r.get_center().x,r.position.y+144),14,Color(DB.EL_TINT[d[1]]))
				u.say("נרגעו: %d"%seen if not boss else "חבר",Vector2(r.get_center().x,r.position.y+164),14,SOFT)
	else:
		for i in 9:
			var r=Rect2(1344-(i%3+1)*418,170+(i/3)*190,404,176)
			var ok=i<int(g.S.seals)
			var b=DB.BOSS_OF[DB.REGION[i]]
			u.card(r,Color("#1f2a66") if ok else Color(.05,.07,.2,.9),GOLD if ok else Color("#4c4a6a"),2 if ok else 1,16)
			u.star(Vector2(r.end.x-62,r.get_center().y-8),40,Color("#ffd65c") if ok else Color("#343b6b"),sin(u.t+i)*.08)
			u.say(DB.REGION_NAME[DB.REGION[i]],Vector2(r.end.x-122,r.position.y+48),23,GOLD if ok else SOFT,1,140 if ok else 0)
			u.say(DB.BOSS[b][0] if ok else "עוד מחכה",Vector2(r.end.x-122,r.position.y+84),19,PALE if ok else SOFT,1,140 if ok else 0)
			u.say("פרס: "+DB.SET_NAME[DB.TIER[i+1]],Vector2(r.end.x-122,r.position.y+116),16,SOFT,1,140 if ok else 0)
			if ok:u.pic("boss/%d.webp"%b,Rect2(r.position+Vector2(4,24),Vector2(140,140)))
## Everyone's own story: whose, where it stands, and a button that turns the arrow to it.
func stories(u):
	var keys=Tales.TALES.keys().filter(func(k):return Tales.state(g,k)>0 or Tales.ready(g,k))
	keys.sort_custom(func(a,b):return Tales.state(g,a)%2>Tales.state(g,b)%2 if Tales.state(g,a)%2!=Tales.state(g,b)%2 else Tales.state(g,a)<Tales.state(g,b))
	if keys.is_empty():u.say("מי שיצטרף למסע יביא איתו סיפור. הראשון יחכה אחרי החותם הראשון.",Vector2(720,430),23,SOFT)
	scroller(u,Rect2(94,170,12,552),keys.size(),6)
	for k in mini(6,keys.size()):
		var key=keys[k+scroll]
		var t=Tales.TALES[key]
		var n=Tales.state(g,key)
		var r=Rect2(116,170+k*93,1216,85)
		u.card(r,Color(.05,.07,.2,.6) if n==2 else Color("#141d4e"),GOLD if Tales.followed(g)==key else Color("#5c5a78"),2 if Tales.followed(g)==key else 1,14)
		u.face(int(t.who),Vector2(r.end.x-50,r.get_center().y),29,false,n==2)
		u.say(t.name,Vector2(r.end.x-98,r.position.y+27),23,SOFT if n==2 else GOLD,1)
		u.say("הסיפור סופר" if n==2 else Tales.hint(g,key) if n==1 else "%s מחכה ב%s"%[DB.speaker("dudido") if int(t.who)==Tales.DUDU else DB.speaker("nila") if int(t.who)==Tales.NILA else DB.speaker(str(int(t.who))),DB.REGION_NAME[t.region]],Vector2(r.end.x-98,r.position.y+59),19,SOFT if n==2 else PALE,1,760)
		if n==2:u.star(Vector2(r.position.x+50,r.get_center().y),16,Color("#ffd65c"))
		else:u.button("follow%d"%k,Rect2(r.position.x+18,r.position.y+16,210,54),"להפסיק לעקוב" if Tales.followed(g)==key else "לכוון את החץ",func():
			Tales.follow(g,"" if Tales.followed(g)==key else key)
			g.sound("sfx_page"),{"size":19,"sel":Tales.followed(g)==key,"snd":""})
## The torn pages, in story order, with an empty frame until the last chapter is told.
func notebook(u):
	var now=mini(8,int(g.S.seals))
	var chosen=clampi(pick if pick>=0 else now,0,now)
	for i in 9:
		var r=Rect2(850,167+i*62,479,55)
		var open_=i<=now
		u.card(r,Color("#3a2c5e") if chosen==i else Color("#10193a"),GOLD if chosen==i else Color("#464e76"),2,12)
		u.say(DB.REGION_NAME[DB.REGION[i]],Vector2(r.end.x-22,r.get_center().y),20,GOLD if open_ else SOFT,1,200)
		u.say(Trail.BOOK[DB.REGION[i]].name if open_ else "טרם התגלה",Vector2(r.position.x+20,r.get_center().y),18,SOFT,-1,215)
		if open_:u.zone("page%d"%i,r,func():pick=i)
	var id=DB.REGION[chosen]
	var have=3 if chosen<int(g.S.seals) or Trail.step(g,id)>1 else Trail.count(g,id,"page")
	u.card(Rect2(112,167,710,550),Color("#fbeccb"),Color("#8a6748"),3,18)
	u.say(Trail.BOOK[id].name,Vector2(465,214),30,Color("#5b3a52"),0,0,false)
	for i in 3:
		var y=268.0+i*146
		u.card(Rect2(142,y,650,132),Color("#fff8e6") if i<have else Color("#e9d8b4"),Color("#c9a877"),1,12)
		if i<have:u.lines("״"+Trail.BOOK[id].pages[i]+"״",Vector2(766,y+44),23,600,Color("#4a3550"),1,1.35)
		else:u.say("כאן חסר דף",Vector2(467,y+66),20,Color("#a78a63"),0,0,false)
	if int(g.S.seals)>=9 and chosen==8:u.say("לילה",Vector2(280,268+146*2+92),34,Color("#6a4fb0"),0,0,false)
func songbook(u):
	var at=Chimes.step(g)
	var chosen=clampi(pick if pick>=0 else at/2,0,8)
	var verse=Chimes.VERSES[chosen]
	var done=chosen<at/2
	for i in 9:
		var v=Chimes.VERSES[i]
		var r=Rect2(850,167+i*62,479,55)
		var unlocked=i<=at/2
		var color=GOLD if i<at/2 else Chimes.SEA if unlocked else SOFT
		u.card(r,Color("#243763") if chosen==i else Color("#10193a"),color if chosen==i else Color("#464e76"),2,12)
		u.star(Vector2(r.end.x-28,r.get_center().y),13,color if unlocked else Color("#45496b"))
		u.say(DB.REGION_NAME[DB.REGION[i]],Vector2(r.end.x-56,r.get_center().y),20,color,1,190)
		u.say(v[3] if unlocked else "טרם התגלה",Vector2(r.position.x+20,r.get_center().y),18,SOFT,-1,205)
		if unlocked:u.zone("verse%d"%i,r,func():pick=i)
	u.card(Rect2(112,167,710,550),Color("#10193a"),Color("#697ba2"),2,18)
	u.say("פעמון הבוקר   ·   %d מתוך 9 צלילים"%mini(9,at/2),Vector2(465,214),26,GOLD)
	u.say(verse[3],Vector2(465,272),32,Chimes.SEA)
	var lines=verse[8] if done else verse[4] if at%2==1 else [["lily","מישהו פיזר את צלילי הבוקר בממלכה. חפשו חיה עם מעוין זוהר, הקשיבו לרמז שלה והחזירו את הצליל לפעמון."]]
	var y=330.0
	for line in lines:
		y=u.lines(DB.speaker(line[0])+" — "+line[1],Vector2(774,y),21,620,PALE,1,1.29)+10
	u.divider(Vector2(465,522),530)
	u.say(Chimes.hint(g),Vector2(465,564),22,Chimes.SEA,0,650)
	if at<Chimes.LAST:
		u.button("track",Rect2(255,611,420,68),"בחזרה למסע החותמות" if g.S.track_song else "לכוון את החץ אל הפעמון",func():
			g.S.track_song=not g.S.track_song
			g.store()
			close(),{"size":23})
	else:u.say("הסיפור הושלם",Vector2(465,650),28,GOLD)

func quests(u,list:Array,box:Rect2,can_take:bool):
	var seen=int(box.size.y/92)
	scroller(u,Rect2(box.position.x-2,box.position.y,12,box.size.y),list.size(),seen)
	if list.is_empty():u.say("אין כאן משימות עכשיו. מי שיש מעליו סימן קריאה מחכה לעזרה.",box.get_center(),22,SOFT)
	for i in mini(seen,list.size()):
		var k=list[i+scroll]
		var q=DB.QUEST[k]
		var r=Rect2(box.position.x+20,box.position.y+i*92,box.size.x-20,84)
		var done=g.S.quests.has(k) and int(g.S.quests[k])<0
		var ok=g.S.quests.has(k) and not done and g.quest_ready(k)
		u.card(r,Color(.05,.07,.2,.6) if done else Color("#141d4e"),GOOD if ok else Color("#5c5a78"),1,14)
		var face_=u.square(Vector2(r.end.x-48,r.get_center().y),74)
		u.pic("npc/%d.webp"%q[0],face_,Color(1,1,1,.5 if done else 1.0))
		var tell=q[2] if not done else "הושלמה"
		var long=u.width(tell,17)>r.size.x-470
		u.say(q[1],Vector2(r.end.x-98,r.position.y+(19 if long else 26)),21 if long else 22,SOFT if done else GOLD,1)
		if long:u.lines(tell,Vector2(r.end.x-98,r.position.y+43),16,r.size.x-450,PALE,1,1.3,2)
		else:u.say(tell,Vector2(r.end.x-98,r.position.y+58),18,SOFT if done else PALE,1,r.size.x-470)
		if done:
			u.star(Vector2(r.position.x+50,r.get_center().y),16,Color("#ffd65c"))
			continue
		var x=r.position.x+28
		if can_take:
			u.button("take%d"%i,Rect2(x,r.position.y+14,150,54),"לקחת",func():g.take(k),{"size":21,"snd":""})
			x+=170
		else:
			u.say("מוכן! לחזור אל "+DB.NPC[q[0]][0] if ok else "%d / %d"%[g.quest_have(k),q[5]],Vector2(x,r.position.y+26),18,GOOD if ok else SOFT,-1)
		var y=r.get_center().y if can_take else r.position.y+58
		u.coins(Vector2(x,y),q[6],19,Color("#ffe07a"),-1)
		x+=100
		for d in q[7]:
			u.pic(DB.item_icon(d),u.square(Vector2(x+16,y),36))
			x+=42
func board(u):
	u.window(Rect2(60,60,1320,700),"לוח המודעות")
	var list=DB.QUEST.keys().filter(func(k):return DB.quest_open(k,g.S))
	u.say("מי שעוזרת לכפר, הכפר זוכר לה.",Vector2(720,122),20,SOFT)
	quests(u,list,Rect2(96,158,1248,560),true)
# ------------------------------------------------------------------ shops
func wares()->Array:
	var out=[]
	var seals=int(g.S.seals)
	if arg in ["smith","market"]:
		for t in range(mini(9,seals+(1 if seals==0 else 0)),-1,-1):
			if t>seals and t>0:continue
			var set_=DB.TIER[t]
			for i in [who]:
				for k in ([5] if arg=="smith" else [0,1,2,3,4]):
					if g.has_gear(i,set_,k) or (arg!="smith" and seals-t>1):continue
					out.append({"k":"gear","who":i,"slot":k,"set":set_,"up":0,"icon":DB.gear_icon(i,k,set_),"tint":Color(DB.RARITY[t]),"name":DB.gear_name(i,k,set_),"sub":"%s, ל%s"%[DB.RARITY_NAME[t],DB.SIS[i]],"price":DB.gear_price(k,set_)})
	for id in DB.SHOP[arg][2]+(["b25","b11"] if arg=="smith" else []):
		var d=DB.ITEM[id]
		if d[2] in DB.ACC and d[3]>220+170*seals:continue
		out.append({"k":"item","id":id,"icon":DB.item_icon(id),"tint":DB.item_tint(id),"name":d[0],"sub":d[1],"price":d[3],"have":int(g.S.bag.get(id,0))})
	return out
const KEEP=["b11","b25","b28"]          # wanted by the forge
func surplus()->Array:
	return goods(2).filter(func(q):return not q.id in KEEP and not Craft.uses(q.id))
func shop(u):
	var sh=DB.SHOP[arg]
	u.window(Rect2(60,60,1320,700),sh[0])
	tabs(u,["לקנות","למכור"]+(["לשדרג"] if arg=="smith" else []),1340,100,160)
	if arg in ["smith","market"] and tab!=1:faces(u)
	var bob=1+sin(u.t*1.8)*.008
	u.halo(Vector2(254,330),420,Color("#ffe2a0"))
	u.pic("npc/%d.webp"%sh[3],Rect2(96,476-316*bob,316,316*bob))
	u.card(Rect2(96,492,316,118),Color("#141d4e"),Color("#6d6488"),1,16)
	u.lines(sh[1],Vector2(254,524),19,280,PALE,0,1.45,3)
	u.card(Rect2(96,628,316,64),Color("#0d1540"),GOLD,2,32)
	u.coins(Vector2(254,660),int(g.S.coins),32,Color("#ffe07a"),0)
	if tab==2:
		forge(u)
		return
	var list=wares() if tab==0 else goods(0)
	if pick>=list.size():pick=list.size()-1
	if pick<0 and list.size()>0:pick=0
	grid(u,list,Rect2(818,170,522,560),5,96,10)
	if tab==1:
		var junk=surplus()
		var total=0
		for q in junk:total+=q.price*q.n
		if total>0:u.button("junk",Rect2(96,100,316,50),"למכור עודפים ב־%d"%total,func():ask("למכור עודפים ב־%d מטבעות? חומרים לחישול וליצירה יישארו בתיק."%total,[["למכור",func():
			for q in surplus():g.spend(q.id,q.n)
			g.S.coins+=total
			g.sound("sfx_coin")
			g.toast("התיק קל יותר, והארנק כבד יותר: +%d"%total,"loot/b7.webp")
			reopen(1)],["להשאיר",func():reopen(1)]]),{"size":17})
	var r=Rect2(436,170,344,560)
	var q=list[pick] if pick>=0 and pick<list.size() else null
	detail(u,r,q)
	if q==null:
		u.say("אין מה להציג כאן.",r.get_center(),20,SOFT)
		return
	var most=99 if q.k=="item" else 1
	if tab==1:most=q.get("n",1)
	elif q.price>0:most=clampi(int(g.S.coins)/q.price,1,most)
	count=clampi(count,1,most)
	var c=r.get_center().x
	if q.k=="item":
		u.button("less",Rect2(c+56,r.end.y-168,60,50),"−",func():count=maxi(1,count-1),{"size":28})
		u.say(str(count),Vector2(c,r.end.y-143),30)
		u.button("more",Rect2(c-116,r.end.y-168,60,50),"+",func():count=mini(most,count+1),{"size":28})
		if tab==1 and most>1:u.button("allof",Rect2(c-166,r.end.y-168,44,50),"הכול",func():count=most,{"size":13})
		if tab==0:u.say("יש לכן: %d"%int(g.S.bag.get(q.id,0)),Vector2(c,r.end.y-192),16,SOFT)
	var sum_=q.price*count
	u.coins(Vector2(c,r.end.y-96),sum_,27,Color("#ffe07a") if tab==1 or sum_<=int(g.S.coins) else BAD,0)
	if tab==0:u.button("buy",Rect2(c-130,r.end.y-74,260,60),"לקנות",func():buy(q),{"size":25,"on":sum_<=int(g.S.coins),"sel":true,"snd":""})
	else:u.button("sell",Rect2(c-130,r.end.y-74,260,60),"למכור",func():sell(q),{"size":25,"sel":true,"snd":""})
func reopen(t:int):
	name="shop"
	since=g.ui.t-1
	go(t)
func buy(q):
	var sum_=q.price*count
	if count<1 or sum_>int(g.S.coins):return
	if q.k=="gear" and (count!=1 or g.has_gear(q.who,q.set,q.slot)):return
	g.S.coins-=sum_
	g.sound("sfx_coin")
	if q.k=="gear":
		g.S.gear.append([q.who,q.set,q.slot,0])
		g.toast("%s נוסף לתיק"%q.name,q.icon)
		var e=DB.tier_of(int(g.S.party[q.who].eq[q.slot][0]))
		if DB.tier_of(q.set)>e:ask("להלביש את %s עכשיו?"%DB.SIS[q.who],[["ללבוש",func():
			g.wear(q.who,g.S.gear.size()-1)
			reopen(0)],["לשים בתיק",func():reopen(0)]])
	else:
		g.add(q.id,count)
		g.toast("%s ×%d"%[q.name,count],q.icon)
	count=1
func sell(q):
	if count<1:return
	if q.k=="gear":
		if q.at<0 or q.at>=g.S.gear.size():return
		var e=g.S.gear[q.at]
		if [int(e[0]),int(e[1]),int(e[2]),int(e[3])]!=[q.who,q.set,q.slot,q.up]:return
		g.S.gear.remove_at(q.at)
		g.S.coins+=q.price
	else:
		if int(g.S.bag.get(q.id,0))<count:return
		g.spend(q.id,count)
		g.S.coins+=q.price*count
	g.sound("sfx_coin")
	count=1
func forge(u):
	u.say("הציוד של %s: בחרו פריט כדי לראות את השדרוג הבא."%DB.SIS[who],Vector2(880,206),20,SOFT)
	var h=g.S.party[who]
	if pick<0 or int(h.eq[pick][0])<0:pick=5
	for k in 6:
		var e=h.eq[k]
		var t=DB.tier_of(int(e[0]))
		if t<0:
			var gap=u.square(Vector2(1280-(k%3)*130,340+(k/3)*140),112)
			u.slot("",gap,"",SOFT)
			u.say(DB.SLOT_NAME[k],gap.get_center(),18,SOFT)
			continue
		u.slot("f%dx"%k,u.square(Vector2(1280-(k%3)*130,340+(k/3)*140),112),DB.gear_icon(who,k,int(e[0])),Color(DB.RARITY[t]),func():pick=k,{"sel":pick==k,"up":int(e[1])})
	var e=h.eq[pick]
	var up=int(e[1])
	var r=Rect2(436,250,480,470)
	u.card(r,Color(.04,.06,.2,.88),Color("#6d6488"),1,16)
	var c=r.get_center().x
	u.slot("",u.square(Vector2(c,r.position.y+76),104),DB.gear_icon(who,pick,int(e[0])),Color(DB.RARITY[DB.tier_of(int(e[0]))]),Callable(),{"up":up})
	u.say(DB.gear_name(who,pick,int(e[0])),Vector2(c,r.position.y+152),25,GOLD)
	for i in DB.MAX_UP:u.star(Vector2(c+(2-i)*30,r.position.y+182),12,Color("#ffd65c") if i<up else Color("#343b6b"))
	if up>=DB.MAX_UP:
		u.say("אין מה לשפר. זה מושלם.",Vector2(c,r.position.y+270),22,GOOD)
		return
	var a=DB.gear_stats(pick,int(e[0]),up)
	var b=DB.gear_stats(pick,int(e[0]),up+1)
	var y=r.position.y+220
	for k in a:
		u.say(DB.STAT_NAME[k],Vector2(r.end.x-70,y),20,Color(DB.STAT_TINT[k]),1)
		u.say(("%.1f%%  ←  %.1f%%"%[a[k]*100,b[k]*100]) if k=="crit" else "%d  ←  %d"%[int(a[k]),int(b[k])],Vector2(r.position.x+70,y),20,GOOD,-1)
		y+=32
	var cost=DB.upgrade_cost(int(e[0]),up)
	var ok=g.can_pay(cost)
	var materials=[["b6",cost.coins,int(g.S.coins)],["b11",cost.ore,int(g.S.bag.get("b11",0))],["b25",cost.iron,int(g.S.bag.get("b25",0))]]
	if cost.feathers:
		materials.append(["b28",cost.feathers,int(g.S.bag.get("b28",0))])
		var help=Rect2(968,572,362,130)
		u.card(help,Color("#131e49"),Color("#db9b61"),1,14)
		u.say("נוצת אש",Vector2(1149,595),21,GOLD)
		u.say("גריפון תכלת בחוף או דרקון גחלת בהר",Vector2(1149,630),18,PALE,0,330)
		u.say("נוצה מובטחת תוך %d ניצחונות"%[4-int(g.S.flags.get("feather_misses",0))],Vector2(1149,668),18,GOOD)
	for j in materials.size():
		var q=materials[j]
		var x=r.end.x-(j+.5)*r.size.x/materials.size()
		u.pic("loot/%s.webp"%q[0],u.square(Vector2(x,r.end.y-136),50))
		u.say("%d/%d"%[mini(q[2],q[1]),q[1]] if q[0]!="b6" else str(q[1]),Vector2(x,r.end.y-100),18,GOOD if q[2]>=q[1] else BAD)
	u.button("forge",Rect2(c-130,r.end.y-76,260,60),"לשדרג",func():
		if not g.upgrade(who,pick,int(e[0]),up):return
		flash=.8
		g.toast("%s +%d"%[DB.gear_name(who,pick,int(e[0])),up+1],DB.gear_icon(who,pick,int(e[0]))),{"on":ok,"sel":ok,"size":25,"snd":""})
# ------------------------------------------------------------------ hall, letters, menu
func hall(u):
	u.window(Rect2(220,90,1000,620),"היכל השקד")
	u.pic("npc/7.webp",Rect2(250,170,330,330))
	u.lines("נשימה עמוקה. כאן מרפאים, מברכים, ומתחילים מחדש.",Vector2(415,540),21,310,PALE,0)
	var price=30+25*int(g.S.seals)
	var redo=40*int(g.S.party[who].lv)
	var rows=[["ריפוי מלא","חיים ומאנה לכולן. תמיד בחינם.","loot/b5.webp",0,func():
		g.heal_all()
		g.sound("sfx_heal")
		g.toast("כולן מלאות כוח.","loot/b0.webp"),true],
		["ברכת השקד","כל התכונות +5% בחמשת הקרבות הבאים.","loot/c7.webp",price,func():
		g.S.coins-=price
		g.S.flags["bless"]=5
		g.sound("sfx_magic")
		g.toast("הברכה איתכן לחמישה קרבות.","loot/c7.webp"),int(g.S.flags.get("bless",0))==0],
		["כוחות מחדש","%s %s"%[DB.SIS[who],DB.word(who,"תקבל בחזרה את כל נקודות הכוח שלה.","יקבל בחזרה את כל נקודות הכוח שלו.")],"loot/c23.webp",redo,func():
		var h=g.S.party[who]
		g.S.coins-=redo
		for k in h.sk:h.pts+=int(h.sk[k])
		h.pts+=2*h.get("mas",{}).size()
		h["mas"]={}
		h.sk={}
		h.sk["0"]=1
		h.pts-=1
		g.sound("sfx_magic")
		open("tree"),true]]
	faces(u,1220,170)
	for i in 3:
		var q=rows[i]
		var r=Rect2(600,222+i*150,580,134)
		u.card(r,Color("#141d4e"),Color("#6d6488"),1,16)
		u.slot("",u.square(Vector2(r.end.x-66,r.get_center().y),96),q[2],GOLD)
		u.say(q[0],Vector2(r.end.x-130,r.position.y+34),24,GOLD,1)
		u.lines(q[1],Vector2(r.end.x-130,r.position.y+68),18,260,PALE,1)
		var ok=int(g.S.coins)>=q[3] and q[5]
		if q[3]>0:u.coins(Vector2(r.position.x+92,r.position.y+36),q[3],21,Color("#ffe07a") if int(g.S.coins)>=q[3] else BAD,0)
		u.button("h%d"%i,Rect2(r.position.x+16,r.end.y-74 if q[3]>0 else r.position.y+38,152,54),"לבחור" if q[5] else "פעיל",q[4],{"size":20,"on":ok,"snd":""})
	if u.hot("close"):pass
func words(u):
	u.window(Rect2(60,60,1320,700),"ספריית הכוכבים")
	var have=g.S.letters.map(func(v):return int(v))
	u.say("%d מתוך 27 אבני אות"%have.size(),Vector2(1120,122),20,GOLD)
	for i in 27:
		var r=Rect2(1330-(i%5+1)*84,152+(i/5)*94,78,88)
		u.card(r,Color("#1f2a66") if i in have else Color(.05,.07,.2,.8),GOLD if i in have else Color("#3c4270"),1,12)
		u.pic("letter/%d.webp"%i,r.grow(-5),Color.WHITE if i in have else Color(.34,.4,.72,.6))
	u.say("בכל אזור מחכות שלוש אבנים.",Vector2(1120,728),16,SOFT)
	scroller(u,Rect2(92,150,12,580),DB.WORDS.size(),8)
	for k in 8:
		var i=k+scroll
		if i>=DB.WORDS.size():break
		var w=DB.WORDS[i]
		var done=i in g.S.words.map(func(v):return int(v))
		var r=Rect2(116,150+k*73,760,67)
		u.card(r,Color("#22307a") if done else Color("#10183f"),GOLD if done else Color("#48507c"),2 if done else 1,14)
		var x=r.end.x-38
		for c in w[0]:
			if c==" ":
				x-=16
				continue
			var n=DB.LETTERS.find(c)
			u.pic("letter/%d.webp"%n,u.square(Vector2(x,r.get_center().y),50),Color.WHITE if n in have else Color(.34,.4,.72,.62))
			x-=52
		if L.on:                               # the stones keep their old letters; beside them stands what the word means
			u.say(L.t(w[0]),Vector2(r.position.x+28,r.get_center().y-13),19,GOLD if done else SOFT,-1)
			u.say(w[3],Vector2(r.position.x+28,r.get_center().y+14),17,GOOD if done else SOFT,-1)
		else:u.say(w[3],Vector2(r.position.x+28,r.get_center().y),21,GOOD if done else SOFT,-1)
func slider(u,id:String,r:Rect2,v:float,set_:Callable):
	u.card(r.grow(2),Color("#060a22"),Color("#b8935a"),1,10)
	var full=maxf(16,r.size.x*v)
	var knob=Vector2(r.end.x-r.size.x*v if u.mir else r.position.x+r.size.x*v,r.get_center().y)
	u.card(Rect2(r.end.x-full if u.mir else r.position.x,r.position.y,full,r.size.y),Color("#5a8cf0"),Color.TRANSPARENT,0,8)
	u.draw_circle(knob,15,GOLD)
	u.draw_circle(knob,10,Color("#fff3cf"))
	u.zone(id,r.grow(16),func():
		var from=1440-r.end.x if L.on else r.position.x
		drag=func(p):set_.call(clampf((p.x-from)/r.size.x,0,1))
		drag.call(u.mouse),"")
func menu(u):
	u.window(Rect2(247,98,946,610),"הפסקה קטנה" if g.mode!="title" else "הגדרות")
	var actions=[["איך משחקים",func():open("controls")]]
	if g.mode!="title":
		actions.push_front(["להמשיך לשחק",func():close()])
		actions.append(["שלוש אחיות",func():open("sisters")])
		actions.append(["שמירת המסע",func():open("slots","save")])
		actions.append(["גיבוי והעברה",func():open("transfer")])
		actions.append(["שמירה וחזרה לפתיחה",func():
			if not g.store():return
			close()
			g.title()])
	else:actions.append(["לתפריט הראשי",func():close()])
	for i in actions.size():
		u.button("action%d"%i,Rect2(304,169+i*74,330,61),actions[i][0],actions[i][1],{"size":23})
	u.say("צליל, תצוגה וקושי",Vector2(1110,165),25,GOLD,1)
	var y=205
	for q in [["מוזיקה","music"],["אפקטים","sound"],["לחיצות","clicks"]]:
		u.say(q[0],Vector2(1110,y),21,PALE,1)
		u.say("%d%%"%roundi(100*g.conf[q[1]]),Vector2(680,y),16,SOFT)
		slider(u,"s"+q[1],Rect2(716,y-9,245,18),g.conf[q[1]],func(v):
			g.conf[q[1]]=v
			g.store_conf())
		y+=51
	y+=2
	for q in [["פחות תנועה ואפקטים","reduce"],["כתב וכפתורים גדולים","big"],["מסך מלא","full"]]:
		if q[1]=="full":
			var browser=g.transfer.bridge()
			if browser and browser.fullscreen!=null:
				var active=bool(browser.fullscreen)
				u.say(q[0],Vector2(1110,y),22,PALE,1)
				u.button("bfull",Rect2(702,y-22,136,44),"יציאה" if active else "הפעלה",func():browser.toggleFullscreen(),{"sel":active,"size":21})
				continue
			if OS.has_feature("mobile"):continue
		u.say(q[0],Vector2(1110,y),22,PALE,1,235)
		u.button("b"+q[1],Rect2(702,y-22,136,44),"כן" if g.conf[q[1]] else "לא",func():
			g.conf[q[1]]=not g.conf[q[1]]
			if q[1]=="full":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if g.conf.full else DisplayServer.WINDOW_MODE_WINDOWED)
			if q[1]=="big":g.resize()
			g.store_conf(),{"sel":g.conf[q[1]],"size":21})
		y+=48
	u.say("רמת קושי",Vector2(913,496),19,GOLD)
	var even=21
	for d in DB.DIFFICULTY:even=mini(even,u.even(d,21,119-34))
	for i in 4:
		u.button("difficulty%d"%i,Rect2(1032-124*i,512,119,56),DB.DIFFICULTY[i],func():g.set_difficulty(i),{"size":even,"room":30,"sel":g.difficulty()==i})
	u.say(DB.RULES[g.difficulty()],Vector2(912,588),17,SOFT,0,486)
	u.divider(Vector2(720,616),680)
	u.button("lang",Rect2(304,169+actions.size()*74,330,48) if actions.size()<6 else Rect2(304,624,330,50),"English" if not L.on else "​עברית",func():g.speak_in("he" if L.on else "en"),{"size":21,"icon":"loot/b18.webp"})
	u.say("גררו את המחוון לשינוי עוצמת הצליל" if g.touch_mode else "עברו עם Tab בין הכפתורים ושנו את עוצמת הצליל בחצים",Vector2(906,650),19,SOFT,0,500)
func controls(u):
	u.window(Rect2(105,62,1230,690),"איך משחקים")
	var columns=[
		["מקלדת ועכבר",[
			["W A S D","תנועה גם עם החצים או בלחיצה על הדרך"],
			["Shift","הליכה שקטה ליד חיות"],
			["E  /  Enter","דיבור, פתיחת תיבה או הפעלה"],
			["רווח","פעולה קרובה או קפיצה בשטח פנוי"],
			["X  /  F","פתיחת קרב בשטח"],
			["Q  /  Tab","החלפת אחות  ·  P למסך האחיות"],
			["I  /  C  /  K","תיק, ציוד ועץ כוחות"],
			["M  /  J","מפה ויומן המסע"],
			["Esc  /  F1","תפריט ועזרה"]]],
		["מגע בטלפון ובטאבלט",[
			["שמאל","גררו את העיגול בכיוון הרצוי"],
			["הליכה","גרירה קטנה להליכה וגדולה לריצה"],
			["הקשה","געו בשביל או בדמות כדי להתקרב"],
			["פעולה","לחצו ליד אדם או תיבה על השם שיופיע"],
			["ימין","קפיצה ופעולה מול יצור"],
			["דיוקן","געו בפנים של האחות שתוביל"],
			["מצפן","געו במפה הקטנה כדי לפתוח את המפה"],
			["היומן","חפשו את הפעמון כדי לעקוב אחרי הסיפור"],
			["קרב","בחרו פעולה ומטרה ואז געו כשהטבעות נפגשות"]]]]
	for i in 2:
		var x=744 if i==0 else 151
		var col=columns[i]
		u.say(col[0],Vector2(x+538,134),30,GOLD,1)
		for j in col[1].size():
			var q=col[1][j]
			var y=195+j*49
			u.card(Rect2(x+395,y-20,147,40),Color("#202c56"),Color("#677eab"),1,9)
			u.say(q[0],Vector2(x+468,y),19,GOLD,0,134)
			u.say(q[1],Vector2(x+378,y),20,PALE,1,374)
	u.divider(Vector2(720,628),822)
	u.say("בשלט: A דיבור וקפיצה, X קרב, Y תיק, B חזרה, Start תפריט." if Input.get_connected_joypads().size()>0 else "ברשימה ארוכה גוררים את האצבע למעלה ולמטה. אפשר להחזיק את הטלפון בכל כיוון." if g.touch_mode else "בתפריטים בוחרים בחצים או עם Tab ומאשרים ברווח. בקרב אפשר לבחור גם עם 1 עד 6.",Vector2(855,681),20,SOFT,0,854)
	u.button("ok",Rect2(168,650,202,64),"הבנתי",func():close(),{"size":24})
func transfer(u):
	var tr=g.transfer
	var sending=g.mode=="field"
	var c=720
	u.window(Rect2(270,96,900,625),"גיבוי והעברה" if sending else "ייבוא מסע")
	if sending:
		u.say("מסע %d · %s"%[int(g.conf.slot)+1,tr.summary(g.S)],Vector2(c,181),23,GOLD,0,800)
	else:
		u.say("ממשיכים מהמכשיר הקודם",Vector2(c,181),28,GOLD)
	var cloud=tr.available()
	if cloud:
		u.button("cloud",Rect2(460,225,520,74),"גיבוי בחשבון שלי" if sending else "טעינה מהחשבון שלי",func():
			if sending:tr.send("upload")
			else:tr.receive("cloud"),{"on":not tr.pending,"size":25})
		u.say("גיבוי אחד בחשבון. ההעברה מתבצעת רק בלחיצה.",Vector2(c,336),21,SOFT)
	var y=397 if cloud else 277
	u.button("file",Rect2(460,y,520,74),"שמירת עותק בקובץ" if sending else "בחירת קובץ מהמכשיר",func():
		if sending:tr.send("file")
		else:tr.receive("file"),{"on":not tr.pending,"size":25})
	u.say("העבירו את קובץ המסע ובחרו ״ייבוא מסע״ במסך הבית." if sending else "אחרי בחירת הגיבוי תוכלו לבדוק אותו ולבחור היכן לשמור.",Vector2(c,y+113),21,SOFT,0,800)
	u.divider(Vector2(c,558),630)
	var note="השמירה האוטומטית מקומית. גבו לפני מעבר למכשיר אחר."
	if OS.has_feature("web") and not OS.is_userfs_persistent():note="הדפדפן אינו שומר לאורך זמן. מומלץ להוריד קובץ."
	u.lines(tr.message if tr.message!="" else note,Vector2(c,612),21,740,PALE,0)
## Three places for three journeys. Choose one to start, to go on, or to keep the journey in.
func slots(u):
	var how=arg
	u.window(Rect2(250,90,940,630),{"new":"מסע חדש: איפה לשמור?","load":"מסעות שמורים","save":"לשמור את המסע","import":"איפה לשמור את הגיבוי?"}.get(how,""))
	for i in 3:
		var d=saved_slots[i]
		var r=Rect2(300,170+i*170,840,150)
		var on=i==int(g.conf.slot)
		u.card(r,Color(.06,.08,.24,.92),GOLD if on else Color(.55,.6,.85,.7),2 if on else 1,18)
		u.say("מסע %d"%(i+1),Vector2(r.end.x-30,r.position.y+34),26,GOLD,1)
		if d.is_empty():
			u.say("ריק. כאן מתחיל סיפור חדש.",Vector2(r.end.x-30,r.position.y+90),21,SOFT,1)
		else:
			u.face(d.lead,Vector2(r.end.x-210,r.position.y+38),30,true)
			u.say(d.map,Vector2(r.end.x-260,r.position.y+34),24,PALE,1)
			var h=int(d.time/3600.0)
			var mi=int(fmod(d.time,3600.0)/60.0)
			var ago=""
			if d.saved>0:
				var dt=Time.get_datetime_dict_from_unix_time(int(d.saved+Time.get_time_zone_from_system().bias*60))
				ago="  ·  נשמר %02d/%02d %02d:%02d"%[dt.day,dt.month,dt.hour,dt.minute]
			u.say("דרגה %d  ·  חותמות %d מתוך 9  ·  %d:%02d שעות משחק%s"%[d.lv,d.seals,h,mi,ago],Vector2(r.end.x-30,r.position.y+92),19,SOFT,1,570)
		var label={"new":"להתחיל כאן","load":"להמשיך","save":"לשמור כאן","import":"לייבא לכאן"}[how]
		if how=="load" and d.is_empty():continue
		u.button("slot%d"%i,Rect2(r.position.x+24,r.position.y+45,200,60),label,func():pick_slot(i,how,not d.is_empty()),{"size":22})
func pick_slot(i:int,how:String,full:bool):
	match how:
		"import":g.transfer.pick(i)
		"new":
			if full:ask("להתחיל כאן מסע חדש? המסע שהיה שמור כאן יימחק.",[["להתחיל מחדש",func():
				g.use_slot(i)
				close()
				g.start(false)],["לא",Callable()]],1)
			else:
				g.use_slot(i)
				close()
				g.start(false)
		"load":
			g.use_slot(i)
			close()
			g.start(true)
		"save":
			var keep=func():
				if not g.store(g.path_for(i)):return
				g.use_slot(i)
				g.sound("sfx_perfect")
				close()
				g.toast("המסע נשמר במקום %d."%(i+1),"loot/c20.webp")
			if full and i!=int(g.conf.slot):ask("לשמור על המסע שכבר שמור כאן?",[["לשמור",keep],["לא",Callable()]],1)
			else:keep.call()
## The end of the second book: Avia's first drawing, ironed out and hung above the beds.
func drawing(u):
	u.draw_rect(g.screen,Color(.95,.86,.74,.97))
	for i in 9:u.draw_line(Vector2(i*180,0)-g.extra,Vector2(i*180,900)+g.extra,Color(.9,.78,.64,.6),2)
	var c=Vector2(720,352)
	u.sheet(Rect2(c-Vector2(430,290),Vector2(860,580)),Color("#fffdf6"),6,10,-.012)
	for q in [[Vector2(-400,-280),-.7],[Vector2(400,-280),.7]]:u.tape(c+q[0],130,q[1],Color("#f08fb4"),26)
	for q in [[[-420,-60],[-110,30],[90,-40],[420,40]],[[-60,-280],[-20,-60],[-70,110],[10,286]]]:       # the old creases stay
		u.draw_polyline(PackedVector2Array(q.map(func(p):return c+Vector2(p[0],p[1]))),Color(.72,.74,.84,.5),2.5,true)
	var t=clampf(u.t-since,0,9)
	var wob=func(k:float)->float:return 0.0 if g.conf.reduce else sin(u.t*1.7+k)*2.5
	u.draw_arc(c+Vector2(330,-210),46,0,TAU,40,Color("#f6b73c"),9,true)                                   # a sun that left its circle
	for i in 9:u.draw_line(c+Vector2(330,-210)+Vector2.from_angle(i*.7)*60,c+Vector2(330,-210)+Vector2.from_angle(i*.7+.06)*(84+i%3*9),Color("#f6b73c"),8,true)
	for i in 34:u.draw_line(c+Vector2(-400+i*24,250),c+Vector2(-394+i*24+wob.call(i),222-(i*7)%16),Color("#7fb868"),7,true)
	var folk=[[-150,1.12,"#5b8fd8","#6b4226",0],[0,1.3,"#ee7f9f","#5a3420",1],[140,.8,"#d9483b","#7a4a2a",2],[-300,1.45,"#4d6b8a","#3a2a22",3],[290,1.4,"#a86fb8","#6b3f28",4]]
	for f in folk:
		if t<.4+f[4]*.35:continue
		var s=f[1]
		var foot=c+Vector2(f[0],236)
		var ink=Color("#4b4560")
		var head=foot+Vector2(wob.call(f[4]),-190*s)
		if f[4]==3:                               # father wears trousers and a square shirt
			u.draw_colored_polygon(PackedVector2Array([foot+Vector2(-28,-150)*s,foot+Vector2(28,-150)*s,foot+Vector2(24,-74)*s,foot+Vector2(-24,-74)*s]),Color(f[2]))
			for x in [-13,13]:u.draw_line(foot+Vector2(x,-76)*s,foot+Vector2(x*1.4,-14),Color("#8a6a4a"),19,true)
		else:u.draw_colored_polygon(PackedVector2Array([foot+Vector2(-7,-150)*s,foot+Vector2(9,-150)*s,foot+Vector2(46,-52)*s,foot+Vector2(-42,-56)*s]),Color(f[2]))
		for x in [-16,17]:u.draw_line(foot+Vector2(x,-54)*s,foot+Vector2(x*1.2,0),ink,6,true)
		u.draw_circle(head,37*s,Color("#fbd9bd"))
		u.draw_arc(head,37*s,0,TAU,36,ink,4,true)
		u.draw_arc(head+Vector2(0,-4)*s,38*s,PI*1.02,PI*1.98,24,Color(f[3]),13*s,true)
		if f[4]<3 or f[4]==4:for x in [-1,1]:u.draw_line(head+Vector2(x*37,-4)*s,head+Vector2(x*48,34)*s,Color(f[3]),11*s,true)
		for x in [-13,13]:u.draw_circle(head+Vector2(x,-3)*s,4.5*s,ink)
		u.draw_arc(head+Vector2(0,6)*s,15*s,.25,PI-.25,16,Color("#d9483b"),4,true)
	if t>2.2:
		for q in [[-300,-150],[-150,0],[0,140],[140,290]]:                                                   # everyone holds hands
			var a=c+Vector2(q[0]+8,236-118*(1.4 if q[0]==-300 else 1.1))
			var b=c+Vector2(q[1]-6,236-118*(1.4 if q[1]==290 else .8 if q[1]==140 else 1.1))
			u.draw_polyline(PackedVector2Array([a,a.lerp(b,.5)+Vector2(0,34),b]),Color("#4b4560"),6,true)
		u.pic("res://art/dudu.webp",u.square(c+Vector2(-215,-90+wob.call(9)*2),110))
		u.pic("res://art/star.webp",u.square(c+Vector2(40,-215+wob.call(3)*2),104))
		u.pic("npc/shade.webp",u.square(c+Vector2(372,170+wob.call(5)),86))
	u.say("הציור הראשון של אביה",Vector2(720,684),40,Color("#8a4a63"),0,0,false)
	u.say("לא הכי יפה. הראשון. אין עוד אחד כזה.",Vector2(720,724),22,Color("#6a5560"),0,0,false)
	if t>2.6:u.button("hang",Rect2(590,746,260,52),"לתלות מעל המיטות",func():close(),{"size":21,"sel":true})
## The end of the third book: one wall, two rooms, and a string with a cup at each end.
func string(u):
	u.night=true
	u.paper_night(620)
	var t=clampf(u.t-since,0,30)
	u.pic("res://art/star.webp",u.square(Vector2(720,92+sin(u.t)*6),118))
	u.pic("npc/shade.webp",u.square(Vector2(1210,196+sin(u.t*1.3)*4),84))
	var room=func(r:Rect2,wall:Color,floor_:Color):
		u.sheet(r.grow(9),Color("#fff6e2"),8,12)
		u.draw_rect(r,wall)
		for i in int(r.size.x/46):u.draw_rect(Rect2(r.position+Vector2(i*46,0),Vector2(23,r.size.y-90)),Color(1,1,1,.07))
		u.draw_rect(Rect2(r.position+Vector2(0,r.size.y-90),Vector2(r.size.x,90)),floor_)
	var big=Rect2(90,236,760,390)
	var small_=Rect2(884,236,466,390)
	room.call(big,Color("#8fa6d8"),Color("#b98a62"))
	room.call(small_,Color("#d99ab4"),Color("#a87a58"))
	for q in [[Vector2(300,330),"#ffe9a8"],[Vector2(1230,330),"#ffe9a8"]]:
		u.halo(q[0]-Vector2(0,30),118,Color("#ffd873"))
	var bed=func(p:Vector2,col:Color):
		u.sheet(Rect2(p-Vector2(96,34),Vector2(192,60)),Color("#7a5236"),10,5)
		u.sheet(Rect2(p-Vector2(90,46),Vector2(180,54)),col,12,3)
		u.sheet(Rect2(p+Vector2(28,-58),Vector2(58,32)),Color("#fffaf0"),12,2)
	bed.call(Vector2(210,584),Color("#f3a6bd"))
	bed.call(Vector2(690,584),Color("#a9d79b"))
	bed.call(Vector2(1240,584),Color("#9cc4f0"))
	u.sheet(Rect2(440,262,150,102),Color("#fffdf6"),4,5,-.03)          # the first drawing, on its wall
	for i in 3:
		var x=478+i*37
		var s=[1.0,1.15,.75][i]
		u.draw_circle(Vector2(x,304+(1-s)*22),9*s,Color("#4b4560"))
		u.draw_line(Vector2(x,312+(1-s)*22),Vector2(x,340),Color(["#5b8fd8","#ee7f9f","#d9483b"][i]),9*s,true)
	u.painted(1,Vector2(396,604),1.12,1)
	u.painted(2,Vector2(556,606),1.2,1)
	u.painted(0,Vector2(1036,604),1.16,7)
	u.pic("res://art/dudu.webp",u.square(Vector2(866,214+sin(u.t*2)*3),86))
	var a=Vector2(612,470)
	var b=Vector2(978,452)
	var line=PackedVector2Array()
	for i in 31:
		var q=i/30.0
		line.append(a.lerp(b,q)+Vector2(0,sin(q*PI)*20+(0.0 if g.conf.reduce else sin(u.t*9-q*16)*2.4*sin(q*PI))))
	u.draw_circle(Vector2(867,line[21].y),13,Color("#3a2a44"))
	u.draw_polyline(line,Color("#7a1730"),7,true)
	u.draw_polyline(line,Color("#ee4a62"),4,true)
	for q in [a,b]:
		var d=-1 if q==a else 1
		u.draw_colored_polygon(PackedVector2Array([q+Vector2(0,-15),q+Vector2(d*36,-21),q+Vector2(d*36,21),q+Vector2(0,15)]),Color("#ffd76e"))
		u.draw_polyline(PackedVector2Array([q+Vector2(0,-15),q+Vector2(d*36,-21),q+Vector2(d*36,21),q+Vector2(0,15),q+Vector2(0,-15)]),Color("#7a4a26"),4,true)
	var talk_=int(t/2.6)%4
	for q in [[Vector2(470,416),"את ערה?",0],[Vector2(1150,416),"ערה.",1],[Vector2(470,416),"גם אני.",2],[Vector2(1150,416),"לילה טוב, שתיכן.",3]]:
		if q[2]!=talk_ or t<1.2:continue
		var w=u.width(q[1],22)+44
		u.night=false
		u.sheet(Rect2(q[0]-Vector2(w*.5,24),Vector2(w,48)),Color("#fffaf0"),20,5)
		u.say(q[1],q[0],22,PALE,0,0,false)
		u.night=true
	u.say("קיר אחד, חוט אחד",Vector2(720,676),42,GOLD)
	u.say("מושכים פעמיים, ומישהי מושכת חזרה.",Vector2(720,720),23,PALE)
	if t>2.4:u.button("fin3",Rect2(560,746,320,54),"לילה טוב",func():close(),{"size":22,"sel":true})
	u.night=false
## The end of the fourth book: one chain, with nobody missing from the middle.
func chain(u):
	u.night=true
	u.paper_night(640)
	var t=clampf(u.t-since,0,30)
	u.pic("res://art/star.webp",u.square(Vector2(1240,112+sin(u.t)*6),104))
	u.pic("res://art/dudu.webp",u.square(Vector2(196,120+sin(u.t*2)*4),104))
	var right=[0]                              # who holds whom: Arbel on one side of the middle, Abigail on the other
	var left=[1,2]
	for i in People.ALL:
		if not People.met(g,i):continue
		if right.size()<=left.size():right.append(i)
		else:left.append(i)
	right.reverse()
	var row=right+[-1]+left
	var step=minf(118.0,1330.0/(row.size()-1))
	var hang=func(q:float)->float:return 250+sin(q*PI)*86
	var line=PackedVector2Array()
	for i in 41:line.append(Vector2(1440-i*36,hang.call(i/40.0)-step*.44))
	u.draw_polyline(line,Color("#e9c27a"),4,true)
	for k in row.size():
		if t<k*.10:continue
		var x=720+((row.size()-1)*.5-k)*step
		var p=Vector2(x,hang.call(clampf((1440-x)/1440,0,1))+(0.0 if g.conf.reduce else sin(u.t*1.4+k*.6)*3))
		if row[k]<0:u.pic("boss/17.webp",u.square(p+Vector2(0,10),step*1.42))
		else:
			u.pic("loot/e%d.webp"%(42+k%8),u.square(p+Vector2(0,8),step*1.24))
			u.face(row[k],p-Vector2(0,step*.27),step*.19)
	for i in 3:u.painted([0,1,2][i],Vector2([970,720,480][i],668),1.3,0,Color.WHITE,int(u.t*.4+i)%3==0)
	u.say("שרשרת אחת, ואף אחד לא חסר באמצע",Vector2(720,700),38,GOLD,0,1200)
	u.say("מי שעומדת באמצע מחזיקה בשתי ידיים.",Vector2(720,738),22,PALE,0,1200)
	if t>2.4:u.button("fin4",Rect2(560,760,320,48),"לתלות בחלון",func():close(),{"size":21,"sel":true})
	u.night=false
func finale(u):
	u.night=true
	u.paper_night(600)
	u.halo(Vector2(720,150),520,Color("#ffd873"))
	u.pic("res://art/star.webp",u.square(Vector2(720,150+sin(u.t)*8),170))
	var pals=People.ALL.filter(func(i):return People.met(g,i))
	for k in pals.size():                     # they stand on both sides, the first ones in front
		var row=k/4
		guest(u,pals[k],Vector2([190,1250,345,1095][k%4]+[0,-70,60][row]*(1 if k%2==0 else -1),622-row*86),300.0-row*36,Color(1-row*.10,1-row*.10,1-row*.05))
	for i in 3:u.painted([1,0,2][i],Vector2(530+i*190,628),1.42,0,Color.WHITE,int(u.t*.4+i)%3==0)
	u.say("הכוכב חזר הביתה",Vector2(720,672),46,GOLD)
	u.say("אבל אחרי העמוד האחרון יש עוד דפים. לילה מחכה לכן בכפר.",Vector2(720,718),24,PALE)
	if u.t-since>2:u.button("fin",Rect2(570,744,300,56),"להמשיך לטייל",func():close(),{"size":22})
	u.night=false
