extends Node2D
## The leading sister in the town and the open field, drawn frame by frame from
## her own hand-drawn sheets (`art/realm/sis`, made by tools/painter/walkers_job.js).
## It follows the jointed figure it is attached to: facing, step, run and jump
## all come from the parent doll, which stays underneath unseen so that reach,
## hands and effects keep their places. Battles still use the jointed figure.
const K=preload("res://src/realm/kit.gd")
const Doll=preload("res://src/realm/doll.gd")
const CELL=Vector2(240,300)      # one frame of a sheet
const FOOT=Vector2(120,272)      # where the feet touch the ground in a frame
const DENSITY=1.5                # sheet pixels per world unit
const STRIDE=12                  # columns of the walk, run and jump sheets
const ACTIONS=["swing","slash","shoot"]
const JOY=["wave","wish","show","rise","surprise","cheer0","cheer1","cheer2"]   # arms up, facing the player
const WORDS=["talk","nod","think","look"]                                     # small movements while speaking
var d                            # the doll this drawing follows
var sheets={}
var clock=0.0

func follow(doll):
	d=doll
	for n in ["walk","run","jump"]:sheets[n]=K.pic("res://art/realm/sis/%s%d.png"%[n,d.who])
	sheets.idle=K.pic("res://art/world/idle%d.png"%d.who)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## The sheet and column for this moment of the doll.
func pick()->Array:
	if d.clip in ACTIONS:return ["run",2]
	if joyful():return ["jump",3+int(absf(sin(clock*4.2))*5.9)]
	match d.anim:
		Doll.WALK:return ["walk",int(fposmod(d.t,8.0)/8.0*STRIDE)%STRIDE]
		Doll.RUN:return ["run",int(fposmod(d.t,8.0)/8.0*STRIDE)%STRIDE]
		Doll.JUMP:return ["jump",int(clampf(d.t/8.0,0,.999)*STRIDE)]
	return ["idle",int(clock*5.0)%8]

func joyful()->bool:return d.anim!=Doll.WALK and d.anim!=Doll.RUN and d.anim!=Doll.JUMP and d.clip in JOY and not d.done()

func _process(dt):clock+=dt
## Everything the paper theatre needs to show her this moment.
func state()->Dictionary:
	var which=pick()
	var out={"name":which[0],"tex":sheets[which[0]],"col":which[1],"row":d.dir,"lift":d.air,"lunge":Vector2.ZERO,"tall":1.0,"tilt":0.0}
	if d.clip in ACTIONS:           # a quick step toward the creature, then back
		var q=clampf(d.time/.45,0,1)
		out.lunge=Vector2.from_angle(PI*.5-d.dir*PI*.25)*sin(q*PI)*26.0
		out.tilt=sin(q*PI)*(12.0 if d.dir>4 else -12.0)
	if joyful():
		out.row=0
		out.lift+=absf(sin(clock*4.2))*15.0
		out.tilt=sin(clock*4.2)*5.0
	elif d.clip in WORDS and d.anim==Doll.IDLE and not d.done():
		out.tall=1.0+.022*sin(d.time*9.0)
		out.tilt=sin(d.time*5.0)*2.4
	return out
