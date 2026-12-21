extends Node2D
## Small, non-combat residents. Movement uses the same ground and tree depth as the party.
const K=preload("res://src/realm/kit.gd")
const COLORS=[Color("#fff2d2"),Color("#53cfe3"),Color("#ffc260"),Color("#ff8965")]
const NAMES=["ארנבת הירח","ציפור הטל","עש הפנסים","דרקון הגחלת"]
const DEEP=Color("#2e2345")
const CREAM=Color("#fff3cf")
var w
var species=0
var home=Vector2.ZERO
var dest=Vector2.ZERO
var wait=1.0
var clock=0.0
var speed=0.0
var phase=0.0
var face=1.0
var heading=1.0
var roost=0.0
var lift=0.0
var marked=false
var resting=false
var rng=RandomNumberGenerator.new()

func spawn(world,kind:int,at:Vector2,guide:bool):
	w=world
	species=kind
	home=w.nearest(at)
	position=home
	dest=home
	marked=guide
	rng.seed=hash(w.id+str(at))
	clock=rng.randf_range(0,TAU)
	wait=rng.randf_range(.6,2.5)
	face=[-1.0,1.0][rng.randi_range(0,1)]
	heading=face
	w.stage.add_child(self)

func choose(away:Vector2):
	for i in 6:
		var dir=Vector2.from_angle(rng.randf()*TAU) if away.is_zero_approx() else away.rotated(rng.randf_range(-.65,.65))
		var q=position+dir*rng.randf_range(52,137)
		if q.distance_to(home)<(105 if marked else 235) and w.clear(position,q):
			dest=q
			break
	wait=rng.randf_range(1.1,3.5)

func tick(dt:float):
	if not visible:return
	clock+=dt
	var delta=w.here()-position
	var near=delta.length()
	resting=not marked and (w.g.sky.rain>.55 or w.g.sky.evening>.7) and species in [0,1] and near>200
	if near<155 and marked:
		dest=position
		if absf(delta.x)>4:heading=signf(delta.x)
	elif resting:dest=position
	elif near<128 and not marked and w.run>166 and wait<1.6:
		choose(-delta.normalized())
	elif position.distance_to(dest)<1:
		wait-=dt
		if wait<=0:choose(Vector2.ZERO)
	if position.distance_to(dest)>1:
		var gap=dest-position
		if absf(gap.x)>1:heading=signf(gap.x)
		var cruise=126.0 if near<145 and not marked else 66.0
		speed=move_toward(speed,minf(cruise,sqrt(960*gap.length())),480*dt)
		var next=position.move_toward(dest,speed*dt)
		phase+=next.distance_to(position)*.097
		position=next
	else:speed=move_toward(speed,0,580*dt)
	face=move_toward(face,heading,dt*9)
	roost=move_toward(roost,1.0 if resting else 0.0,dt*3)
	var height=0.0
	match species:
		0:height=sin(phase)*sin(phase)*minf(16,speed*.23)
		1:height=(1-roost)*(16+sin(clock*4)*4+speed*.28)
		2:height=39+sin(clock*2.8)*12
		3:height=22+sin(clock*3.6)*6+speed*.13
	lift=lerpf(lift,height,1-exp(-dt*14))
	queue_redraw()

func oval(pos:Vector2,rx:float,ry:float,angle:float,col:Color,edge:=true):
	if edge:
		draw_set_transform(Vector2(0,-lift)+pos*Vector2(face,1),angle*face,Vector2(rx+1.5,ry+1.5))
		draw_circle(Vector2.ZERO,1,DEEP,true,-1,true)
	draw_set_transform(Vector2(0,-lift)+pos*Vector2(face,1),angle*face,Vector2(rx,ry))
	draw_circle(Vector2.ZERO,1,col,true,-1,true)

