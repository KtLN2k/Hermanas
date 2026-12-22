extends Node2D
## Plays one effect sheet and leaves. Options: cols, rows, size, speed, flip, turn, loops, hold, tint, foot (stands on the floor).
const K=preload("res://src/realm/kit.gd")
signal over
static var paper                # the theatre that shows effects as scraps of paper
var tex
var cols=4
var rows=4
var t=0.0
var fps=22.0
var size=256.0
var loops=1
var flip=false
var foot=false
var tint=Color.WHITE
var stretch=Vector2.ONE
var count=16
static func play(parent:Node,file:String,at:Vector2,o:={})->Node2D:
	var f=load("res://src/realm/fx.gd").new()
	f.tex=K.pic("fx/"+file+".webp")
	if file.begins_with("s") and not file.ends_with("_1"):f.rows=2
	f.position=at
	for k in o:f.set(k,o[k])
	f.count=f.cols*f.rows
	parent.add_child(f)
	if is_instance_valid(paper):paper.effect(f,file,f.size,f.fps,f.loops)
	return f
func _process(dt):
	t+=dt*fps
	if loops>0 and t>=count*loops:
		over.emit()
		queue_free()
		return
	queue_redraw()
func stop():
	loops=1
	t=maxf(fmod(t,count),count-5.0)
func _draw():
	if tex==null:return
	var i=int(t)%count
	var c=tex.get_size()/Vector2(cols,rows)
	var s=Vector2(size,size*c.y/c.x)*stretch
	var a=1.0
	if loops!=1 and t<4:a=t/4.0
	draw_set_transform(Vector2.ZERO,0,Vector2(-1 if flip else 1,1))
	draw_texture_rect_region(tex,Rect2(Vector2(-s.x*.5,-s.y*(.86 if foot else .5)),s),Rect2(Vector2(i%cols,i/cols)*c,c),Color(tint.r,tint.g,tint.b,tint.a*a))
