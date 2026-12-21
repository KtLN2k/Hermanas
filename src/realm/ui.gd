extends Node2D
## The pen: everything on the glass is drawn fresh each frame; whatever can be pressed registers itself while being drawn.
const Doll=preload("res://src/realm/doll.gd")
const K=preload("res://src/realm/kit.gd")
const GOLD=Color("#f3cf7e")
const PALE=Color("#f7efd9")
const SOFT=Color("#b9c3e2")
const INK=Color("#0b1030")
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

var models=[]
var seen_at=[-1.0,-1.0,-1.0]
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
	d.light=tint
	d.advance(minf(t-seen_at[i],.04))
	seen_at[i]=t
	if g.talk.size()>0 and g.talk[g.talk_at][0]==str(i) and g.talk_t*42<g.talk[g.talk_at][1].length():
		d.P[Doll.MOUTH]=.15+.63*absf(sin(g.talk_t*12.5))
		d.P[Doll.HT]+=1.8*sin(g.talk_t*4.3)
		d.P[Doll.NOD]+=2.5*sin(g.talk_t*6.3)
	d.paint(self,Transform2D(0,Vector2.ONE*size,0,foot))
func _ready():
	for i in 3:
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
	t+=dt
	queue_redraw()
func _draw():
	zones=[]
	tip=null
	g.paint(self)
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
			invoke(z)
			return true
	return false
func zone(id:String,r:Rect2,act:=Callable(),snd:="sfx_open"):zones.append({"id":id,"r":r,"act":act,"snd":snd})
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
	if not marks.has(s):
		if marks.size()>900:marks.clear()
		marks[s]=sign_.sub(s,"$1\u200e$2",true)
	return marks[s]
