extends Node2D
## One map at a time: ground, houses, people, creatures, treasure, and three sisters walking through it.
const K=preload("res://src/realm/kit.gd")
const DB=preload("res://src/realm/db.gd")
const Doll=preload("res://src/realm/doll.gd")
const Actor=preload("res://src/realm/actor.gd")
const FX=preload("res://src/realm/fx.gd")
const HERO=.84
const RUN=272.0
const WALK=132.0
const WATER="shader_type canvas_item;
uniform sampler2D mask:filter_linear; uniform vec2 area=vec2(3400.0,2600.0); uniform vec4 tint:source_color=vec4(0.8,0.97,1.0,1.0); uniform float power=0.5; uniform float pace=1.0;
vec2 h(vec2 p){return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5);}
float cell(vec2 p){vec2 i=floor(p),f=fract(p);float a=9.0,b=9.0;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 o=vec2(float(x),float(y));vec2 q=h(i+o);q=0.5+0.42*sin(TIME*pace+6.28*q);float d=length(o+q-f);if(d<a){b=a;a=d;}else if(d<b)b=d;}return b-a;}
void fragment(){float m=texture(mask,UV).r;if(m<0.05)discard;vec2 p=UV*area/96.0;p.y*=1.5;float e=1.0-smoothstep(0.0,0.11,cell(p+vec2(TIME*0.05,0.0)));float s=1.0-smoothstep(0.0,0.07,cell(p*0.55-vec2(TIME*0.04,TIME*0.02)));COLOR=vec4(tint.rgb,(e*0.55+s*0.35)*power*smoothstep(0.4,0.9,m));}"
const CLOUD="shader_type canvas_item;render_mode blend_mul;
uniform vec2 area=vec2(3400.0,2600.0); uniform vec3 tone:source_color=vec3(0.72,0.74,0.92);
float h(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){vec2 p=UV*area/620.0+vec2(TIME*0.035,TIME*0.012);float c=n(p)*0.6+n(p*2.1+7.0)*0.3+n(p*4.3)*0.1;COLOR=vec4(mix(vec3(1.0),tone,smoothstep(0.52,0.72,c)*0.62),1.0);}"
var g
var id=""
var m={}
var kinds={}
var cell=20
var cols=0
var rows=0
var solid=PackedByteArray()
var grid:AStarGrid2D
var base
var stage
var top
var cam
var dolls=[]
var trail=[]
var path=[]
var goal=null
var spots=[]               # things to touch or talk to
var people=[]
var cat                     # Ginger, the neighbour's cat
var doorways=[]
var foes=[]
var tall=[]
var lamps=[]
var boss
var gate_cells=[]
var gate
var levers=[]
var spikes=[]
var armed=false            # doors wake up only after stepping away from them
var still=0.0
var air=0.0
var leap=-1.0
var strike=-1.0
var hurt=0.0
var run=0.0
var puff=0.0
var face_wait=0.0
var near=null
var time=0.0
var focus=null
var shake=0.0
var reveal=0.0
var frozen=false
var camp=[]
var glance=3.0
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	kinds=JSON.parse_string(FileAccess.get_file_as_string("res://data/kinds.json"))
	cam=Camera2D.new()
	add_child(cam)
	cam.make_current()
