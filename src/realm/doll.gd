extends Node2D
## One sister, dressed piece by piece. The origin is the floor between her feet.
const K=preload("res://src/realm/kit.gd")
const ORDER=["cape","pants","boots","tunic","weapon","gloves","head","crown"]
const PIECE={"crown":0,"tunic":1,"cape":1,"pants":2,"gloves":3,"boots":4,"weapon":5}
enum {IDLE,WALK,RUN,ATTACK,JUMP}
static var atlas={}
var who=0
var wear=[0,0,0,0,0,0]
var anim=IDLE
var dir=0
var t=0.0                  # in frames
var rate=7.0               # frames a second when playing by itself
var loop=true
var moving=false           # when true the world advances the frames by distance, so feet never slide
var air=0.0
var light=Color.WHITE
var aura=true
var shade=1.0
var sheets=[]
var blob
static func sheet(who_:int,set_:int,piece:String)->Array:
	var key="%d/%s"%[who_,piece] if piece=="head" else "%d/%d_%s"%[who_,set_,piece]
	if not atlas.has(key):
		var text=FileAccess.get_file_as_string("res://art/realm/hero/"+key+".json")
		atlas[key]=[load("res://art/realm/hero/"+key+".webp"),PackedInt32Array(JSON.parse_string(text))]
	return atlas[key]
static func tidy(keep:Array):
	for k in atlas.keys():if not k in keep:atlas.erase(k)
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	blob=K.pic("res://art/ui/fx_glow.png")
func dress(w:int,eq:Array):
	who=w
	wear=eq.duplicate()
	sheets=[]
	for p in ORDER:sheets.append(sheet(w,wear[PIECE[p]] if p!="head" else 0,p))
	queue_redraw()
func keys()->Array:
	var out=["%d/head"%who]
	for p in ORDER:if p!="head":out.append("%d/%d_%s"%[who,wear[PIECE[p]],p])
	return out
func play(a:int,again:=true,r:=0.0):
	if anim==a and loop and again:return
	anim=a
	loop=again
	t=0.0
	rate=r if r>0 else [6.5,10.0,13.0,12.0,12.0][a]
	queue_redraw()
func frame()->int:return int(t)%8 if loop else mini(7,int(t))
func _process(dt):
	if not moving:t+=dt*rate
	queue_redraw()
func _draw():
	if sheets.is_empty():return
	var s=1.0-clampf(air/260.0,0,.55)
	draw_texture_rect(blob,Rect2(-56*s,-19*s+3,112*s,38*s),false,Color(.07,.04,.18,.62*shade*s))
	var f=frame()
	var i=(anim*64+dir*8+f)*6
	if aura and anim!=IDLE:over_lay(0,f)
	for sh in sheets:
		var r=sh[1]
		if r[i+2]==0:continue
		draw_texture_rect_region(sh[0],Rect2(r[i+4]-88,r[i+5]-186-air,r[i+2],r[i+3]),Rect2(r[i],r[i+1],r[i+2],r[i+3]),light)
	if aura and anim!=IDLE:over_lay(1,f)
func over_lay(front:int,f:int):
	if anim in [WALK,RUN]:return
	var tex=K.pic("fx/m%d_%d_%d.webp"%[who,anim,front])
	if tex:draw_texture_rect_region(tex,Rect2(-88,-186-air,176,208),Rect2(f*176,dir*208,176,208),Color(1,1,1,light.a))
## Nearest of the eight drawn directions: S,SE,E,NE,N,NW,W,SW.
static func facing(v:Vector2)->int:return posmod(int(roundf((PI*.5-v.angle())/(PI*.25))),8)
static func toward(from:int,to:int)->int:
	var d=posmod(to-from+4,8)-4
	return posmod(from+signi(d),8)