func width(s:String,size:int)->float:return font.get_string_size(tidy(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
func fit(s:String,size:int,w:float)->int:
	while size>11 and width(s,size)>w:size-=1
	return size
## side: 0 centre (at is the middle), 1 right edge, -1 left edge. at.y is the middle of the line.
func say(s:String,at:Vector2,size:=22,col:=PALE,side:=0,w:=0.0,edge:=true):
	if w>0:size=fit(s,size,w)
	s=tidy(s)
	var l=width(s,size)
	var x=at.x-(l*.5 if side==0 else l if side==1 else 0.0)
	var p=Vector2(roundf(x),roundf(at.y+size*.35))
	if edge:draw_string_outline(font,p+Vector2(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,maxi(3,int(size*.22)),Color(.03,.03,.13,.72*col.a),3,TextServer.DIRECTION_RTL)
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col,3,TextServer.DIRECTION_RTL)
func rows_of(s:String,size:int,w:float)->Array:
	var out=[]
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
	for r in rows_of(s,size,w).slice(0,limit):
		say(r,Vector2(at.x,y),size,col,side)
		y+=size*gap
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
func card(r:Rect2,fill:=Color(.05,.07,.2,.9),edge:=Color("#8d7442"),bw:=2,rad:=12,glow:=Color.TRANSPARENT,blur:=0):draw_style_box(style(fill,edge,bw,rad,glow,blur),r)
const NINE={"panel":["realm/ui/panel",72,72,0],"box":["ui/box",62,62,8],"box_on":["ui/box_on",90,90,22],"box_dim":["ui/box_dim",62,62,8],"pill":["ui/pill",74,54,8],"pill_on":["ui/pill_on",100,82,22],"plate":["ui/plate",0,0,0],"plate_on":["ui/plate_on",0,0,0]}
func nine(id:String,r:Rect2,a:=1.0,cap:=1.0):
	var n=NINE[id]
	if not styles.has(id):
		var b=StyleBoxTexture.new()
		b.texture=K.pic("res://art/%s.png"%n[0])
		b.texture_margin_left=n[1]
		b.texture_margin_right=n[1]
		b.texture_margin_top=n[2]
		b.texture_margin_bottom=n[2]
		styles[id]=b
	r=r.grow(n[3])
	var k=minf(cap,minf(r.size.y/(2.1*n[2]),r.size.x/(2.1*n[1])))
	draw_set_transform(r.position,0,Vector2(k,k))
	styles[id].modulate_color=Color(1,1,1,a)
	draw_style_box(styles[id],Rect2(Vector2.ZERO,r.size/k))
	draw_set_transform(Vector2.ZERO)
func window(r:Rect2,title:="",a:=1.0):
	card(r.grow(-6),Color(.03,.045,.15,.96*a),Color.TRANSPARENT,0,26,Color(0,0,.06,.6*a),26)
	nine("panel",r,a,.92)
	if title!="":
		var w=maxf(250,width(title,27)+120)
		nine("pill",Rect2(r.get_center().x-w*.5,r.position.y-27,w,56),a)
		say(title,Vector2(r.get_center().x,r.position.y),27,Color(GOLD,a))
func pic(path:String,r:Rect2,tint:=Color.WHITE,flip:=false):
	var x=K.pic(path)
	if x==null:return
	if flip:
		draw_set_transform(Vector2(r.position.x*2+r.size.x,0),0,Vector2(-1,1))
		draw_texture_rect(x,r,false,tint)
		draw_set_transform(Vector2.ZERO)
	else:draw_texture_rect(x,r,false,tint)
func square(at:Vector2,s:float)->Rect2:return Rect2(at-Vector2(s,s)*.5,Vector2(s,s))
func round_pic(tex:Texture2D,at:Vector2,rad:float,uv:Rect2,tint:=Color.WHITE):
	var pts=PackedVector2Array()
	var uvs=PackedVector2Array()
	for i in 40:
		var d=Vector2.from_angle(TAU*i/40)
		pts.append(at+d*rad)
		uvs.append(uv.get_center()+d*uv.size*.5)
	draw_colored_polygon(pts,tint,uvs,tex)
## A sister's face, taken from the outfit she is really wearing.
func face(who:int,at:Vector2,rad:float,on:=false,grey:=false):
	draw_circle(at,rad+4,Color("#1a2452"))
	var crown=int(g.S.party[who].eq[0][0])
	var tex
	var c=Vector2.ZERO
	var h=68.0
	if crown<0:
		var head=Doll.sheet(who,-1)
		tex=head[0]
		var r=head[1].head0
		c=Vector2(r[0]+r[2]*.5,r[1]+r[3]*.54)
		h=minf(r[2]*.49,r[3]*.45)
	else:
		tex=K.pic("hd/%d_%d.webp"%[who,crown])
		c=[Vector2(176,112),Vector2(176,124),Vector2(176,169)][who]
	var sz=tex.get_size()
	draw_circle(at,rad,[Color("#2b4a8e"),Color("#7a2f64"),Color("#2f6b4a")][who])
	round_pic(tex,at,rad,Rect2((c-Vector2(h,h))/sz,Vector2(h,h)*2/sz),Color(.5,.5,.6) if grey else Color.WHITE)
	draw_arc(at,rad+1.5,0,TAU,48,Color("#ffe6a0") if on else Color("#c99a4a"),4.0 if on else 3.0,true)
	if on:draw_arc(at,rad+6,0,TAU,48,Color(1,.82,.4,.35+.2*sin(t*4)),4,true)
func bar(r:Rect2,part:float,col:Color,text:="",ghost:=-1.0):
	part=clampf(part,0,1)
	var rad=int(r.size.y*.5)
	card(r.grow(2),Color("#060a22"),Color("#b8935a"),1,rad+2)
	if ghost>part:card(Rect2(r.position+Vector2(r.size.x*(1-ghost),0),Vector2(r.size.x*ghost,r.size.y)),Color(1,.9,.8,.6),Color.TRANSPARENT,0,rad)
	if part>0:
		var w=maxf(r.size.y,r.size.x*part)
		var f=Rect2(r.end.x-w,r.position.y,w,r.size.y)
		card(f,col,Color.TRANSPARENT,0,rad)
		card(Rect2(f.position+Vector2(rad*.5,r.size.y*.12),Vector2(maxf(2,f.size.x-rad),r.size.y*.32)),Color(1,1,1,.32),Color.TRANSPARENT,0,int(r.size.y*.16))
	if text!="":say(text,r.get_center(),int(r.size.y*.86))
func button(id:String,r:Rect2,text:String,act:Callable,o:={})->bool:
	var on=o.get("on",true)
	var h=hot(id) and on
	var sel=o.get("sel",false)
	var p=1.0-clampf((t-pulse.get(id,-9))*6,0,1)
	var heat=warmth(id,h)
	var q=r.grow(0 if g.conf.reduce else -3*p+heat*1.8)
	if heat>0:
		draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),r.grow_individual(25,18,25,18),false,Color(1,.77,.38,.28*heat))
	nine("pill_on" if h or sel else "pill",q,1.0 if on else .45)
	var x=q.get_center().x
	var size=o.get("size",22)
	if o.has("icon"):
		var s=r.size.y*.72
		size=fit(text,size,r.size.x-s-46)
		var l=width(text,size)+s+6
		pic(o.icon,square(Vector2(x+l*.5-s*.5,q.get_center().y),s),Color(1,1,1,1 if on else .5))
		say(text,Vector2(x-s*.5-3,q.get_center().y),size,Color("#fff3cf") if h or sel else Color(PALE,1 if on else .5))
	else:say(text,q.get_center(),size,Color("#fff3cf") if h or sel else Color(PALE,1 if on else .5),0,r.size.x-44)
	if on:zone(id,r,act,o.get("snd","sfx_open"))
	return h