func lead()->Node2D:return dolls[0]
func here()->Vector2:return dolls[0].position if dolls.size()>0 else Vector2.ZERO
# ------------------------------------------------------------------ building a map
func open(name:String,from:="",at=null):
	for n in [base,stage,top]:if n:n.queue_free()
	if id!="" and id!=name:
		K.forget("map/")
	id=name
	m=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json"%name))
	spots=[];people=[];doorways=[];cat=null;foes=[];tall=[];lamps=[];levers=[];spikes=[];gate_cells=[];gate=null;boss=null;path=[];goal=null;near=null;focus=null;strike=-1;leap=-1;air=0;reveal=0
	cols=int(m.w)/cell
	rows=int(m.h)/cell
	solid=PackedByteArray()
	for r in m.solid:for c in r:solid.append(1 if c=="1" else 0)
	base=Node2D.new()
	add_child(base)
	stage=Node2D.new()
	stage.y_sort_enabled=true
	add_child(stage)
	top=Node2D.new()
	add_child(top)
	var size=Vector2(m.w,m.h)
	var ground=Sprite2D.new()
	ground.centered=false
	ground.texture=K.pic("map/%s.webp"%name)
	base.add_child(ground)
	if ResourceLoader.exists("res://art/realm/map/%s_w.png"%name):
		var lava=m.biome in ["ember","emberlair"]
		var w=sheet_of(size,WATER,{"mask":K.pic("map/%s_w.png"%name),"area":size,"tint":Color(1,.93,.5) if lava else Color(.86,.98,1),"power":.8 if lava else .5,"pace":.5 if lava else 1.0})
		base.add_child(w)
	if not m.safe and float(m.dark)<.05 or name=="village":
		top.add_child(sheet_of(size,CLOUD,{"area":size}))
	var mats={}
	for p in m.props:add_prop(p,mats)
	if m.gate:
		gate=add_prop(["gateopen" if flag("gate") else "gate",m.gate[0],m.gate[1],kinds.gate.s,false],mats)
		if not flag("gate"):
			for y in range(int(m.gate[1]-46)/cell,int(m.gate[1]+10)/cell+1):for x in range(int(m.gate[0]-130)/cell,int(m.gate[0]+130)/cell+1):
				if x>=0 and x<cols and y>=0 and y<rows and solid[y*cols+x]==0:
					solid[y*cols+x]=1
					gate_cells.append(y*cols+x)
	for i in m.levers.size():
		var l=m.levers[i]
		var on=flag("lever%d"%i)
		var s=add_prop(["leveron" if on else "lever",l[0],l[1],.36,false],mats)
		levers.append(s)
		if not on:spots.append({"p":Vector2(l[0],l[1]+18),"r":80,"kind":"lever","i":i,"text":"למשוך בידית"})
	for q in m.spikes:spikes.append([add_prop(["seal",q[0],q[1],.46,false],mats),add_prop(["spikes",q[0],q[1],.46,false],mats),Vector2(q[0],q[1])])
	build_grid()
	for d in m.doors:
		var s={"p":Vector2(d.at[0],d.at[1]),"r":52,"kind":"door","to":d.to,"text":""}
		var w=Doorway.new()
		w.w=self
		w.position=s.p+Vector2(0,-6)
		if d.has("prop") and Doorway.SHAPE.has(d.k):
			var q=Doorway.SHAPE[d.k]
			var pp=Vector2(d.prop[0],d.prop[1])
			var sc=float(d.prop[2])*432.0
			w.position=pp+Vector2(0,8)
			w.frame=Rect2(Vector2((q[0]-.5)*sc,(q[1]-.965)*sc-8),Vector2(q[3]*sc,(q[2]-q[1])*sc))
		stage.add_child(w)
		s["way"]=w
		doorways.append(w)
		spots.append(s)
	for e in m.exits:spots.append({"p":Vector2(e.at[0],e.at[1]),"r":90 if e.side in ["n","s","e","w"] else 62,"kind":"exit","to":e.to,"side":e.side,"need":int(e.get("need",0)),"text":""})
	if m.lair:spots.append({"p":Vector2(m.lair[0],m.lair[1]+14),"r":66,"kind":"lair","to":"lair_"+name,"text":""})
	for n in m.npcs:
		var a=person("npc",int(n[0]),Vector2(n[1],n[2]),.44)
		a.set_meta("home",a.position)
		a.set_meta("roam",n.size()>3)
		people.append(a)
		spots.append({"p":a.position+Vector2(0,30),"r":112 if m.biome=="room" else 92,"kind":"npc","i":int(n[0]),"who":a,"text":"לדבר עם "+DB.NPC[int(n[0])][0]})
	for i in m.chests.size():
		var c=m.chests[i]
		var s=Sprite2D.new()
		s.texture=K.pic("chest/%d.webp"%int(c[2]))
		s.hframes=4
		s.frame=3 if flag("chest%d"%i) else 0
		s.scale=Vector2.ONE*.36
		s.offset=Vector2(0,-112)
		s.position=Vector2(c[0],c[1])
		stage.add_child(s)
		block(s.position,40,14)
		if s.frame==0:spots.append({"p":s.position+Vector2(0,20),"r":78,"kind":"chest","i":i,"node":s,"type":int(c[2]),"loot":c[3],"text":"לפתוח את התיבה"})
	for i in m.letters.size():
		var k=DB.REGION.find(name)*3+i
		if k<0 or k>=27 or k in g.S.letters.map(func(v):return int(v)):continue
		var s=Sprite2D.new()
		s.texture=K.pic("letter/%d.webp"%k)
		s.scale=Vector2.ONE*.46
		s.offset=Vector2(0,-70)
		s.position=Vector2(m.letters[i][0],m.letters[i][1])
		stage.add_child(s)
		glow_at(s.position+Vector2(0,-30),150,Color("#ffd873"),.7)
		spots.append({"p":s.position,"r":44,"kind":"letter","i":k,"node":s,"text":""})
	for i in m.foes.size():
		var f=m.foes[i]
		if g.S.calm.has(name+str(i)) and g.S.calm[name+str(i)]>g.S.time:continue
		foes.append(creature(int(f[0]),Vector2(f[1],f[2]),int(f[3]),i))
	if m.boss:
		boss=person("boss",int(m.boss[0]),Vector2(m.boss[1],m.boss[2]),.6)
		boss.set_meta("done",flag("boss"))
		if flag("boss"):spots.append({"p":boss.position+Vector2(0,50),"r":130,"kind":"friend","i":int(m.boss[0]),"text":"לשוחח עם "+DB.BOSS[int(m.boss[0])][0]})
		else:glow_at(boss.position+Vector2(0,-90),460,Color("#a86bff"),.5)
	if float(m.dark)>.05:darkness()
	pets()
	cam.zoom=Vector2.ONE*(.9 if m.biome=="room" else .95)
	dress()
	place(from,at)
	for s in spots:if s.kind=="door" and s.to==from and from!="":s.way.swing(here())
	if cat and cat.get_meta("mode")=="follow":cat.position=here()+Vector2(-60,14)
func sheet_of(size:Vector2,code:String,d:={})->Sprite2D:
	var s=Sprite2D.new()
	s.texture=K.pic("res://art/ui/white.png")
	s.centered=false
	s.scale=size/s.texture.get_size()
	s.material=K.shader(code,d)
	return s
