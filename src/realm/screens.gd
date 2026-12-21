extends RefCounted
## Every window of the game. Each one is painted from the state, so nothing can go stale.
const Scenery=preload("res://src/realm/scenery.gd")
const K=preload("res://src/realm/kit.gd")
const Chimes=preload("res://src/realm/chimes.gd")
const DB=preload("res://src/realm/db.gd")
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
	portrait_garden=null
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
	for i in 16:u.draw_rect(Rect2(g.screen.position.x,g.screen.end.y-(i+1)*15,g.screen.size.x,15),Color(.02,.02,.12,.8*(1-i/16.0)))
	for i in 12:u.draw_rect(Rect2(g.screen.position.x,g.screen.position.y+i*12,g.screen.size.x,12),Color(.02,.02,.14,.34*(1-i/12.0)))
	for i in 26:                                  # fireflies between the trees
		var q=Vector2(fposmod(i*211.7+sin(t*.31+i)*60+t*(6+i%5),1440),250+fposmod(i*97.3,430)+sin(t*.8+i*1.7)*22)
		var a=.35+.35*sin(t*(1.3+i%3*.4)+i*2)
		u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),u.square(q,26+i%4*9),false,Color(1,.86,.5,a))
		u.draw_circle(q,1.8,Color(1,.97,.8,a+.2))
	var e=clampf((t-.3)/1.2,0,1)
	e=1-pow(1-e,3)
	var logo=K.pic("ui/logo.webp")
	if logo:
		var w=820.0*(.94+.06*e)
		var h=w*logo.get_height()/logo.get_width()
		u.draw_texture_rect(logo,Rect2(720-w*.5,176-h*.5+sin(t*.9)*4,w,h),false,Color(1,1,1,e))
	if page==0:
		var a=clampf((t-.8)/.7,0,1)*(.86+.14*sin(t*2.6-1.2))
		u.say("געו במסך כדי להתחיל" if g.touch_mode else "לחצו על רווח או געו במסך כדי להתחיל",Vector2(720,748),29,Color(1,.94,.75,a))
		u.divider(Vector2(720,782),420,a*.8)
	elif name=="":
		var active=saved_slots[int(g.conf.slot)]
		var rows=[]
		if not active.is_empty():rows.append(["המשך המסע",func():g.start(true),"loot/b19.webp"])
		rows.append(["מסע חדש",func():open("slots","new"),"loot/b18.webp"])
		if saved_slots.any(func(d):return not d.is_empty()):rows.append(["מסעות שמורים",func():open("slots","load"),"loot/c20.webp"])
		rows.append(["איך משחקים",func():open("controls"),"loot/b21.webp"])
		rows.append(["הגדרות",func():open("menu"),"res://art/ui/gear.png"])
		rows.append(["ייבוא מסע",func():open("transfer"),"loot/b22.webp"])
		var bw=minf(292,1320.0/rows.size()-16)
		for i in rows.size():
			var x=720+(rows.size()*.5-i-1)*(bw+16)+8
			u.button("t%d"%i,Rect2(x,708,bw,70),rows[i][0],rows[i][1],{"icon":rows[i][2],"size":24,"sel":i==0 and not u.keyboard})
		if not g.touch_mode:u.say("חצים לבחירה   ·   Enter לאישור   ·   F1 לעזרה",Vector2(720,795),16,SOFT)
