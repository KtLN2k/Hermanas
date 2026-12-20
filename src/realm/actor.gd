extends Node2D
## A villager, a creature or a guardian of the field: one painted picture that breathes, or a walking sheet.
const K=preload("res://src/realm/kit.gd")
const WALKS=["npc_2","npc_4","npc_6","npc_11","foe_1","foe_4","foe_12","boss_1"]
const ROW={"S":0,"E":1,"N":2,"W":3}
var kind="npc"
var id=0
var scale_to=.44
var tex
var walk
var face=1.0           # 1 looks right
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
class Body extends Node2D:
	var a
	func _draw():a.paint(self)
func setup(k:String,n:int,s:float,g:="stand"):
	kind=k
	id=n
	scale_to=s
	gait=g
	tex=K.pic("%s/%d.webp"%[k,n])
	if "%s_%d"%[k,n] in WALKS:walk=K.pic("walk/%s_%d.webp"%[k,n])
	body=Body.new()
	body.a=self
	mat=K.alive({"breathe":.016 if k=="npc" else .03,"seed":randf()*6.0,"pace":2.1 if k=="npc" else 2.8})
	body.material=mat
	add_child(body)
	if k=="boss":wide=1.7
func _process(dt):
	if walking:step+=dt
	if gait=="fly":air=22+sin(Time.get_ticks_msec()*.004+id)*9
	elif gait=="hop" and walking:air=absf(sin(step*7.0))*22
	elif gait!="jump":air=0
	body.queue_redraw()
	queue_redraw()
func _draw():
	var w=(118 if kind!="boss" else 210)*scale_to/.44*.62
	var s=1.0-clampf(air/160.0,0,.5)
	draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),Rect2(-w*.62*s,-w*.2*s,w*1.24*s,w*.4*s),false,Color(.07,.04,.18,.6*modulate.a))
func paint(b):
	if walk and (walking or kind=="npc"):
		var c=192.0
		var s=scale_to*1.75
		var f=int(step*8.0)%4 if walking else 0
		b.draw_texture_rect_region(walk,Rect2(-c*.5*s,-c*.925*s-air,c*s,c*s),Rect2(f*c,ROW[dirn]*c,c,c))
	elif tex:
		var z=tex.get_size()*scale_to
		b.draw_set_transform(Vector2(0,-air),0,Vector2(-1 if (face<0)!=(kind=="boss") else 1,1))
		b.draw_texture_rect(tex,Rect2(-z.x*.5,-z.y*.965,z.x,z.y),false)
func look(v:Vector2):
	if absf(v.x)>2:face=signf(v.x)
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