func add_prop(p:Array,mats:Dictionary)->Sprite2D:
	var k=kinds[p[0]]
	var s=Sprite2D.new()
	s.texture=K.pic(k.f+".webp")
	var h=s.texture.get_height()
	s.position=Vector2(p[1],p[2])
	s.scale=Vector2.ONE*float(p[3])
	s.flip_h=bool(p[4]) if p.size()>4 else false
	s.set_meta("kind",p[0])
	if k.has("flat"):
		s.offset=Vector2.ZERO
		base.add_child(s)
	else:
		s.offset=Vector2(0,-h*.465)
		stage.add_child(s)
		if h*s.scale.y>150:tall.append([s,Rect2(s.position+Vector2(-s.texture.get_width()*.36*s.scale.x,-h*.86*s.scale.y),Vector2(s.texture.get_width()*.72,h*.78)*s.scale)])
	if k.has("sway"):
		if not mats.has(p[0]):mats[p[0]]=K.shader("shader_type canvas_item;uniform float sway=0.012;void vertex(){float k=(1.0-UV.y);VERTEX.x+=k*k*sway*300.0*(sin(TIME*1.1+MODEL_MATRIX[3].x*0.01)+0.4*sin(TIME*2.9+MODEL_MATRIX[3].y*0.02));}",{"sway":k.sway})
		s.material=mats[p[0]]
	if k.has("light"):
		var l=k.light
		var spot=s.position+Vector2(l[0],l[1])*s.scale.x/float(k.s)
		if p[0]=="fir" and lamps.any(func(q):return q[0].position.distance_to(spot)<230):return s      # one lantern lights a whole clump of trees
		glow_at(s.position+Vector2(l[0]*(-1 if s.flip_h else 1),l[1])*s.scale.x/float(k.s),l[2],Color(l[3]),.34+float(m.dark)*.9)
	match p[0]:
		"portal":spots.append({"p":s.position+Vector2(0,26),"r":86,"kind":"portal","text":"לפתוח את מפת המסע"})
		"shrine":spots.append({"p":s.position+Vector2(0,30),"r":92,"kind":"shrine","text":"לנוח ולשמור"})
		"notice":spots.append({"p":s.position+Vector2(0,26),"r":84,"kind":"notice","text":"לקרוא בלוח המודעות"})
		"fountain":spots.append({"p":s.position+Vector2(0,50),"r":112,"kind":"fountain","text":"לזרוק מטבע ולהביע משאלה"})
		"bed1":spots.append({"p":s.position+Vector2(0,40),"r":110,"kind":"bed","text":"לנוח במיטות"})
		"scope":spots.append({"p":s.position+Vector2(0,30),"r":92,"kind":"scope","text":"להסתכל בטלסקופ"})
		"well":spots.append({"p":s.position+Vector2(0,30),"r":84,"kind":"well","text":"להציץ בבאר"})
		"altar":spots.append({"p":s.position+Vector2(0,34),"r":104,"kind":"book","text":"לקרוא בספר הזמן"})
		"sword":spots.append({"p":s.position+Vector2(0,34),"r":104,"kind":"sword","text":"לנסות לשלוף את החרב"})
	return s
func glow_at(at:Vector2,size:float,col:Color,a:float):
	var s=Sprite2D.new()
	s.texture=K.pic("res://art/ui/fx_glow.png")
	s.position=at
	s.scale=Vector2.ONE*size/128.0
	s.material=K.glow()
	s.modulate=Color(col.r,col.g,col.b,a)
	s.z_index=2
	top.add_child(s)
	lamps.append([s,a,randf()*9.0,size,col])
## Night is a small picture of the light in the map, multiplied over everything.
func darkness():
	var q=20
	var w=int(m.w)/q
	var h=int(m.h)/q
	var d=float(m.dark)
	var night=Color(1,1,1).lerp(Color(.34,.36,.72) if m.biome!="emberlair" and m.biome!="ember" else Color(.62,.34,.4),minf(1,d*1.75))
	var lm=PackedFloat32Array()
	lm.resize(w*h)
	for l in lamps:
		var r=l[3]*.95/q
		var c=l[0].position/q
		for y in range(maxi(0,int(c.y-r)),mini(h,int(c.y+r)+1)):for x in range(maxi(0,int(c.x-r)),mini(w,int(c.x+r)+1)):
			var f=1.0-Vector2(x-c.x,(y-c.y)*1.15).length()/r
			if f>0:lm[y*w+x]=minf(1.0,lm[y*w+x]+f*f*(3-2*f)*.9)
	var im=Image.create(w,h,false,Image.FORMAT_RGB8)
	for y in h:for x in w:im.set_pixel(x,y,night.lerp(Color(1,.97,.9),lm[y*w+x]))
	var s=Sprite2D.new()
	s.centered=false
	s.texture=ImageTexture.create_from_image(im)
	s.scale=Vector2(q,q)
	var mul=CanvasItemMaterial.new()
	mul.blend_mode=CanvasItemMaterial.BLEND_MODE_MUL
	s.material=mul
	top.add_child(s)
	top.move_child(s,0)
func person(kind:String,n:int,at:Vector2,s:float)->Node2D:
	var a=Actor.new()
	a.setup(kind,n,s)
	a.position=at
	stage.add_child(a)
	return a
func creature(n:int,at:Vector2,count:int,i:int)->Node2D:
	var a=Actor.new()
	a.setup("foe",n,.4,DB.FOE[n][7])
	a.position=at
	a.set_meta("home",at)
	a.set_meta("count",count)
	a.set_meta("i",i)
	a.set_meta("state","rest")
	a.set_meta("wait",randf()*3.0)
	a.set_meta("to",at)
	stage.add_child(a)
	return a
func flag(k:String)->bool:return g.S.flags.has(id+":"+k)
func set_flag(k:String):g.S.flags[id+":"+k]=1
# ------------------------------------------------------------------ walking
func free_at(p:Vector2)->bool:
	var x=int(p.x/cell)
	var y=int(p.y/cell)
	return x>=0 and y>=0 and x<cols and y<rows and solid[y*cols+x]==0
func fits(p:Vector2)->bool:return free_at(p+Vector2(-9,-4)) and free_at(p+Vector2(9,-4)) and free_at(p+Vector2(-9,4)) and free_at(p+Vector2(9,4))
func block(p:Vector2,rx:float,ry:float):
	for y in range(int((p.y-ry)/cell),int((p.y+ry)/cell)+1):for x in range(int((p.x-rx)/cell),int((p.x+rx)/cell)+1):
		if x>=0 and y>=0 and x<cols and y<rows:
			solid[y*cols+x]=1
			if grid:grid.set_point_solid(Vector2i(x,y))
