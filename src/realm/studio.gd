extends CanvasLayer
## Katalan Studio Presents. A folded letter lands on the table, opens fold by fold, and the maker of the game pops up out of it.
## Everything is drawn from four small pictures made by tools/paper/studio.py. Any press skips it.
const ART="res://art/studio/"
const AT={"a0":Rect2(468,384,217,193),"a1":Rect2(691,384,207,193),"a2":Rect2(904,384,194,193),"a3":Rect2(1104,384,207,193),"a4":Rect2(0,746,183,193),"a5":Rect2(189,746,207,193),"a6":Rect2(402,746,217,193),"b0":Rect2(620,945,136,137),"b1":Rect2(1074,945,136,135),"b2":Rect2(918,945,150,136),"b3":Rect2(1216,945,143,135),"b4":Rect2(1365,945,95,135),"b5":Rect2(762,945,150,137),"hand":Rect2(0,384,252,356),"cuff":Rect2(124,1101,137,87),"tape":Rect2(0,945,459,150),"crown":Rect2(901,746,216,156),"star0":Rect2(465,945,149,141),"star1":Rect2(0,1101,118,112),"bolt":Rect2(625,746,132,164),"bolt1":Rect2(763,746,132,164),"cloud0":Rect2(474,0,428,358),"cloud1":Rect2(908,0,448,358),"cloud2":Rect2(0,0,468,378),"seal":Rect2(258,384,204,204)}
const BEN=Vector2(895,1075)
const HAND=Vector2(36,9)             # where the hand and the front of the cuff lie on the figure
const CUFF=Vector2(68,296)
const WRIST=Vector2(136,330)
const PANEL=Vector2(312,374)         # the sheet is four panels wide and two high
const EYE=1900.0
const OPEN=2.62                      # the sheet is flat
const LEAVE=6.5
const FADE=.65
const START=.7
const NIGHT=Color("#07060f")

class Page extends Node2D:
	var show
	func _draw():show.paint(self)

var g
var t=0.0
var out_at=LEAVE
var still=false                      # calm motion: the open sheet simply fades in and out
var ended=false
var closed                           # the page around the game, as long as its letter has not been opened
var page:Page
var bits:Texture2D
var inside:Texture2D
var outside:Texture2D
var ben:Texture2D
var said={}
signal done

func _ready():
	layer=20
	bits=load(ART+"bits.webp")
	inside=load(ART+"inside.webp")
	outside=load(ART+"outside.webp")
	ben=load(ART+"ben.webp")
	still=g.conf.reduce
	closed=g.transfer.bridge()
	if closed and closed.opened==null:closed=null
	if still:out_at=3.6
	elif OS.has_feature("web"):t=START        # the page of the browser already shows the closed letter
	page=Page.new()
	page.show=self
	page.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	page.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(page)
func _process(dt):
	if ended:return
	if closed and not closed.opened:return        # in a browser the letter waits for a hand
	closed=null
	t+=minf(dt,.05)                  # the first frame after loading is long: do not jump over the opening
	if t>=out_at+FADE:
		ended=true
		done.emit()
		return
	page.queue_redraw()
	if still:return
	for c in [[.42,"sfx_leaf1",-4],[.95,"sfx_equip",-8],[1.12,"sfx_page",0],[1.6,"sfx_page",0],[2.08,"sfx_open",0],[2.7,"sfx_jump",-10],[3.05,"sfx_leaf2",-8],[3.33,"sfx_leaf3",-8],[3.6,"sfx_leaf1",-8],[4.25,"sfx_perfect",-9]]:
		if t>=c[0] and t<out_at and not said.has(c[0]):
			said[c[0]]=true
			g.sound(c[1],c[2])
func skip():
	if t>(.35 if not OS.has_feature("web") else START+.3):out_at=minf(out_at,t)

# ------------------------------------------------------------------ motion
static func glide(a:float,b:float,v:float)->float:
	var x=clampf((v-a)/(b-a),0,1)
	return x*x*(3-2*x)