func _draw():
	var glow=K.pic("res://art/ui/fx_glow.png")
	draw_texture_rect(glow,Rect2(-34,-10,68,20),false,Color(.04,.02,.14,.51-lift*.003))
	var color=COLORS[species]
	if marked or species==2:
		draw_texture_rect(glow,Rect2(-63,-84-lift,126,126),false,Color(color,.52))
	var flap=sin(clock*(14 if species==2 else 11))
	var breath=sin(clock*2.8)*1.3
	var blink=maxf(roost,1-smoothstep(.02,.12,absf(fmod(clock,3.7)-.12)))
	var eye=Vector2(16,-20+breath)
	match species:
		0:
			oval(Vector2(-18,-10),6,6,0,CREAM)
			for i in [-1,1]:oval(Vector2(7*i+sin(phase)*4*i*minf(1,speed/42),-3),7,4,0,Color("#f3bea9"))
			oval(Vector2(-3,-12),15,12+breath,0,color)
			for i in 2:
				var tilt=-.35+i*.5+sin(clock*3+i)*.1-speed*.005
				var pivot=Vector2(6+i*9,-33+breath)
				oval(pivot,4.5,14,tilt,color)
				oval(pivot,2.2,10,tilt,Color("#f896aa"),false)
			oval(Vector2(11,-18+breath),12,11,0,color)
			oval(Vector2(21,-16+breath),2.8,2,0,Color("#cb697e"),false)
		1:
			oval(Vector2(-14,-15),13,4,.35,Color("#2679a8"))
			oval(Vector2(0,-13),15,11+breath,0,color)
			oval(Vector2(4,-9),10,7,0,CREAM,false)
			oval(Vector2(20,-18+breath),6,2.7,0,Color("#ffb85e"))
			oval(Vector2(10,-21+breath),10,9,0,color)
			oval(Vector2(-6,-17),13,6,lerpf(.55+flap*.88,.35,roost),Color("#3576b8"))
			eye=Vector2(14,-22+breath)
		2:
			for i in [-1,1]:
				var wing=.64+.32*flap
				oval(Vector2(i*12*wing,-25),12*wing,16,i*.65,color)
				oval(Vector2(i*10*wing,-10),9*wing,9,-i*.45,Color("#f57e69"))
				oval(Vector2(i*15*wing,-27),4*wing,6,i*.65,CREAM,false)
				oval(Vector2(i*4,-31),1,7,i*.55,DEEP,false)
			oval(Vector2(0,-17),4,12,0,DEEP)
			eye=Vector2(1,-23)
		3:
			for i in range(7,0,-1):
				oval(Vector2(-i*5,-12+sin(clock*4-i*.5)*i*1.4),9-i*.75,8-i*.75,0,color,false)
			oval(Vector2(-38,-13+sin(clock*4-3.5)*10),4,6,.5,Color("#ffe58a"))
			oval(Vector2(-2,-14),15,11,0,color)
			oval(Vector2(-1,-10),11,7,0,CREAM,false)
			oval(Vector2(-9,-24),15,6,.6+flap*.78,Color("#bb416a"))
			oval(Vector2(8,-32+breath),4,8,-.58,CREAM)
			oval(Vector2(12,-21+breath),12,11,0,color)
			oval(Vector2(21,-17+breath),7,5,0,Color("#ffd28c"),false)
			eye=Vector2(15,-23+breath)
	if species!=2:
		oval(eye,2.5,lerpf(3.4,.65,blink),0,DEEP,false)
		if blink<.75:oval(eye+Vector2(face,-1),1,1-blink,0,Color.WHITE,false)
	draw_set_transform(Vector2.ZERO)
	if marked:
		var h=Vector2(0,-76-lift+sin(clock*3)*4)
		draw_texture_rect(glow,Rect2(h-Vector2(28,28),Vector2(56,56)),false,Color(.56,1,1,.9))
		draw_colored_polygon(PackedVector2Array([h+Vector2.UP*13,h+Vector2.RIGHT*8,h+Vector2.DOWN*13,h+Vector2.LEFT*8]),Color("#8ffff3"))
		draw_circle(h,4,DEEP)