func build_grid():
	grid=AStarGrid2D.new()
	grid.region=Rect2i(0,0,cols,rows)
	grid.cell_size=Vector2(cell,cell)
	grid.offset=Vector2(cell,cell)*.5
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for i in solid.size():if solid[i]==1:grid.set_point_solid(Vector2i(i%cols,i/cols))
func nearest(p:Vector2)->Vector2:
	var c=Vector2i(clampi(int(p.x/cell),0,cols-1),clampi(int(p.y/cell),0,rows-1))
	for r in 14:
		var best=null
		for y in range(c.y-r,c.y+r+1):for x in range(c.x-r,c.x+r+1):
			if maxi(absi(x-c.x),absi(y-c.y))!=r or x<0 or y<0 or x>=cols or y>=rows or solid[y*cols+x]==1:continue
			var q=Vector2(x+.5,y+.5)*cell
			if best==null or q.distance_to(p)<best.distance_to(p):best=q
		if best!=null:return best
	return p
func route(a:Vector2,b:Vector2)->Array:
	var s=nearest(a)
	var e=nearest(b)
	var r=Array(grid.get_point_path(Vector2i(s/cell),Vector2i(e/cell),true))
	if r.size()>2:                              # cut the corners that can be cut
		var out=[r[0]]
		var i=0
		while i<r.size()-1:
			var j=mini(r.size()-1,i+14)
			while j>i+1 and not clear(r[i],r[j]):j-=1
			out.append(r[j])
			i=j
		r=out
	if r.size()>0:r.pop_front()
	return r
func clear(a:Vector2,b:Vector2)->bool:
	var n=int(a.distance_to(b)/8)+1
	for i in n+1:if not fits(a.lerp(b,float(i)/n)):return false
	return true
func place(from:String,at=null):
	var p=Vector2(m.spawn[0],m.spawn[1])
	var look=Vector2.DOWN
	if at!=null:p=at
	else:
		for s in spots:
			if s.get("to","")!=from or from=="":continue
			match s.get("side","in"):
				"n":look=Vector2.DOWN
				"s":look=Vector2.UP
				"e":look=Vector2.LEFT
				"w":look=Vector2.RIGHT
				"out":look=Vector2.UP
				_:look=Vector2.DOWN
			p=s.p+look*(150 if s.get("side","in") in ["n","s","e","w"] else 96)
			break
	p=nearest(p)
	trail=[]
	for i in 60:trail.append(p-look*i*4 if fits(p-look*i*4) else trail[-1] if i>0 else p)
	for i in dolls.size():
		dolls[i].dir=Doll.facing(look)
		dolls[i].position=p if i==0 else beside(i)
		dolls[i].play(Doll.IDLE)
	armed=false
	camp=[]
	still=0
	run=0
	cam.position=p
	cam.reset_smoothing()
func dress():
	for d in dolls:d.queue_free()
	dolls=[]
	var keep=[]
	for i in 1:
		var who=int(g.S.lead)
		var d=Doll.new()
		d.scale=Vector2.ONE*HERO
		d.dress(who,g.looks(who))
		d.position=trail[i*18] if trail.size()>i*18 else Vector2.ZERO
		stage.add_child(d)
		dolls.append(d)
		keep.append_array(d.keys())
	Doll.tidy(keep)
func refresh():
	var d=[]
	for x in dolls:d.append([x.position,x.dir])
	dress()
	dolls[0].position=d[0][0]
	dolls[0].dir=d[0][1]
	dolls[0].yaw=dolls[0].goal()
	dolls[0].act("show" if randf()<.5 else "surprise",1.3)
func want()->Vector2:
	if g.locked() or frozen or strike>=0:return Vector2.ZERO
	var v=Vector2(Input.get_axis("ui_left","ui_right"),Input.get_axis("ui_up","ui_down"))
	v+=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if g.stick!=Vector2.ZERO:v=g.stick
	if v!=Vector2.ZERO:
		path=[]
		goal=null
		return v.limit_length(1)
	if path.size()>0:
		var to=path[0]-here()
		if to.length()<7:
			path.pop_front()
			if path.is_empty():
				if goal:
					var q=goal
					goal=null
					touch(q)
				return Vector2.ZERO
			to=path[0]-here()
		return to.normalized()*(clampf(to.length()/40.0,.45,1) if path.size()==1 else 1.0)
	return Vector2.ZERO
func _process(dt):
	dt=minf(dt,.05)
	if m.is_empty():return
	time+=dt
	for l in lamps:
		l[0].modulate.a=l[1]*(.86+.14*sin(time*3.1+l[2])+.05*sin(time*11.0+l[2]*3))
	if dolls.is_empty():return
	step(dt)
	follow(dt)
	if not g.locked():
		creatures(dt)
		traps(dt)
		sense()
	villagers(dt)
	kitty(dt)
	fade(dt)
	view(dt)
