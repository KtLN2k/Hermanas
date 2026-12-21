extends Node2D
## An evening event for the village. Each light can be invited back once per night.
const K=preload("res://src/realm/kit.gd")
const STOPS=[Vector2(1520,1510),Vector2(2110,1390),Vector2(2450,930),Vector2(1290,930),Vector2(1350,1670)]
const FOUNTAIN=Vector2(1700,1150)
const COLOR=Color("#fff590")
var w
var active=false
var positions=[]
var t=0.0

func setup(world):
	w=world
	for p in STOPS:positions.append(w.nearest(p))
	w.stage.add_child(self)
	z_index=1

func _process(dt):
	if not is_visible_in_tree() or w.g.locked() or w.frozen or w.id!="village":return
	var night=w.g.sky.clock()>=225.0 and w.g.sky.clock()<429.0
	if night!=active:
		active=night
		if active and w.g.S.lights.size()<STOPS.size():
			w.g.toast("ליל הגחליליות! התקרבו לחמשת האורות הצהובים והחזירו אותם למזרקה.")
		queue_redraw()
	if not active:return
	t+=dt
	var lights=w.g.S.lights
	for i in positions.size():
		if str(i) in lights or w.here().distance_to(positions[i])>76:continue
		lights.append(str(i))
		w.g.sound("sfx_perfect",-8)
		if lights.size()==positions.size():
			w.g.gift({"b6":60,"b14":2},"כל הגחליליות חזרו למזרקה")
		else:w.g.toast("עוד גחלילית מצאה את הדרך!   %d / 5"%lights.size())
		w.g.store()
		break
	queue_redraw()

func _draw():
	if not active:return
	var glow=K.pic("res://art/ui/fx_glow.png")
	for i in positions.size():
		var safe=str(i) in w.g.S.lights
		var anchor=FOUNTAIN+Vector2(cos(t*.8+i*TAU/5)*95,-80+sin(t*.8+i*TAU/5)*38) if safe else positions[i]
		if w.here().distance_to(anchor)>1120:continue
		var cycle=t*2+i*1.3
		var p=anchor+Vector2(12*cos(cycle),-30+sin(cycle*1.5)*11)
		var light=.74+.2*sin(cycle*2)
		draw_texture_rect(glow,Rect2(p-Vector2(64,64),Vector2(128,128)),false,Color(COLOR,light))
		for sign_ in [-1,1]:
			draw_circle(p+Vector2(7*sign_,-7+sin(t*15)*3),5,Color(.78,1,1,.87))
		draw_circle(p,6,Color("#ffba47"))
		draw_circle(p,4,Color.WHITE)
		if not safe:
			draw_set_transform(anchor,0,Vector2(1,.4))
			draw_arc(Vector2.ZERO,23+4*sin(cycle),0,TAU,28,Color(COLOR,.8),3,true)
			draw_set_transform(Vector2.ZERO)
