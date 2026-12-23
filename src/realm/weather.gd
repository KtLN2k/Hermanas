extends Node2D
## Petals, snow, fireflies, dust and sparks drifting between the world and the glass.
const K=preload("res://src/realm/kit.gd")
const AIR={"meadow":["petal",34,["#ffd9ec","#fff3c8","#ffc0dc"]],"jungle":["petal",26,["#b7e08a","#8fd08a","#e8f0a0"]],"desert":["dust",46,["#ffe6b0","#f3cf8a"]],"beach":["dust",22,["#ffffff","#d8f6ff"]],"night":["fly",34,["#d8ff9a","#9fe8ff","#ffe79a"]],"snow":["snow",90,["#ffffff","#dcecff"]],"ember":["spark",46,["#ffb45a","#ff7a3c","#ffe08a"]],"cave":["fly",22,["#8fdcff","#b79bff"]],"temple":["fly",30,["#ffe79a","#9fd0ff"]],"room":["dust",9,["#fff0c8"]],"emberlair":["spark",34,["#ffb45a","#ff7a3c"]]}
# A day is eight minutes of exploration. The clock survives portals and saves.
const DAY=480.0
const FRONT=48.0
const CLIMATE={
	"meadow":["clear","rain","wind","clear","rain","clear","wind","rain","clear","wind"],
	"jungle":["rain","wind","rain","clear","wind","rain","clear","rain","wind","clear"],
	"beach":["wind","clear","rain","wind","clear","rain","clear","wind","rain","clear"],
	"snow":["snow","wind","snow","flurry","snow","flurry","wind","snow","flurry","snow"],
	"desert":["clear","sand","wind","clear","sand","clear","wind","sand","clear","wind"],
	"night":["clear","wind","rain","clear","wind","clear","rain","wind","clear","rain"],
	"ember":["ash","wind","ash","clear","wind","ash","clear","wind","ash","clear"]}
const LABEL={"clear":"בהיר","rain":"גשם","wind":"רוח","sand":"רוח חול","snow":"שלג","flurry":"שלג כבד","ash":"אפר חם"}
var biome=""
var front="clear"
var wind=0.0
var rain=0.0
var gust=0.0
var evening=0.0
var dusk=0.0
var drops=[]
var blow=0.0                 # a sudden gust, seconds left
var bolt=0.0                 # lightning, fading
var g

func clock()->float:return fposmod(float(g.S.get("sky_time",0.0)),DAY)
func status()->String:
	if not CLIMATE.has(biome):return ""
	var hour=fposmod(clock()/DAY*24.0+7.0,24.0)
	var period="לילה" if biome=="night" or hour<5 or hour>=20 else "בוקר" if hour<11 else "צהריים" if hour<16 else "ערב"
	return period+"  ·  "+LABEL[front]

func sample():
	if not CLIMATE.has(biome):
		wind=0.0
		rain=0.0
		gust=0.0
		evening=0.0
		dusk=0.0
		front="clear"
		return
	var at=clock()/FRONT
	var cycle=CLIMATE[biome]
	var idx=floori(at)
	front=cycle[idx]
	var last_front=cycle[posmod(idx-1,cycle.size())]
	var w=smoothstep(0.0,.16,at-idx)
	rain=lerpf(float(last_front=="rain"),float(front=="rain"),w)
	var gusts=["wind","flurry","sand","ash"]
	gust=lerpf(float(last_front in gusts),float(front in gusts),w)
	var sun=cos((clock()/DAY-.22)*TAU)
	evening=0.0 if biome=="night" else 1.0-smoothstep(-.68,.08,sun)
	dusk=0.0 if biome=="night" else 1.0-smoothstep(.0,.39,absf(sun))
	wind=(.16+gust*.8+rain*.32)*(.8+.22*sin(t*1.65)+.18*sin(t*3.1))
	if g.conf.reduce:wind*=.24
var bits=[]
var kind=""
var t=0.0
var last=Vector2.ZERO
func set_biome(b:String):
	biome=b if g.mode=="field" and not g.world.id.begins_with("lair_") else ""
	sample()
	var a=AIR.get(b,AIR.temple)
	drops.clear()
	if CLIMATE.has(biome):
		for i in 108:drops.append([Vector2(randf()*1500,randf()*870),randf_range(.55,1.35)])
	kind=a[0]
	bits=[]
	for i in a[1]:bits.append([Vector2(randf()*1500,randf()*860),randf()*TAU,randf_range(.6,1.4),Color(a[2].pick_random())])