func step(dt):
	var d=lead()
	var v=want()
	var slow=Input.is_key_pressed(KEY_SHIFT) or v.length()<.55 or m.biome=="room"
	var speed=(WALK if slow else RUN)*g.walk_bonus()
	if m.biome=="room":speed=WALK*1.25
	run=move_toward(run,speed if v!=Vector2.ZERO else 0.0,dt*(1500 if v!=Vector2.ZERO else 2100))
	if leap>=0:
		leap+=dt
		var q=leap/.62
		air=sin(minf(q,1)*PI)*74
		d.air=air
		d.t=q*8
		if q>=1:
			leap=-1
			air=0
			d.air=0
			d.moving=false
			FX.play(base,"act_4" if not m.biome=="snow" else "act_3",d.position+Vector2(0,-6),{"size":120,"fps":30})
			g.sound("sfx_step",-6)
	if strike>=0:
		strike+=dt
		if strike>.55:strike=-1
		return
	var was=d.position
	if v!=Vector2.ZERO:
		var mv=v.normalized()*run*dt
		if fits(d.position+mv):d.position+=mv
		elif fits(d.position+Vector2(mv.x,0)) and absf(mv.x)>.2:d.position.x+=mv.x
		elif fits(d.position+Vector2(0,mv.y)) and absf(mv.y)>.2:d.position.y+=mv.y
		elif path.size()>0:
			path=route(d.position,path[-1]) if goal else []
		turn(d,v,dt)
	var gone=d.position.distance_to(was)
	if gone>.05:
		still=0
		if leap<0:
			d.play(Doll.WALK if run<200 else Doll.RUN)
			d.moving=true
			var old=int(d.t)%8
			d.t+=gone/(84.0 if d.anim==Doll.WALK else 140.0)*8.0
			var now=int(d.t)%8
			if old!=now and now in [1,5]:footstep(d)
		if d.position.distance_to(trail[0])>=4:
			var k=int(d.position.distance_to(trail[0])/4)
			var a=trail[0]
			for i in k:trail.push_front(a.lerp(d.position,float(i+1)/k))
			trail.resize(60)
	else:
		still+=dt
		if leap<0:
			d.moving=false
			d.play(Doll.IDLE)
func turn(d,v:Vector2,dt):
	var to=Doll.facing(v)
	if d.dir==to:return
	var w=d.get_meta("turn",0.0)+dt
	if w>.034:
		d.dir=Doll.toward(d.dir,to)
		w=0
	d.set_meta("turn",w)
func footstep(d):
	if m.biome!="room":
		var e={"snow":"act_3","meadow":"act_1","jungle":"act_1","night":"act_1"}.get(m.biome,"act_0")
		if d.anim==Doll.RUN:FX.play(base,e,d.position+Vector2(randf_range(-6,6),-4),{"size":74,"fps":26,"tint":Color(1,1,1,.75)})
	if d==lead():g.sound("sfx_step",-17 if d.anim==Doll.RUN else -22)
## Where a sister likes to stand when nobody is going anywhere: at the leader's side, half a step back.
func beside(i:int)->Vector2:
	var f=Vector2.from_angle(PI*.5-lead().dir*PI*.25)
	var q=here()+Vector2(-f.y*66,f.x*44)*(1 if i==1 else -1)-Vector2(f.x*40,f.y*24)
	return q if fits(q) and clear(here(),q) else trail[i*18]
func follow(dt):
	if dolls.size()<3:return
	if still<.28:camp=[]
	elif camp.is_empty():camp=[null,beside(1),beside(2)]
	glance-=dt
	for i in [1,2]:
		var d=dolls[i]
		var to=camp[i] if camp.size()>0 else trail[i*18]
		var gap=to-d.position
		if gap.length()>1.5 and not frozen:
			var mv=gap.limit_length(minf(gap.length(),maxf(run,WALK)*1.12*dt))
			d.position+=mv
			turn(d,gap if gap.length()>6 else mv,dt)
			d.play(Doll.WALK if run<200 else Doll.RUN)
			d.moving=true
			var old=int(d.t)%8
			d.t+=mv.length()/(84.0 if d.anim==Doll.WALK else 140.0)*8.0
			if old!=int(d.t)%8 and int(d.t)%8==3:footstep(d)
		elif still>.08:
			d.moving=false
			d.play(Doll.IDLE)
			if still>.5:                                  # looks where the leader looks, and now and then at a sister
				if not d.has_meta("eye") or still<1.2:d.set_meta("eye",lead().dir)
				elif glance<0:
					glance=randf_range(1.6,3.8)
					var who=dolls[[1,2][randi()%2]]
					who.set_meta("eye",lead().dir if randf()<.55 else Doll.facing((dolls[0] if randf()<.6 else dolls[3-dolls.find(who)]).position-who.position))
				turn(d,Vector2.from_angle(PI*.5-int(d.get_meta("eye"))*PI*.25),dt*.6)
func jump():
	if leap>=0 or strike>=0 or g.locked():return
	leap=0
	var d=lead()
	d.play(Doll.JUMP,false)
	d.moving=true
	g.sound("sfx_jump",-8)
## A swing in the open: reaching a creature first gives the sisters the first turn.
func swing():
	if strike>=0 or leap>=0 or g.locked() or m.safe:return
	path=[]
	strike=0
	var d=lead()
	d.moving=false
	d.act(["swing","slash","shoot"][d.who],1.25)
	g.sound(["sfx_magic","sfx_slash","sfx_arrow"][d.who],-5)
	var reach=[170,130,300][d.who]
	var best=null
	for f in foes:
		var q=f.position-d.position
		if q.length()<reach and (best==null or q.length()<(best.position-d.position).length()):best=f
	if best:
		d.dir=Doll.facing(best.position-d.position)
		if d.who!=1:FX.play(top,"s%d_0_1"%d.who,d.position+Vector2(0,-60),{"size":110,"fps":40,"flip":best.position.x<d.position.x}).create_tween().tween_property(top.get_child(-1),"position",best.position+Vector2(0,-50),.26)
		await get_tree().create_timer(.3).timeout
		if is_instance_valid(best):
			best.flash()
			FX.play(top,"act_7",best.position+Vector2(0,-60),{"size":190,"fps":30})
			await get_tree().create_timer(.16).timeout
			if is_instance_valid(best) and not g.locked():meet(best,1)