## Springs past its place and settles, like a stiff piece of card.
static func spring(v:float,time:=.62)->float:
	if v<=0:return 0.0
	var x=v/time
	return 1.0-exp(-5.2*x)*cos(x*7.6) if x<2.6 else 1.0

var tip=0.0                          # the table is seen a little from the front until the sheet is flat
var shift=Vector2.ZERO
var grow=1.0
var roll=0.0
func see(p:Vector3)->Vector2:
	var q=Vector2(p.x,p.y)+shift
	q=q.rotated(roll)*grow
	var y=q.y*cos(tip)-p.z*sin(tip)
	var z=q.y*sin(tip)*-1.0+p.z*cos(tip)
	return Vector2(720,405)+Vector2(q.x,y)*EYE/(EYE-z)
## One piece of the sheet, hinged on a line and turned by `a` (0 lies on its neighbour's place, PI is folded back over it).
## `r` is its open place. The paper bows while it moves.
func flap(n:Node2D,r:Rect2,tex:Texture2D,uv:Rect2,across:bool,hinge:float,a:float,light:float,lift:=0.0):
	const N=12
	const M=8
	var pts=PackedVector2Array()
	var uvs=PackedVector2Array()
	var col=PackedColorArray()
	var idx=PackedInt32Array()
	var from=r.position.x if across else r.position.y
	var long=r.size.x if across else r.size.y
	var away=1.0 if from+long*.5>hinge else -1.0
	var bow=sin(a)*.55
	var place=[]
	var x=0.0
	var z=0.0
	for i in N+1:
		var turn=a+bow*(float(i)/N-.35)
		place.append([hinge+away*x,z,turn])
		x+=cos(turn)*long/N
		z+=sin(turn)*long/N
	for i in N+1:
		var u=float(i)/N
		if away<0:u=1-u
		var shade=light*(1.0-.34*sin(clampf(place[i][2],0,PI)))
		for k in M+1:
			var v=float(k)/M
			var p=Vector3(place[i][0],r.position.y+r.size.y*v,place[i][1]+lift) if across else Vector3(r.position.x+r.size.x*v,place[i][0],place[i][1]+lift)
			pts.append(see(p))
			uvs.append(uv.position+uv.size*(Vector2(u,v) if across else Vector2(v,u)))
			col.append(Color(shade,shade,shade))
	for i in N:
		for k in M:
			var o=i*(M+1)+k
			idx.append_array([o,o+1,o+M+1,o+1,o+M+2,o+M+1])
	RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(),idx,pts,col,uvs,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	# a smooth, slightly lit rim
	var rim=PackedVector2Array()
	for i in N+1:rim.append(pts[i*(M+1)])
	for k in range(1,M+1):rim.append(pts[N*(M+1)+k])
	for i in range(N-1,-1,-1):rim.append(pts[i*(M+1)+M])
	n.draw_polyline(rim,Color(.99*light,.95*light,.88*light,.9),2.2,true)
func shade(n:Node2D,r:Rect2,high:float,a:float):
	for i in 7:
		var k=6.0+i*7+high*.10
		var q=r.grow(k)
		var d=Vector2(high*.10,14+high*.16)
		var c=PackedVector2Array()
		for j in 4:
			var m=[q.position,Vector2(q.end.x,q.position.y),q.end,Vector2(q.position.x,q.end.y)][j]
			for s in 5:c.append(see(Vector3(m.x,m.y,0)+Vector3(0,0,0))+d+Vector2.from_angle(PI+PI/2*j+PI/2*s/4.0)*k*.5)
		n.draw_colored_polygon(c,Color(0,0,.02,a/7.0))
func bit(n:Node2D,k:String,p:Vector2,size:float,turn:=0.0,fold:=1.0,foot:=1.0,a:=1.0):
	if fold<=.01:return
	var r=AT[k]
	var s=r.size*size
	var box=Rect2(-s.x*.5,-s.y*foot,s.x,s.y)
	var base=p+Vector2(0,s.y*(foot-.5))
	n.draw_set_transform(base+Vector2(5,8)*minf(1,fold)*(.5+size*.5),turn,Vector2(1,fold))
	n.draw_texture_rect_region(bits,box,r,Color(0,0,.03,.34*a))
	n.draw_set_transform(base,turn,Vector2(1,fold))
	var l=clampf(.62+.38*fold,0,1)
	n.draw_texture_rect_region(bits,box,r,Color(l,l,l,a))
	n.draw_set_transform(Vector2.ZERO)