# ================================================================== the field
func at_screen(p:Vector2)->Vector2:return g.glass.affine_inverse()*(g.get_viewport().get_canvas_transform()*p)
func hud(u):
	var w=g.world
	for s in w.spots:
		if s.kind in ["door","exit","lair"]:
			if s.p.distance_to(w.here())<420 and s.get("side","")!="out":
				var n=JSON_name(s.to)
				var lock=int(s.get("need",0))>int(g.S.seals)
				var p=at_screen(s.p+Vector2(0,92 if s.get("side","") in ["e","w"] else -30 if s.kind=="exit" else 26))
				p=p.clamp(Vector2(120,60),Vector2(1320,760))
				var l=u.width(n,19)+44
				u.card(Rect2(p.x-l*.5,p.y-17,l,34),Color(.04,.06,.19,.86),GOLD if not lock else Color("#8b8fae"),1,17)
				u.say(n,p+Vector2(0,0),19,GOLD if not lock else Color("#b8bcd6"))
				if lock:
					u.star(p+Vector2(-14,32),11,Color("#ffd65c"))
					u.say(str(s.need),p+Vector2(12,33),19,Color("#ffd65c"))
	for a in w.people:
		var mk=g.marker(a.id)
		if mk!="":
			var p=at_screen(a.position+Vector2(0,-150-absf(sin(u.t*3))*8))
			u.draw_circle(p,19,Color("#1a2452"))
			u.draw_arc(p,19,0,TAU,32,GOLD if mk!="…" else SOFT,3,true)
			u.say(mk,p+Vector2(0,1),28 if mk!="…" else 20,Color("#ffd65c") if mk!="…" else SOFT)
	for f in w.foes:
		if f.seen>0:u.say("!",at_screen(f.position+Vector2(0,-130-f.seen*20)),52,Color("#ff6a6a"))
	if g.talk.size()>0 or name!="":return
	party(u)
	minimap(u)
	goal(u)
	way(u)
	var b=[["menu","res://art/ui/gear.png","תפריט","Esc"],["journal","loot/c20.webp","יומן","J"],["map","loot/b18.webp","מפה","M"],["tree","skill/%d_%d.webp"%[int(g.S.lead),[11,11,11][int(g.S.lead)]],"עץ כוחות","K"],["hero","gear/%d_%d_1.webp"%[int(g.S.lead),maxi(0,int(g.S.party[g.S.lead].eq[1][0]))],"ציוד","C"],["bag","loot/b21.webp","תיק","I"]]
	for i in b.size():
		var r=Rect2(412+i*101,696+g.extra.y,86,86) if g.touch_mode else Rect2(26+i*76-g.extra.x,726+g.extra.y,66,66)
		var q=b[i]
		u.slot("m"+q[0],r,q[1],GOLD,func():open(q[0]),{"tip":[q[2],"קיצור במקלדת: "+q[3]]})
		if q[0]=="tree" and g.S.party.any(func(h):return int(h.pts)>0):badge(u,r)
		if q[0]=="bag" and g.S.fresh.size()>0:badge(u,r)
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
	if g.banner[1]>0:
		var a=minf(1,g.banner[1]*1.5)*minf(1,(3.2-g.banner[1])*2.5)
		u.say(g.banner[0],Vector2(720,132),50,Color(1,.92,.7,a))
		u.divider(Vector2(720,178),430,a)
	if flash>0:
		flash=0.0 if g.conf.reduce else maxf(0,flash-.035)
		u.draw_rect(g.screen,Color(1,1,1,flash*.7))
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
	for i in 3:
		var h=g.S.party[i]
		var s=g.stats(i)
		var y=58+i*88-g.extra.y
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
	u.draw_circle(c,rad+3,Color("#0a1136"))
	var pts=PackedVector2Array()
	var uvs=PackedVector2Array()
	for i in 48:
		var d=Vector2.from_angle(TAU*i/48)
		pts.append(c+d*rad)
		uvs.append((mid+d*span*.5)/size)
	var edge=Rect2(c+(Vector2.ZERO-mid)/(span*.5)*rad,size/(span*.5)*rad)      # only the part of the disc the map really covers
	var shape=Geometry2D.intersect_polygons(pts,PackedVector2Array([edge.position,Vector2(edge.end.x,edge.position.y),edge.end,Vector2(edge.position.x,edge.end.y)]))
	if shape.size()>0:
		uvs=PackedVector2Array()
		for q in shape[0]:uvs.append((q-edge.position)/edge.size)
		u.draw_colored_polygon(shape[0],Color(1,1,1),uvs,tex)
	var dot=func(p:Vector2,r:float,col:Color):
		var q=(p-mid)/(span*.5)*rad
		if q.length()<rad-4:
			u.draw_circle(c+q,r+1.5,Color(0,0,.1,.8))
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
	u.pic("res://art/ui/compass_ring.png",Rect2(c-Vector2(106,103),Vector2(212,207)))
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
	for id in DB.REGION+["village","home","bakery","smithy","observatory","inn","potions","market","hall","bedroom"]+DB.REGION.map(func(r):return "lair_"+r):
		var m=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json"%id))
		if not m is Dictionary:continue
		var l=[]
		for d in m.doors:l.append([d.to,Vector2(d.at[0],d.at[1]),0])
		for e in m.exits:l.append([e.to,Vector2(e.at[0],e.at[1]),int(e.get("need",0))])
		if m.lair:l.append(["lair_"+id,Vector2(m.lair[0],m.lair[1]+14),0])
		links[id]=l
		for n in m.npcs:homes[int(n[0])]=[id,Vector2(n[1],n[2])]
