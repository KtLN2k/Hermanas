extends RefCounted
## New journeys only. Each turn of the notebook is deliberate, even on touch.
const Scenery=preload("res://src/realm/scenery.gd")
const DB=preload("res://src/realm/db.gd")
const GOLD=Color("#ffda8b")
const INK=Color("#101638")
const PAGES=[
	[2,"הוספתי פעמון למגדל שבציור. עכשיו כל הכפר יֵדע מתי לקום.","להפוך דף","talk"],
	[1,"אביה, איפה הפעמון? נשאר רק החוט. אני נשבעת שהוא היה פה לפני רגע.","להביט מקרוב","look"],
	[0,"ששש… שלוש נקישות. זה בא מתוך הדף. אולי מישהו מנסה לצאת?","לנקוש בחזרה","think"],
	[2,"יש שם כוכב קטן! בואו נבקש יחד שהוא ימצא את הדרך הביתה.","לבקש משאלה","wish"],
	[1,"רגע… למה הדף מושך לי את היד? אביגיל! אביה! תחזיקו חזק!","להחזיק ידיים","surprise"]]
var page=0
var age=0.0
var room:Texture2D

func turn(g,skip:=false):
	if g.busy or g.mode!="prologue":return
	if skip or page==PAGES.size()-1:
		g.finish_prologue()
		return
	if age<.2:return
	page+=1
	age=0
	g.sound("sfx_leaf%d"%mini(page,3),-5)
	gesture(g)

func gesture(g):
	if g.conf.reduce:return
	for i in 3:
		var d=g.ui.models[i]
		if page==3:d.act("wish")
		elif i==PAGES[page][0]:d.act(PAGES[page][3])
		else:d.play(0)

## The girls in their own clothes, cut from the same drawings that walk in the field.
func sister(u,i:int,foot:Vector2,tint:Color,t:float):
	var speaks=i==PAGES[page][0] and age<PAGES[page][1].length()/34.0
	var lean=sin(t*1.3+i*2)*.012+(sin(t*7)*.028 if speaks else 0.0)
	var hop=absf(sin(t*4.4+i))*12 if page==3 else 0.0
	if page==4:hop=26+sin(t*5+i*2)*14
	u.draw_set_transform(foot,0,Vector2(1,.2))
	u.draw_circle(Vector2.ZERO,78-hop*.6,Color(.2,.09,.2,.34))
	var size=2.0 if i<2 else 2.16
	u.painted(i,foot-Vector2(0,hop),size,[1,7,0][i],tint,page==4,lean)

func notebook(u,p:Vector2,t:float):
	u.draw_set_transform(p)
	if page>=3:
		var lift=Vector2(-60,-55+cos(t*2)*6)
		var sun=(74.0 if page==3 else 128+sin(t*5)*8)
		for k in 3:
			var ray=PackedVector2Array()
			for j in 32:ray.append(lift+Vector2.from_angle(TAU*j/32+t*.1)*[sun+4,sun,sun*.62][k]*(1.0 if j%2==0 else .84))
			u.draw_colored_polygon(ray,[Color("#fff9ea"),Color("#ffd98a"),Color("#ffedbd")][k])
	# Leather cover, layered page edges, pressed gold spine and a ribbon.
	u.card(Rect2(-139,-43,278,98),Color("#653752"),GOLD,2,12,Color(0,0,0,.4),10)
	u.draw_line(Vector2(90,23),Vector2(91,65),Color("#e14e61"),11,true)
	for side in [-1,1]:
		var r=Rect2(-130 if side<0 else 1,-48,129,91)
		u.card(r,Color("#fbe6c2"),Color("#bc8659"),2,7)
		for k in 3:u.draw_line(Vector2(side*6,35+k*2),Vector2(side*125,35+k*2),Color("#d7af80"),1,true)
	# The bell disappears, leaving the rope hanging loose above the village.
	var ink=Color("#654057")
	u.draw_polyline(PackedVector2Array([Vector2(-96,26),Vector2(-96,-13),Vector2(-60,-38),Vector2(-24,-13),Vector2(-24,26)]),ink,3,true)
	u.draw_line(Vector2(-98,-13),Vector2(-22,-13),ink,3,true)
	u.draw_line(Vector2(-60,-13),Vector2(-60,-3),ink,2,true)
	if page==0:
		u.draw_arc(Vector2(-60,12),14,PI,TAU,20,ink,3,true)
		u.draw_line(Vector2(-79,13),Vector2(-41,13),ink,3,true)
		u.draw_circle(Vector2(-60,17),3,ink)
	for j in 3:
		var q=Vector2(32+j*30,10-12*(j%2))
		u.draw_polyline(PackedVector2Array([q+Vector2(-12,0),q+Vector2(0,-12),q+Vector2(12,0)]),ink,2,true)
		u.draw_rect(Rect2(q-Vector2(9,0),Vector2(18,16)),ink,false,2)
		u.draw_rect(Rect2(q+Vector2(-2,6),Vector2(5,10)),ink)
	if page==2:
		for j in 3:
			var pulse=fposmod(t*.75-j*.18,1)
			u.draw_arc(Vector2(-60,8),7+27*pulse,0,TAU,32,Color(ink,1-pulse),2,true)
	if page>=3:
		var lift=Vector2(-60,-55+cos(t*2)*6)
		u.star(lift,24 if page==3 else 40,Color("#ffd65c"),t*.4)
	u.draw_set_transform(Vector2.ZERO)

