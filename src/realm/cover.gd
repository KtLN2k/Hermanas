extends CanvasLayer
## The opening picture: the three sisters under the moon of the lantern forest.
const K=preload("res://src/realm/kit.gd")
const Doll=preload("res://src/realm/doll.gd")
## little things each sister does while the title waits
const HABITS=[["wave","think","look","stretch","wish","fidget0"],["wave","look","stretch","spin","fidget1","back2"],["wave","look","stretch","aimup","fidget2","jump"]]
const LIVE=true
var dolls=[]
var next=[]
var bugs=[]
var cheered=false
const CAST=[[2,2,Vector2(930,672),1.06,7],[1,7,Vector2(506,672),1.06,1],[0,9,Vector2(718,700),1.2,0]]
var back
var t=0.0
var lily
var halo
var girls=[]
func _ready():
	layer=1
	back=Sprite2D.new()
	back.texture=K.pic("arena/lanterns.webp")
	back.position=Vector2(720,405)
	add_child(back)
	for p in [[Vector2(1078,70),520,Color(.75,.82,1),.5],[Vector2(720,520),1000,Color(.5,.62,1),.3],[Vector2(230,300),420,Color(1,.72,.35),.4],[Vector2(1215,300),420,Color(1,.72,.35),.4]]:glow(p[0],p[1],p[2],p[3])
	for c in CAST:
		var s=Sprite2D.new()
		s.texture=K.pic("res://art/ui/fx_glow.png")
		s.position=c[2]+Vector2(0,-4)
		s.scale=Vector2(1.9,.52)*c[3]
		s.modulate=Color(.02,.02,.12,.85)
		add_child(s)
		var d=Sprite2D.new()
		d.texture=K.pic("hd/%d_%d.webp"%[c[0],c[1]])
		d.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		d.hframes=4
		d.vframes=2
		d.frame=c[4]
		d.offset=Vector2(0,-164)
		d.position=c[2]
		d.scale=Vector2.ONE*c[3]
		d.material=K.alive({"breathe":.011,"sway":.0035,"seed":c[0]*2.1,"pace":1.9})
		add_child(d)
		girls.append(d)
		if LIVE:
			d.visible=false
			var l=Doll.new()
			l.scale=Vector2.ONE*c[3]*1.62
			l.dress(c[0],[c[1],c[1],c[1],c[1],c[1],c[1]])
			l.position=c[2]+Vector2(0,6)
			l.dir=[0,1,7][c[0]]
			l.yaw=l.goal()
			add_child(l)
			dolls.append(l)
			next.append(1.2+c[0]*1.7)
	for i in 34:
		var f=glow(Vector2(randf_range(40,1400),randf_range(260,780)),randf_range(16,34),Color(1,.9,.55),0)
		f.set_meta("seed",randf()*20)
		bugs.append(f)
	halo=glow(Vector2.ZERO,330,Color(1,.84,.45),.75)
	lily=Sprite2D.new()
	lily.texture=K.pic("res://art/star.webp")
	lily.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lily.scale=Vector2.ONE*118.0/maxf(1,lily.texture.get_height())
	add_child(lily)
func glow(p:Vector2,size:float,c:Color,a:float)->Sprite2D:
	var s=Sprite2D.new()
	s.texture=K.pic("res://art/ui/fx_glow.png")
	s.position=p
	s.scale=Vector2.ONE*size/128.0
	s.material=K.glow()
	s.modulate=Color(c.r,c.g,c.b,a)
	add_child(s)
	return s
func _process(dt):
	if not visible:return
	t+=dt
	var fill=get_parent().screen.size/back.texture.get_size()
	back.scale=Vector2.ONE*maxf(.95,maxf(fill.x,fill.y)*1.025)*(1+.014*sin(t*.16))
	lily.position=Vector2(1130+sin(t*.7)*34,470+sin(t*1.3)*18)
	lily.rotation=sin(t*.9)*.1
	halo.position=lily.position
	halo.modulate.a=.6+.18*sin(t*2.4)
	for f in bugs:
		var k=float(f.get_meta("seed"))
		f.position+=Vector2(sin(t*.6+k)*14,cos(t*.43+k*1.7)*9-4)*dt
		if f.position.y<240:f.position.y=790
		f.modulate.a=clampf(sin(t*1.1+k*3.0),0,1)*.75
	for i in dolls.size():
		var d=dolls[i]
		next[i]-=dt
		if next[i]<0:
			if d.clip in ["idle",""]:
				next[i]=randf_range(4.0,8.5)
				d.act(HABITS[d.who].pick_random(),.9)
			elif d.clip in ["think","cheer0","cheer1","cheer2","talk"]:
				d.play(Doll.IDLE)
				next[i]=randf_range(2.0,4.0)
func cheer():
	if cheered:return
	cheered=true
	for i in dolls.size():
		var d=dolls[i]
		get_tree().create_timer(i*.12).timeout.connect(func():d.act("cheer%d"%d.who,1.0))
		next[i]=3.5