func way_goal()->Array:
	learn_ways()
	if g.S.map=="bedroom" and int(g.S.seals)>=9:return ["bedroom",Vector2(760,720)]
	if g.S.track_song and Chimes.ready(g):
		var chime=Chimes.target(g.world)
		if not chime.is_empty():return chime
	for k in g.S.quests:
		if int(g.S.quests[k])>=0 and g.quest_ready(k) and homes.has(int(DB.QUEST[k][0])):return homes[int(DB.QUEST[k][0])]
	if int(g.S.quests.get("cat",-1))==0:
		return ["grove",g.world.cat.position if g.S.map=="grove" and g.world.cat else Vector2(2050,1560)]
	var s=int(g.S.seals)
	if s>=9:return ["bedroom",null] if g.S.flags.get("end",0)==0 else []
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
		if l[2]<=int(g.S.seals) and not seen.has(l[0]):
			seen[l[0]]=true
			q.append([l[0],l[1]])
	while q.size()>0:
		var c=q.pop_front()
		if c[0]==to:return c[1]
		for l in links.get(c[0],[]):
			if l[2]<=int(g.S.seals) and not seen.has(l[0]):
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
	u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(o-Vector2(40,40),Vector2(80,80)),false,Color(hue,al*.55))
	var outer=PackedVector2Array([o+f*30*k,o+side*20*k-f*6*k,o-f*1*k,o-side*20*k-f*6*k])
	u.draw_colored_polygon(outer,Color(.22,.08,.1,al*.9))
	var inner=PackedVector2Array([o+f*25*k,o+side*15*k-f*3*k,o+f*3*k,o-side*15*k-f*3*k])
	u.draw_colored_polygon(inner,Color(hue,al))
	u.draw_polyline(PackedVector2Array([o+side*15*k-f*3*k,o+f*25*k]),Color(1,.97,.8,al*.8),2.0,true)
func objective()->String:
	if g.S.map=="bedroom" and int(g.S.seals)>=9:return "גשו לאור שבקצה השטיח כדי לחזור לכפר"
	if g.S.track_song and Chimes.ready(g):return Chimes.hint(g)
	if g.S.map.begins_with("lair_") and not g.world.flag("gate") and g.world.spots.any(func(s):return s.kind=="lever"):
		return "משכו בשתי הידיות כדי לפתוח את שער המאורה"
	return DB.GOAL[mini(9,int(g.S.seals))]

func goal(u):
	var r=Rect2(214-g.extra.x,30-g.extra.y,330,92)
	u.card(r,Color(.04,.06,.2,.7),Color("#6d6488"),1,14)
	u.say("פעמון הבוקר" if g.S.track_song and Chimes.ready(g) else "המסע הגדול",Vector2(r.end.x-16,r.position.y+18),17,GOLD,1)
	u.stars(Vector2(r.position.x+152,r.position.y+18),int(g.S.seals),11)
	u.lines(objective(),Vector2(r.end.x-16,r.position.y+44),16,300,PALE,1,1.4,2)
	u.zone("goal",r,func():
		open("journal")
		if g.S.track_song:go(3))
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
# ================================================================== talking
func talking(u):
	var row=g.talk[g.talk_at]
	var sp=row[0]
	var e=1-pow(1-clampf(g.talk_t*5,0,1),3)
	u.draw_rect(g.screen,Color(.02,.02,.1,.28))
	for i in 10:u.draw_rect(Rect2(g.screen.position.x,g.screen.end.y-(i+1)*38,g.screen.size.x,38),Color(.02,.02,.1,.5*(1-i/10.0)))
	var r=Rect2(110,584,1220,196)
	var sis=sp.length()==1
	var mid=1150.0 if sis else 290.0
	if sis:
		for k in 3:
			if k==int(sp):continue
			hd(u,k,Vector2(1010 if k==(int(sp)+1)%3 else 1290,640),.82,7 if k==(int(sp)+1)%3 else 0,Color(.42,.45,.62))
		hd(u,int(sp),Vector2(mid,652-8*(1-e)),1.12,0)
	else:
		var tex=K.pic(DB.portrait(sp))
		if tex:
			var s=minf(400.0/tex.get_height(),430.0/tex.get_width())*(.96+.04*e)
			var bob=sin(u.t*2)*5 if sp in ["lily","dudido"] else sin(u.t*1.6)*1.5
			if sp=="lily":u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),u.square(Vector2(mid,430),560),false,Color(1,.85,.45,.5))
			u.pic(DB.portrait(sp),Rect2(mid-tex.get_width()*s*.5,620-tex.get_height()*s+bob,tex.get_width()*s,tex.get_height()*s),Color.WHITE,sp.begins_with("boss"))
	u.card(r.grow(-5),Color(.03,.045,.15,.95),Color.TRANSPARENT,0,24,Color(0,0,.06,.6),20)
	u.nine("panel",r,1,.8)
	var nm=DB.speaker(sp)
	var nw=maxf(170,u.width(nm,25)+90)
	u.nine("pill",Rect2(r.end.x-70-nw if sis else r.position.x+70,r.position.y-25,nw,50))
	u.say(nm,Vector2(r.end.x-70-nw*.5 if sis else r.position.x+70+nw*.5,r.position.y),25,Color(DB.TINT[int(sp)]) if sis else GOLD)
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
func hd(u,i:int,foot:Vector2,s:float,dir:=0,tint:=Color.WHITE):
	u.model(i,foot,s*2.05,dir,tint)