func paint(u):
	var g=u.g
	var t=0.0 if g.conf.reduce else u.t
	if room==null:room=Scenery.backdrop("bedroom")
	# The bedroom is a picture pasted on the page, and the girls stand in front of it.
	u.draw_rect(g.screen,Color("#775590"))
	u.sheet(Rect2(66,30,1308,760),Color("#fff6e2"),10,16)
	var view=Rect2(84,48,1272,512)
	var part=room.get_size()
	var all=Scenery.fill(room,Rect2(Vector2.ZERO,view.size))
	var k=part.x/all.size.x
	u.draw_texture_rect_region(room,view,Rect2(-all.position*k,view.size*k),Color("#f3eafa"))
	for j in 14:
		var q=Vector2(120+fposmod(227*j+t*4,1200),150+fposmod(83*j-t*7,300))
		u.star(q,5+j%4*1.6,Color(GOLD,.8))
	u.tape(Vector2(92,52),120,-.72,Color("#f08fb4"))
	u.tape(Vector2(1348,52),120,.72,Color("#7fb2e6"))
	var title=u.width("ערב אחד, לפני השינה",34)+110
	u.strip(Rect2(720-title*.5,20,title,66),Color(u.PINK))
	u.night=true
	u.say("ערב אחד, לפני השינה",Vector2(720,53),34,Color.WHITE,0,0,false)
	u.night=false
	u.button("skip",Rect2(116,84,165,60),"דילוג",func():turn(g,true))
	var row=PAGES[page]
	for i in [0,1,2]:
		var foot=[Vector2(440,521),Vector2(1000,521),Vector2(720,495)][i]
		var tint=Color.WHITE if i==row[0] or page==3 else Color("#ccc7ec")
		sister(u,i,foot,tint,t)
	notebook(u,Vector2(720,504),t)
	u.zone("book",Rect2(555,390,330,180),func():turn(g),"")
	u.card(Rect2(135,584,1170,194),Color(INK,.95),GOLD,2,24,Color(0,0,0,.54),18)
	u.card(Rect2(142,591,1156,180),Color.TRANSPARENT,Color(GOLD,.29),1,18)
	for side in [-1,1]:
		var start=Vector2(720+side*86,611)
		u.draw_line(start,start+Vector2(side*140,0),Color(GOLD,.48),1.5,true)
		u.star(start,5,GOLD)
		u.star(start+Vector2(side*147,0),3.2,GOLD)
	u.say(DB.SIS[row[0]],Vector2(720,609),25,GOLD)
	u.say(row[1],Vector2(720,652),28,Color("#fff5e4"),0,1110)
	for j in PAGES.size():u.star(Vector2(1202-j*29,725),10,GOLD if j<=page else Color("#54587d"))
	if not g.touch_mode:u.say("Enter",Vector2(254,727),20,Color("#d1cfed"))
	u.button("next_page",Rect2(548,694,344,65),row[2],func():turn(g),{"sel":true,"size":24,"snd":""})
