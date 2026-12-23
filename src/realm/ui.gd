extends Node2D
## The pen: everything on the glass is drawn fresh each frame; whatever can be pressed registers itself while being drawn.
const DB=preload("res://src/realm/db.gd")
const Doll=preload("res://src/realm/doll.gd")
const K=preload("res://src/realm/kit.gd")
const L=preload("res://src/realm/lang.gd")
const GOLD=Color("#f3cf7e")
const PALE=Color("#f7efd9")
const SOFT=Color("#b9c3e2")
const INK=Color("#54384b")
const CREAM=Color("#fffaed")
const PAGE=Color("#fdf3dc")
const NOTE=Color("#ffe7a3")
const PINK=Color("#ee7f9f")
const COVER=Color("#6b4a86")
const LINE=Color("#ddc7a2")
var night=false            # writing in light ink on dark paper
var font:Font
var latin
var g
var zones=[]
var mouse=Vector2(-99,-99)
var over=null
var down_id=""
var styles={}
var t=0.0
var pulse={}
var focus_heat={}
var tip=null
var focus_id=""
var keyboard=false
var context=""
func clear_focus():
	zones.clear()
	focus_id=""
	over=null
	tip=null
func scope()->String:
	return "%s/%s/%d/%s/%d"%[g.mode,g.scr.name,g.scr.page,g.scr.arg,g.scr.tab]
func pointer(p:Vector2):
	mouse=p
	keyboard=false
func choices()->Array:
	if scope()!=context:return []
	return zones.filter(func(z):return z.act.is_valid() and z.id!="" and z.id!="scroll")
func focus_index(items:Array)->int:
	for i in items.size():
		if items[i].id==focus_id:return i
	return 0
func navigate(k:int,go:bool):
	var items=choices()
	if items.is_empty():return
	keyboard=true
	mouse=Vector2(-99,-99)
	var index=focus_index(items)
	var z=items[index]
	if go:
		if z.id in ["smusic","ssound","sclicks"]:return
		invoke(z)
		return
	if k in [KEY_PAGEUP,KEY_PAGEDOWN]:
		g.scr.roll(-1 if k==KEY_PAGEUP else 1)
		return
	if k==KEY_TAB:
		index=posmod(index+(-1 if Input.is_key_pressed(KEY_SHIFT) else 1),items.size())
	else:
		var axis={KEY_LEFT:Vector2.LEFT,KEY_A:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_D:Vector2.RIGHT,KEY_DOWN:Vector2.DOWN,KEY_S:Vector2.DOWN,KEY_W:Vector2.UP,KEY_UP:Vector2.UP}.get(k,Vector2.ZERO)
		if axis==Vector2.ZERO:return
		if z.id in ["smusic","ssound","sclicks"] and axis.x!=0:
			var option=z.id.substr(1)
			g.conf[option]=clampf(g.conf[option]+axis.x*.05,0,1)
			g.store_conf()
			return
		var best=INF
		for i in items.size():
			var offset=items[i].r.get_center()-z.r.get_center()
			var forward=offset.dot(axis)
			if forward<4:continue
			var diff=absf(offset.cross(axis))
			var cost=forward+diff*2.4+diff*diff/forward
			if cost<best:
				index=i
				best=cost
		if best==INF and axis.y!=0:
			if g.scr.scroll_max>0:g.scr.roll(int(axis.y))
			elif g.mode=="title" and g.scr.name=="":index=posmod(index+int(axis.y),items.size())
	focus_id=items[index].id
func invoke(z):
	down_id=z.id
	pulse[z.id]=t
	if z.act.is_valid():
		var before=g.cue_count
		z.act.call()
		if z.snd!="" and before==g.cue_count:g.sound(z.snd,-8)

## Everything is drawn through `base`. Normally it does nothing; on a small screen the lens
## enlarges what is pinned to the corners, and moves the corners (g.extra) to match.
var base=Transform2D.IDENTITY
var exact=false            # true while a size was already fitted to its place
const MID=Vector2(720,405)
## English is read from the left. A window is painted by the same code, seen in a mirror that stands at x=c;
## words and pictures are turned back one by one, so only their places change.
var lensed=Transform2D.IDENTITY
var mir=false
func mirror(c:=720.0):
	if not L.on:return
	mir=true
	base=lensed*Transform2D(Vector2(-1,0),Vector2(0,1),Vector2(2*c,0))
	rest()
func unmirror():
	if not mir:return
	mir=false
	base=lensed
	rest()
## A picture that keeps its own left and right.
func tex(x:Texture2D,r:Rect2,tint:=Color.WHITE,flip:=false):
	if flip!=mir:
		draw_set_transform_matrix(base*Transform2D(Vector2(-1,0),Vector2(0,1),Vector2(r.position.x*2+r.size.x,0)))
		draw_texture_rect(x,r,false,tint)
		rest()
	else:draw_texture_rect(x,r,false,tint)
func rest():draw_set_transform_matrix(base)
func turned(p:Vector2,turn:=0.0,size:=Vector2.ONE):draw_set_transform_matrix(base*Transform2D(turn,size,0,p))
func lens(on:bool):
	var k=g.hud if on else 1.0
	base=Transform2D(0,Vector2.ONE*k,0,MID*(1-k))
	lensed=base
	mir=false
	g.extra=g.hud_extra if on else g.wide_extra
	g.left_pad=Vector2(-g.extra.x,g.extra.y)
	rest()
## Small print grows on a small screen.
func bump(size:int)->int:
	if exact or not g.small or size>=22 or absf(base.x.x)>1.15:return size
	return ceili(size+(22-size)*.55)