# ================================================================== small notes
func notes(u):
	var compact=name in ["hero","sisters","tree","shop","ask","bag"]
	var y=754.0 if compact else 170.0 if g.mode=="field" else 120.0
	for q in (g.toasts.slice(-1) if compact else g.toasts):
		var a=minf(1,q[1]*2)*minf(1,(3.4-q[1])*5)
		var w=u.width(q[0],21)+(96 if q[2]!="" else 60)
		w=minf(w,980)
		var r=Rect2(720-w*.5,y,w,50)
		u.card(r,Color(.04,.06,.2,.93*a),Color(GOLD,a),2,25,Color(0,0,0,.4*a),8)
		if q[2]!="":
			u.pic(q[2],u.square(Vector2(r.end.x-34,r.get_center().y),42),Color(1,1,1,a))
			u.say(q[0],Vector2(r.end.x-64,r.get_center().y),21,Color(PALE,a),1,w-90)
		else:u.say(q[0],r.get_center(),21,Color(PALE,a),0,w-40)
		y+=58
func found(u):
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
		u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),u.square(Vector2(x,362),210),false,Color(q[2],.55*d))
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
	if not name in ["ask","finale",""]:cross(u)
func cross(u,p:=Vector2(1376,60)):
	var h=u.hot("close")
	u.pic("res://art/ui/close.png",u.square(p,58 if h else 54))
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
	for i in rows.size():u.button("tab%d"%i,Rect2(x-(i+1)*(w+6),y,w,48),rows[i],func():go(i),{"sel":tab==i,"size":20})
func faces(u,x:float,y:float,gap:=92.0):
	for i in 3:
		u.face(i,Vector2(x-i*gap,y),34,i==who)
		u.zone("f%d"%i,u.square(Vector2(x-i*gap,y),78),func():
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
		if filter==0 or filter==f:out.append({"k":"item","id":id,"n":int(g.S.bag[id]),"icon":DB.item_icon(id),"tint":DB.item_tint(id),"name":d[0],"sub":d[1],"price":maxi(1,int(d[3]*(.6 if d[2]=="mat" else .4)))})
	return out
func stat_line(d:Dictionary)->String:
	var out=[]
	for k in d:if DB.STAT_NAME.has(k) and d[k]!=0:out.append("%s +%s"%[DB.STAT_NAME[k],"%d%%"%roundi(d[k]*100) if k=="crit" else str(int(d[k]))])
	return ", ".join(out)
func detail(u,r:Rect2,q,deep:=true)->float:
	u.card(r,Color(.04,.06,.2,.88),Color("#6d6488"),1,16)
	if q==null:return r.position.y
	var c=r.get_center().x
	u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),u.square(Vector2(c,r.position.y+88),240),false,Color(q.tint,.4))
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
	if kind in DB.ACC or kind=="use" and not DB.ITEM[q.id][4].has("party") and not DB.ITEM[q.id][4].has("delay"):
		u.say("למי?",Vector2(r.get_center().x,r.end.y-196),19,GOLD)
		for i in 3:
			var p=Vector2(r.get_center().x+(1-i)*108,r.end.y-134)
			u.face(i,p,38,u.hot("to%d"%i),int(g.S.party[i].hp)<=0)
			if kind=="use":
				var s=g.stats(i)
				u.bar(Rect2(p.x-38,p.y+46,76,8),g.S.party[i].hp/s.hp,Color("#f0566c"))
				u.bar(Rect2(p.x-38,p.y+58,76,7),g.S.party[i].mp/s.mp,Color("#4d9cf0"))
			elif g.S.party[i].acc[kind]!="":u.pic(DB.item_icon(g.S.party[i].acc[kind]),u.square(p+Vector2(30,34),34))
			u.zone("to%d"%i,u.square(p,90),func():
				if kind=="use":g.use_item(q.id,i)
				else:g.wear_acc(i,q.id),"")
	elif kind in ["use","field"] and not DB.ITEM[q.id][4].has("delay"):u.button("use",Rect2(r.position.x+62,r.end.y-112,260,60),"להשתמש",func():g.use_item(q.id,0),{"size":23,"snd":""})
	elif kind=="use":u.say("שימושי בתוך קרב",Vector2(r.get_center().x,r.end.y-84),18,SOFT)