# ------------------------------------------------------------------ the show
func paint(n:Node2D):
	var time=t if not still else 6.0
	var full=g.screen.grow(4)
	n.draw_rect(full,NIGHT)
	var warm=glide(0,.9,time)
	for i in 9:n.draw_circle(Vector2(720,420),(900-i*88),Color(.24,.17,.46,.030*warm),true,-1,true)
	table(n,time)
	if time>=OPEN:pop(n,time)
	var dark=0.0 if OS.has_feature("web") and not still else 1.0-glide(0,.5,t)
	dark=maxf(dark,glide(out_at,out_at+FADE-.08,t))
	if dark>0:n.draw_rect(full,Color(NIGHT,dark))

func table(n:Node2D,time:float):
	var w=PANEL.x
	var h=PANEL.y
	var one=glide(1.05,1.55,time)
	var two=glide(1.52,2.05,time)
	var three=glide(2.0,OPEN,time)
	var land=clampf(time/.55,0,1)
	land=1-pow(1-land,3)
	# the middle of what is open stays in the middle of the screen
	var middle=Vector2(w*.5,h*.5).lerp(Vector2(w,h*.5),one).lerp(Vector2(0,h*.5),two).lerp(Vector2.ZERO,three)
	shift=-middle
	grow=lerpf(lerpf(1.55,1.22,land),1.0,glide(1.3,OPEN,time))*(1+.012*sin(PI*glide(OPEN,OPEN+.35,time)))*(1+.018*glide(OPEN,LEAVE,time))
	tip=lerpf(.42,0.0,glide(1.7,OPEN,time))
	roll=lerpf(-.34,-.05,land)*(1-glide(1.05,2.3,time))
	var high=(1-land)*420
	var lie=Rect2(0,0,w,h)
	if one>0:lie=Rect2(0,0,w*2 if one>.5 else w,h)
	if two>.5:lie=Rect2(-w*2,0,w*4,h)
	if three>.5:lie=Rect2(-w*2,-h,w*4,h*2)
	shade(n,lie,high,.62*land)
	var paper=Rect2(0,0,1,1)
	if three<=0:
		if two<=0:
			flap(n,Rect2(0,0,w,h),outside,paper,true,0,0,.97)
			if one>0:flap(n,Rect2(w,0,w,h),outside,paper,true,w,PI*(1-one),.97 if one>.5 else .9,1)
			else:seal(n,time)
		else:
			flap(n,Rect2(0,0,w,h),outside,paper,true,0,0,.97)
			flap(n,Rect2(w,0,w,h),outside,paper,true,w,0,.97)
			flap(n,Rect2(-w*2,0,w*2,h),outside,Rect2(0,0,2,1),true,0,PI*(1-two),.97 if two>.5 else .9,1)
	else:
		flap(n,Rect2(-w*2,0,w*4,h),inside,Rect2(0,.5,1,.5),false,0,0,1.0)
		var before=three<.5
		flap(n,Rect2(-w*2,-h,w*4,h),outside if before else inside,Rect2(0,0,4,1) if before else Rect2(0,0,1,.5),false,0,PI*(1-three),.94 if before else 1.0,1)
	if three>=1:
		for i in 3:
			var x=(i-1)*w
			crease(n,Vector2(x,-h),Vector2(x,h),i!=1)
		crease(n,Vector2(-w*2,0),Vector2(w*2,0),true)
func crease(n:Node2D,a:Vector2,b:Vector2,deep:bool):
	var u=see(Vector3(a.x,a.y,0))
	var v=see(Vector3(b.x,b.y,0))
	var d=(v-u).normalized().orthogonal()*1.6
	n.draw_line(u+d,v+d,Color(0,0,0,.30 if deep else .16),2.4,true)
	n.draw_line(u-d,v-d,Color(.75,.68,1,.20 if deep else .28),1.8,true)
