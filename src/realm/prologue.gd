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
## The page takes them, one after another. Seconds since the hands were joined, or -1 while the notebook is still read.
var gone=-1.0
const PULL=[2.5,.9,4.3]            # when each sister leaves the floor
const FALL=5.9                     # from here on they are inside the page
const LAND=11.2
const CRY=[[1,.8,2.4,"יש!!!"],[0,2.5,4.2,"לא! אביה, תחזיקי!"],[2,4.3,5.7,"חכו לי!"],[2,7.6,9.4,"אביגיל! ארבל!"]]
var said=0

func turn(g,skip:=false):
	if g.busy or g.mode!="prologue":return
	if gone>=0:
		if skip or gone>.7:g.finish_prologue()
		return
	if skip:
		g.finish_prologue()
		return
	if page==PAGES.size()-1:
		if age>=.2:vanish(g)
		return
	if age<.2:return
	page+=1
	age=0
	g.sound("sfx_leaf%d"%mini(page,3),-5)
	gesture(g)

func vanish(g):
	gone=0.0
	said=0
	if g.conf.reduce:gone=FALL            # a calmer telling: only the fall, and it does not spin
	g.sound("sfx_beam",-3)
	g.quake(1.0)
func pass_time(g,dt:float):
	if gone<0 or g.busy:return
	var was=gone
	gone+=dt
	for at in [[.9,"sfx_magic",.9],[2.5,"sfx_magic",.9],[4.3,"sfx_magic",.7],[5.6,"sfx_page",.0],[FALL,"sfx_shadow",.0]]:
		if was<at[0] and gone>=at[0]:
			g.sound(at[1],-3)
			if at[2]>0:g.quake(at[2])
	if gone>=LAND:g.finish_prologue()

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
	if gone>=FALL:
		falling(u,t)
		return
	if room==null:room=Scenery.backdrop("bedroom")
	# The bedroom is a picture pasted on the page, and the girls stand in front of it.
	u.draw_rect(g.screen,Color("#775590"))
	if gone>=0:
		taken(u,t)
		return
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

# ------------------------------------------------------------------ the page takes them
static func ease3(k:float)->float:
	k=clampf(k,0,1)
	return k*k*(3-2*k)
## The room shakes on its page, the star opens like a door, and one after another they are drawn into it.
func taken(u,t:float):
	var g=u.g
	var jolt=0.0
	for p in [0.0]+PULL:jolt=maxf(jolt,1.0-absf(gone-p-.15)/.8)
	jolt=maxf(jolt,.18)*13
	var push=Vector2(sin(gone*71),cos(gone*57))*jolt
	var close=1.0+.10*ease3(gone/5.0)
	var turn=sin(gone*9)*jolt*.0011
	var keep=u.base
	var mid=Vector2(720,400)
	u.base=keep*Transform2D(turn,Vector2.ONE*close,0,mid+push)*Transform2D(0,-mid)
	u.rest()
	u.sheet(Rect2(66,30,1308,760),Color("#fff6e2"),10,16)
	var view=Rect2(84,48,1272,724)
	var part=room.get_size()
	var all=Scenery.fill(room,Rect2(Vector2.ZERO,view.size))
	var k=part.x/all.size.x
	var dark=ease3(gone/2.2)
	u.draw_texture_rect_region(room,view,Rect2(-all.position*k,view.size*k),Color("#f3eafa").lerp(Color("#6f68b4"),dark*.8))
	u.tape(Vector2(92,52),120,-.72,Color("#f08fb4"))
	u.tape(Vector2(1348,52),120,.72,Color("#7fb2e6"))
	var heart=Vector2(720,330)
	var big=lerpf(120,250,ease3(gone/1.4))*(1.0+sin(gone*6)*.04)*(1.0-ease3((gone-5.2)/.7))
	for j in 4:                                # a door of paper, sheet under sheet
		var ray=PackedVector2Array()
		var r=big*[1.0,.82,.62,.42][j]
		for i in 36:ray.append(heart+Vector2.from_angle(TAU*i/36+gone*[.35,-.5,.7,-.9][j])*r*(1.0 if i%2==0 else .84))
		if r>4:u.draw_colored_polygon(ray,[Color("#fff9ea"),Color("#ffd98a"),Color("#7d6fd0"),Color("#2a2a68")][j])
	for i in 34:                               # everything light in the room goes with them
		var life=fposmod(gone*.55+i*.137,1.0)
		var far=lerpf(760,20,life*life)
		var q=heart+Vector2.from_angle(i*2.4+life*3.2)*Vector2(far,far*.62)
		scrap(u,q,(1.0-life*.75)*(9+i%4*3),i,gone*3+i)
	for i in [1,0,2]:
		var at=[Vector2(430,690),Vector2(1010,690),Vector2(720,716)][i]
		var q=(gone-PULL[i])/1.35
		if q>=1:continue
		var lift=ease3(q)
		var spin=0.0
		var lean=sin(gone*8+i)*.03
		var size=1.72 if i<2 else 1.86
		if q>0:
			var a=(at-heart).angle()+lift*3.6
			at=heart+Vector2.from_angle(a)*(at-heart).length()*(1.0-lift)
			spin=lift*4.2*(-1 if i==1 else 1)
			size*=1.0-lift*.94
		else:
			at.y-=absf(sin(gone*7+i*2))*10
			u.draw_set_transform_matrix(u.base*Transform2D(0,Vector2(1,.2),0,at))
			u.draw_circle(Vector2.ZERO,70,Color(.1,.05,.2,.34))
		whole(u,i,at,size,spin+lean,gone>PULL[i]-.7)
	u.base=keep
	u.rest()
	cries(u)
	if gone>5.4:u.draw_rect(g.screen.grow(60),Color(1,.97,.88,ease3((gone-5.4)/.45)))
	foot(u)
