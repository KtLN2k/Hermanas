extends Node2D
## Petals, snow, fireflies, dust and sparks drifting between the world and the glass.
const K=preload("res://src/realm/kit.gd")
const AIR={"meadow":["petal",34,["#ffd9ec","#fff3c8","#ffc0dc"]],"jungle":["petal",26,["#b7e08a","#8fd08a","#e8f0a0"]],"desert":["dust",46,["#ffe6b0","#f3cf8a"]],"beach":["dust",22,["#ffffff","#d8f6ff"]],"night":["fly",34,["#d8ff9a","#9fe8ff","#ffe79a"]],"snow":["snow",90,["#ffffff","#dcecff"]],"ember":["spark",46,["#ffb45a","#ff7a3c","#ffe08a"]],"cave":["fly",22,["#8fdcff","#b79bff"]],"temple":["fly",30,["#ffe79a","#9fd0ff"]],"room":["dust",9,["#fff0c8"]],"emberlair":["spark",34,["#ffb45a","#ff7a3c"]]}
var g
var bits=[]
var kind=""
var t=0.0
var last=Vector2.ZERO
func set_biome(b:String):
	var a=AIR.get(b,AIR.temple)
	kind=a[0]
	bits=[]
	for i in a[1]:bits.append([Vector2(randf()*1500,randf()*860),randf()*TAU,randf_range(.6,1.4),Color(a[2].pick_random())])
func _process(dt):
	if not visible:return
	t+=dt
	var c=g.world.cam.position
	var d=c-last
	last=c
	if d.length()>200:d=Vector2.ZERO
	for b in bits:
		var v=Vector2.ZERO
		match kind:
			"petal":v=Vector2(34+18*sin(t*.8+b[1]),30+10*cos(t*1.3+b[1]))
			"dust":v=Vector2(46,6*sin(t+b[1]))
			"snow":v=Vector2(-26+22*sin(t*.9+b[1]),74)
			"spark":v=Vector2(14*sin(t*1.7+b[1]),-64)
			"fly":v=Vector2(26*sin(t*.7+b[1]*3),20*cos(t*.9+b[1]*2))
		b[0]+=v*b[2]*dt-d*b[2]*.9
		b[0]=Vector2(fposmod(b[0].x+30,1500)-30,fposmod(b[0].y+30,870)-30)
	queue_redraw()
func _draw():
	var glow=K.pic("res://art/ui/fx_glow.png")
	for b in bits:
		var s=b[2]
		match kind:
			"petal":
				draw_set_transform(b[0],t*1.1+b[1],Vector2(s,s*(.5+.5*absf(sin(t*1.6+b[1])))))
				draw_colored_polygon(PackedVector2Array([Vector2(-7,0),Vector2(-2,-4),Vector2(5,-3),Vector2(7,1),Vector2(1,4),Vector2(-5,3)]),Color(b[3],.85))
			"snow":
				draw_set_transform(b[0])
				draw_circle(Vector2.ZERO,2.6*s,Color(b[3],.85))
			"dust":
				draw_set_transform(b[0])
				draw_texture_rect(glow,Rect2(-7*s,-7*s,14*s,14*s),false,Color(b[3],.5))
			_:
				var a=.45+.55*sin(t*2.3+b[1]*5)
				draw_set_transform(b[0])
				if a>0:
					draw_texture_rect(glow,Rect2(-17*s,-17*s,34*s,34*s),false,Color(b[3],a*.75))
					draw_circle(Vector2.ZERO,1.9*s,Color(1,1,1,a))
	draw_set_transform(Vector2.ZERO)