func slot(id:String,r:Rect2,icon:String,tint:Color,act:=Callable(),o:={}):
	var h=hot(id)
	var sel=o.get("sel",false)
	card(r,Color("#101a45") if not sel else Color("#26357c"),Color("#ffe09a") if sel else tint if h else tint.darkened(.28),3 if sel or h else 2,12,Color(tint,.5) if sel or h else Color(0,0,0,.35),9 if sel or h else 4)
	card(Rect2(r.position+Vector2(4,4),Vector2(r.size.x-8,r.size.y*.42)),Color(1,1,1,.05),Color.TRANSPARENT,0,9)
	if icon!="":
		var heat=warmth(id,h)
		var press=0.0 if g.conf.reduce else 1.0-clampf((t-pulse.get(id,-9))*7,0,1)
		draw_texture_rect(K.pic("res://art/ui/fx_glow.png"),r.grow(-3),false,Color(tint,.16+.15*heat))
		pic(icon,r.grow(r.size.x*(-.07+.034*heat-.04*press)),Color(1,1,1,o.get("a",1.0)))
		if sel or h:
			for dir in [-1,1]:
				star(r.get_center()+Vector2(dir*r.size.x*.48,0),4,tint.lightened(.4))
	if o.get("n",0)>1:say(str(o.n),r.end-Vector2(r.size.x*.17,r.size.y*.16),int(r.size.x*.24),Color.WHITE)
	if o.get("up",0)>0:say("+%d"%o.up,r.position+Vector2(r.size.x*.24,r.size.y*.17),int(r.size.x*.23),Color("#ffe07a"))
	if o.get("new",false):draw_circle(Vector2(r.end.x-9,r.position.y+9),6,Color("#ff5f7d"))
	if act.is_valid() or o.has("tip"):zone(id,r,act)
	if h and o.has("tip"):tip=[o.tip,r]
func draw_tip():
	var d=tip[0]
	var body=rows_of(d[1],17,270)
	var w=300.0
	var h=52.0+body.size()*24
	var p=Vector2(clampf(tip[1].get_center().x-w*.5,10,1430-w),tip[1].position.y-h-12)
	if p.y<8:p.y=tip[1].end.y+12
	card(Rect2(p,Vector2(w,h)),Color("#0a1136"),GOLD,2,12,Color(0,0,0,.6),12)
	say(d[0],p+Vector2(w-16,24),20,d[2] if d.size()>2 else GOLD,1,w-30)
	lines(d[1],p+Vector2(w-16,52),17,270)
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
	draw_colored_polygon(q,col)
func divider(at:Vector2,w:float,a:=1.0):pic("res://art/ui/divider.png",Rect2(at.x-w*.5,at.y-w*.0155,w,w*.031),Color(1,1,1,a))
