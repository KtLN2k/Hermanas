extends RefCounted
## Loads a region painted by tools/painter: ground, moving water, depth-sorted scenery and walls.
const DIR="res://art/world/"
const NAMES={0:"room",1:"town",2:"dusk",3:"sea",4:"clock",5:"toys",6:"sky"}
const SWAY="shader_type canvas_item;
uniform float amount=5.0;
void vertex(){float p=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).x*0.013;float k=pow(1.0-UV.y,1.6);VERTEX.x+=(sin(TIME*1.25+p)+0.4*sin(TIME*2.9+p*2.0))*amount*k;}"
const WATER="shader_type canvas_item;
uniform sampler2D pond:filter_linear;
vec2 h(vec2 p){return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);}
void fragment(){float m=texture(pond,UV).a;float a=fract(TIME*0.22),b=fract(TIME*0.22+0.5);vec2 d=vec2(sin(UV.y*190.0+TIME*1.3)*0.0011,0.0062);
vec3 c=mix(texture(TEXTURE,UV-d*a).rgb,texture(TEXTURE,UV-d*b).rgb,abs(a-0.5)*2.0);vec2 w=UV*vec2(2496.0,1560.0);vec2 g=floor(w/9.0);float s=step(0.986,h(g).x)*pow(max(0.0,sin(TIME*1.6+h(g).y*40.0)),8.0)*smoothstep(5.0,0.0,length(fract(w/9.0)*9.0-4.5));
COLOR=vec4(c*1.04+vec3(0.8,0.95,1.0)*s,m);}"
static func exists(area:int)->bool:return NAMES.has(area) and FileAccess.file_exists(DIR+NAMES[area]+".json")
static func load_data(area:int)->Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DIR+NAMES[area]+".json"))
static func shader(code:String)->ShaderMaterial:
	var s=Shader.new()
	s.code=code
	var m=ShaderMaterial.new()
	m.shader=s
	return m
static func raise(data:Dictionary,area:int,ground:Node2D,scenery:Node2D)->Array:
	var made=[]
	var size=Vector2(data.size[0],data.size[1])
	var base=Sprite2D.new()
	base.texture=load(DIR+NAMES[area]+"_ground.webp")
	base.centered=false
	base.scale=size/base.texture.get_size()
	ground.add_child(base)
	if data.water and not data.void:
		var pond=Sprite2D.new()
		pond.texture=base.texture
		pond.centered=false
		pond.scale=base.scale
		pond.material=shader(WATER)
		pond.material.set_shader_parameter("pond",load(DIR+NAMES[area]+"_water.png"))
		ground.add_child(pond)
	var wind=shader(SWAY)
	for p in data.props:
		var d=data.defs[p[0]]
		var node=Node2D.new()
		node.position=Vector2(p[1],p[2])
		var sp=Sprite2D.new()
		sp.texture=load(DIR+data.lib+"_"+p[0]+".png")
		sp.centered=false
		var k=d.w/sp.texture.get_width()
		sp.scale=Vector2(-k if p[3]==1 else k,k)
		sp.position=Vector2(d.ax if p[3]==1 else -d.ax,-d.ay)
		if d.sway>0:sp.material=wind
		node.add_child(sp)
		node.set_meta("cover",Rect2(-d.w*.42,-d.ay+8,d.w*.84,d.ay*.9) if d.h>170 else Rect2())
		if p.size()>4:
			node.z_index=5
			node.set_meta("cover",Rect2())
		scenery.add_child(node)
		made.append(node)
	return made
