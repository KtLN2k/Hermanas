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

## Draws one layer of the title's light; `cover.paint` does the work.
class Layer extends Node2D:
	var cover
	var front:=false
	func _draw():cover.paint(self,front)

var desk:ColorRect           # the table, seen round the picture on a long or a square screen
var sheets=[]
var back:Sprite2D
var glow_layer:Layer
var petal_layer:Layer
var t=0.0
var cheer_at=-99.0
var zoom=1.0

func _ready():
	layer=1
	desk=ColorRect.new()
	desk.color=Color("#775590")
	add_child(desk)
	for c in [Color(.1,.04,.14,.3),Color("#fff6e2")]:       # the shadow of the page, and its cream margin
		var r=ColorRect.new()
		r.color=c
		add_child(r)
		sheets.append(r)
	back=Sprite2D.new()
	back.texture=picture()
	back.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	back.position=Vector2(720,405)
	add_child(back)
	glow_layer=Layer.new()
	glow_layer.cover=self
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
	back.position=Vector2(720+sin(t*.11)*5,405)
	var box:Rect2=get_parent().screen
	desk.position=box.position-Vector2(40,40)
	desk.size=box.size+Vector2(80,80)
	var size=back.texture.get_size()*back.scale
	for k in 2:
		sheets[k].size=size+Vector2(28,28)
		sheets[k].position=back.position-size*.5-Vector2(14,14)+(Vector2(5,9) if k==0 else Vector2.ZERO)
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
	# little paper stars open and close on the constellation
	for i in STARS.size():
		var beat=pow(maxf(0,sin(t*1.3+i*1.9)),3)
		star(n,pin(STARS[i]),(7+9*beat)*s,Color("#ffe08a"),t*.15)
	# the book lets them out one after another, and Avia's own star answers
	for i in 9:
		var q=fposmod(t*(.13+cheer*.2)+i/9.0,1.0)
		var p=BOOK+Vector2(sin(q*8+i)*52*(1-q*.3),-30-q*270)
		star(n,pin(p),(5+9*sin(q*PI))*s*(1+cheer*.4),[Color("#ffd65c"),Color("#ffb3c9"),Color("#a9dcf2")][i%3],t*.6+i)
	star(n,pin(WISH),(17+2*sin(t*2.1)+cheer*8)*s,Color("#ffd65c"),sin(t*1.2)*.12)
	# now and then one falls across the sky, with a tail of tissue paper
	var shot=fposmod(t-2.0,11.0)
	if shot<.9:
		var a=pin(Vector2(700+shot*560,40+shot*170))
		for k in 3:n.draw_line(a,a-Vector2(150-k*34,46-k*4+k*7)*s,[Color("#ffb3c9"),Color("#ffe08a"),Color("#a9dcf2")][k],3.0*s,true)
		star(n,a,17*s,Color("#ffd65c"),t*3)

func star(n:Node2D,p:Vector2,r:float,col:Color,turn:=0.0):
	for k in 3:
		var q=PackedVector2Array()
		for i in 10:q.append(p+(Vector2(1,3) if k==0 else Vector2.ZERO)+Vector2.from_angle(-PI*.5+i*PI/5+turn)*(r if i%2==0 else r*.5)*(1.34 if k<2 else 1.0))
		n.draw_colored_polygon(q,[Color(.1,.04,.14,.3),Color("#fff9ea"),col][k])

## The sisters' light answers the player's first press.
func cheer():
	cheer_at=t
