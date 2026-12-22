extends Node2D
## The clock of one effect: where it is, how big and how long. The theatre shows it as scraps of paper,
## so the painted sheets in art/realm/fx are not loaded and not packed. Options: cols, rows, size, speed, flip, turn, loops, hold, tint, foot (stands on the floor).
signal over
static var paper                # the theatre that shows effects as scraps of paper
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
func stop():
	loops=1
	t=maxf(fmod(t,count),count-5.0)