# ------------------------------------------------------------------ everyone else
func creatures(dt):
	var p=here()
	for f in foes:
		var st=f.get_meta("state")
		var w=f.get_meta("wait")-dt
		var d=f.position.distance_to(p)
		if st=="daze":
			f.walking=false
			if w<=0:st="rest"
		elif d<250 and st!="hunt" and still<4 and f.get_meta("home").distance_to(p)<460:
			st="hunt"
			f.seen=1.0
			g.sound("sfx_spot",-10)
		elif st=="hunt" and (d>380 or f.get_meta("home").distance_to(f.position)>520):
			st="rest"
			w=0
		if st=="hunt":
			f.seen=maxf(0,f.seen-dt)
			if f.seen<.6:go(f,p,172*dt)
			f.look(p-f.position)
			if d<50 and air<30 and not g.locked():
				f.set_meta("state",st)
				var back=Doll.facing(f.position-p)
				var off=absi(posmod(back-lead().dir+4,8)-4)
				meet(f,-1 if off>=3 else 0)
				return
		elif st=="rest" and w<=0:
			var a=f.get_meta("home")+Vector2.from_angle(randf()*TAU)*randf_range(30,120)
			f.set_meta("to",a if free_at(a) else f.get_meta("home"))
			st="stroll"
			w=2.4
		elif st=="stroll":
			go(f,f.get_meta("to"),62*dt)
			f.look(f.get_meta("to")-f.position)
			if w<=0 or f.position.distance_to(f.get_meta("to"))<6:
				st="rest"
				w=randf_range(.8,2.6)
				f.walking=false
		f.set_meta("state",st)
		f.set_meta("wait",w)
func go(f,to:Vector2,by:float):
	var v=(to-f.position).limit_length(by)
	f.walking=v.length()>.1
	if free_at(f.position+v*2):f.position+=v
	elif free_at(f.position+Vector2(v.x*2,0)):f.position.x+=v.x
	elif free_at(f.position+Vector2(0,v.y*2)):f.position.y+=v.y
	else:f.walking=false
func villagers(dt):
	for a in people:
		var d=here()-a.position
		if d.length()<150:
			a.walking=false
			a.look(d)
			if absf(d.x)>14:a.face=signf(d.x)
		elif a.get_meta("roam") and not g.locked():
			var w=a.get_meta("wait",randf()*3.0)-dt
			var to=a.get_meta("to",a.position)
			if a.position.distance_to(to)>5:
				go(a,to,58*dt)
				a.look(to-a.position)
				if not a.walking:a.set_meta("to",a.position)
			else:
				a.walking=false
				if w<0:
					w=randf_range(2,6)
					var q=a.get_meta("home")+Vector2(randf_range(-130,130),randf_range(-50,50))
					if clear(a.position,q):a.set_meta("to",q)
			a.set_meta("wait",w)
		for s in spots:if s.get("who")==a:s.p=a.position+Vector2(0,30)
	if boss:boss.face=signf(here().x-boss.position.x) if absf(here().x-boss.position.x)>20 else boss.face
func traps(dt):
	hurt=maxf(0,hurt-dt)
	var up=fmod(time,2.6)>1.25
	for s in spikes:
		s[0].visible=not up
		s[1].visible=up
		if up and hurt<=0 and air<24 and absf(here().x-s[2].x)<46 and absf(here().y-s[2].y)<30:
			hurt=1.6
			shake=9
			g.sound("sfx_hit",-4)
			for h in g.S.party:h.hp=maxi(1,int(h.hp*.9))
			lead().light=Color(2,1.2,1.2)
			create_tween().tween_property(lead(),"light",Color.WHITE,.5)
			g.toast("דוקרנים! מחכים שיירדו ואז עוברים, או קופצים מעל.")
func fade(dt):
	var p=here()
	for t in tall:
		var hide=t[1].has_point(p+Vector2(0,-30)) and p.y<t[0].position.y-4
		t[0].modulate.a=move_toward(t[0].modulate.a,.36 if hide else 1.0,dt*3.5)
func view(dt):
	var to=here()+Vector2(0,-46)
	if focus!=null:to=focus
	var half=Vector2(720,405)/cam.zoom
	var a=Vector2(minf(half.x,m.w*.5),minf(half.y,m.h*.5))
	var b=Vector2(maxf(m.w-half.x,m.w*.5),maxf(m.h-half.y,m.h*.5))
	to=to.clamp(a,b)
	cam.position=cam.position.lerp(to,1.0-exp(-dt*(3.2 if focus!=null else 7.0))).clamp(a,b)
	shake=move_toward(shake,0,dt*26)
	cam.offset=Vector2(sin(time*71),cos(time*57))*shake
# ------------------------------------------------------------------ touching things
func sense():
	var p=here()
	near=null
	var best=1e9
	var inside=false
	for s in spots:
		var q=p-s.p
		var d=q.length()
		if s.kind in ["door","exit","lair"]:
			var hit=d<s.r
			match s.get("side",""):
				"n":hit=p.y<maxf(70,s.p.y+60) and absf(q.x)<150
				"s":hit=p.y>m.h-70 and absf(q.x)<150
				"e":hit=p.x>m.w-70 and absf(q.y)<150
				"w":hit=p.x<70 and absf(q.y)<150
			if hit:
				inside=true
				if armed:
					enter(s)
					return
		elif s.kind=="letter":
			if d<s.r and air<40:
				spots.erase(s)
				g.take_letter(s.i,s.node)
				return
		elif d<s.r and d<best:
			best=d
			near=s
	if not inside:armed=true
	if boss and not flag("boss") and p.distance_to(boss.position)<210 and not g.locked():g.boss_meet(boss)
