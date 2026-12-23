extends CanvasLayer
## The opening picture: the three sisters on the old bridge under the
## constellation, brought to life with light that breathes in the painting.
## Every effect is pinned to a point of the painting (`PIC` pixels), so it stays
## on the book, the star and the sky at any screen size.
const K=preload("res://src/realm/kit.gd")
const ART="res://art/ui/scene_title.webp"
## stars of the constellation over the sisters, in painting pixels
const STARS=[Vector2(1040,62),Vector2(1185,45),Vector2(1121,80),Vector2(1142,130),Vector2(1008,107),Vector2(1230,20),Vector2(1290,96),Vector2(430,205)]
const BOOK=Vector2(888,372)          # Abigail's open book
const WISH=Vector2(1369,496)         # the little star in Avia's hands
const SUN=Vector2(1515,418)

## Draws one layer of the title's light; `cover.paint` does the work.
class Layer extends Node2D:
	var cover
	var front:=false
	func _draw():cover.paint(self,front)

var far:Sprite2D             # the same painting, out of focus, behind the edges of a long or a square screen
var back:Sprite2D
var soft:ShaderMaterial
var glow_layer:Layer
var petal_layer:Layer
var t=0.0
var cheer_at=-99.0
var zoom=1.0

func _ready():
	layer=1
	far=Sprite2D.new()
	var im=K.pic(ART).get_image()
	if im.is_compressed():im.decompress()
	im.convert(Image.FORMAT_RGB8)
	im.resize(40,23,Image.INTERPOLATE_LANCZOS)
	im.resize(480,270,Image.INTERPOLATE_CUBIC)
	far.texture=ImageTexture.create_from_image(im)
	far.modulate=Color(.82,.82,.82)
	far.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	far.position=Vector2(720,405)
	add_child(far)
	back=Sprite2D.new()
	soft=ShaderMaterial.new()
	soft.shader=Shader.new()
	soft.shader.code="shader_type canvas_item;\nuniform vec2 fade=vec2(0.0);\nvoid fragment(){vec4 c=texture(TEXTURE,UV);vec2 d=min(UV,1.0-UV);vec2 k=mix(vec2(1.0),smoothstep(vec2(0.0),max(fade,vec2(.0001)),d),step(vec2(.0005),fade));COLOR=vec4(c.rgb,c.a*k.x*k.y);}"
	back.material=soft
	back.texture=picture()
	back.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	back.position=Vector2(720,405)
	add_child(back)
	glow_layer=Layer.new()
	glow_layer.cover=self
	glow_layer.material=K.glow()
	add_child(glow_layer)
	petal_layer=Layer.new()
	petal_layer.cover=self
	petal_layer.front=true
	add_child(petal_layer)

## The painting carries the name of the game under its logo, once in each language.
func picture()->Texture2D:return K.pic("res://art/ui/scene_title_en.webp" if get_parent().conf.lang=="en" and ResourceLoader.exists("res://art/ui/scene_title_en.webp") else ART)
func words():if back:back.texture=picture()
## Screen position of a point of the painting.
func pin(p:Vector2)->Vector2:
	return back.position+(p-back.texture.get_size()*.5)*back.scale.x

func _process(dt):
	if not visible:return
	if get_parent().conf.reduce:dt=0.0
	t+=dt
	var fill=get_parent().screen.size/back.texture.get_size()
	# a slow push in over the first seconds, then a breath that never stops
	var arrive=1.0-pow(1.0-clampf(t/9.0,0,1),3)
	zoom=lerpf(1.07,1.0,arrive)*(1+.006*sin(t*.21))
	var cover=maxf(fill.x,fill.y)
	var whole=minf(cover,minf(fill.x,fill.y)*1.0)
	back.scale=Vector2.ONE*whole*1.01*zoom
	far.scale=back.texture.get_size()/far.texture.get_size()*cover*1.04
	soft.set_shader_parameter("fade",Vector2(.09 if fill.x>whole*1.02 else 0.0,.11 if fill.y>whole*1.02 else 0.0))
	back.position=Vector2(720+sin(t*.11)*5,405)
	glow_layer.queue_redraw()
	petal_layer.queue_redraw()

func sprite(n:Node2D,tex:String,p:Vector2,size:Vector2,c:Color,turn:=0.0):
	var img=K.pic(tex)
	if img==null:return
	n.draw_set_transform(p,turn,Vector2.ONE)
	n.draw_texture_rect(img,Rect2(-size*.5,size),false,c)
	n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func paint(n:Node2D,front:bool):
	var s=back.scale.x/.8612          # 1.0 when the painting is 1440 wide
	var cheer=clampf(1.0-(t-cheer_at)/1.6,0,1)
	if front:
		for i in 22:                    # petals drifting across the bridge
			var x=fposmod(i*213.7-t*(16+i%5*7),1540)-50
			var y=fposmod(i*131.3+t*(13+i%4*6),900)-45
			var size=(9+i%8)*1.4
			sprite(n,"res://art/petal.png",Vector2(x,y+sin(t+i)*14),Vector2(size,size),Color(1,1,1,.7),t*.8+i)
		return
	# the constellation twinkles, one star at a time
	for i in STARS.size():
		var beat=pow(maxf(0,sin(t*1.3+i*1.9)),3)
		var size=(50+64*beat)*s
		sprite(n,"res://art/ui/fx_spark.png",pin(STARS[i]),Vector2(size,size),Color(1,.9,.62,.3+.6*beat),t*.15)
	# the open book glows and breathes light
	var book=(250+30*sin(t*1.7))*s*(1+cheer*.5)
	sprite(n,"res://art/ui/fx_glow.png",pin(BOOK),Vector2(book,book),Color(1,.78,.34,.28+.1*sin(t*1.7)+cheer*.4))
	# Avia's little star and the setting sun
	var wish=(190+26*sin(t*2.1))*s*(1+cheer*.6)
	sprite(n,"res://art/ui/fx_glow.png",pin(WISH),Vector2(wish,wish),Color(1,.82,.36,.5+cheer*.4))
	sprite(n,"res://art/ui/fx_glow.png",pin(SUN),Vector2(420,420)*s,Color(1,.62,.28,.2+.06*sin(t*.7)))
	# sparks rising out of the book in a soft spiral
	for i in 12:
		var q=fposmod(t*(.16+cheer*.3)+i/12.0,1.0)
		var p=BOOK+Vector2(sin(q*9+i)*46*(1-q*.3),-q*300)
		var size=(22+12*sin(q*PI))*s
		sprite(n,"res://art/ui/fx_spark.png",pin(p),Vector2(size,size),Color(1,.86,.5,sin(q*PI)*.9),t+i)
	# now and then a falling star crosses the sky
	var shot=fposmod(t-2.0,11.0)
	if shot<.9:
		var a=pin(Vector2(700+shot*560,40+shot*170))
		sprite(n,"res://art/ui/fx_arrow.png",a,Vector2(250,30)*s,Color(.8,.9,1,sin(shot/.9*PI)),.31)

## The sisters' light answers the player's first press.
func cheer():
	cheer_at=t