var models=[]
var seen_at=range(DB.HEROES).map(func(_i):return -1.0)
# Reuse three jointed rigs. Their draw order here matters: the speaking sister
# stands in front of the other two, behind the text box.
func model(i:int,foot:Vector2,size:float,dir:int,tint:Color):
	var d=models[i]
	d.unarmed=g.mode=="prologue" or (g.S.map=="bedroom" and int(g.S.seals)==0)
	var gear=g.looks(i)
	var up=int(g.S.party[i].eq[5][1])
	var first=seen_at[i]<0 or t-seen_at[i]>.16
	var change=d.wear!=gear or d.polish!=up
	if first or change:
		d.dress(i,gear,up)
		d.snap_facing(dir)
		d.last=null
		d.cloth=Vector2.ZERO
		d.hair=Vector2.ZERO
		d.cloth_v=Vector2.ZERO
		d.hair_v=Vector2.ZERO
		if change and not first and g.scr.name=="hero" and not g.conf.reduce:
			d.act("nod",1.2)
	d.dir=dir
	d.light=tint if i>2 else Color.WHITE
	d.advance(minf(t-seen_at[i],.04))
	seen_at[i]=t
	if g.talk.size()>0 and g.talk[g.talk_at][0]==str(i) and g.talk_t*42<g.talk[g.talk_at][1].length():
		d.P[Doll.MOUTH]=.15+.63*absf(sin(g.talk_t*12.5))
		d.P[Doll.HT]+=1.8*sin(g.talk_t*4.3)
		d.P[Doll.NOD]+=2.5*sin(g.talk_t*6.3)
	if i>2:
		d.paint(self,base*Transform2D(0,Vector2(-size if mir else size,size),0,foot))
		rest()
		return
	# The sisters are jointed puppets: photographed on a small table, then cut out in one piece like everybody else.
	if not cutouts.has(i):cutouts[i]=Cutout.new(self,d,Cutout.BOX,4.2)
	var k=cutouts[i]
	k.shoot()
	turned(foot,0,Vector2(-size if mir else size,size))
	draw_texture_rect(k.photo,Rect2(Cutout.BOX.position+Vector2(1.6,2.6),Cutout.BOX.size),false,Color(.2,.09,.2,.3*tint.a))
	draw_texture_rect(k.photo,Cutout.BOX,false,tint)
	rest()
var cutouts={}
## One puppet on its table: the first window paints it, the second trims it and leaves a cream margin.
class Cutout:
	const BOX=Rect2(-95,-185,190,210)
	const TRIM="shader_type canvas_item;render_mode blend_disabled,unshaded;uniform vec2 px;
void fragment(){vec4 c=texture(TEXTURE,UV);float body=smoothstep(0.72,0.9,c.a);float wide=0.0;float near=1.0;
for(int i=0;i<18;i++){float a=float(i)*0.34907;vec2 d=vec2(cos(a),sin(a))*px;wide=max(wide,max(texture(TEXTURE,UV+d*11.0).a,texture(TEXTURE,UV+d*6.0).a));near=min(near,texture(TEXTURE,UV+d*3.4).a);}
float edge=max(body,smoothstep(0.72,0.9,wide));float line=(1.0-smoothstep(0.6,0.95,near))*0.72;vec3 k=mix(c.rgb/max(c.a,0.01),vec3(0.24,0.12,0.09),line);
COLOR=vec4(mix(vec3(1.0,0.976,0.918),k,body),edge);}"
	class Puppet extends Node2D:
		var doll
		var at:Transform2D
		func _draw():doll.paint(self,at)
	var puppet:Puppet
	var table:SubViewport
	var trim:SubViewport
	var photo:Texture2D
	func _init(home:Node,doll,box:Rect2,sharp:float):
		var size=Vector2i(box.size*sharp)
		trim=SubViewport.new()
		table=SubViewport.new()
		for v in [trim,table]:
			v.size=size
			v.transparent_bg=true
			v.disable_3d=true
			v.render_target_update_mode=SubViewport.UPDATE_ONCE
		home.add_child(trim)
		trim.add_child(table)
		puppet=Puppet.new()
		puppet.doll=doll
		puppet.at=Transform2D(0,Vector2.ONE*sharp,0,-box.position*sharp)
		puppet.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		table.add_child(puppet)
		var s=Sprite2D.new()
		s.centered=false
		s.texture=table.get_texture()
		var code=Shader.new()
		code.code=TRIM
		var knife=ShaderMaterial.new()
		knife.shader=code
		knife.set_shader_parameter("px",Vector2.ONE/Vector2(size))
		s.material=knife
		trim.add_child(s)
		photo=trim.get_texture()
	func shoot():
		puppet.queue_redraw()
		table.render_target_update_mode=SubViewport.UPDATE_ONCE
		trim.render_target_update_mode=SubViewport.UPDATE_ONCE
## A sister in her own clothes, cut from the drawings that walk in the field.
## view: 0 facing us, 1 and 7 turned aside. joy: arms up. foot is where she stands.
func painted(i:int,foot:Vector2,size:float,view:int,tint:=Color.WHITE,joy:=false,lean:=0.0,part:=1.0):
	var im=K.pic("res://art/paper/girl_%d_%d.png"%[i,9 if joy else view])
	turned(foot,lean,Vector2(-size if mir else size,size))
	draw_texture_rect_region(im,Rect2(-120,-272,240,300*part),Rect2(0,0,720,900*part),tint)
	rest()
var board=false            # true for the sheet of pinned pieces, which only paints when told
func _ready():
	for i in (0 if board else DB.HEROES):
		var d=Doll.new()
		d.hide()
		d.lively=false
		d.set_process(false)
		add_child(d)
		models.append(d)
	font=load("res://fonts/NotoSansHebrew-Bold.ttf")
	font.fallbacks=[load("res://fonts/NotoSans-Bold.ttf")]
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func _process(dt):
	if board:return
	t+=dt
	queue_redraw()