func enter(s):
	armed=false
	path=[]
	if s.kind=="door" and int(s.get("need",0))<=int(g.S.seals) and not g.busy:
		frozen=true
		var d=lead()
		d.dir=4
		d.play(Doll.WALK)
		d.moving=true
		var w=create_tween()
		w.tween_method(func(q):
			d.position=d.position.lerp(s.p+Vector2(0,-4),q*.3)
			d.t+=.35,0.0,1.0,.28)
		s.way.swing(d.position)
		await get_tree().create_timer(.3).timeout
		d.moving=false
		d.play(Doll.IDLE)
		create_tween().tween_property(d,"light:a",0.0,.25)
		await get_tree().create_timer(.2).timeout
		frozen=false
		g.travel(s.to,id)
		return
	if int(s.get("need",0))>int(g.S.seals):
		g.toast("הדרך נעולה. צריך %d חותמות כוכב, ויש לכן %d."%[s.need,g.S.seals])
		var back=Vector2(m.w,m.h)*.5-s.p
		match s.side:
			"e","w":back=Vector2(signf(back.x),0)
			"in":back=Vector2(0,1)
			_:back=Vector2(0,signf(back.y))
		path=[nearest(here()+back*130)]
		return
	g.travel(s.to,id)
func touch(s):
	if s.kind in ["door","exit","lair","letter"]:return
	var d=lead()
	if here().distance_to(s.p)>3:d.dir=Doll.facing((s.who.position if s.has("who") else s.p+Vector2(0,-40))-here())
	g.use(s)
func tap(p:Vector2):
	if g.locked() or strike>=0:return
	for f in foes:
		if Rect2(f.position+Vector2(-60,-130),Vector2(120,140)).has_point(p):
			if f.position.distance_to(here())<[170,130,300][lead().who]:swing()
			else:
				path=route(here(),f.position)
				goal=null
			return
	var pick=null
	for s in spots:
		if s.kind in ["door","exit","lair","letter"]:continue
		var q=p-(s.p+Vector2(0,-62))
		if absf(q.x)<66 and absf(q.y)<92 and (pick==null or q.length()<(p-pick.p).length()):pick=s
	if pick:
		if here().distance_to(pick.p)<pick.r:
			touch(pick)
			return
		goal=pick
		path=route(here(),pick.p)
	else:
		goal=null
		path=route(here(),p)
		FX.play(base,"act_17",nearest(p),{"size":90,"fps":34,"stretch":Vector2(1,.6)})
func meet(f,first:int):
	f.set_meta("state","daze")
	f.set_meta("wait",3.2)
	path=[]
	g.encounter(f,first)
func calm(f):
	foes.erase(f)
	g.S.calm[id+str(f.get_meta("i"))]=g.S.time+420
	f.queue_free()
func pull(s):
	set_flag("lever%d"%s.i)
	lead().act("pull")
	spots.erase(s)
	levers[s.i].texture=K.pic(kinds.leveron.f+".webp")
	g.sound("sfx_lever")
	var all=true
	for i in levers.size():all=all and flag("lever%d"%i)
	if not all:
		g.toast("קליק! ידית אחת פתוחה. צריך למצוא גם את השנייה.")
		return
	frozen=true
	focus=Vector2(m.gate[0],m.gate[1]-60)
	await get_tree().create_timer(.9).timeout
	set_flag("gate")
	gate.texture=K.pic(kinds.gateopen.f+".webp")
	shake=10
	g.sound("sfx_gate")
	FX.play(stage,"act_17",gate.position+Vector2(0,-70),{"size":300})
	for c in gate_cells:
		solid[c]=0
		grid.set_point_solid(Vector2i(c%cols,c/cols),false)
	gate_cells=[]
	await get_tree().create_timer(1.0).timeout
	focus=null
	frozen=false
## Ginger: wanders in the grove until caught, walks home behind the leader, then lives by the neighbour.
func pets():
	if not g.S.quests.has("cat"):return
	var st=int(g.S.quests.cat)
	var at=Vector2.ZERO
	var mode=""
	if st==0 and id=="grove":
		at=Vector2(2050,1560)
		mode="wild"
	elif st>=1 and not id.begins_with("lair_"):
		at=here()+Vector2(-60,14)
		mode="follow"
	elif st<0 and id=="village":
		at=Vector2(1080,1560)
		mode="home"
	if mode=="":return
	cat=Actor.new()
	cat.setup("pet",0,.24)
	cat.position=nearest(at) if mode!="follow" else at
	cat.set_meta("home",cat.position)
	cat.set_meta("to",cat.position)
	cat.set_meta("wait",1.0)
	cat.set_meta("mode",mode)
	stage.add_child(cat)
	if mode=="wild":spots.append({"p":cat.position,"r":70,"kind":"pet","who":cat,"text":"להרים את ג׳ינג׳י"})
func kitty(dt):
	if cat==null or not is_instance_valid(cat):return
	var mode=cat.get_meta("mode")
	var p=here()
	var d=p-cat.position
	if mode=="follow":
		var ang=PI*.5-lead().dir*PI*.25
		var to=p-Vector2.from_angle(ang)*34+Vector2.from_angle(ang+PI*.5)*62+Vector2(0,12)
		var gap=to-cat.position
		if gap.length()>14:
			cat.walking=true
			cat.position+=gap.limit_length(minf(gap.length(),maxf(run,WALK)*1.08*dt))
			cat.look(gap)
		else:
			cat.walking=false
			if absf(d.x)>8:cat.face=signf(d.x)
		if gap.length()>600:cat.position=to
		return
	var w=float(cat.get_meta("wait"))-dt
	var to=cat.get_meta("to")
	if mode=="wild" and d.length()<190 and run>200:          # running at him scares him off
		var away=cat.position-d.normalized()*160
		if free_at(away):
			cat.set_meta("to",away)
			to=away
			if w<0:
				g.toast("ג׳ינג׳י נבהל! מתקרבים אליו לאט, בהליכה.")
				w=4
	elif d.length()<110:
		cat.walking=false
		cat.look(d)
		cat.set_meta("wait",w)
		return
	if cat.position.distance_to(to)>6:
		go(cat,to,(150.0 if mode=="wild" and run>200 else 70.0)*dt)
		cat.look(to-cat.position)
		if not cat.walking:cat.set_meta("to",cat.position)
	else:
		cat.walking=false
		if w<0:
			w=randf_range(1.4,4.0)
			var q=cat.get_meta("home")+Vector2(randf_range(-160,160),randf_range(-90,90))
			if free_at(q) and clear(cat.position,q):cat.set_meta("to",q)
			if randf()<.3:cat.act("look")
	cat.set_meta("wait",w)
