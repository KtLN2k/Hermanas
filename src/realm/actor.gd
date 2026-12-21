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
var motion=0.0
var row_shown=""
var row_turn=0.0
const COLS=8
const ROWS=10
static var uv=PackedVector2Array()
static var ids=PackedInt32Array()
var pts=PackedVector2Array()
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
	# Same topology for every villager and creature. Only positions change.
	if uv.is_empty():
		for y in ROWS+1:
			for x in COLS+1:
				uv.append(Vector2(float(x)/COLS,float(y)/ROWS))
				if x<COLS and y<ROWS:
					var i=y*(COLS+1)+x
					ids.append_array([i,i+1,i+COLS+1,i+1,i+COLS+2,i+COLS+1])
	pts.resize(uv.size())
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
	var distance=position.distance_to(last_position) if walking and last_position!=null else 0.0
	motion=move_toward(motion,1.0 if distance>.01 else 0.0,dt*6.5)
	step+=minf(dt*2.3,distance/85.0)
	if row_shown=="":row_shown=dirn
	row_turn=move_toward(row_turn,1.0 if row_shown!=dirn else 0.0,dt*14)
	if row_turn>=1:row_shown=dirn
	last_position=position
	var want=-1.0 if face<0 else 1.0
	turn_weight=move_toward(turn_weight,1.0 if want!=shown else 0.0,dt*12.0)
	if turn_weight>=1:shown=want
	if gait=="fly":air=22+sin(clock*4+id)*9
	elif gait=="hop":
		var crest=sin(step*(9.0 if kind=="pet" else 7.0))
		air=motion*crest*crest*(14.0 if kind=="pet" else 22.0)
	elif gait!="jump":air=0
	if clip!="" and ct>[1.6,1.3,.7,.4,1.0,99.0,2.2][["talk","happy","attack","hit","cast","sleep","look"].find(clip)]:clip=""
	# Keep clocks in sync outside the camera, skip rebuilding invisible meshes.
	var x=get_global_transform_with_canvas()
	var margin=maxf(360,tex.get_size().length()*scale_to)
	if not get_viewport_rect().grow(margin*maxf(x.x.length(),x.y.length())+air).has_point(x.origin):return
	body.queue_redraw()
	queue_redraw()
func _draw():
	var w=(118 if kind!="boss" else 210)*scale_to/.44*.62
	if kind=="pet":w*=.7
	var s=1.0-clampf(air/160.0,0,.5)
	draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(-w*.62*s,-w*.2*s,w*1.24*s,w*.4*s),false,Color(.07,.04,.18,.6*modulate.a))
func paint(b):
	if walk and (walking or motion>0 or (kind=="npc" and clip=="")):
		var c=192.0
		var s=scale_to*1.75
		var f=int(step*8.0)%4 if motion>.4 else 0
		var phase=step*TAU*2
		var bob=lerpf(sin(clock*2.2+id)*.012,.018*sin(phase*2),motion)
		var width=c*s*(1.0-.19*smoothstep(0,1,row_turn))
		var height=c*s*(1+bob)
		var drift=motion*sin(phase)*c*s*.016
		var rect=Rect2(drift-width*.5,-height*.925-air,width,height)
		b.draw_texture_rect_region(walk,rect,Rect2(f*c,ROW.get(row_shown,ROW[dirn])*c,c,c))
	elif tex:puppet(b)
## The picture as a soft sheet of little squares, each pushed a bit: steps, breath, a turning head, a swishing tail.
func puppet(b):
	var z=tex.get_size()*scale_to
	var flip=shown*(1.0-.26*smoothstep(0,1,turn_weight))*(-1.0 if kind=="boss" else 1.0)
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
	if motion>0 and gait=="step":
		lean+=.04*motion
		br+=sin(ph)*sin(ph)*.018*motion
	var legs=shape[0]
	var neck=shape[1]
	var swish=sin(clock*(3.2 if kind=="pet" else 2.2)+id)*(.16 if kind=="pet" else .08)
	swish*=1+.8*motion
	var flap=sin(clock*11+id)*.05 if wings else 0.0
	for y in ROWS+1:
		for x in COLS+1:
			var index=y*(COLS+1)+x
			var u=uv[index].x
			var v=uv[index].y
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
			if motion>0 and gait=="step" and v>legs:            # two legs step in turn
				var k=motion*(v-legs)/(1-legs)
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
			pts[index]=Vector2(px*z.x*flip,(py-.965)*z.y-air-hop*z.y)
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