# ------------------------------------------------------------------ equipment
## A full party view. Who is selected here and who leads on the map are distinct
## until the player confirms, so browsing cannot accidentally switch the party.
var portrait_garden:Texture2D
func sisters(u):
	var box=g.screen
	if portrait_garden==null:portrait_garden=Scenery.backdrop("grove")
	u.draw_texture_rect(portrait_garden,Scenery.fill(portrait_garden,box),false)
	u.draw_rect(box,Color(.04,.05,.18,.29))
	for j in 32:
		var a=1.0-j/32.0
		u.draw_rect(Rect2(box.position.x,box.position.y+j*7,box.size.x,7),Color(.02,.035,.12,.84*a*a))
		u.draw_rect(Rect2(box.position.x,box.end.y-(j+1)*10,box.size.x,10),Color(.015,.024,.115,.99*minf(1,a*1.68)))
	u.say("שלוש האחיות",Vector2(720,60),44,GOLD)
	u.divider(Vector2(720,109),470)
	for i in 3:
		var x=[720,1110,330][i]
		var selected=who==i
		var c=Color(DB.TINT[i])
		var h=g.S.party[i]
		var pos=Vector2(x,546)
		var hit=Rect2(x-168,132,336,520)
		var id="sister%d"%i
		u.zone(id,hit,func():who=i)
		var a=.5 if selected or u.hot(id) else .22
		u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),u.square(pos-Vector2(0,165),640),false,Color(c,a))
		u.draw_texture_rect(K.pic("res://art/ui/fx_rune.png"),Rect2(x-172,498,344,96),false,Color(c,a+.25))
		u.model(i,pos,2.48,[0,7,1][i],Color.WHITE)
		u.say(DB.SIS[i],Vector2(x,591),33,GOLD if selected else PALE)
		u.say("%s  ·  דרגה %d"%[DB.JOB[i],int(h.lv)],Vector2(x,628),21,c)
		if selected:u.divider(Vector2(x,657),260)
	u.button("inspect",Rect2(894,688,255,68),"ציוד",func():inspect("hero"),{"size":24})
	u.button("lead",Rect2(569,682,302,80),"לצאת עם "+DB.SIS[who],func():
		close()
		g.swap(who),{"size":25,"sel":true})
	u.button("powers",Rect2(291,688,255,68),"עץ הכוחות",func():inspect("tree"),{"size":24})
func inspect(screen:String):
	var chosen=who
	open(screen)
	who=chosen