func catch(s):
	if cat==null:return
	spots.erase(s)
	lead().act("pick")
	cat.act("happy")
	cat.set_meta("mode","follow")
	g.S.quests["cat"]=1
	g.sound("sfx_perfect")
	g.toast("ג׳ינג׳י מגרגר ובא איתכן. מחזירים אותו לעלמה בכפר!","pet/0.webp")
func cat_home():
	if cat==null:return
	cat.set_meta("mode","home")
	cat.set_meta("home",cat.position)
	cat.act("happy")
func open_chest(s):
	lead().act("open")
	spots.erase(s)
	set_flag("chest%d"%s.i)
	frozen=true
	g.sound("sfx_chest")
	for i in 3:
		await get_tree().create_timer(.11).timeout
		s.node.frame=i+1
	FX.play(stage,"act_13",s.node.position+Vector2(0,-30),{"size":230,"z_index":5})
	await get_tree().create_timer(.42).timeout
	frozen=false

## A door that can be entered: a warm glow on the step, a small golden arrow over the painted door
## when a sister comes near, and the door itself swinging inward onto a lit room.
class Doorway extends Node2D:
	## per building: door centre, top, bottom (fractions of the picture) and width
	const SHAPE={"b0":[.494,.65,.906,.19],"b1":[.525,.669,.906,.165],"b2":[.48,.65,.906,.165],"b3":[.506,.656,.906,.19],"b4":[.509,.675,.925,.195],"b5":[.519,.663,.9,.175],"b6":[.515,.65,.888,.158],"b8":[.409,.638,.875,.145]}
	var w
	var frame=Rect2()
	var open=0.0
	var hold=0.0
	var t=0.0
	func swing(_from:Vector2):
		open=0.001
		hold=0.0
	func _process(dt):
		t+=dt
		if open>0:
			if open<1:open=minf(1.0,open+dt*3.4)
			else:
				hold+=dt
				if hold>.8:open=0
		queue_redraw()
	func arch(r:Rect2,shrink:=1.0)->PackedVector2Array:
		var out=PackedVector2Array()
		var rad=r.size.x*.5
		out.append(Vector2(r.position.x,r.end.y))
		for i in 15:
			var k=PI+i/14.0*PI
			out.append(Vector2(r.position.x+rad+rad*cos(k)*shrink*2.0*.5+rad*(shrink-1.0),r.position.y+rad+rad*sin(k)))
		out.append(Vector2(r.position.x+r.size.x*shrink,r.end.y))
		return out
	func _draw():
		var d=w.here().distance_to(global_position)
		var near=clampf(1.0-(d-120)/300.0,0,1)
		var glow=K.pic("res://art/ui/fx_glow.png")
		var foot=Vector2(frame.get_center().x,frame.end.y+14) if frame.size.x>0 else Vector2(0,-8)
		draw_texture_rect(glow,Rect2(foot+Vector2(-56,-18),Vector2(112,36)),false,Color(1,.8,.45,.16+.3*near))
		var q=0.0
		if open>0:q=ease(open,.5) if hold<=0 else maxf(0,1.0-hold/.8)
		if frame.size.x>0 and q>0:
			var a=clampf(q*6,0,1)
			draw_colored_polygon(arch(frame),Color(.12,.06,.04,a))
			draw_texture_rect(glow,frame.grow_individual(10,0,10,6),false,Color(1,.74,.38,.9*q))
			var turn=q*1.25
			var leaf=cos(turn)
			var lr=Rect2(frame.position,frame.size)
			var p=arch(lr,leaf)
			var wood=Color(.42,.25,.13).darkened(.35*sin(turn))
			draw_colored_polygon(p,Color(wood,a))
			for k in 3:
				var x=lr.position.x+lr.size.x*leaf*(k+1)/4.0
				draw_line(Vector2(x,lr.position.y+lr.size.x*.5*(1.0-absf(k-1)*.1)),Vector2(x,lr.end.y-2),Color(.2,.1,.05,a*.6),2.0)
			draw_circle(Vector2(lr.position.x+lr.size.x*leaf*.78,lr.position.y+lr.size.y*.55),4.0*leaf+1,Color(1,.82,.4,a))
		if near>0 and q<=0 and d>70:
			var top=(frame.position.y if frame.size.x>0 else -110.0)-40
			var c=Vector2(frame.get_center().x if frame.size.x>0 else 0.0,top+sin(t*3.4)*6)
			var al=near
			var k=1.9
			draw_texture_rect(glow,Rect2(c+Vector2(-44,-40),Vector2(88,78)),false,Color(1,.8,.4,al*.7))
			var o=PackedVector2Array([c+Vector2(-15,-11)*k,c+Vector2(0,5)*k,c+Vector2(15,-11)*k,c+Vector2(15,-3)*k,c+Vector2(0,13)*k,c+Vector2(-15,-3)*k])
			draw_colored_polygon(o,Color(.25,.1,.12,al*.85))
			var n=PackedVector2Array([c+Vector2(-11,-8)*k,c+Vector2(0,3)*k,c+Vector2(11,-8)*k,c+Vector2(11,-4)*k,c+Vector2(0,8)*k,c+Vector2(-11,-4)*k])
			draw_colored_polygon(n,Color(1,.88,.45,al))
