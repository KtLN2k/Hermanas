extends Node2D
## A villager, a creature or a guardian: one painted picture turned into a soft puppet that steps, breathes,
## turns round like paper, talks, gathers itself and strikes. Some also have a full walking sheet.
const K=preload("res://src/realm/kit.gd")
const WALKS=["npc_2","npc_4","npc_6","npc_11","foe_1","foe_4","foe_12","boss_1"]
const ROW={"S":0,"E":1,"N":2,"W":3}
# where the legs start, where the head ends, and the tail (x, y, side) on each picture, as fractions
const SHAPE={"npc":[.8,.36,null],"pet":[.82,.52,[.22,.78]],"foe":[.8,.45,null],"boss":[.82,.42,null]}
const TAIL={"foe_4":[.3,.8],"foe_6":[.25,.72],"foe_11":[.15,.62],"foe_12":[.38,.68],"foe_15":[.2,.75],"foe_9":[.12,.75]}
const WINGS=["foe_4","foe_5","foe_6","foe_11","boss_2","boss_6"]
var kind="npc"
var id=0
var scale_to=.44
var tex
var walk
var face=1.0           # 1 looks right
var shown=1.0
var turn_weight=0.0
var last_position=null
var dirn="S"
var step=0.0
var walking=false
var air=0.0
var mat
var body
var mark=""
var wide=1.0
var seen=0.0
var gait="hop"
var clip=""
var ct=0.0
var clock=0.0
var tilt=0.0
var shape
var tail
var wings=false
class Body extends Node2D:
	var a
	func _draw():a.paint(self)
func setup(k:String,n:int,s:float,g:="stand"):
	kind=k
	id=n
	scale_to=s
	gait=g if k!="npc" else "step"
	if k=="pet":gait="hop"
	tex=K.pic("%s/%d.webp"%[k,n])
	if "%s_%d"%[k,n] in WALKS:walk=K.pic("walk/%s_%d.webp"%[k,n])
	shape=SHAPE.get(k,SHAPE.npc)
	tail=TAIL.get("%s_%d"%[k,n],shape[2])
	wings="%s_%d"%[k,n] in WINGS
	body=Body.new()
	body.a=self
	mat=K.alive({"breathe":0.0,"seed":randf()*6.0})
	body.material=mat
	body.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(body)
	clock=randf()*10
	if k=="boss":wide=1.7
## talk, happy, attack, hit, cast, sleep, look
func act(n:String):
	clip=n
	ct=0
func _process(dt):
	if not is_visible_in_tree():
		last_position=null
		return
	clock+=dt
	ct+=dt
	if walking and last_position!=null:
		# Advance feet only for the portion of a step that cleared the terrain.
		step+=minf(dt*2.3,position.distance_to(last_position)/85.0)
	last_position=position
	var want=-1.0 if face<0 else 1.0
	turn_weight=move_toward(turn_weight,1.0 if want!=shown else 0.0,dt*12.0)
	if turn_weight>=1:shown=want
	if gait=="fly":air=22+sin(clock*4+id)*9
	elif gait=="hop" and walking:air=absf(sin(step*(9.0 if kind=="pet" else 7.0)))*(14.0 if kind=="pet" else 22.0)
	elif gait!="jump":air=0
	if clip!="" and ct>[1.6,1.3,.7,.4,1.0,99.0,2.2][["talk","happy","attack","hit","cast","sleep","look"].find(clip)]:clip=""
	body.queue_redraw()
	queue_redraw()
func _draw():
	var w=(118 if kind!="boss" else 210)*scale_to/.44*.62
	if kind=="pet":w*=.7
	var s=1.0-clampf(air/160.0,0,.5)
	draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(-w*.62*s,-w*.2*s,w*1.24*s,w*.4*s),false,Color(.07,.04,.18,.6*modulate.a))
func paint(b):
	if walk and (walking or (kind=="npc" and clip=="")):
		var c=192.0
		var s=scale_to*1.75
		var f=int(step*8.0)%4 if walking else 0
		var bob=sin(clock*2.2+id)*.012 if not walking else 0.0
		b.draw_texture_rect_region(walk,Rect2(-c*.5*s,-c*.925*s*(1+bob)-air,c*s,c*s*(1+bob)),Rect2(f*c,ROW[dirn]*c,c,c))
	elif tex:puppet(b)