func hero(u):
	u.window(Rect2(60,60,1320,700),"הציוד של "+DB.SIS[who])
	faces(u,1318,124)
	var h=g.S.party[who]
	var s=g.stats(who)
	var c=Vector2(905,600)
	u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(c.x-250,c.y-440,500,500),false,Color(Color(DB.TINT[who]),.34))
	u.draw_texture_rect(K.pic("res://art/ui/fx_rune.png"),Rect2(c.x-170,c.y-52,340,104),false,Color(Color(DB.TINT[who]),.5))
	for j in 8:
		var at=c+Vector2(sin(j*PI*.25)*126,cos(j*PI*.25)*36)
		u.draw_circle(at,4 if j==spin else 2.4,GOLD if j==spin else SOFT)
	hd(u,who,c,[1.13,1.18,1.28][who],spin)
	u.zone("spin",Rect2(c.x-110,c.y-380,220,400),func():spin=(spin+1)%8)
	u.button("spin_back",Rect2(c.x-146,636,52,46),"‹",func():spin=posmod(spin-1,8),{"size":30})
	u.button("spin_next",Rect2(c.x+94,636,52,46),"›",func():spin=posmod(spin+1,8),{"size":30})
	u.say("סיבוב הדמות",Vector2(c.x,659),17,SOFT)
	u.say("%s, דרגה %d"%[DB.JOB[who],int(h.lv)],Vector2(c.x,118),22,Color(DB.TINT[who]))
	u.bar(Rect2(c.x-130,142,260,10),float(h.xp)/DB.xp_need(int(h.lv)),Color("#ffd65c"))
	var at=[[1098,214],[1098,320],[1098,426],[712,426],[712,532],[712,320]]
	for k in 6:
		var e=h.eq[k]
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
	for k in 4:
		var a=DB.ACC[k]
		var id=h.acc[a]
		var r=u.square(Vector2(1230,214+k*106),86)
		u.slot("c%d"%k,r,DB.item_icon(id) if id!="" else "",DB.item_tint(id) if id!="" else Color("#5c6699"),func():
			slot_pick=10+k
			scroll=0,{"sel":slot_pick==10+k,"tip":[DB.ITEM[id][0],DB.ITEM[id][1]] if id!="" else [DB.KIND_NAME[a],"המקום פנוי"]})
		if id=="":u.say(DB.KIND_NAME[a],r.get_center(),17,Color("#8d97c8"))
	var names_=["בונוס סט מתחיל בארבעה חלקים","ארבעה חלקים תואמים  ·  בונוס 5%","סט מלא  ·  בונוס 10%"]
	u.say(names_[int(s.set)],Vector2(c.x,c.y+103),18,GOLD if s.set>0 else SOFT)
	u.say("ניסיון  %d / %d"%[int(h.xp),DB.xp_need(int(h.lv))] if int(h.lv)<40 else "דרגה מרבית",Vector2(c.x,171),16,SOFT)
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
		for q in goods(3):if q.k=="item" and DB.ITEM[q.id][2]==a:list.append(q)
		if h.acc[a]!="":u.button("off",Rect2(b.position.x+16,b.position.y+8,130,40),"להסיר",func():g.unwear_acc(who,a),{"size":17,"snd":""})
	if list.is_empty():u.lines("נשק חדש אפשר לקנות אצל הנפח. אפשר גם לחזק אצלו את הנשק הזה." if slot_pick==5 else "חפשו ציוד בתיבות, בשוק ובשלל הקרבות." if slot_pick<10 else "חפשו אביזרים אצל הסוחרים.",b.get_center()-Vector2(0,14),20,392,SOFT,0)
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
func tree(u):
	u.window(Rect2(60,60,1320,700),"עץ הכוחות של "+DB.SIS[who])
	faces(u,1318,124)
	var h=g.S.party[who]
	u.say(DB.JOB[who],Vector2(950,108),22,Color(DB.TINT[who]))
	u.say("נקודות כוח: %d"%int(h.pts),Vector2(950,138),21,Color("#ffd65c") if int(h.pts)>0 else SOFT)
	if pick<0:pick=DB.BRANCH[who][0][1][0]
	for b in 3:
		var x=1160-b*210
		u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(x-110,170,220,560),false,Color(Color(DB.TINT[who]),.16))
		u.say("ענף ה"+DB.BRANCH[who][b][0],Vector2(x,186),21,GOLD)
		for k in 4:
			var n=DB.BRANCH[who][b][1][k]
			var y=262+k*130
			var lit=g.rank(who,n)>0
			if k>0:
				u.draw_line(Vector2(x,y-82),Vector2(x,y-48),Color("#0a1136"),11,true)
				u.draw_line(Vector2(x,y-82),Vector2(x,y-48),Color("#ffd65c") if lit else Color("#8b79b8") if g.rank(who,DB.BRANCH[who][b][1][k-1])>0 else Color("#3c4270"),5,true)
			var free=g.learn_block(who,n)==""
			var s=100.0 if k==3 else 90.0
			if free:u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),u.square(Vector2(x,y),s*2.1),false,Color(1,.85,.4,.35+.25*sin(u.t*4+b)))
			u.slot("k%d"%n,u.square(Vector2(x,y),s),"",Color(DB.TINT[who]) if lit else Color("#6a7098"),func():pick=n,{"sel":pick==n})
			u.pic("skill/%d_%d.webp"%[who,n],u.square(Vector2(x,y),s-4),Color.WHITE if lit else Color(.5,.52,.68) if free else Color(.3,.32,.46))
			for q in DB.MAX_RANK:u.star(Vector2(x+(1-q)*19,y+s*.5+9),8,Color("#ffd65c") if q<g.rank(who,n) else Color("#343b6b"))
			if not lit and int(h.lv)<DB.NEED_LV[k]:
				u.card(Rect2(x-36,y-14,72,28),Color(.04,.05,.16,.9),Color("#8b8fae"),1,14)
				u.say("דרגה %d"%DB.NEED_LV[k],Vector2(x,y),15,SOFT)
	var r=Rect2(96,106,480,626)
	u.card(r,Color(.04,.06,.2,.88),Color("#6d6488"),1,16)
	var q=DB.SKILL[who][pick]
	var rk=g.rank(who,pick)
	var c=r.get_center().x
	u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),u.square(Vector2(c,r.position.y+92),260),false,Color(Color(DB.EL_TINT[q[8]]),.5))
	u.pic("skill/%d_%d.webp"%[who,pick],u.square(Vector2(c,r.position.y+92),140))
	u.say(q[0],Vector2(c,r.position.y+190),30,GOLD)
	var y=u.lines(q[1],Vector2(c,r.position.y+228),21,420,PALE,0)+8
	var rows=[["יסוד",DB.EL_NAME[q[8]],Color(DB.EL_TINT[q[8]])],["מאנה",str(q[3]),Color("#6fb8ff")],["מטרה",{"one":"יצור אחד","all":"כל היצורים","ally":"אחות אחת","party":"כל האחיות","self":"היא עצמה"}[q[5]],PALE]]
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
	u.say("דרגה %d מתוך %d"%[rk,DB.MAX_RANK],Vector2(c,r.end.y-124),19,SOFT)
	if why=="":u.button("learn",Rect2(c-150,r.end.y-100,300,64),"לחזק את הכוח" if rk>0 else "ללמוד את הכוח",func():g.learn(who,pick),{"size":25,"sel":true,"snd":""})
	else:u.say(why,Vector2(c,r.end.y-70),20,GOOD if rk>=DB.MAX_RANK else Color("#ffb08a"),0,430)