func _draw():
	zones=[]
	tip=null
	if board:
		if g.mode=="field":
			lens(true)
			g.scr.board_of(self)
			lens(false)
		return
	g.paint(self)
	unmirror()
	var now=scope()
	if now!=context:
		context=now
		focus_id=""
	over=null
	if g.scr.name!="" or (g.mode=="title" and g.scr.page==1):
		var items=choices()
		if not items.is_empty():
			if focus_id=="" and g.scr.name=="ask":focus_id="a%d"%g.scr.safe_choice
			var z=items[focus_index(items)]
			focus_id=z.id
			if keyboard:
				over=focus_id
				var border=z.r.grow(4)
				card(border,Color.TRANSPARENT,Color("#fff3aa"),3,16)
				if z.id in ["smusic","ssound","sclicks"]:say("%d%%"%roundi(100*g.conf[z.id.substr(1)]),border.position+Vector2(48,24),18)
	if over==null:
		for i in range(zones.size()-1,-1,-1):
			if zones[i].r.has_point(mouse):
				over=zones[i].id
				break
	if tip:draw_tip()
func press(p:Vector2)->bool:
	pointer(p)
	if scope()!=context:return true
	for i in range(zones.size()-1,-1,-1):
		var z=zones[i]
		if z.r.has_point(p):
			if g.touch_mode and z.id in ["veil","pop"]:break
			invoke(z)
			return true
	if g.touch_mode:                       # a finger is wider than a mouse: take the closest thing to press
		var z=close_to(p)
		if z!=null:
			invoke(z)
			return true
	for i in range(zones.size()-1,-1,-1):
		if zones[i].r.has_point(p):
			invoke(zones[i])
			return true
	return false
func on_slider(p:Vector2)->bool:return zones.any(func(z):return z.id in ["scroll","smusic","ssound","sclicks"] and z.r.has_point(p))
func close_to(p:Vector2):
	var reach=minf(46,(20.0 if g.scr.name!="" or g.mode in ["title","fight"] else 9.0)/g.phys)
	var best=null
	for i in range(zones.size()-1,-1,-1):
		var z=zones[i]
		if z.id in ["veil","pop","talk"]:break
		if not z.act.is_valid():continue
		var d=p.distance_to(p.clamp(z.r.position,z.r.end))
		if d<reach:
			reach=d
			best=z
	return best
func zone(id:String,r:Rect2,act:=Callable(),snd:="sfx_open"):zones.append({"id":id,"r":base*r,"act":act,"snd":snd})
func hot(id:String)->bool:return over==id
func warmth(id:String,active:bool)->float:
	if id=="" or g.conf.reduce:return 0.0
	var heat=focus_heat.get(id,0.0)
	heat=move_toward(heat,float(active),minf(get_process_delta_time(),.06)*(8 if active else 5))
	if heat>0:focus_heat[id]=heat
	else:focus_heat.erase(id)
	return heat
# ------------------------------------------------------------------ words
## In a Hebrew line a sign belongs on the left of its number; an invisible mark keeps it there.
var marks={}
var sign_=RegEx.create_from_string("(^|[^0-9])([+\\-−–])(?=[0-9])")
func tidy(s:String)->String:
	if L.on:return L.t(s)
	if not marks.has(s):
		if marks.size()>900:marks.clear()
		marks[s]=sign_.sub(s,"$1\u200e$2",true)
	return marks[s]