## A sister as one cut-out, turning round her own middle.
func whole(u,i:int,at:Vector2,size:float,turn:float,joy:bool,flip:=false):
	var im=K_pic("res://art/paper/girl_%d_%d.png"%[i,9 if joy else [1,7,0][i]])
	var up=130.0*size
	u.turned(at-Vector2(0,up),turn,Vector2(-size if flip!=u.mir else size,size))
	u.draw_texture_rect_region(im,Rect2(-120,-142,240,300),Rect2(0,0,720,900),Color.WHITE)
	u.rest()
static func K_pic(p:String):return load("res://src/realm/kit.gd").pic(p)
const SCRAP=[Color("#ffd98a"),Color("#f08fb4"),Color("#7fb2e6"),Color("#fff6e2"),Color("#8ccf9b")]
func scrap(u,q:Vector2,r:float,i:int,turn:float):
	if i%3==0:
		u.star(q,r,SCRAP[i%5],turn)
		return
	u.turned(q,turn,Vector2(1,.35+.65*absf(sin(turn*1.3))))
	u.draw_colored_polygon(PackedVector2Array([Vector2(-r,-r*.7),Vector2(r,-r*.8),Vector2(r*.9,r*.7),Vector2(-r*.8,r*.8)]),SCRAP[i%5])
	u.rest()
func cries(u):
	for c in CRY:
		if gone<c[1] or gone>c[2]:continue
		var k=minf(ease3((gone-c[1])/.22),ease3((c[2]-gone)/.25))
		var wide=u.width(c[3],44)+110
		var at=Vector2([430,1040,720][c[0]],[222,180,120][c[0]])
		if gone>FALL:at=Vector2(720,150)
		u.strip(Rect2(at.x-wide*.5,at.y-42*k,wide,84*k),Color([Color("#7fb2e6"),Color("#f08fb4"),Color("#8a78d8")][c[0]],k))
		u.night=true
		u.say(c[3],at,44,Color(1,1,1,k),0,0,false)
		u.night=false
func foot(u):
	if gone>1.0 and gone<LAND-.8:u.button("skip",Rect2(116,84,165,60),"דילוג",func():turn(u.g,true))
## Paper night, going up past them. Their hands come apart, and only the smallest one is left on the page.
func falling(u,t:float):
	var g=u.g
	var s=gone-FALL
	var calm=g.conf.reduce
	var wide=g.screen.grow(40)
	for j in 6:u.draw_rect(Rect2(wide.position.x,wide.position.y+wide.size.y*j/6.0,wide.size.x,wide.size.y/6.0+1),Color("#171a4a").lerp(Color("#5a4a9c"),j/5.0))
	var pace=(70.0 if calm else 520.0)*(1.0-.55*ease3((s-3.6)/1.4))
	for i in 46:                               # stars, far and near
		var depth=.25+.75*fposmod(i*.379,1.0)
		var y=fposmod(i*211.0-s*pace*depth,wide.size.y+80)+wide.position.y-40
		u.star(Vector2(wide.position.x+fposmod(i*397.0,wide.size.x),y),3+depth*8,Color(1,.9,.62,.4+.6*depth),i+s*depth)
	clouds(u,wide,s*pace*.35,.62,Color("#3b3a86"),5)
	for i in 14:
		var y=wide.end.y+60-fposmod(i*173.0+s*pace*1.25,wide.size.y+160)
		scrap(u,Vector2(wide.position.x+fposmod(i*521.0+60,wide.size.x),y),9+i%4*4,i,(0.0 if calm else s*4)+i)
	var part=ease3((s-1.3)/1.5)
	var away=ease3((s-2.6)/1.3)
	for i in [0,1,2]:
		var side=[-1.0,1.0,0.0][i]
		var at=Vector2(720+side*(118+part*362),430+[0,-14,40][i]+sin(s*2+i*2)*12-[260,310,0][i]*away)
		var size=[1.0,1.0,1.12][i]*lerpf(1.25,1.0,part)*(1.0-away*[.75,.75,0][i])
		var land=ease3((s-4.2)/1.1) if i==2 else 0.0
		at.y+=land*150
		size*=1.0-land*.45
		if size<.28:continue
		var tilt=side*-.32+sin(s*1.7+i)*.12+side*part*(0.0 if calm else s*.7)
		whole(u,i,at+Vector2(0,130*size),size,tilt,i==1 or part<.5,i==1)
	clouds(u,wide,s*pace*1.05,1.05,Color("#cfc6f2"),3)
	cries(u)
	var glow=ease3(1.0-s/.5)                   # out of the light of the star, and at the end into the morning
	if glow>0:u.draw_rect(wide,Color(1,.97,.88,glow))
	var morning=ease3((s-4.5)/.8)
	if morning>0:u.draw_rect(wide,Color(1,.95,.84,morning))
	foot(u)
func clouds(u,wide:Rect2,rise:float,size:float,col:Color,n:int):
	for i in n:
		var side=-1 if i%2==0 else 1
		var x=wide.get_center().x+side*wide.size.x*(.36+.09*(i%3))
		var y=wide.end.y+220-fposmod(i*431.0+rise,wide.size.y+440)
		for pass_ in 2:
			var c=Color(.05,.03,.18,.3) if pass_==0 else col
			var o=Vector2(6,12)*size if pass_==0 else Vector2.ZERO
			for b in [[-150,18,62],[-70,-22,92],[36,-34,108],[132,8,74],[210,26,46]]:u.draw_circle(Vector2(x+b[0]*size*side,y+b[1]*size)+o,b[2]*size,c)
			u.draw_rect(Rect2(Vector2(x-(150 if side>0 else 210)*size,y+16*size)+o,Vector2(360*size,56*size)),c)