# ------------------------------------------------------------------ the painted map
func atlas(u,travel:bool):
	u.window(Rect2(60,46,1320,732),"לאן פותחים את השער?" if travel else "ממלכת החלומות")
	var o=Vector2(100,78)
	u.pic("arena/atlas.webp",Rect2(o,Vector2(1240,700)*.955))
	var now=g.S.map.trim_prefix("lair_")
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
	tabs(u,["משימות","יצורים","חותמות","פעמון הבוקר"],1340,100,184)
	if tab==3:
		songbook(u)
		return
	if tab==0:
		var r=Rect2(96,166,1248,104)
		u.card(r,Color("#1c2458"),GOLD,2,16)
		u.say("המסע הגדול",Vector2(r.end.x-26,r.position.y+30),24,GOLD,1)
		u.say(DB.GOAL[mini(9,int(g.S.seals))],Vector2(r.end.x-26,r.position.y+68),22,PALE,1,1150)
		u.stars(Vector2(r.position.x+250,r.position.y+32),int(g.S.seals),17)
		quests(u,g.S.quests.keys().filter(func(k):return int(g.S.quests[k])>=0)+g.S.quests.keys().filter(func(k):return int(g.S.quests[k])<0),Rect2(96,286,1248,450),false)
	elif tab==1:
		for i in 25:
			var boss=i>=16
			var n=i-16 if boss else i
			var r=Rect2(1344-(i%9+1)*138,166+(i/9)*190,128,180)
			var seen=int(g.S.kind.get(str(i),0)) if not boss else (1 if g.S.flags.has("lair_%s:boss"%DB.BOSS_OF.find_key(n)) else 0)
			var d=DB.BOSS[n] if boss else DB.FOE[n]
			u.card(r,Color(.06,.09,.27,.9),GOLD if boss and seen else Color("#5c5a78"),1,14)
			u.pic("%s/%d.webp"%["boss" if boss else "foe",n],Rect2(r.position+Vector2(12,6),Vector2(104,104)),Color.WHITE if seen else Color(.02,.03,.1,.85))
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
			u.say(DB.REGION_NAME[DB.REGION[i]],Vector2(r.end.x-122,r.position.y+48),23,GOLD if ok else SOFT,1)
			u.say(DB.BOSS[b][0] if ok else "עוד מחכה",Vector2(r.end.x-122,r.position.y+84),19,PALE if ok else SOFT,1)
			u.say("פרס: "+DB.SET_NAME[DB.TIER[i+1]],Vector2(r.end.x-122,r.position.y+116),16,SOFT,1)
			if ok:u.pic("boss/%d.webp"%b,Rect2(r.position+Vector2(4,24),Vector2(140,140)))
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
		u.say(q[1],Vector2(r.end.x-98,r.position.y+26),22,SOFT if done else GOLD,1)
		u.say(q[2] if not done else "הושלמה",Vector2(r.end.x-98,r.position.y+58),18,SOFT if done else PALE,1,r.size.x-470)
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
	var list=DB.QUEST.keys().filter(func(k):return not g.S.quests.has(k) and int(g.S.seals)>=DB.QUEST[k][8])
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
			for i in 3:
				for k in ([5] if arg=="smith" else [0,1,2,3,4]):
					if g.has_gear(i,set_,k) or (arg!="smith" and seals-t>1):continue
					out.append({"k":"gear","who":i,"slot":k,"set":set_,"up":0,"icon":DB.gear_icon(i,k,set_),"tint":Color(DB.RARITY[t]),"name":DB.gear_name(i,k,set_),"sub":"%s, ל%s"%[DB.RARITY_NAME[t],DB.SIS[i]],"price":DB.gear_price(k,set_)})
	for id in DB.SHOP[arg][2]+(["b25","b11"] if arg=="smith" else []):
		var d=DB.ITEM[id]
		if d[2] in DB.ACC and d[3]>220+170*seals:continue
		out.append({"k":"item","id":id,"icon":DB.item_icon(id),"tint":DB.item_tint(id),"name":d[0],"sub":d[1],"price":d[3],"have":int(g.S.bag.get(id,0))})
	return out
func surplus()->Array:
	return goods(2).filter(func(q):return not q.id in ["b11","b25","b28"])