func _process(dt):
	if not visible:return
	blow=maxf(0,blow-dt)
	bolt=maxf(0,bolt-dt*1.5)
	if g.mode=="field" and not g.locked() and not g.world.frozen:
		if float(g.S.sky_time)+dt>=DAY:g.S.lights=[]
		g.S.sky_time=fposmod(float(g.S.sky_time)+dt,DAY)
	sample()
	if blow>0:wind+=smoothstep(0.0,.8,blow)*(.7 if g.conf.reduce else 3.2)
	if g.conf.reduce:dt*=.45
	t+=dt
	var c=g.world.cam.position
	var d=c-last
	last=c
	if d.length()>200:d=Vector2.ZERO
	if rain>.001:
		for drop in drops:
			var q=drop[0]+Vector2(250*wind,860)*dt*drop[1]-d*drop[1]*.65
			drop[0]=Vector2(fposmod(q.x+30,1500)-30,fposmod(q.y+30,870)-30)
	for b in bits:
		var v=Vector2.ZERO
		match kind:
			"petal":v=Vector2(34+18*sin(t*.8+b[1]),30+10*cos(t*1.3+b[1]))
			"dust":v=Vector2(46,6*sin(t+b[1]))
			"snow":v=Vector2(-26+22*sin(t*.9+b[1]),74)
			"spark":v=Vector2(14*sin(t*1.7+b[1]),-64)
			"fly":v=Vector2(26*sin(t*.7+b[1]*3),20*cos(t*.9+b[1]*2))
		v.x+=wind*102
		if kind=="snow":v.y+=gust*116
		b[0]+=v*b[2]*dt-d*b[2]*.9
		b[0]=Vector2(fposmod(b[0].x+30,1500)-30,fposmod(b[0].y+30,870)-30)
	queue_redraw()
var edge_fade:GradientTexture2D
func atmosphere(screen:Rect2):
	if edge_fade==null:
		edge_fade=GradientTexture2D.new()
		edge_fade.width=256
		edge_fade.height=144
		edge_fade.fill=GradientTexture2D.FILL_RADIAL
		edge_fade.fill_from=Vector2(.5,.47)
		edge_fade.fill_to=Vector2(1,1)
		var ramp=Gradient.new()
		ramp.offsets=PackedFloat32Array([0,.53,.82,1.0])
		ramp.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,0),Color(1,1,1,.34),Color.WHITE])
		edge_fade.gradient=ramp
	draw_texture_rect(edge_fade,screen,false,Color(.027,.018,.108,.35+evening*.17))
	if g.mode!="field" or not CLIMATE.has(biome):return
	var glow=K.pic("res://art/ui/fx_glow.png")
	var clear=(1-rain)*(1-evening)
	if biome in ["meadow","jungle","beach","snow","desert","temple"] and clear>.01 and not g.thrifty:
		var x=180+1080*smoothstep(.0,.54,clock()/DAY)
		var light=Color("#ffcd86").lerp(Color("#fff4ce"),1-dusk)
		draw_texture_rect(glow,Rect2(x-660,-425,1320,985),false,Color(light,.21*clear))
		for j in 3:
			var phase=0 if g.conf.reduce else sin(t*.23+j)
			draw_set_transform(Vector2(x+j*102-86,125),.38+phase*.022,Vector2(1,1))
			draw_texture_rect(glow,Rect2(-90,-651,180,1302),false,Color(light,clear*(.062+phase*.014)))
		draw_set_transform(Vector2.ZERO)
	if evening>.1 or biome=="night":
		var pos=g.paper.project(g.world.here())/scale
		var amount=1.0 if biome=="night" else evening
		draw_texture_rect(glow,Rect2(pos-Vector2(212,232),Vector2(424,404)),false,Color(1,.78,.44,.17*amount))

func _draw():
	var screen=Rect2(0,0,1440,810)
	if g.dim>0:draw_rect(screen,Color(.05,.04,.2,.42*g.dim))
	if bolt>0:draw_rect(screen,Color(.8,.88,1,(.16 if g.conf.reduce else .5)*bolt*bolt*(1.0 if fmod(bolt,.34)>.09 else .3)))
	if dusk>0:draw_rect(screen,Color(1,.49,.2,.105*dusk))
	if evening>0:draw_rect(screen,Color(.06,.09,.32,.28*evening))
	if biome=="desert":draw_rect(screen,Color(.99,.69,.36,.105*gust))
	if biome=="snow":draw_rect(screen,Color(.72,.84,1,.11*gust))
	atmosphere(screen)
	if rain>.001:
		draw_rect(screen,Color(.09,.19,.36,.16*rain))
		for i in (36 if g.conf.reduce or g.thrifty else drops.size()):
			var d=drops[i]
			var tail=Vector2(5*wind,17)*d[1]
			draw_line(d[0]-tail,d[0],Color(.76,.9,1,.37*rain*d[1]),1.4*d[1],true)
			if i%7==0:
				var u=fposmod(t*1.8+i*.63,1.0)
				var p=Vector2(fposmod(i*149.0+floor(t*1.8+i*.63)*319,1440),fposmod(i*619.0,810))
				draw_set_transform(p,0,Vector2(1,.36))
				draw_arc(Vector2.ZERO,2+u*12,0,TAU,12,Color(.81,.94,1,.46*rain*(1-u)),2,true)
				draw_set_transform(Vector2.ZERO)
	var glow=K.pic("res://art/ui/fx_glow.png")
	for i in (bits.size()/3 if g.conf.reduce or g.thrifty else bits.size()):
		var b=bits[i]
		var s=b[2]
		match kind:
			"petal":
				draw_set_transform(b[0],t*1.1+b[1],Vector2(s,s*(.5+.5*absf(sin(t*1.6+b[1])))))
				draw_colored_polygon(PackedVector2Array([Vector2(-7,0),Vector2(-2,-4),Vector2(5,-3),Vector2(7,1),Vector2(1,4),Vector2(-5,3)]),Color(b[3],.85-.54*rain))
			"snow":
				draw_set_transform(b[0])
				draw_circle(Vector2.ZERO,2.6*s,Color(b[3],.85-.54*rain))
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
