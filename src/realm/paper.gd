extends Node3D
## The paper theatre. The kingdom itself (walking, fights, quests) still lives on its flat map;
## this stage watches it every frame and shows it as a pop-up book: pages for ground, cut-outs
## on little folded feet for everything that stands, and loose scraps of paper for every power.
const K=preload("res://src/realm/kit.gd")
const DB=preload("res://src/realm/db.gd")
const Actor=preload("res://src/realm/actor.gd")
const Doll=preload("res://src/realm/doll.gd")
const FX=preload("res://src/realm/fx.gd")
const Tales=preload("res://src/realm/tales.gd")
const Trail=preload("res://src/realm/trail.gd")
const Wild=preload("res://src/realm/wildlife.gd")
const Chimes=preload("res://src/realm/chimes.gd")
const U=.01                       # one map unit in the theatre
const LEAN=-15.0                  # cut-outs lean back a little, toward the reader
const GIRL=1.14
const CUT=.82                      # figures in a battle, against the page they stand on
const F=.0098                     # one screen unit of a battle
const HIDE=2                      # canvas layer nobody looks at
const MOVING=["lever","leveron","gate","gateopen","spikes","seal","plate","platedown"]
const CARD="shader_type spatial;render_mode unshaded,cull_back,shadows_disabled;
uniform sampler2D art:source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 region=vec4(0.0,0.0,1.0,1.0);uniform vec4 tint:source_color=vec4(1.0);uniform float flash=0.0;uniform float fade=1.0;
uniform float foot=0.0;uniform float sway=0.0;uniform vec2 rim=vec2(0.0);varying float face;
void vertex(){face=COLOR.r;float up=VERTEX.y;VERTEX.y-=foot;if(sway>0.0){float s=sin(TIME*1.15+NODE_POSITION_WORLD.x*1.7)+0.4*sin(TIME*2.7+NODE_POSITION_WORLD.z*2.0);VERTEX.x+=up*up*s*sway;}}
void fragment(){vec2 uv=region.xy+UV*region.zw;vec4 c=texture(art,uv);
if(rim.x>0.0&&c.a<0.55){float m=0.0;for(int i=0;i<14;i++){float a=float(i)*0.4488;m=max(m,texture(art,uv+vec2(cos(a),sin(a))*rim).a);}if(m>0.5)c=vec4(1.0,0.976,0.918,1.0);}
if(c.a<0.5)discard;
if(fade<0.99){vec2 q=mod(FRAGCOORD.xy,6.0)-3.0;if(length(q)>fade*4.3)discard;}
vec3 k=c.rgb;if(face<0.5)k=vec3(0.66,0.55,0.42);ALBEDO=mix(k*tint.rgb,vec3(1.0),flash);}"
const GROUND="shader_type spatial;render_mode specular_disabled;
uniform sampler2D art:source_color,filter_linear_mipmap,repeat_disable;uniform sampler2D night:source_color,filter_linear,repeat_disable,hint_default_white;uniform sampler2D water:filter_linear,repeat_disable,hint_default_black;
uniform vec2 size=vec2(10.0);uniform float wet=0.0;uniform vec4 tint:source_color=vec4(1.0);
void fragment(){vec3 k=texture(art,UV).rgb;
if(wet>0.0){float m=texture(water,UV).r;vec2 p=UV*size;float a=sin(p.x*5.0+TIME*0.9)*0.13;float b=fract(p.y*1.35+a+TIME*0.05);float cut=smoothstep(0.0,0.03,b)*(1.0-smoothstep(0.09,0.12,b))*step(0.15,sin(p.x*2.1+floor(p.y*1.35+a+TIME*0.05)*2.4));k=mix(k,vec3(0.93,0.98,1.0),m*cut*0.55*wet);}
ALBEDO=k*texture(night,UV).rgb*tint.rgb;ROUGHNESS=1.0;}"
static var unit:ArrayMesh
static var card_code:Shader
static var ground_code:Shader
var g
var eye:Camera3D
var tremor=0.0                 # the ground moves
var slide=Vector2.ZERO          # how far the page still has to come in, and from where
var env:Environment
var sun:DirectionalLight3D
var field:Node3D
var duel:Node3D
var scraps:Node3D
var shown={}                      # flat node id -> its cut-out
var map_id=""
var map_node=null
var born=0.0
var t=0.0
var wing=null                      # Dudido in a battle
var slots=[]                      # little live windows for things that paint themselves
var bits=[]
var duel_token=null
var duel_cards=[]
var back_mat
var floor_mat
var desk:Node3D             # the open page of a battle
var pools={}
var look_at_=Vector3.ZERO
var turn_page=0.0

func _ready():
	FX.paper=self
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#4b3a63")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#dfe4ff")
	env.ambient_light_energy=.40
	var we=WorldEnvironment.new()
	we.environment=env
	add_child(we)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-52,-36,0)
	sun.light_color=Color("#ffedcf")
	sun.light_energy=.50
	sun.shadow_enabled=true
	sun.shadow_opacity=.95
	sun.shadow_blur=1.3
	sun.shadow_bias=.04
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=25
	add_child(sun)
	eye=Camera3D.new()
	eye.fov=29
	eye.near=.5
	eye.far=120
	add_child(eye)
	eye.current=true
	field=Node3D.new()
	add_child(field)
	duel=Node3D.new()
	add_child(duel)
	scraps=Node3D.new()
	add_child(scraps)
	# the flat map keeps living, unseen
	get_viewport().canvas_cull_mask=1
	g.visibility_layer=0xFFFFF        # the live windows look past her too
	for i in 9:slots.append(null)
## Nodes on the flat map that must be reachable by the live windows, but never by the reader.
func veil(n:CanvasItem,own:=0):
	n.visibility_layer=0xFFFFE if own==0 else own

