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
	[2,"יש שם כוכב קטן! בואו נבקש יחד שהוא ימצא את הדרך הביתה.","לבקש משאלה","wish"]]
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
	g.sound("sfx_leaf%d"%page,-5)
	gesture(g)

func gesture(g):
	if g.conf.reduce:return
	for i in 3:
		var d=g.ui.models[i]
		if page==3:d.act("wish")
		elif i==PAGES[page][0]:d.act(PAGES[page][3])
		else:d.play(0)

func notebook(u,p:Vector2,t:float):
	u.draw_set_transform(p)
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
	if page==3:
		var lift=Vector2(-60,-55+cos(t*2)*6)
		u.pic("res://art/ui/fx_glow.png",u.square(lift,180),Color("#ffce68"))
		u.star(lift,24,Color("#fff7bc"),t*.4)
	u.draw_set_transform(Vector2.ZERO)

func paint(u):
	var g=u.g
	var t=0.0 if g.conf.reduce else u.t
	if room==null:room=Scenery.backdrop("bedroom")
	var r=Scenery.fill(room,g.screen)
	u.draw_texture_rect(room,r,false,Color("#e9def5"))
	u.draw_rect(g.screen,Color(.05,.025,.14,.13))
	# Warmth from the bedside lamp and a cooler pool of light at the window.
	var lamp=r.position+r.size*Vector2(.67,.39)
	u.pic("res://art/ui/fx_glow.png",u.square(lamp,315+sin(t*2.4)*13),Color(1,.69,.33,.43))
	for j in 18:
		var q=Vector2(42+fposmod(227*j+t*4,1360),132+fposmod(83*j-t*7,398))
		u.star(q,2+j%4,Color(GOLD,.48+.24*sin(j+t*2)))
	u.pic("res://art/ui/fx_glow.png",Rect2(305,-100,830,319),Color(.04,.035,.15,.78))
	u.say("ערב אחד, לפני השינה",Vector2(720,62),38,GOLD)
	u.divider(Vector2(720,107),410,.85)
	u.button("skip",Rect2(56,42,175,65),"דילוג",func():turn(g,true))
	var row=PAGES[page]
	for i in [0,1,2]:
		var foot=[Vector2(440,521),Vector2(1000,521),Vector2(720,495)][i]
		var tint=Color.WHITE if i==row[0] or page==3 else Color("#ccc7ec")
		u.model(i,foot,2.16,[1,7,0][i],tint)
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
	for j in 4:u.star(Vector2(1202-j*29,725),10,GOLD if j<=page else Color("#54587d"))
	if not g.touch_mode:u.say("Enter",Vector2(254,727),20,Color("#d1cfed"))
	u.button("next_page",Rect2(548,694,344,65),row[2],func():turn(g),{"sel":true,"size":24,"snd":""})
