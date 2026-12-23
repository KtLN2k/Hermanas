extends RefCounted
## Shared pictures and shaders. Every texture is loaded once.
const A="res://art/realm/"
static var held={}
static var waiting=false          # some pictures are still on their way (shelf.gd)
static var blank:Texture2D
static var asked={}               # what was wanted before it came
static func pic(path:String)->Texture2D:
	if not path.begins_with("res://"):path=A+path
	if not held.has(path):
		var here=ResourceLoader.exists(path)
		if not here and waiting:          # an empty scrap for now; the picture is asked for again next time
			if blank==null:blank=ImageTexture.create_from_image(Image.create(8,8,false,Image.FORMAT_RGBA8))
			asked[path]=true
			return blank
		held[path]=load(path) if here else null
	return held[path]
static func forget(prefix:String):
	for k in held.keys():
		if k.begins_with(A+prefix):held.erase(k)
## Living pictures: breathing, leaning in the wind, a white flash and a soft vanishing.
const ALIVE="shader_type canvas_item;
uniform float breathe=0.0; uniform float sway=0.0; uniform float flash=0.0; uniform float gone=0.0; uniform float lean=0.0; uniform float seed=0.0; uniform float pace=2.2; uniform vec4 glow:source_color=vec4(1.0,0.85,0.5,1.0); uniform float cold=0.0;
void vertex(){float b=sin(TIME*pace+seed)*breathe;VERTEX.x*=1.0-b*0.55;VERTEX.y*=1.0+b;VERTEX.x+=-VERTEX.y*(sway*(sin(TIME*1.1+seed)+0.4*sin(TIME*2.7+seed*1.7))+lean);}
float h(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){vec4 c=COLOR;c.rgb=mix(c.rgb,vec3(1.0),flash);c.rgb=mix(c.rgb,c.rgb*vec3(0.62,0.86,1.25)+vec3(0.05,0.1,0.18),cold);
if(gone>0.0){float q=n(UV*22.0)*0.6+UV.y*0.4;float e=gone*1.25-q;c.rgb=mix(c.rgb,glow.rgb*1.5,smoothstep(-0.16,0.0,e));c.a*=1.0-smoothstep(0.0,0.03,e);}COLOR=c;}"
static var alive_code:Shader
static func alive(d:={})->ShaderMaterial:
	if alive_code==null:
		alive_code=Shader.new()
		alive_code.code=ALIVE
	var m=ShaderMaterial.new()
	m.shader=alive_code
	for k in d:m.set_shader_parameter(k,d[k])
	return m
static func shader(code:String,d:={})->ShaderMaterial:
	var s=Shader.new()
	s.code=code
	var m=ShaderMaterial.new()
	m.shader=s
	for k in d:m.set_shader_parameter(k,d[k])
	return m
static var add:CanvasItemMaterial
static func glow()->CanvasItemMaterial:
	if add==null:
		add=CanvasItemMaterial.new()
		add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	return add