func shop(u):
	var sh=DB.SHOP[arg]
	u.window(Rect2(60,60,1320,700),sh[0])
	tabs(u,["לקנות","למכור"]+(["לשדרג"] if arg=="smith" else []),1340,100,160)
	var bob=1+sin(u.t*1.8)*.008
	u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(80,150,330,330),false,Color(1,.8,.45,.3))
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
		if total>0:u.button("junk",Rect2(96,100,316,50),"למכור עודפים ב־%d"%total,func():ask("למכור עודפים ב־%d מטבעות? עפרה, ברזל ונוצות אש יישארו בתיק."%total,[["למכור",func():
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
	faces(u,1300,206)
	u.say("בחרו פריט מצויד כדי לראות את השדרוג הבא.",Vector2(800,206),20,SOFT)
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
		["כוחות מחדש","%s תקבל בחזרה את כל נקודות הכוח שלה."%DB.SIS[who],"loot/c23.webp",redo,func():
		var h=g.S.party[who]
		g.S.coins-=redo
		for k in h.sk:h.pts+=int(h.sk[k])
		h.sk={}
		for k in DB.START_SKILL[who]:
			h.sk[str(k)]=1
			h.pts-=1
		g.sound("sfx_magic")
		open("tree"),true]]
	faces(u,1120,160,84)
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
		u.say(w[3],Vector2(r.position.x+28,r.get_center().y),21,GOOD if done else SOFT,-1)
func slider(u,id:String,r:Rect2,v:float,set_:Callable):
	u.card(r.grow(2),Color("#060a22"),Color("#b8935a"),1,10)
	u.card(Rect2(r.position.x,r.position.y,maxf(16,r.size.x*v),r.size.y),Color("#5a8cf0"),Color.TRANSPARENT,0,8)
	u.draw_circle(Vector2(r.position.x+r.size.x*v,r.get_center().y),15,GOLD)
	u.draw_circle(Vector2(r.position.x+r.size.x*v,r.get_center().y),10,Color("#fff3cf"))
	u.zone(id,r.grow(16),func():
		drag=func(p):set_.call(clampf((p.x-r.position.x)/r.size.x,0,1))
		drag.call(u.mouse),"")
func menu(u):
	u.window(Rect2(247,98,946,610),"הפסקה קטנה" if g.mode!="title" else "הגדרות")
	var actions=[["איך משחקים",func():open("controls")]]
	if g.mode!="title":
		actions.push_front(["להמשיך לשחק",func():close()])
		actions.append(["שלוש האחיות",func():open("sisters")])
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
	for q in [["פחות תנועה ואפקטים","reduce"],["מסך מלא","full"]]:
		if q[1]=="full":
			var browser=g.transfer.bridge()
			if browser and browser.fullscreen!=null:
				var active=bool(browser.fullscreen)
				u.say(q[0],Vector2(1110,y),22,PALE,1)
				u.button("bfull",Rect2(702,y-29,136,58),"יציאה" if active else "הפעלה",func():browser.toggleFullscreen(),{"sel":active,"size":21})
				continue
			if OS.has_feature("mobile"):continue
		u.say(q[0],Vector2(1110,y),22,PALE,1,235)
		u.button("b"+q[1],Rect2(702,y-29,136,58),"כן" if g.conf[q[1]] else "לא",func():
			g.conf[q[1]]=not g.conf[q[1]]
			if q[1]=="full":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if g.conf.full else DisplayServer.WINDOW_MODE_WINDOWED)
			g.store_conf(),{"sel":g.conf[q[1]],"size":21})
		y+=67
	u.say("רמת קושי",Vector2(913,473),19,GOLD)
	for i in 3:
		u.button("difficulty%d"%i,Rect2(1000-155*i,495,150,60),DB.DIFFICULTY[i],func():g.set_difficulty(i),{"size":21,"sel":g.difficulty()==i})
	u.say(DB.RULES[g.difficulty()],Vector2(912,582),17,SOFT,0,486)
	u.divider(Vector2(720,608),680)
	u.say("גררו את המחוון לשינוי עוצמת הצליל" if g.touch_mode else "עברו עם Tab בין הכפתורים ושנו את עוצמת הצליל בחצים",Vector2(720,649),19,SOFT)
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
	u.say("בתפריטים בוחרים בחצים או עם Tab ומאשרים ברווח. בקרב אפשר לבחור גם עם 1 עד 6.",Vector2(855,681),20,SOFT,0,854)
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
			u.say("דרגה %d  ·  חותמות %d מתוך 9  ·  %d:%02d שעות משחק%s"%[d.lv,d.seals,h,mi,ago],Vector2(r.end.x-30,r.position.y+92),19,SOFT,1)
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
func finale(u):
	u.draw_rect(g.screen,Color(.03,.04,.16,.88))
	for i in 60:
		var p=Vector2(fposmod(i*197.3,1440),fposmod(i*113.7+u.t*6,810))
		u.star(p,2.5+2.5*absf(sin(u.t*1.3+i)),Color(1,.92,.65,.3+.6*absf(sin(u.t+i*1.7))))
	u.draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),u.square(Vector2(720,300),900),false,Color(1,.8,.4,.4))
	u.pic("res://art/star.webp",u.square(Vector2(720,150+sin(u.t)*8),170))
	for i in 3:hd(u,[1,0,2][i],Vector2(470+i*250,610),1.1,[1,0,7][i])
	u.say("הכוכב חזר הביתה",Vector2(720,672),46,GOLD)
	u.say("כדי לחזור לכפר גשו אל האור שעל השטיח בחדר",Vector2(720,718),24,PALE)
	if u.t-since>2:u.button("fin",Rect2(570,744,300,56),"להמשיך לטייל",func():close(),{"size":22})