# ------------------------------------------------------------------ paper
static func leaf()->ArrayMesh:
	if unit:return unit
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a painted front, a painted back, and one brown core seen past the edge of whichever faces the reader
	for k in 4:
		var z=[1.0,-1.0,.0,.0][k]
		var c=Color(1,1,1) if k<2 else Color(0,0,0)
		var q6=[[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]
		if k%2==0:q6.reverse()
		for q in q6:
			st.set_color(c)
			st.set_uv(Vector2(q[0],1-q[1]))
			st.set_normal(Vector3(0,0,1))
			st.add_vertex(Vector3(q[0]-.5,q[1],z))
	unit=st.commit()
	unit.custom_aabb=AABB(Vector3(-.8,-.5,-2),Vector3(1.6,2.0,4))
	return unit
func skin(tex:Texture2D)->ShaderMaterial:
	if card_code==null:
		card_code=Shader.new()
		card_code.code=CARD
	var m=ShaderMaterial.new()
	m.shader=card_code
	m.set_shader_parameter("art",tex)
	return m
class Card extends MeshInstance3D:
	var m:ShaderMaterial
	var size=Vector2.ONE
	var thick=.022
	var pitch=LEAN
	var yaw=0.0
	var roll=0.0
	var stretch=Vector2.ONE
	var delay=0.0
	var tex
	var flat=false
	var was={}
	func put(k:String,v):
		if was.get(k)!=v or not was.has(k):
			was[k]=v
			m.set_shader_parameter(k,v)
	func face(x):
		if tex!=x:
			tex=x
			m.set_shader_parameter("art",x)
	func fold():
		basis=Basis(Vector3.RIGHT,deg_to_rad(pitch))*Basis(Vector3.UP,deg_to_rad(yaw))*Basis(Vector3.BACK,deg_to_rad(roll))*Basis.from_scale(Vector3(maxf(.001,size.x*stretch.x),maxf(.001,size.y*stretch.y),thick))
func cut(par:Node3D,tex:Texture2D,size:Vector2,foot:=0.0)->Card:
	var c=Card.new()
	c.mesh=leaf()
	c.m=skin(tex)
	c.tex=tex
	c.material_override=c.m
	c.size=size
	c.put("foot",foot)
	par.add_child(c)
	return c
func block(par:Node3D,p:Vector3,s:Vector3,col:Color)->MeshInstance3D:
	var b=MeshInstance3D.new()
	var q=BoxMesh.new()
	q.size=s
	b.mesh=q
	var m=StandardMaterial3D.new()
	m.albedo_color=col
	m.roughness=1
	b.material_override=m
	b.position=p
	par.add_child(b)
	return b
static func spring(q:float)->float:return 0.0 if q<=0 else 1.0-exp(-5.2*q)*cos(8.6*q)
static func soft(q:float)->float:
	q=clampf(q,0,1)
	return q*q*(3-2*q)
func at3(p:Vector2,h:=0.0)->Vector3:return Vector3(p.x*U,h*U,p.y*U)

# ------------------------------------------------------------------ between the flat map and the glass
func canvas_scale()->Vector2:
	var v=get_viewport().get_visible_rect().size
	return v
## A place on the map, lifted `h` above it, in viewport units.
func project(p:Vector2,h:=0.0)->Vector2:
	var q=at3(p,h)
	if eye.is_position_behind(q):return Vector2(-9999,-9999)
	return onpage(eye.unproject_position(q))
## The page may be turned on an upright phone, but the camera only knows the glass itself.
func onpage(p:Vector2)->Vector2:return get_viewport().global_canvas_transform.affine_inverse()*p
## A camera that sees `fov` from the top of the page to its bottom, whichever way the page is held.
func aim_eye(at:Vector3,fov:float):
	eye.look_at(at)
	eye.keep_aspect=Camera3D.KEEP_WIDTH if g.sideways else Camera3D.KEEP_HEIGHT
	eye.fov=fov
	if g.sideways:eye.rotate_object_local(Vector3.BACK,PI*.5)
	if tremor>.001 and not g.conf.reduce:
		var hit=tremor*tremor
		eye.rotate_object_local(Vector3.BACK,sin(t*31)*hit*.016)
		eye.rotate_object_local(Vector3.RIGHT,sin(t*43+1)*hit*.006)
	# while one page gives way to the next, the camera comes in over the table from the side
	if slide==Vector2.ZERO:
		if eye.h_offset!=0 or eye.v_offset!=0:
			eye.h_offset=0
			eye.v_offset=0
	else:
		var high=2.0*eye.position.distance_to(at)*tan(deg_to_rad(fov*.5))
		eye.h_offset=-slide.x*high*.80*g.screen.size.x/g.screen.size.y
		eye.v_offset=slide.y*high*.86
## (The rays of a camera already follow the turn of the page by themselves; `unproject_position` does not.)
func unproject(p:Vector2)->Vector2:
	var o=eye.project_ray_origin(p)
	var d=eye.project_ray_normal(p)
	if d.y>-.01:d.y=-.01
	var q=o+d*(-o.y/d.y)
	return Vector2(q.x,q.z)/U
## What a finger touches: a standing figure if one is under it, otherwise the page.
func touch(p:Vector2)->Vector2:
	var w=g.world
	var best=null
	var near=1e9
	for f in w.foes+w.spots.filter(func(s):return not s.kind in ["exit","lair","letter"]):
		var q=f.position if f is Node2D else f.p
		var door=f is Dictionary and f.kind=="door"
		var a=project(q)
		var b=project(q,170 if door else 140)
		var wide=absf(a.y-b.y)*.42
		if p.y<a.y+14 and p.y>b.y-8 and absf(p.x-a.x)<wide:
			var d=absf(p.x-a.x)-a.y*.2
			if d<near:
				near=d
				best=q+Vector2(0,-50 if door or f is Node2D else -62)
	return best if best!=null else unproject(p)

# ------------------------------------------------------------------ every frame
func _process(dt):
	dt=minf(dt,.05)                    # a page that took long to load is not a leap in time
	t+=dt
	var on_field=g.mode=="field"
	field.visible=on_field
	duel.visible=g.mode=="fight"
	scraps.visible=on_field or duel.visible
	if on_field and not g.world.m.is_empty():
		if map_node!=g.world.base:page()
		walk(dt)
	elif duel.visible:battle(dt)
	tremor=move_toward(tremor,0,dt*.75)
	if on_field and not g.conf.reduce:                # somebody has a small rain of her own
		for a in g.world.people:
			if is_instance_valid(a) and a.has_meta("rain") and a.position.distance_to(g.world.here())<900 and int(t*22)!=int((t-dt)*22):
				var b=bit("drop_blue",.11,at3(a.position)+Vector3(randf_range(-.62,.62),2.5,randf_range(-.1,.25)),.62)
				b.v=Vector3(0,-3.9,0)
	loose(dt)
	release_slots()

## A new map: lay its page, clear the old cut-outs.
func page():
	var w=g.world
	map_node=w.base
	map_id=w.id
	born=t
	for c in field.get_children():c.queue_free()
	shown.clear()
	release_slots(true)
	for b in bits:b.c.queue_free()
	bits.clear()
	for n in [w,w.base,w.stage,w.top]:veil(n)
	var size=Vector2(w.m.w,w.m.h)*U
	var mid=Vector3(size.x*.5,0,size.y*.5)
	var top=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=size
	top.mesh=plane
	if ground_code==null:
		ground_code=Shader.new()
		ground_code.code=GROUND
	var m=ShaderMaterial.new()
	m.shader=ground_code
	m.set_shader_parameter("art",K.pic("map/%s.webp"%w.id))
	m.set_shader_parameter("size",size)
	if ResourceLoader.exists("res://art/realm/map/%s_w.png"%w.id):
		m.set_shader_parameter("water",K.pic("map/%s_w.png"%w.id))
		m.set_shader_parameter("wet",1.0)
	if w.night:m.set_shader_parameter("night",w.night)
	top.material_override=m
	top.position=mid
	field.add_child(top)
	# the book under it
	for i in 5:block(field,mid+Vector3(0,-.05-i*.05,0),Vector3(size.x+.26+i*.05,.045,size.y+.26+i*.05),Color("#fbf1dc") if i%2==0 else Color("#dccfb2"))
	block(field,mid+Vector3(0,-.42,0),Vector3(size.x+1.1,.24,size.y+1.1),Color("#5c4480"))
	block(field,mid+Vector3(0,-.62,0),Vector3(size.x+90,.1,size.y+90),Color("#574273"))
	env.background_color=Color("#4b3a63")
	look_at_=Vector3.ZERO
func dark_at(p:Vector2)->Color:
	var w=g.world
	if w.night_image==null:return Color.WHITE
	var im:Image=w.night_image
	var q=(p/20.0-Vector2(.5,.5)).clamp(Vector2.ZERO,Vector2(im.get_width()-1.01,im.get_height()-1.01))
	var x=int(q.x)
	var y=int(q.y)
	var k=q-Vector2(x,y)
	return im.get_pixel(x,y).lerp(im.get_pixel(x+1,y),k.x).lerp(im.get_pixel(x,y+1).lerp(im.get_pixel(x+1,y+1),k.x),k.y).lerp(Color.WHITE,.16)
func walk(dt):
	var w=g.world
	var seen={}
	var here=w.here()
	var living=[]
	for q in slots:if q!=null and is_instance_valid(q.n):living.append(q.n)
	for group in [w.stage.get_children(),w.base.get_children(),living]:
		for n in group:
			if n.is_queued_for_deletion():continue
			var id=n.get_instance_id()
			var c=shown.get(id)
			if c==null:
				c=make(n)
				if c==null:continue
				shown[id]=c
				c.set_meta("n",n)
				c.set_meta("d",clampf(n.position.distance_to(here)*.00055,0,.85) if t-born<.5 else 0.0)
				c.set_meta("b",born if t-born<.5 else t-(9.0 if n is FX else 0.0))
			seen[id]=true
			# scenery that has finished rising is left alone, and far figures wait their turn
			if c.has_meta("still"):
				# whatever stands between the reader and the sister turns into a screen of dots
				if c.size.y>1.0:
					var d=n.position-here
					var hide=d.y>4 and d.y-c.size.y*117<-46 and absf(d.x)<c.size.x*43+16
					var a=c.get_meta("a",1.0)
					var b=move_toward(a,.34 if hide else 1.0,dt*3.6)
					if a!=b:
						c.set_meta("a",b)
						c.put("fade",b)
				continue
			if n is Actor and t-born>2 and absf(n.position.x-look_at_.x/U)>maxf(1150,480*g.view_size.x/g.view_size.y+250):continue
			follow(c,n,dt)
			if n is Sprite2D and n.has_meta("kind") and t-born>3.2 and not n.get_meta("kind") in MOVING:c.set_meta("still",n.modulate.a)
	for id in shown.keys():
		if not seen.has(id):
			shown[id].queue_free()
			shown.erase(id)
	fireflies()
	# the reader's eye
	var room=w.m.biome=="room"
	var c2=w.cam.position+Vector2(0,46)+w.cam.offset
	var aim=at3(c2)
	look_at_=aim
	var far=13.2 if room else 14.6
	var fit=maxf(1.0,(1440.0/810.0)/maxf(.6,g.view_size.x/g.view_size.y))
	var high=deg_to_rad(50.0 if room else 40.0)
	eye.position=aim+Vector3(0,sin(high),cos(high))*far*minf(fit,1.35)
	aim_eye(aim+Vector3(0,.35,0),29)
func rise(c)->float:return spring((t-c.get_meta("b")-c.get_meta("d")-.12)*1.15)
## Which cut-out stands for this flat thing.
func make(n):
	if n is Actor:return cut(field,n.tex,Vector2.ONE)
	if n is Doll:return cut(field,K.pic("res://art/world/idle%d.png"%n.hero) if n.hero<3 else n.card().tex,Vector2.ONE)
	if n is Tales.Keepsake or n is Tales.Bird:return cut(field,n.tex,Vector2.ONE,.5)
	if n is Sprite2D:
		if n.texture==null:return null
		var flat=n.get_parent()==g.world.base
		if flat and not n.has_meta("kind"):return null
		var c=cut(field,n.texture,Vector2.ONE)
		c.flat=flat
		if n.has_meta("kind"):
			var k=g.world.kinds.get(n.get_meta("kind"),{})
			if k.has("sway"):c.put("sway",float(k.sway)*1.5)
			if k.get("s",1)>.9:c.thick=.034
		return c
	if n is Trail.Page:return cut(field,K.pic("res://art/paper/page.png"),Vector2(.42,.52),.5)
	if n is Trail.Shade:return cut(field,K.pic("npc/shade.webp"),Vector2(1.0,.68))
	if n is Wild:
		var c=cut(field,window_for(n,150,.72),Vector2(1.5,1.5),.28)
		c.put("rim",Vector2(.019,.019))
		return c
	if n is Chimes.Bell:
		var c=cut(field,window_for(n,190,.86),Vector2(1.9,1.9),.14)
		c.put("rim",Vector2(.015,.015))
		return c
	if n.get_script()==g.world.Doorway:return door(n)
	return null
func follow(c,n,dt):
	if n is Actor and n.has_meta("sister"):sister(c,n)
	elif n is Tales.Keepsake:
		var s=.62
		var px=n.tex.get_size()
		c.size=px*s/maxf(px.x,px.y)
		c.position=at3(n.position,52+sin(t*2.2)*7)
		c.yaw=sin(t*1.2)*42
		c.pitch=LEAN
		c.roll=sin(t*1.7)*6
		c.fold()
	elif n is Tales.Bird:bird(c,at3(n.position,n.high+sin(t*2.6)*7),U*.17,n.face,LEAN)
	elif n is Actor:
		actor(c,n,at3(n.position),U,dt,LEAN,rise(c))
		c.put("tint",dark_at(n.position))
	elif n is Doll:girl(c,n,dt)
	elif n is Sprite2D:thing(c,n)
	elif n is Trail.Page:
		c.position=at3(n.position,46+sin(t*2.2)*7)
		c.yaw=sin(t*1.1)*50
		c.pitch=LEAN
		c.roll=sin(t*1.7)*7
		c.fold()
	elif n is Trail.Shade:
		c.position=at3(n.position,8+sin(t*1.7)*5)
		c.pitch=LEAN
		c.roll=sin(t*1.3)*3
		c.put("fade",n.modulate.a)
		c.fold()
	elif n is Wild or n is Chimes.Bell:
		c.visible=n.visible
		c.position=at3(n.position)
		c.pitch=lerpf(-89,LEAN,rise(c))
		c.put("tint",dark_at(n.position))
		c.fold()
	elif c.has_meta("leaf"):door_move(c,n)
func thing(c,s:Sprite2D):
	c.visible=s.visible
	if not s.visible:return
	c.face(s.texture)
	var full=s.texture.get_size()
	var cell=full/Vector2(s.hframes,s.vframes)
	c.size=cell*s.scale.abs()*U
	var r=Vector4(float(s.frame_coords.x)/s.hframes,float(s.frame_coords.y)/s.vframes,1.0/s.hframes,1.0/s.vframes)
	if s.flip_h:r=Vector4(r.x+r.z,r.y,-r.z,r.w)
	c.put("region",r)
	c.put("tint",dark_at(s.position))
	if c.flat:
		c.put("foot",.5)
		c.pitch=-90
		c.position=at3(s.position,1.2)
	else:
		c.put("foot",(cell.y*.5+s.offset.y)/cell.y)
		c.pitch=lerpf(-89,LEAN*.8,rise(c))
		c.position=at3(s.position)
		c.put("fade",s.modulate.a)
	c.fold()
## Townsfolk and creatures: walking sheets when they have them, otherwise hops, tilts and folds.
func actor(c,a,p:Vector3,unit_:float,dt:float,lean:float,up:float):
	c.visible=a.visible
	var z=a.scale_to
	var sheet=a.walk!=null and (a.walking or a.motion>0 or (a.kind=="npc" and a.clip==""))
	var tilt=0.0
	var lift=a.air
	var st=Vector2.ONE
	var want=0.0
	if sheet:
		c.face(a.walk)
		var f=int(a.step*8.0)%4 if a.motion>.4 else 0
		c.put("region",Vector4(f*.25,a.ROW.get(a.row_shown,a.ROW.get(a.dirn,0))*.25,.25,.25))
		c.put("foot",.075)
		c.size=Vector2.ONE*192.0*z*1.75*unit_
		c.yaw=72.0*a.row_turn
	else:
		c.face(a.tex)
		c.put("region",Vector4(0,0,1,1))
		c.put("foot",.035)
		c.size=a.paper_size()*z*unit_
		want=180.0 if (a.face<0)!=(a.kind=="boss") else 0.0
		c.yaw=move_toward(c.yaw,want,dt*900) if c.has_meta("yes") else want
		c.set_meta("yes",true)
	var q=a.step*9.0
	tilt+=sin(q)*4.5*a.motion
	lift+=absf(sin(q))*5.0*a.motion*(0.0 if a.gait=="fly" else 1.0)
	st.y+=sin(a.clock*2.4+a.id)*.013
	if a.gait=="fly":tilt+=sin(a.clock*3.1+a.id)*3.0
	match a.clip:
		"talk":tilt+=sin(a.ct*7)*3.2
		"happy":
			lift+=absf(sin(a.ct*9))*20
			tilt+=sin(a.ct*9)*6
		"attack":
			var k=a.ct/.7
			tilt+=(14 if a.face<0 else -14)*(-sin(k*TAU)*.8 if k<.5 else sin((k-.5)*TAU))
			st.x+=.08*sin(k*PI)
		"hit":tilt+=sin(a.ct*34)*17*(1-a.ct/.4)
		"cast":
			lift+=sin(a.ct*PI)*16
			st.y+=.06*sin(a.ct*PI)
		"sleep":tilt+=13
		"look":tilt+=sin(a.ct*3)*6
	st*=a.body.scale
	var gone=float(a.mat.get_shader_parameter("gone")) if a.mat.get_shader_parameter("gone")!=null else 0.0
	var fl=a.mat.get_shader_parameter("flash")
	c.put("flash",float(fl) if fl!=null else 0.0)
	c.stretch=st
	# clips begin and end in the middle of a sway: ease into them instead of snapping
	var ease_=1.0-exp(-dt*26.0)
	lift=lerpf(float(c.get_meta("lift",lift)),lift,ease_) if a.clip!="" or absf(float(c.get_meta("lift",lift))-lift)<60 else lift
	c.set_meta("lift",lift)
	c.roll=lerpf(c.roll,tilt,ease_)
	c.pitch=lerpf(-89.5,lean,up*(1.0-soft(gone*1.15)))
	c.position=p+Vector3(0,lift*unit_+(.02 if gone>0 else 0.0),0)
	c.put("fade",1.0 if gone>0 and gone<.92 else a.modulate.a if gone==0 else 0.0)
	c.fold()
## Dudido: two wing beats, a look round, two wing beats.
func bird(c,at:Vector3,unit_:float,side:float,lean:float):
	c.size=c.tex.get_size()*unit_
	c.position=at
	c.pitch=lean
	c.yaw=move_toward(c.yaw,0.0 if side>0 else 180.0,9.0)
	var beat=sin(t*11.0)*(.5+.5*sin(t*1.7))
	c.stretch=Vector2(1.0-.16*maxf(0,beat),1.0+.07*beat)
	c.roll=sin(t*2.1)*7.0
	c.fold()
## A sister who stands somewhere on the map, waiting to be found.
func sister(c,a):
	c.face(K.pic("res://art/world/idle%d.png"%int(a.get_meta("sister"))))
	var talking_=a.clip in ["talk","happy"]
	c.put("region",Vector4((int(t*5.0)%8)/8.0,0,1.0/8.0,1.0/8.0))
	c.put("foot",.0934)
	c.size=Vector2(160,200)*g.world.HERO*U*GIRL
	c.pitch=lerpf(-89,LEAN,rise(c))
	c.roll=sin(t*7.0)*3.0 if talking_ else 0.0
	c.position=at3(a.position)
	c.put("tint",dark_at(a.position).lerp(Color.WHITE,.30))
	c.fold()
## A friend in the lead: one painted card and a walking sheet.
func friend(c,d):
	var q=d.card()
	c.face(q.tex)
	c.put("region",Vector4(q.cell.position.x,q.cell.position.y,q.cell.size.x,q.cell.size.y))
	c.put("foot",q.foot)
	c.size=Vector2.ONE*q.size*d.scale.x*U*GIRL
	c.yaw=180.0 if q.flip else 0.0
	c.roll=q.tilt
	c.stretch=q.st
	c.pitch=lerpf(-89,LEAN,rise(c)) if t-born<3 else LEAN
	c.position=at3(d.position,q.lift*1.1)
	c.put("tint",dark_at(d.position).lerp(Color.WHITE,.30)*Color(d.light.r,d.light.g,d.light.b))
	c.put("fade",d.light.a)
	c.fold()
## The leading sister, from her drawn frames. She turns round like the page of a book.
func girl(c,d,dt):
	if d.hero>2:
		friend(c,d)
		return
	if d.sketch==null:return
	var q=d.sketch.state()
	c.face(q.tex)
	var row=q.row
	var want=0.0
	if row>4:
		row=8-row
		want=180.0
	c.yaw=move_toward(c.yaw,want,dt*820)
	var cols=8.0 if q.name=="idle" else 12.0
	c.put("region",Vector4(q.col/cols,row/8.0,1.0/cols,1.0/8.0))
	c.put("foot",.0934)
	c.size=Vector2(160,200)*d.scale.x*U*GIRL
	var wob=0.0
	var hop=0.0
	# the step grows out of standing still and fades back into it, and walking grows into running
	var going=move_toward(float(c.get_meta("going",0.0)),1.0 if q.name in ["walk","run"] else 0.0,dt*7.5)
	var haste=lerpf(float(c.get_meta("haste",0.0)),1.0 if q.name=="run" else 0.0,1.0-exp(-dt*9.0))
	c.set_meta("going",going)
	c.set_meta("haste",haste)
	if going>0:
		if q.name in ["walk","run"]:c.set_meta("beat",d.t/8.0*TAU)
		var s=float(c.get_meta("beat",0.0))
		wob=sin(s*2.0)*lerpf(2.3,3.5,haste)*going
		hop=(.5-.5*cos(s*2.0))*lerpf(4.0,9.0,haste)*going
	c.roll=lerpf(c.roll,wob+q.tilt,1.0-exp(-dt*24.0))
	c.stretch=Vector2(2.0-q.tall,q.tall)
	c.pitch=lerpf(-89,LEAN,rise(c)) if t-born<3 else LEAN
	c.position=at3(d.position+q.lunge,q.lift*1.1+hop)
	c.put("tint",dark_at(d.position).lerp(Color.WHITE,.30)*Color(d.light.r,d.light.g,d.light.b))
	c.put("fade",d.light.a)
	c.fold()
## A paper door that swings on its fold, and the arrow that says it can be entered.
func door(n):
	var c=cut(field,K.pic("res://art/paper/arrow_gold.png"),Vector2(.62,.62),.5)
	var hinge=Node3D.new()
	field.add_child(hinge)
	c.tree_exiting.connect(hinge.queue_free)
	c.set_meta("leaf",hinge)
	if n.frame.size.x>0:
		var r=Rect2(n.frame.position*U,n.frame.size*U)
		hinge.position=at3(n.position+Vector2(0,-6))
		hinge.rotation_degrees.x=LEAN*.8
		var hole=block(hinge,Vector3(r.get_center().x,-r.get_center().y,.03),Vector3(r.size.x,r.size.y,.004),Color("#ffd98a"))
		hole.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		var turn=Node3D.new()
		turn.position=Vector3(r.position.x,-r.get_center().y,.045)
		hinge.add_child(turn)
		block(turn,Vector3(r.size.x*.5,0,0),Vector3(r.size.x,r.size.y,.02),Color("#8a5636"))
		block(turn,Vector3(r.size.x*.5,0,-.004),Vector3(r.size.x+.05,r.size.y+.05,.012),Color("#fff6e4"))
		c.set_meta("turn",turn)
	return c
func door_move(c,n):
	var d=g.world.here().distance_to(n.position)
	var near=clampf(1.0-(d-120)/300.0,0,1)
	var hinge=c.get_meta("leaf")
	hinge.visible=n.open>0
	if c.has_meta("turn"):c.get_meta("turn").rotation_degrees.y=-105*spring(n.open*1.2) if n.hold<=0 else -105*maxf(0,1-n.hold/.8)
	c.visible=near>.02 and n.open<=0 and d>66
	var high=-n.frame.position.y+38 if n.frame.size.x>0 else 128.0
	c.position=at3(n.position+Vector2(n.frame.get_center().x if n.frame.size.x>0 else 0.0,14),high+sin(t*3.4)*7)
	c.roll=90
	c.pitch=LEAN
	c.yaw=sin(t*1.7)*24
	c.stretch=Vector2.ONE*soft(near*1.6)
	c.fold()
func fireflies():
	var w=g.world
	var want=[]
	if w.lanterns and w.lanterns.active:
		for i in w.lanterns.positions.size():
			if str(i) not in g.S.lights:want.append(w.lanterns.positions[i])
	var have=pools.get("fly",[])
	have=have.filter(func(c):return is_instance_valid(c) and not c.is_queued_for_deletion())
	while have.size()<want.size():have.append(cut(field,K.pic("res://art/paper/star_pale.png"),Vector2(.4,.4),.5))
	for i in have.size():
		have[i].visible=i<want.size()
		if i<want.size():
			have[i].position=at3(want[i],62+sin(t*2+i)*12)
			have[i].roll=sin(t+i)*20
			have[i].yaw=sin(t*1.3+i)*40
			have[i].fold()
	pools["fly"]=have
# ------------------------------------------------------------------ live windows
## Some things paint themselves on the flat map. A small window looks only at them and
## hands the picture to a cut-out. `foot` is where their feet stand in the window.
func window_for(n:Node2D,wide:float,foot:float,sharp:=1.5)->Texture2D:
	var i=slots.find(null)
	if i<0:return K.pic("res://art/paper/spark_white.png")
	var v=SubViewport.new()
	v.transparent_bg=true
	v.size=Vector2i(int(wide*sharp),int(wide*sharp))
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(v)
	n.reparent(v,false)               # it goes on living there; only its picture comes back
	slots[i]={"v":v,"n":n,"w":wide,"foot":foot,"s":sharp}
	return v.get_texture()
## Animals of a map stay in their windows until the page is turned; the fighters until the battle ends.
func release_slots(turned:=false):
	for i in slots.size():
		var q=slots[i]
		if q==null:continue
		var over=g.mode!="fight" or not is_instance_valid(g.fight.stage) or duel_token!=g.fight.stage
		if not is_instance_valid(q.n) or (over if q.has("duel") else turned):
			q.v.queue_free()
			slots[i]=null
func aim_slots():
	for i in slots.size():
		var q=slots[i]
		if q==null:continue
		if not is_instance_valid(q.n) or q.n.is_queued_for_deletion():
			q.v.queue_free()
			slots[i]=null
			continue
		# in a battle every frame counts; small animals are redrawn a few times a second, one after another
		var beat=Engine.get_process_frames()
		if q.has("duel") or (g.mode=="field" and beat%(5 if g.thrifty else 2)==i%(5 if g.thrifty else 2) and absf(q.n.position.x-look_at_.x/U)<900 and absf(q.n.position.y-look_at_.z/U)<900) or beat<20:q.v.render_target_update_mode=SubViewport.UPDATE_ONCE
		var p=q.n.get_global_position()
		q.v.canvas_transform=Transform2D(0,Vector2.ONE*q.s,0,Vector2(q.w*.5,q.w*q.foot)*q.s-p*q.s)
func _physics_process(_dt):pass

# ------------------------------------------------------------------ a battle on an open page
func duel3(p:Vector2,high:=0.0)->Vector3:return Vector3((p.x-720)*F,high*F,(p.y-548)*.0125)
func lay(f):
	duel_token=f.stage
	for c in duel.get_children():c.queue_free()
	for b in bits:b.c.queue_free()
	bits.clear()
	duel_cards.clear()
	born=t
	for n in [f,f.stage,f.cast]:veil(n)
	desk=Node3D.new()
	duel.add_child(desk)
	for i in 5:block(desk,Vector3(0,-.04-i*.05,.6),Vector3(17.0+i*.05,.045,9.4+i*.05),Color("#fbf1dc") if i%2==0 else Color("#dccfb2"))
	block(desk,Vector3(0,-.42,.6),Vector3(18.2,.24,10.4),Color("#5c4480"))
	block(duel,Vector3(0,-.62,0),Vector3(90,.1,90),Color("#574273"))
	env.background_color=Color("#775590")
	var art=f.bg.texture
	var line=.48
	var low=MeshInstance3D.new()
	var pm=PlaneMesh.new()
	pm.size=Vector2(16.4,8.6)
	low.mesh=pm
	if ground_code==null:
		ground_code=Shader.new()
		ground_code.code=GROUND
	floor_mat=ShaderMaterial.new()
	floor_mat.shader=ground_code
	var im=art.get_image()
	if im.is_compressed():im.decompress()
	var h=im.get_height()
	var fl=im.get_region(Rect2i(0,int(h*line),im.get_width(),h-int(h*line)))
	fl.generate_mipmaps()
	floor_mat.set_shader_parameter("art",ImageTexture.create_from_image(fl))
	low.material_override=floor_mat
	low.position=Vector3(0,0,.55)
	desk.add_child(low)
	var bk=im.get_region(Rect2i(0,0,im.get_width(),int(h*line)))
	bk.generate_mipmaps()
	var wall=cut(duel,ImageTexture.create_from_image(bk),Vector2(16.4,4.75))
	wall.thick=.06
	wall.position=Vector3(0,0,-3.75)
	wall.set_meta("wall",true)
	back_mat=wall.m
	var rim=cut(duel,K.pic("res://art/ui/white.png"),Vector2(16.75,5.0))
	rim.position=Vector3(0,-.05,-3.84)
	rim.put("tint",Color("#fff9ea"))
	rim.set_meta("wall",true)
	duel_cards.append([wall,null])
	duel_cards.append([rim,null])
	var n=0
	for u in f.units:
		if u.side==0:
			u.node.shade=0.0
			if u.node.gl:u.node.gl.visible=false
			var tex=window_for(u.node,480,.80,1.4)
			for s in slots:if s!=null and s.n==u.node:s["duel"]=true
			var c=cut(duel,tex,Vector2(480,480)*F*1.12*CUT,.20)
			c.put("rim",Vector2(.0105,.0105))
			c.set_meta("d",.45+u.at*.12)
			c.set_meta("b",t)
			duel_cards.append([c,u])
		else:
			var c=cut(duel,u.node.tex,Vector2.ONE)
			c.set_meta("d",.25+n*.12)
			c.set_meta("b",t)
			duel_cards.append([c,u])
			n+=1
	wing=cut(duel,K.pic("res://art/dudu.webp"),Vector2.ONE,.5)
	wing.set_meta("d",.9)
	wing.set_meta("b",t)
## Somebody who joins in the middle of a battle.
func join(u):
	if duel_token!=g.fight.stage or duel_token==null:return
	var c=cut(duel,u.node.tex,Vector2.ONE)
	c.set_meta("d",0.0)
	c.set_meta("b",t)
	duel_cards.append([c,u])
func battle(dt):
	var f=g.fight
	if f.stage==null or not is_instance_valid(f.stage):return
	if duel_token!=f.stage:lay(f)
	var dim=1.0-f.dim.color.a*.62
	var tone=Color(dim,dim*.97,minf(1,dim*1.06))
	for q in duel_cards:
		var c=q[0]
		var u=q[1]
		if u==null:
			c.pitch=lerpf(88,-3,spring((t-born)*1.05))
			c.put("tint",tone if c.m==back_mat else Color("#fff9ea"))
			c.fold()
			continue
		if not is_instance_valid(u.node):
			c.visible=false
			continue
		var n=u.node
		if u.side==1:
			actor(c,n,duel3(n.position)+Vector3(0,.04,0),F*1.06*(CUT if n.kind!="boss" else .92),dt,-6,rise(c))
			c.put("tint",tone.lerp(Color.WHITE,.5))
		else:
			c.visible=n.visible
			c.pitch=lerpf(-89,-6,rise(c))
			c.position=duel3(n.position)+Vector3(0,.085,.05)
			c.roll=rad_to_deg(n.rotation)+sin(t*2.1+u.who)*.8
			c.stretch=Vector2(n.scale.x,n.scale.y)/1.42*Vector2.ONE if false else Vector2.ONE
			c.put("fade",n.modulate.a)
			c.fold()
	if wing!=null and is_instance_valid(wing):bird(wing,duel3(f.bird)+Vector3(0,f.bird_high*F+sin(t*2.6)*.07,.1),F*.27,-1.0 if f.bird_far else 1.0,-4)
	floor_mat.set_shader_parameter("tint",tone)
	var z=f.zoom
	var aim=Vector3(0,1.42,.15).lerp(duel3(f.eye,f.eye.y*0+90),clampf((z-1.0)*1.7,0,.62))
	var fit=maxf(1.0,(1440.0/810.0)/maxf(.6,g.screen.size.x/g.screen.size.y))
	desk.scale.z=1.08+(fit-1)*1.35         # a square screen sees further down: the page reaches there too
	desk.position.z=-3.75*(1-desk.scale.z)
	eye.position=Vector3(0,4.75,12.3).lerp(aim+Vector3(0,2.6,8.2),clampf((z-1.0)*1.5,0,.7))+Vector3(sin(t*83),cos(t*67),0)*f.shake*.006
	aim_eye(aim,rad_to_deg(2*atan(tan(deg_to_rad(18))*minf(fit,3.2))))
## Turns a place in the flat battle into the theatre: over the nearest figure's feet.
func duel_spot(p:Vector2)->Vector3:
	var best=null
	var cost=1e9
	for q in duel_cards:
		if q[1]==null or not is_instance_valid(q[1].node):continue
		var n=q[1].node.position
		var c=absf(p.x-n.x)+(60.0+(p.y-n.y)*3 if p.y>n.y+24 else 0.0)+maxf(0,n.y-p.y-320)*2
		if c<cost:
			cost=c
			best=n
	if best==null or cost>260:return duel3(Vector2(p.x,560),maxf(0,560-p.y))
	return duel3(Vector2(p.x,best.y),maxf(0,best.y-p.y)*1.06*CUT)
func glass(p:Vector2)->Vector2:return g.glass.affine_inverse()*onpage(eye.unproject_position(duel_spot(p)))

# ------------------------------------------------------------------ scraps: every effect in the game
const TONE={"fire":["flame_amber","flame_red","spark_gold"],"light":["star_gold","star_pale","spark_gold"],"ice":["crystal_ice","spark_ice","star_blue"],"shadow":["star_violet","moon_violet","spark_violet"],"rose":["petal_rose","heart_rose","petal_rose"],"nature":["leaf_green","leaf_green","leaf_amber"],"wind":["leaf_sea","spark_white","leaf_sea"]}
static func shapes()->Array:
	var out={}
	for list in [TONE.values(),FOE,ACT.values(),AID.values()]:for a in list:for n in a:if not n in ["puff","burst","hit","swirl","pop","rain"]:out[n]=true
	for n in ["slash_rose","slash_white","slash_violet","shield_green","shield_blue","sun_gold"]:out[n]=true
	return out.keys()
const FOE=[["drop_blue","drop_sea"],["disc_sand","bolt_gold"],["drop_green","leaf_green"],["flame_amber","flame_red"],["bolt_gold","spark_gold"],["drop_blue","drop_sea"],["slash_violet","moon_violet"],["crystal_ice","spark_ice"],["leaf_amber","flame_amber"],["star_violet","note_violet"],["leaf_green","petal_rose"],["star_gold","moon_pale"]]
const ACT={0:["disc_sand","puff"],1:["leaf_green","puff"],3:["disc_white","puff"],4:["disc_sand","puff"],5:["star_gold","burst"],6:["spark_white","burst"],7:["pop_white","hit"],8:["spark_gold","burst"],10:["drop_green","burst"],11:["shield_blue","burst"],12:["disc_white","burst"],13:["star_gold","burst"],14:["star_violet","swirl"],16:["star_blue","swirl"],17:["spark_pale","burst"]}
const AID={0:["heart_rose","swirl"],1:["star_blue","swirl"],2:["shield_blue","pop"],3:["shield_blue","pop"],4:["star_gold","rain"],5:["star_gold","swirl"],11:["heart_rose","swirl"]}
func effect(f,file:String,size:float,fps:float,loops:int):
	if not scraps.visible and g.mode!="fight" and g.mode!="field":return
	if bits.size()>230:return
	var fight=g.mode=="fight"
	var p=duel_spot(f.position) if fight else at3(f.position+Vector2(0,30),30)
	var r=size*(F*.9 if fight else U)*.5
	var pace=clampf(fps/22.0,.6,2.0)
	if file.begins_with("s") and file.count("_")==2:
		var q=file.trim_prefix("s").split("_")
		var row=DB.SKILL[int(q[0])][int(q[1])]
		var tone=TONE[row[8]]
		power(f,p,r,row,tone,int(q[2]),pace,loops,int(q[0]))
		if fight and loops!=0 and g.rank(int(q[0]),int(q[1]))>=3:peak(p,r,str(row[8]),int(q[2]),pace,row[2]=="hit")
		return
	var parts=file.split("_")
	var k=int(parts[1])
	match parts[0]:
		"act":
			var a=ACT.get(k,["spark_pale","burst"])
			style(a[1],a[0],p,r,pace)
		"aid":
			var a=AID.get(k,["star_gold","swirl"])
			style(a[1],a[0],p,r,pace)
		"foe":
			var a=FOE[k%12]
			if loops==0:trail(f,a[0],r*.9)
			else:
				style("hit",a[0],p,r,pace)
				style("burst",a[1],p,r,pace)
		"warn":
			var c=bit("disc_white",r*1.5,Vector3(p.x,.03,p.z),.62/pace)
			c.c.put("tint",Color("#ff8f9c"))
			c.k="ring"
func style(kind:String,shape:String,p:Vector3,r:float,pace:float):
	match kind:
		"puff":
			for i in 4:
				var b=bit(shape,r*.32,p+Vector3(randf_range(-.1,.1),-.1,0),.42/pace)
				b.v=Vector3(randf_range(-.9,.9),randf_range(.5,1.2),randf_range(-.2,.4))
				b.a=-2.6
		"burst":
			for i in 11:
				var a=TAU*i/11+randf()*.4
				var b=bit(shape,clampf(r*.30,.2,.62),p,randf_range(.65,1.1)/pace)
				b.v=Vector3(cos(a),sin(a)*.8+.5,randf_range(-.3,.6))*r*randf_range(1.4,2.5)
				b.a=-r*3.4
				b.s=randf_range(-420,420)
		"swirl":
			for i in 13:
				var b=bit(shape,clampf(r*.27,.2,.5),p,1.1/pace)
				b.k="swirl"
				b.v=Vector3(i*TAU/13*2.0,r*.72,r*1.3)
				b.d=i*.03
				b.s=160
		"pop":
			var b=bit(shape,r*1.25,p+Vector3(0,0,.25),.85/pace)
			b.k="pop"
		"hit":
			var b=bit(shape,r*1.15,p+Vector3(0,0,.3),.34/pace)
			b.k="pop"
			b.s=70
		"slash":
			var b=bit(shape,r*1.75,p+Vector3(0,0,.35),.30/pace)
			b.k="slash"
			b.z=randf()*360
			b.s=300
		"rain":
			for i in 16:
				var b=bit(shape,randf_range(.46,.82),Vector3(p.x+randf_range(-1,1)*clampf(r*.75,1.6,2.9),p.y,randf_range(-1.0,1.6)),1.25/pace)
				b.k="rain"
				b.d=i*.05
				b.v=Vector3(randf()*TAU,randf_range(.3,1.7),0)
				b.string=true
func power(f,p:Vector3,r:float,row,tone:Array,phase:int,pace:float,loops:int,who:int):
	var stage=str(row[7])
	var grand=stage.begins_with("grand")
	if phase==0:                                  # the gathering at her feet
		for i in (18 if grand else 9):
			var b=bit(tone[i%3],.30 if not grand else .40,Vector3(p.x,.1,p.z),.95/pace)
			b.k="swirl"
			b.v=Vector3(i*TAU/9,.9,2.1)
			b.d=i*.028
			b.s=180
		return
	if loops==0:
		trail(f,["star_gold" if row[8]=="light" else tone[0],"dagger_rose","arrow_gold" if row[8]=="light" else "arrow_green" if row[8]=="nature" else "arrow_sea"][DB.STYLE[who]] if who<4 else "note_violet" if who==6 else tone[0],.62 if who else .55,tone[1])
		return
	if phase==2:
		style("burst",tone[1],p,minf(r,1.3),pace)
		return
	match stage.trim_prefix("grand"):
		"shot":
			style("hit",tone[0],p,r*.8,pace)
			style("burst",tone[1],p,r,pace)
			if grand:style("rain",tone[0],p,r,pace)
		"beam":
			var b=bit("strip_"+{"fire":"gold","light":"gold","ice":"blue","shadow":"violet","rose":"rose","nature":"green","wind":"blue"}[row[8]],r*2.0,p+Vector3(0,0,.2),.55/pace)
			b.k="beam"
			style("burst",tone[0],p+Vector3(-r*.8,0,.2),1.1,pace)
		"dash":
			style("slash","slash_"+("violet" if row[8]=="shadow" else "rose"),p,r,pace)
			style("burst",tone[0],p,r*.9,pace)
			if grand:
				for i in 2:style("slash","slash_white",p+Vector3(randf_range(-.8,.8),randf_range(-.4,.4),.1),r*.8,pace)
		"spin":
			for i in 3:style("slash","slash_"+["rose","white","violet"][i],p+Vector3((i-1)*r*.55,0,.1*i),r*.62,pace)
			for i in 12:
				var b=bit(tone[0],.26,p,1.1/pace)
				b.k="swirl"
				b.v=Vector3(i*TAU/12,r*.8,1.2)
				b.s=300
		"at":
			style("pop",{"fire":"flame_red","light":"sun_gold","ice":"crystal_ice","shadow":"moon_violet","rose":"heart_rose","nature":"leaf_green","wind":"leaf_sea"}[row[8]],p,r*.9,pace)
			style("swirl",tone[1],p,r*.8,pace)
		"rain":style("rain",tone[0],p,r,pace)
		"burst":
			style("pop",{"fire":"flame_amber","light":"sun_gold","ice":"star_blue","shadow":"star_violet","rose":"heart_rose","nature":"sun_gold","wind":"star_blue"}[row[8]],p,r*.55,pace)
			style("burst",tone[0],p,r*.9,pace)
			style("rain" if grand else "burst",tone[1],p,r,pace)
		"dome":
			style("pop","shield_green" if row[8]=="nature" else "shield_blue",p,r*.75,pace)
			style("swirl",tone[0],p,r*.7,pace)
		_:
			style("swirl",tone[0],p,minf(r,1.4),pace)
			if grand:style("rain",tone[0],p,r,pace)
## A power that was practiced to its last rank does not look like the others: a rug of light under her feet while it
## gathers, and where it lands each element ends in its own way.
const PEAK={"fire":["flame_red","flame_amber","spark_gold"],"light":["sun_gold","star_gold","star_pale"],"ice":["crystal_ice","star_blue","spark_ice"],"shadow":["moon_violet","star_violet","spark_violet"],"rose":["heart_rose","petal_rose","spark_gold"],"nature":["leaf_green","leaf_amber","sun_gold"],"wind":["star_blue","leaf_sea","spark_white"]}
var peaked=-9.0
func peak(p:Vector3,r:float,el:String,phase:int,pace:float,hit:bool):
	var q=PEAK[el]
	if phase==0:
		var rug=bit(q[0],2.7,Vector3(p.x,.035,p.z),1.15/pace)
		rug.k="rug"
		rug.s=130
		for i in 14:
			var b=bit(q[1+i%2],.34,Vector3(p.x,.1,p.z),1.25/pace)
			b.k="swirl"
			b.v=Vector3(i*TAU/14,1.35,3.0)
			b.d=i*.03
			b.s=260
		return
	if hit!=(phase==2) or t-peaked<.5:return          # where it lands, once
	peaked=t
	r=clampf(r*1.5,1.3,2.0)
	var big=bit(q[0],r*1.05,p+Vector3(0,.1,-.35),1.05/pace)
	big.k="pop"
	big.s=26
	match el:
		"fire","nature":                      # pillars that climb out of the page
			for i in 15:
				var b=bit(q[i%3],randf_range(.4,.72),Vector3(p.x+(i%5-2)*r*.34,.05,p.z+randf_range(-.3,.6)),1.0/pace)
				b.v=Vector3(randf_range(-.15,.15),randf_range(3.4,6.4),0)
				b.a=-4.2
				b.d=(i%5)*.06
				b.s=randf_range(-120,120)
		"light","wind":                       # two rings that open one inside the other
			for ring in 2:
				for i in 16:
					var a=TAU*i/16
					var b=bit(q[1+ring],.40-.08*ring,p,.95/pace)
					b.v=Vector3(cos(a),sin(a)*.85,0)*r*(2.3-ring*.8)
					b.a=0.0
					b.d=ring*.14
					b.s=300
		"ice","shadow":                       # everything falls inward, and then breaks
			for i in 16:
				var a=TAU*i/16
				var b=bit(q[1+i%2],.42,p+Vector3(cos(a),sin(a),0)*r*1.7,.55/pace)
				b.v=-Vector3(cos(a),sin(a),0)*r*2.9
				b.s=200
			for i in 14:
				var a=TAU*i/14+.2
				var b=bit(q[1+i%2],.36,p,.9/pace)
				b.v=Vector3(cos(a),sin(a)*.8+.4,.2)*r*2.6
				b.a=-r*3.0
				b.d=.5/pace
				b.s=-320
		_:                                    # a slow whirl of petals round the place
			for i in 26:
				var b=bit(q[1 if i%4 else 0],randf_range(.26,.44),p,1.5/pace)
				b.k="swirl"
				b.v=Vector3(i*TAU/13*2.0,r*(.6+.5*(i%3)),r*1.7)
				b.d=i*.018
				b.s=220
## An earthquake on a table of paper: the camera trembles, dust jumps from the ground and scraps come down from above.
func quake(power:float):
	tremor=maxf(tremor,power)
	if g.mode!="field" or g.world.m.is_empty():return
	var mid=at3(g.world.here())
	for i in int((8 if g.thrifty or g.conf.reduce else 22)*power):
		var a=TAU*i/22.0+randf()*.3
		var far=randf_range(1.0,4.6)
		var b=bit(["disc_sand","disc_white"][i%2],randf_range(.12,.3),mid+Vector3(cos(a)*far,.05,sin(a)*far*.8),randf_range(.6,1.0))
		b.v=Vector3(cos(a)*.4,randf_range(1.2,2.6),0)
		b.a=-6.0
		b.d=randf()*.35
	for i in int((5 if g.thrifty or g.conf.reduce else 16)*power):
		var b=bit(["leaf_amber","leaf_green","petal_rose","petal_violet"][i%4],randf_range(.16,.26),mid+Vector3(randf_range(-4.5,4.5),randf_range(4.0,6.5),randf_range(-3,2.5)),randf_range(2.0,3.0))
		b.v=Vector3(randf_range(-.3,.3),randf_range(-2.4,-1.5),0)
		b.d=randf()*.8
func bit(shape:String,size:float,p:Vector3,life:float)->Dictionary:
	var c=cut(scraps,K.pic("res://art/paper/%s.png"%shape),Vector2(size,size),.5)
	c.thick=.012
	c.visible=false
	var b={"c":c,"p":p,"v":Vector3.ZERO,"a":0.0,"k":"fly","t":0.0,"life":life,"d":0.0,"s":0.0,"z":randf()*360.0 if shape.get_slice("_",0) in ["star","petal","leaf","spark"] else 0.0,"f":null}
	bits.append(b)
	return b
## Something thrown: it rides on the flat effect and drops little scraps behind.
func trail(f,shape:String,size:float,crumbs:=""):
	var b=bit(shape,size,Vector3.ZERO,9.0)
	b.f=f
	b.k="ride"
	b.z=0.0
	b["crumb"]=crumbs
	if f.flip==false and shape.get_slice("_",0) in ["arrow","dagger"]:b.c.yaw=180
func thread(b):
	if b.has("line"):return b.line
	var l=block(scraps,b.p,Vector3(.012,8,.012),Color("#fff6d8"))
	l.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b["line"]=l
	b.c.tree_exiting.connect(l.queue_free)
	return l
func loose(dt):
	aim_slots()
	for i in range(bits.size()-1,-1,-1):
		var b=bits[i]
		var c=b.c
		if b.d>0:
			b.d-=dt
			continue
		b.t+=dt
		var q=b.t/b.life
		if q>=1 or (b.k=="ride" and (not is_instance_valid(b.f) or b.f.is_queued_for_deletion())):
			c.queue_free()
			bits.remove_at(i)
			continue
		c.visible=true
		c.pitch=0
		var z=b.z+b.s*b.t
		match b.k:
			"fly":
				c.position=b.p+b.v*b.t+Vector3(0,b.a*b.t*b.t*.5,0)
				if c.position.y<.05:c.position.y=.05
				c.stretch=Vector2.ONE*(1.0-soft((q-.7)/.3))
				c.yaw=sin(b.t*7+b.z)*50
			"swirl":
				var a=b.v.x+b.t*4.2
				c.position=b.p+Vector3(cos(a)*b.v.y,-b.v.z*.35+b.v.z*q*1.25,sin(a)*b.v.y*.6+.1)
				c.position.y=maxf(.08,c.position.y)
				c.stretch=Vector2.ONE*minf(spring(b.t*3),1.0-soft((q-.75)/.25)+.001)
				c.yaw=rad_to_deg(a)
			"pop":
				c.position=b.p
				c.stretch=Vector2.ONE*maxf(.02,spring(b.t*2.6)*(1.0-soft((q-.72)/.28)))
				z=b.z+sin(b.t*6)*8+b.s*b.t
			"slash":
				c.position=b.p
				c.stretch=Vector2.ONE*(.7+.5*soft(q*2))*(1.0-soft((q-.75)/.25)+.001)
			"beam":
				c.position=b.p
				z=0
				c.stretch=Vector2(soft(q*4),1.25*(1.0-soft((q-.6)/.4))+.01)
			"rug":
				c.position=b.p
				c.pitch=-90
				c.stretch=Vector2.ONE*maxf(.02,spring(b.t*2.0)*(1.0-soft((q-.75)/.25)))
			"ring":
				c.position=b.p
				c.pitch=-90
				c.stretch=Vector2.ONE*(.5+.5*soft(q*1.5))
				c.put("fade",.62*(1.0-q*.3))
			"rain":
				var y=lerpf(7.0,b.v.y,1.0-pow(1.0-clampf(b.t/.36,0,1),3))
				if q>.7:y=lerpf(y,8.0,soft((q-.7)/.3))
				c.position=Vector3(b.p.x+sin(b.t*6+b.v.x)*.13,y,b.p.z)
				z=sin(b.t*5+b.v.x)*16
				thread(b).position=c.position+Vector3(0,4+c.size.y*.42,0)
			"ride":
				var at=duel_spot(b.f.position) if g.mode=="fight" else at3(b.f.position+Vector2(0,50),50)
				c.position=at+Vector3(0,0,.2)
				if c.tex==K.pic("res://art/paper/star_gold.png"):z=b.t*500
				if b.get("crumb","")!="" and int(b.t*40)%2==0 and bits.size()<200:
					var k=bit(b.crumb,.17,c.position,.5)
					k.v=Vector3(randf_range(-.2,.2),randf_range(-.4,.4),0)
		c.roll=z
		c.fold()