func seal(n:Node2D,time:float):
	var up=clampf((time-.92)/.16,0,1)
	var p=see(Vector3(PANEL.x*.5,PANEL.y*.5,4))
	bit(n,"seal",p,(1.0+up*.5)*grow*.95,roll+up*.5,1,.5,1-up)

func pop(n:Node2D,time:float):
	var s=time-OPEN
	var zoom=1+.018*glide(OPEN,LEAVE,time)
	var at=func(x,y):return Vector2(720,405)+(Vector2(x,y)-Vector2(720,405))*zoom
	var sway=sin(time*1.7)*.02
	bit(n,"cloud2",at.call(220,560),1.0,-.08+sway,spring(s))
	bit(n,"cloud0",at.call(566,300),.9,.06-sway,spring(s-.06))
	bit(n,"cloud1",at.call(566,640),.86,-.03+sway,spring(s-.12))
	bit(n,"crown",at.call(690,158),.7,.10+sway,spring(s-.62))
	bit(n,"star0",at.call(214,250),.62,sin(time*1.3)*.16,spring(s-.7))
	bit(n,"star1",at.call(1262,136),.7,-sin(time*1.5)*.18,spring(s-.95))
	bit(n,"bolt",at.call(1282,655),.74,.14+sin(time*2.1)*.06,spring(s-1.05))
	bit(n,"bolt1",at.call(792,668),.6,-.2-sin(time*1.9)*.06,spring(s-1.0))
	figure(n,at.call(420,790),s-.10,zoom,time)
	# the names: every letter is a flap of its own
	var x=744.0
	for i in 7:
		var r=AT["a%d"%i].size*.455
		var p=spring(s-.42-i*.075,.5)
		bit(n,"a%d"%i,at.call(x+r.x*.5,288+(i%2)*8),.455,[-.05,.04,-.03,.05,-.04,.03,-.05][i],p)
		x+=r.x-9
	x=776.0
	for i in 6:
		var r=AT["b%d"%i].size*.64
		bit(n,"b%d"%i,at.call(x+r.x*.5,402-(i%2)*6),.64,[.04,-.03,.03,-.04,.03,-.03][i],spring(s-1.0-i*.06,.5))
		x+=r.x+5
	# the tape is pressed on
	var k=clampf((s-1.55)/.16,0,1)
	if k>0:bit(n,"tape",at.call(1036,528),lerpf(1.4,.92,k*k)+.03*sin(PI*clampf((s-1.71)/.18,0,1)),-.055,1,.5,k)
func figure(n:Node2D,foot:Vector2,s:float,zoom:float,time:float):
	var up=spring(s,.8)
	if up<=.01:return
	var size=.655*zoom
	var lean=(1-minf(1,up))*.12+sin(time*1.4)*.006
	var o=Transform2D(lean,Vector2(size,size*up*(1+.004*sin(time*2.3))),0,foot)
	var place=-Vector2(BEN.x*.5,BEN.y)
	var wave=glide(.75,1.05,s)*(1-glide(3.0,3.5,s))*sin((s-.75)*8.6)*.17
	var hand=o*Transform2D(0,place+WRIST)*Transform2D(wave,Vector2.ZERO)*Transform2D(0,-WRIST+HAND)
	var l=clampf(.6+.4*up,0,1)
	for pass_ in 2:
		var c=Color(0,0,.03,.36) if pass_==0 else Color(l,l,l)
		var d=Transform2D(0,Vector2(9,12)*minf(1,up)) if pass_==0 else Transform2D.IDENTITY
		n.draw_set_transform_matrix(d*o)
		n.draw_texture_rect(ben,Rect2(place,BEN),false,c)
		n.draw_set_transform_matrix(d*hand)
		n.draw_texture_rect_region(bits,Rect2(Vector2.ZERO,AT.hand.size),AT.hand,c)
		if pass_==0:continue
		n.draw_set_transform_matrix(o)
		n.draw_texture_rect_region(bits,Rect2(place+CUFF,AT.cuff.size),AT.cuff,c)
	n.draw_set_transform_matrix(Transform2D.IDENTITY)