func span(s:String,size:int)->float:return font.get_string_size(tidy(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
func width(s:String,size:int)->float:return span(s,bump(size))
## The size at which this word fits, before the setting for big letters: for a row of buttons that should match.
func even(s:String,size:int,w:float)->int:
	while size>12 and width(s,size)>w:size-=1
	return size
func fit(s:String,size:int,w:float)->int:
	size=bump(size)
	while size>9 and span(s,size)>w:size-=1
	return size
## side: 0 centre (at is the middle), 1 right edge, -1 left edge. at.y is the middle of the line.
## Colours were chosen for a dark glass. On paper every light colour becomes an ink of the same hue.
var inks={}
func ink(c:Color)->Color:
	if night:return c
	var k=c.to_html()
	if not inks.has(k):
		var o=c
		if c.s<.22:o=Color.from_hsv(.91,.33,lerpf(.62,.33,clampf((c.v-.72)/.25,0,1)))
		elif c.get_luminance()>.30:
			var warm=c.h>.07 and c.h<.17
			o=Color.from_hsv(.06 if warm else c.h,maxf(.62,c.s),.66 if warm else .60)
		o.a=c.a
		inks[k]=o
	return inks[k]
func say(s:String,at:Vector2,size:=22,col:=PALE,side:=0,w:=0.0,edge:=true):
	col=ink(col)
	if not night:edge=false
	size=fit(s,size,w) if w>0 else bump(size)
	s=tidy(s)
	var l=span(s,size)
	var x=at.x-(l*.5 if side==0 else l if side==1 else 0.0)
	if mir:
		x=at.x-(l*.5 if side==0 else l if side==-1 else 0.0)
		draw_set_transform_matrix(base*Transform2D(Vector2(-1,0),Vector2(0,1),Vector2(2*at.x,0)))
	var p=Vector2(roundf(x),roundf(at.y+size*.35))
	var way=TextServer.DIRECTION_LTR if L.on else TextServer.DIRECTION_RTL
	if edge:draw_string_outline(font,p+Vector2(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,maxi(3,int(size*.22)),Color(.03,.03,.13,.72*col.a),3,way)
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col,3,way)
	if mir:rest()
func rows_of(s:String,size:int,w:float)->Array:
	var out=[]
	s=L.t(s)
	for para in s.split("\n"):
		var row=""
		for word in para.split(" "):
			if row!="" and width(row+" "+word,size)>w:
				out.append(row)
				row=""
			row+=("" if row=="" else " ")+word
		out.append(row)
	return out
func lines(s:String,at:Vector2,size:int,w:float,col:=PALE,side:=1,gap:=1.42,limit:=99)->float:
	var y=at.y
	if limit<99:while size>12 and rows_of(s,size,w).size()>limit:size-=1       # a long sentence gets smaller letters, never a missing end
	for r in rows_of(s,size,w).slice(0,limit):
		say(r,Vector2(at.x,y),size,col,side)
		y+=bump(size)*gap
	return y
# ------------------------------------------------------------------ shapes
func style(fill:Color,edge:Color,bw:=2,rad:=12,glow:=Color.TRANSPARENT,blur:=0)->StyleBoxFlat:
	var key="%s%s%d.%d%s%d"%[fill.to_html(),edge.to_html(),bw,rad,glow.to_html(),blur]
	if not styles.has(key):
		if styles.size()>700:styles.clear()
		var b=StyleBoxFlat.new()
		b.bg_color=fill
		b.border_color=edge
		b.set_border_width_all(bw)
		b.set_corner_radius_all(rad)
		b.corner_detail=8
		b.shadow_color=glow
		b.shadow_size=blur
		styles[key]=b
	return styles[key]
## A piece of paper on the table: the darker the old glass was, the lighter the paper.
func card(r:Rect2,fill:=Color(.05,.07,.2,.9),edge:=LINE,bw:=2,rad:=12,glow:=Color.TRANSPARENT,blur:=0):
	var f=fill
	var e=edge
	if not night and fill.a>0 and fill.get_luminance()<.42:
		f=NOTE if fill.v>.40 else CREAM
		f.a=minf(1.0,fill.a*1.25) if fill.a<.5 else .97
	if not night and edge.a>0:
		e=Color("#e8a93f") if edge.h>.08 and edge.h<.16 and edge.s>.4 and edge.v>.75 else LINE if edge.s<.45 or edge.get_luminance()<.3 else edge.darkened(.08)
		e.a=edge.a
	if fill.a>0 and r.size.y>16:sheet(r,f,mini(rad,9),4.0 if blur<6 else 7.0)
	else:draw_style_box(style(f,Color.TRANSPARENT,0,mini(rad,9)),r)
	if bw>0 and e.a>0:draw_style_box(style(Color.TRANSPARENT,e,2 if bw<3 else 3,mini(rad,9)),r)
func sheet(r:Rect2,col:Color,rad:=5,lift:=5.0,turn:=0.0):
	var key="s%s%d.%d"%[col.to_html(),rad,int(lift)]
	if not styles.has(key):
		var q=StyleBoxFlat.new()
		q.bg_color=col
		q.set_corner_radius_all(rad)
		q.shadow_color=Color(.2,.09,.2,.26*col.a)
		q.shadow_size=maxi(1,int(lift))
		q.shadow_offset=Vector2(lift*.4,lift*.75)
		styles[key]=q
	if turn!=0:
		turned(r.get_center(),turn)
		draw_style_box(styles[key],Rect2(-r.size*.5,r.size))
		rest()
	else:draw_style_box(styles[key],r)
## Washi tape.
func tape(p:Vector2,l:float,turn:=0.0,col:=Color("#7fb2e6"),wide:=20.0):
	turned(p,turn)
	draw_rect(Rect2(-l*.5,-wide*.5,l,wide),Color(col,.82*col.a))
	var n=int(l/13)
	for i in n:draw_rect(Rect2(-l*.5+i*13+3,-wide*.5,5,wide),Color(1,1,1,.2*col.a))
	rest()
## A strip torn from coloured paper, for names and headings.
func strip(r:Rect2,col:Color):
	var a=PackedVector2Array()
	var n=5
	for i in n+1:a.append(Vector2(r.position.x+(5.0 if i%2 else 0.0),r.position.y+r.size.y*i/n))
	for i in n+1:a.append(Vector2(r.end.x-(5.0 if i%2 else 0.0),r.end.y-r.size.y*i/n))
	var low=PackedVector2Array()
	for q in a:low.append(q+Vector2(2,4))
	draw_colored_polygon(low,Color(.2,.09,.2,.2*col.a))
	draw_colored_polygon(a,col)
func nine(id:String,r:Rect2,a:=1.0,_cap:=1.0):
	match id:
		"panel":page(r,a)
		"pill":strip(r.grow_individual(0,-3,0,-3),Color(NOTE,a))
		"box","box_dim","plate":sheet(r,Color(CREAM if id!="box_dim" else PAGE,a),7,4)
		_:strip(r.grow_individual(2,-1,2,-1),Color(PINK,a))
## The notebook: a cover, a few leaves, ruled paper, and a fold when it lies open.
func page(r:Rect2,a:=1.0):
	sheet(r.grow(13),Color(COVER,a),14,13)
	draw_style_box(style(Color.TRANSPARENT,Color(1,1,1,.16*a),2,11),r.grow(9))
	for i in 3:sheet(r.grow_individual(4-i*2,2-i,4-i*2,5-i*2),Color(Color("#e9dabb") if i%2==0 else Color("#f7ebd0"),a),6,1)
	sheet(r,Color(PAGE,a),6,1)
	if r.size.y>330:
		var y=r.position.y+108
		while y<r.end.y-22:
			draw_line(Vector2(r.position.x+22,y),Vector2(r.end.x-22,y),Color(.80,.66,.50,.20*a),1.3)
			y+=34
	if r.size.x>1050:
		var m=r.get_center().x
		for i in 26:
			var k=Color(.33,.16,.26,.085*a*(1-i/26.0))
			draw_rect(Rect2(m-i*2-2,r.position.y,2,r.size.y),k)
			draw_rect(Rect2(m+i*2,r.position.y,2,r.size.y),k)
## A slip of paper that comes in with what somebody says.
func speech(r:Rect2,right:bool):
	sheet(r,CREAM,16,10)
	draw_style_box(style(Color.TRANSPARENT,Color("#e6d2ad"),2,12),r.grow(-8))
	var x=r.end.x-210 if right else r.position.x+210
	draw_colored_polygon(PackedVector2Array([Vector2(x-26,r.position.y+2),Vector2(x+26,r.position.y+2),Vector2(x+(34 if right else -34),r.position.y-30)]),CREAM)
func window(r:Rect2,title:="",a:=1.0):
	nine("panel",r,a)
	if title!="":
		var w=maxf(230,width(title,28)+90)
		strip(Rect2(r.get_center().x-w*.5,r.position.y-29,w,54),Color(PINK,a))
		night=true
		say(title,Vector2(r.get_center().x,r.position.y-2),28,Color(1,1,1,a),0,0,false)
		night=false
func pic(path:String,r:Rect2,tint:=Color.WHITE,flip:=false):
	if tint.v>.3 and (path.begins_with("foe/") or path.begins_with("boss/")):       # creatures are cut out too, wherever they are shown
		var s=trimmed(path)
		if s!=null:
			var wide=r.grow_individual(r.size.x*.08,r.size.y*.08,r.size.x*.08,r.size.y*.08)
			tex(s,Rect2(wide.position+Vector2(2,4),wide.size),Color(.2,.09,.2,.28*tint.a),flip)
			tex(s,wide,tint,flip)
			return
	var x=K.pic(path)
	if x!=null:tex(x,r,tint,flip)
var stuck={}
## A creature with a cream margin. It is trimmed once, and then kept as an ordinary picture.
func trimmed(path:String)->Texture2D:
	if DisplayServer.get_name()=="headless":return null
	var im=K.pic(path)
	if im==null:return null
	if not stuck.has(path):
		var size=im.get_size()*(250.0/maxf(im.get_width(),im.get_height()))
		stuck[path]=[Cutout.new(self,Still.new(im,size),Rect2(-size*.58,size*1.16),1.0),Engine.get_process_frames()]
	var q=stuck[path]
	if q is Texture2D:return q
	if Engine.get_process_frames()-q[1]<4:
		q[0].shoot()
		return q[0].photo
	var done=q[0].photo.get_image()
	if done==null or done.is_empty():return q[0].photo
	done.generate_mipmaps()
	q[0].trim.queue_free()
	stuck[path]=ImageTexture.create_from_image(done)
	return stuck[path]
class Still:
	var im:Texture2D
	var size:Vector2
	func _init(a:Texture2D,b:Vector2):
		im=a
		size=b
	func paint(n:Node2D,at:Transform2D):
		n.draw_set_transform_matrix(at)
		n.draw_texture_rect(im,Rect2(-size*.5,size),false)
func square(at:Vector2,s:float)->Rect2:return Rect2(at-Vector2(s,s)*.5,Vector2(s,s))
func round_pic(im:Texture2D,at:Vector2,rad:float,uv:Rect2,tint:=Color.WHITE):
	var pts=PackedVector2Array()
	var uvs=PackedVector2Array()
	for i in 40:
		var d=Vector2.from_angle(TAU*i/40)
		pts.append(at+d*rad)
		uvs.append(uv.get_center()+d*uv.size*.5)
	draw_colored_polygon(pts,tint,uvs,im)
## The picture of a hero, cut from the same sheet of paper as all the others.
const PAPER=["#bcd6f2","#f6c6da","#c9e6c0","#c3cdf0","#f7c9ad","#c4e4f3","#bfe6da"]+DB.More.PAPER+["#d9d3e6","#c9bce8"]          # the last two are Dudido and Laila as tellers
const WASHI=["#7fb2e6","#f08fb4","#92c97c","#7f97ea","#ff9a63","#7fcdf0","#5fcdb4"]+DB.More.WASHI+["#a7a0bd","#8b74c4"]
func face(who:int,at:Vector2,rad:float,on:=false,grey:=false):
	var im=K.pic("res://art/paper/face_%d.png"%who)
	var own=who if who<DB.PEOPLE else who%7 if who>=100 else DB.PEOPLE+who-97
	var q=square(at,rad*2.0)
	sheet(q.grow(5 if rad>20 else 3),Color.WHITE if not grey else Color("#e6dfd4"),3,7 if on else 4)
	draw_rect(q,Color(PAPER[own]).darkened(.25 if grey else 0.0))
	tex(im,q,Color(.62,.6,.66) if grey else Color.WHITE)
	tape(Vector2(at.x,q.position.y-4),rad*.9,-.09+.05*(who%4),Color(WASHI[own]) if not on else Color("#f4b73f"),maxf(7,rad*.3))
	if on:draw_rect(q.grow(5 if rad>20 else 3),Color("#f4b73f"),false,3)
func bar(r:Rect2,part:float,col:Color,text:="",ghost:=-1.0):
	part=clampf(part,0,1)
	var rad=mini(5,int(r.size.y*.4))
	draw_style_box(style(Color("#e9d9b8"),Color("#d3bc93"),1,rad),r.grow(1))
	if ghost>part:draw_style_box(style(Color("#fff3c4"),Color.TRANSPARENT,0,rad),Rect2(r.position+Vector2(r.size.x*(1-ghost),0),Vector2(r.size.x*ghost,r.size.y)))
	if part>0:
		var w=maxf(5,r.size.x*part)
		var f=Rect2(r.end.x-w,r.position.y,w,r.size.y)
		draw_style_box(style(col,Color.TRANSPARENT,0,rad),f)
		draw_rect(Rect2(f.position+Vector2(rad,r.size.y*.16),Vector2(maxf(1,f.size.x-rad*2),r.size.y*.2)),Color(1,1,1,.34))
	if text!="":
		night=true
		exact=true
		say(text,r.get_center(),int(r.size.y*.86),Color.WHITE)
		exact=false
		night=false
func button(id:String,r:Rect2,text:String,act:Callable,o:={})->bool:
	var on=o.get("on",true)
	var h=hot(id) and on
	var sel=o.get("sel",false)
	var p=1.0-clampf((t-pulse.get(id,-9))*6,0,1)
	var heat=warmth(id,h)
	var q=r.grow(0 if g.conf.reduce else -3*p+heat*1.8)
	if heat>0:
		q.position.y-=3*heat
	nine("pill_on" if h or sel else "pill",q,1.0 if on else .45)
	var x=q.get_center().x
	var size=o.get("size",22)
	var was=night
	night=h or sel
	var word=Color.WHITE if night else Color(PALE,1 if on else .5)
	if o.has("icon"):
		var s=r.size.y*.72
		size=fit(text,size,r.size.x-s-46)
		exact=true
		var l=width(text,size)+s+6
		var k=-1.0 if L.on and not mir else 1.0
		pic(o.icon,square(Vector2(x+k*(l*.5-s*.5),q.get_center().y),s),Color(1,1,1,1 if on else .5))
		say(text,Vector2(x-k*(s*.5+3),q.get_center().y),size,word,0,0,false)
		exact=false
	else:say(text,q.get_center(),size,word,0,r.size.x-o.get("room",44),false)
	night=was
	if on:zone(id,r,act,o.get("snd","sfx_open"))
	return h
func slot(id:String,r:Rect2,icon:String,tint:Color,act:=Callable(),o:={}):
	var h=hot(id)
	var sel=o.get("sel",false)
	var up=1.0 if sel else .5 if h else 0.0
	r.position.y-=up*3
	sheet(r,NOTE if sel else CREAM,7,4+up*6)
	draw_style_box(style(Color(tint,.26 if sel or h else .17),Color.TRANSPARENT,0,4),r.grow(-r.size.x*.065))
	if sel:tape(Vector2(r.get_center().x,r.position.y),r.size.x*.46,-.06,Color("#f08fb4"),maxf(9,r.size.x*.17))
	if icon!="":
		var heat=warmth(id,h)
		var press=0.0 if g.conf.reduce else 1.0-clampf((t-pulse.get(id,-9))*7,0,1)
		pic(icon,r.grow(r.size.x*(-.07+.034*heat-.04*press)),Color(1,1,1,o.get("a",1.0)))
	if o.get("n",0)>1:badge(r.end-Vector2(r.size.x*.14,r.size.y*.13),str(o.n),r.size.x*.26,Color("#fffdf6"))
	if o.get("up",0)>0:badge(r.position+Vector2(r.size.x*.18,r.size.y*.15),"+%d"%o.up,r.size.x*.26,Color("#ffd873"))
	if o.get("new",false):draw_circle(Vector2(r.end.x-9,r.position.y+9),6,Color("#ff5f7d"))
	if act.is_valid() or o.has("tip"):zone(id,r,act)
	if h and o.has("tip"):tip=[o.tip,base*r]
## A power, as a playing card. `turn` tilts it in the hand.
func power_card(c:Vector2,path:String,name_:String,w:float,ok:=true,turn:=0.0,lift:=5.0,cost:=""):
	var h=w*1.34
	sheet(Rect2(c-Vector2(w,h)*.5,Vector2(w,h)),CREAM if ok else Color("#e3d8c6"),int(w*.08),lift,turn)
	turned(c,turn)
	draw_style_box(style(Color.TRANSPARENT,Color("#e2c897"),2 if w>70 else 1,int(w*.06)),Rect2(-Vector2(w,h)*.5+Vector2(3,3),Vector2(w-6,h-6)))
	if mir:turned(c,turn,Vector2(-1,1))
	draw_texture_rect(K.pic(path),Rect2(Vector2(-w*.43,-h*.5+w*.07),Vector2(w,w)*.86),false,Color.WHITE if ok else Color(.62,.6,.7))
	rest()
	var was=night
	night=false
	if name_!="":
		var size=int(w*.17)
		var rows=[name_]
		var as_is=exact
		if span(name_,size-3)>w-8:                       # a long name takes two lines
			exact=true
			var small=size-2
			while small>7 and (rows_of(name_,small,w-6).size()>2 or rows_of(name_,small,w-6).any(func(q):return span(q,small)>w-6)):small-=1
			rows=rows_of(name_,small,w-6)
			size=small+2
		if rows.size()==1:say(name_,c+Vector2(0,h*.5-w*.19).rotated(turn),size,PALE if ok else SOFT,0,w-10)
		else:for i in mini(2,rows.size()):say(rows[i],c+Vector2(0,h*.5-w*.27+i*w*.165).rotated(turn),size-2,PALE if ok else SOFT,0,w-6)
		exact=as_is
	if cost!="":badge(c+Vector2(w*.40,-h*.44).rotated(turn),cost,w*.24,Color("#d3e6fb"))
	night=was
## A card that belongs to two or three: their photographs side by side, and the name below.
func pair_card(c:Vector2,who:Array,name_:String,w:float,ok:=true,turn:=0.0,lift:=5.0,cost:=""):
	var h=w*1.12
	sheet(Rect2(c-Vector2(w,h)*.5,Vector2(w,h)),CREAM if ok else Color("#e3d8c6"),int(w*.08),lift,turn)
	turned(c,turn)
	draw_style_box(style(Color.TRANSPARENT,Color("#f08fb4") if ok else Color("#cbb9a6"),2,int(w*.06)),Rect2(-Vector2(w,h)*.5+Vector2(3,3),Vector2(w-6,h-6)))
	rest()
	var n=who.size()
	var s=w*[.62,.60,.47,.39,.32][mini(n,4)]*.92
	for i in n:
		var p=c+Vector2(((n-1)*.5-i)*s*.92,(-h*.13 if name_!="" else 0.0)+(3 if i%2==1 else -3)*w/100).rotated(turn)
		var im=K.pic("res://art/paper/face_%d.png"%int(who[i]))
		if int(who[i])>2 and DB.look(g.S.party[int(who[i])])>0:im=K.pic("res://art/paper/face_%d_%d.png"%[int(who[i]),DB.look(g.S.party[int(who[i])])])
		sheet(square(p,s+5),Color.WHITE,3,2,turn+(.05 if i%2 else -.05))
		tex(im,square(p,s),Color.WHITE if ok else Color(.62,.6,.7))
	var was=night
	night=false
	var size=int(w*.15)
	var as_is=exact
	exact=true
	while size>9 and rows_of(name_,size,w-12).size()>2:size-=1
	var rows=rows_of(name_,size,w-12)
	for i in mini(2,rows.size()):say(rows[i],c+Vector2(0,h*.5-w*(.17 if rows.size()==1 else .235)+i*size*1.12).rotated(turn),size,PALE if ok else SOFT,0,w-8)
	exact=as_is
	if cost!="":badge(c+Vector2(w*.42,-h*.44).rotated(turn),cost,w*.2,Color("#d3e6fb"))
	night=was
func pin(p:Vector2,col:=Color("#ee5f7f")):
	draw_circle(p+Vector2(2,3),7,Color(.1,.05,.12,.3))
	draw_circle(p,7,col)
	draw_circle(p-Vector2(2,2),2.3,Color(1,1,1,.8))
## A comic sticker behind a number.
func sticker(p:Vector2,r:float,col:=Color("#fff7dd"),turn:=0.0):
	for k in 2:
		var q=PackedVector2Array()
		for i in 24:q.append(p+Vector2(2,4)*(1-k)+Vector2.from_angle(TAU*i/24+turn)*(r if i%2==0 else r*.78))
		draw_colored_polygon(q,Color(.2,.09,.2,.22*col.a) if k==0 else col)
func badge(at:Vector2,s:String,size:float,col:Color):
	exact=true
	var w=maxf(size*1.05,width(s,int(size*.82))+size*.5)
	draw_style_box(style(col,Color("#d9bf93"),1,int(size*.4)),Rect2(at-Vector2(w,size)*.5,Vector2(w,size)))
	say(s,at,int(size*.82),PALE)
	exact=false
func draw_tip():
	mirror()
	var spot=tip[1]
	if mir:spot.position.x=1440-spot.end.x
	var d=tip[0]
	var body=rows_of(d[1],17,270)
	var w=300.0
	var h=52.0+body.size()*bump(17)*1.42
	var p=Vector2(clampf(spot.get_center().x-w*.5,10,1430-w),spot.position.y-h-12)
	if p.y<8:p.y=spot.end.y+12
	sheet(Rect2(p,Vector2(w,h)),NOTE,3,10)
	tape(p+Vector2(w*.5,0),70,-.05,Color("#92c97c"))
	say(d[0],p+Vector2(w-16,24),20,d[2] if d.size()>2 else GOLD,1,w-30)
	lines(d[1],p+Vector2(w-16,52),17,270)
	unmirror()
func coins(at:Vector2,n:int,size:=24,col:=Color("#ffe07a"),side:=1):
	var s=str(n)
	var w=width(s,size)
	var l=w+size*1.5
	var x=at.x-(0.0 if side==1 else -l if side==-1 else -l*.5)
	pic("loot/b6.webp",square(Vector2(x-size*.65,at.y),size*1.45))
	say(s,Vector2(x-size*1.45,at.y),size,col,1)
func stars(at:Vector2,n:int,size:=14.0):
	for i in 9:
		var p=at+Vector2(-i*size*1.35,0)
		star(p,size*.62,Color("#ffd65c") if i<n else Color(.25,.3,.55,.9))
func star(p:Vector2,r:float,col:Color,turn:=0.0):
	var q=PackedVector2Array()
	for i in 10:q.append(p+Vector2.from_angle(-PI*.5+i*PI/5+turn)*(r if i%2==0 else r*.46))
	if r>7:
		var o=PackedVector2Array()
		for v in q:o.append(p+(v-p)*1.26+Vector2(0,1))
		draw_colored_polygon(o,Color(1,.98,.92,col.a) if col.s>.25 and col.v>.6 else Color(.93,.87,.76,col.a))
	draw_colored_polygon(q,col if night or col.v>.6 else Color("#dccbb0",col.a))
## Light, as paper has it: a sun cut out of two sheets.
func halo(p:Vector2,size:float,col:Color):
	var r=size*.36
	var slow=0.0 if g.conf.reduce else t*.06
	for k in 4:
		var q=PackedVector2Array()
		var n=[40,40,40,36][k]
		var rad=[r+3,r+3,r-1,r*.66][k]
		for i in n:q.append(p+(Vector2(2,5) if k==0 else Vector2.ZERO)+Vector2.from_angle(TAU*i/n+(slow if k<3 else -slow))*(rad if i%2==0 else rad*(.86 if k<3 else .95)))
		draw_colored_polygon(q,[Color(.1,.04,.14,.22*col.a),Color(1,.976,.918,col.a),Color(col.lerp(CREAM,.3),col.a),Color(col.lerp(CREAM,.62),col.a)][k])
## A night made of sheets: deep blue behind, stars pinned on it, and torn hills in front.
func paper_night(low:=640.0):
	var box:Rect2=g.screen
	draw_rect(box,Color("#2a2153"))
	for i in 52:star(Vector2(box.position.x+fposmod(i*197.3,box.size.x),box.position.y+fposmod(i*83.7,low-150-box.position.y)),3.0+i%4*1.7,Color(1,.93,.7,.4+.4*absf(sin(t*1.1+i*1.7))))
	for k in 3:
		var top=PackedVector2Array()
		var x=box.position.x-30
		while x<box.end.x+60:
			top.append(Vector2(x,low-(2-k)*46+sin(x*.006+k*2.1)*22+sin(x*.017+k)*8))
			x+=30
		var lift=PackedVector2Array()
		for q in top:lift.append(q-Vector2(0,5))
		draw_polyline(lift,Color(.08,.03,.18,.28),12,true)
		draw_polyline(top,Color("#fff6e2"),8,true)
		top.append(Vector2(box.end.x+60,box.end.y+20))
		top.append(Vector2(box.position.x-30,box.end.y+20))
		draw_colored_polygon(top,[Color("#54479a"),Color("#43377f"),Color("#352a68")][k])
## What a blow was worth, in cut-out digits. A strong one is larger; a critical one bursts out of a paper star.
func tally(at:Vector2,s:String,size:int,col:Color,kind:String,age:float,a:float,tint:Color,n:=0):
	var big=kind=="crit"
	var land=minf(1.0,age*(9.0 if big else 11.0))
	if big:
		var r=(size*1.18+width(s,size)*.30)*(.55+.45*minf(1.0,age*8))*(1.0+.10*sin(minf(age,.4)*24)*(1-minf(1,age*2.5)))
		for k in 3:
			var q=PackedVector2Array()
			for i in 28:q.append(at+(Vector2(4,8) if k==0 else Vector2.ZERO)+Vector2.from_angle(TAU*i/28+age*.35)*Vector2(1.22,1)*((r+(7 if k<2 else 0))*(1.0 if i%2==0 else .68)))
			draw_colored_polygon(q,[Color(.1,.04,.14,.26*a),Color(1,.976,.918,a),Color(Color("#ff6f7f").lerp(tint,.25),a)][k])
		for i in 9:                            # little stars fly out of it
			var fly=minf(1.0,age*1.5)
			star(at+Vector2.from_angle(TAU*i/9+.4)*(r*.9+fly*110)+Vector2(0,fly*fly*46),(11-i%3*2)*(1-fly*.6),Color(Color("#ffd65c") if i%2==0 else tint,a),age*5+i)
	elif kind=="strong":
		var r=size*.86+width(s,size)*.34
		var q=PackedVector2Array()
		for i in 24:q.append(at+Vector2.from_angle(TAU*i/24)*Vector2(1.16,.92)*(r*(1.0 if i%2==0 else .84)))
		draw_colored_polygon(q,Color(1,.976,.918,.95*a))
	var wide=0.0
	var pen=font
	for c in s:wide+=pen.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var x=-wide*.5
	for i in s.length():                       # digit after digit
		var own=pen.get_string_size(s[i],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var k=clampf(age*9.0-i*.55,0.0,1.0)
		var pop=1.0+(.9 if big else .5)*(1.0-k)
		var hop=-absf(sin(minf(1.0,age*3.2-i*.12)*PI))*(13 if big else 7) if age*3.2-i*.12>0 and age*3.2-i*.12<1 else 0.0
		var p=at+Vector2(x+own*.5,hop+(-34*(1.0-k) if big else 0.0))
		turned(p,(-.09 if i%2==0 else .08) if big else (-.05 if i%2==0 else .04),Vector2(-pop if mir else pop,pop))
		var o=Vector2(-own*.5,size*.36)
		var ink_=Color(.36,.10,.18,a*k)
		draw_string_outline(pen,o+Vector2(2,4),s[i],HORIZONTAL_ALIGNMENT_LEFT,-1,size,int(size*.26),Color(.15,.05,.12,.30*a*k))
		draw_string_outline(pen,o,s[i],HORIZONTAL_ALIGNMENT_LEFT,-1,size,int(size*.24),ink_)
		draw_string(pen,o,s[i],HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(Color("#ffe066") if big else col,a*k))
		rest()
		x+=own
	if big and age>.10:
		var t_="קריטי!" if n<1 else "רצף ×%d"%(n+1)
		var w=width(t_,21)+38
		var y=at.y-size*1.12-14*land
		strip(Rect2(at.x-w*.5,y-18,w,36),Color(Color("#8a3fa8") if n>0 else Color("#e0486a"),a))
		var was=night
		night=true
		say(t_,Vector2(at.x,y),21,Color(1,1,1,a),0,0,false)
		night=was
## A row of stitches.
func divider(at:Vector2,w:float,a:=1.0):
	var n=int(w/16)
	for i in n:
		var x=at.x-w*.5+i*16.0
		if absf(x+5-at.x)<16:continue
		draw_line(Vector2(x,at.y),Vector2(x+9,at.y),Color(.78,.55,.45,.75*a),2.0)
	star(at,7.5,Color(Color("#ee7f9f"),a))