## The picture as a soft sheet of little squares, each pushed a bit: steps, breath, a turning head, a swishing tail.
func puppet(b):
	var z=tex.get_size()*scale_to
	var flip=shown*(1.0-.18*turn_weight)*(-1.0 if kind=="boss" else 1.0)
	var ph=step*(8.5 if kind=="npc" else 7.0)
	var br=sin(clock*(2.0 if kind=="npc" else 2.8)+id)*(.012 if kind=="npc" else .028)
	var lean=0.0
	var squash=0.0
	var head=sin(clock*.7+id*1.3)*.04
	var hop=0.0
	match clip:
		"talk":
			head+=sin(ct*7)*.07
			br+=absf(sin(ct*7.5))*.02
		"happy":
			hop=absf(sin(ct*9))*.08
			squash=-sin(ct*18)*.04
			head+=sin(ct*6)*.08
		"attack":
			var q=ct/.7
			lean=(-.12*sin(q*PI*2) if q<.5 else .22*sin((q-.5)*PI*2))
			squash=(.1*sin(q*PI*2) if q<.5 else -.08*sin((q-.5)*PI*2))
		"hit":
			lean=-.14*sin(ct/.4*PI)
			squash=.12*sin(ct/.4*PI)*cos(ct*40)
		"cast":
			br+=.05*sin(ct/1.0*PI)
			head-=.08*sin(ct*PI)
		"sleep":
			br=sin(clock*1.3)*.03
			head=.12
		"look":head+=sin(ct*3)*.14
	if walking and gait=="step":
		lean+=.04
		br+=absf(sin(ph))*.018
	var legs=shape[0]
	var neck=shape[1]
	var swish=sin(clock*(3.2 if kind=="pet" else 2.2)+id)*(.16 if kind=="pet" else .08)
	if walking:swish*=1.8
	var flap=sin(clock*11+id)*.05 if wings else 0.0
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	var ids=PackedInt32Array()
	var cols=8
	var rows=10
	for y in rows+1:
		for x in cols+1:
			var u=float(x)/cols
			var v=float(y)/rows
			var px=u-.5
			var py=v
			var up=1.0-v
			py=1.0-up*(1+br+squash+hop*.3)
			px*=1-(br+squash)*.5
			px+=lean*up
			if v<neck+.04:                                   # the head turns and nods about the neck
				var w=clampf((neck+.04-v)/.12,0,1)
				var a=head*w
				var c=Vector2(0,neck)
				var r=Vector2(px,py)-c
				r=r.rotated(a)
				px=c.x+r.x
				py=c.y+r.y
			if walking and gait=="step" and v>legs:            # two legs step in turn
				var k=(v-legs)/(1-legs)
				var side=1.0 if u<.5 else -1.0
				var m=clampf(absf(u-.5)*6,0,1)
				px+=sin(ph)*side*.07*k*m
				py-=maxf(0,sin(ph)*side)*.05*k*m
			if tail and absf(u-tail[0])<.3 and v>tail[1]-.35 and v<tail[1]+.2:
				var w=clampf(1-absf(u-tail[0])/.3,0,1)*clampf(1-absf(v-tail[1])/.3,0,1)
				var r=Vector2(px,py)-Vector2(tail[0]-.5+.1,tail[1])
				r=r.rotated(swish*w)
				px=tail[0]-.5+.1+r.x
				py=tail[1]+r.y
			if wings and v<.7:
				var e=clampf((absf(u-.5)-.18)/.32,0,1)
				py+=flap*e*(1.2-v)
			pts.append(Vector2(px*z.x*flip,(py-.965)*z.y-air-hop*z.y))
			uv.append(Vector2(u,v))
			if x<cols and y<rows:
				var i=y*(cols+1)+x
				ids.append_array([i,i+1,i+cols+1,i+1,i+cols+2,i+cols+1])
	RenderingServer.canvas_item_add_triangle_array(b.get_canvas_item(),ids,pts,PackedColorArray([Color.WHITE]),uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
func look(v:Vector2):
	if absf(v.x)>2:face=signf(v.x)
	if v.length_squared()<4:return
	if absf(absf(v.x)-absf(v.y))<v.length()*.09:return
	if absf(v.x)>absf(v.y):dirn="E" if v.x>0 else "W"
	else:dirn="S" if v.y>0 else "N"
func flash(d:=.25):
	mat.set_shader_parameter("flash",.9)
	create_tween().tween_method(func(v):mat.set_shader_parameter("flash",v),.9,0.0,d)
func vanish(d:=.9):
	var w=create_tween()
	w.tween_method(func(v):mat.set_shader_parameter("gone",v),0.0,1.0,d)
	w.parallel().tween_property(self,"modulate:a",0.0,d).set_delay(d*.35)
	return w
