extends Node2D
## A painted backdrop, a moving layer behind the actors and brief contact
## effects in front. Coordinates in the moving layer are relative to the art.
const K=preload("res://src/realm/kit.gd")
const VIEWS={
	"lanterns":["twilight",1,0],"grove":["twilight",1,1],
	"bedroom":["spring",2,0],"garden":["spring",2,1],
	"desert":["spring",2,2],"coast":["spring",2,3],
	"peaks":["highlands",2,0],"ember":["highlands",2,1],
	"mines":["highlands",2,2],"temple":["highlands",2,3]}
const LIGHT={
	"lanterns":[Color("#ffe296"),[Vector2(.168,.301),Vector2(.22,.206),Vector2(.804,.308),Vector2(.875,.2)]],
	"grove":[Color("#ffdf91"),[Vector2(.13,.35)]],
	"garden":[Color("#ffbdd4"),[Vector2(.5,.49)]],
	"coast":[Color("#fff3b6"),[Vector2(.74,.46)]],
	"desert":[Color("#ffdf97"),[Vector2(.123,.27)]],
	"mines":[Color("#91fbff"),[Vector2(.14,.31),Vector2(.675,.28)]],
	"peaks":[Color("#d3faff"),[Vector2(.185,.466),Vector2(.87,.445)]],
	"ember":[Color("#ff985b"),[Vector2(.57,.12),Vector2(.19,.56),Vector2(.86,.54)]],
	"temple":[Color("#ffedb8"),[Vector2(.504,.205)]]}
var area=""
var time=0.0
var reduced=false
var glow:Texture2D

static func backdrop(where:String)->Texture2D:
	if not VIEWS.has(where):return K.pic("arena/%s.webp"%where)
	# Let the previous sheet leave memory as soon as its last scene closes.
	var cell=VIEWS[where]
	var sheet=load("res://art/realm/scenery/%s.webp"%cell[0])
	var extent=Vector2(sheet.get_width()/int(cell[1]),floori(sheet.get_height()*.5))
	var pos=Vector2(cell[2]%cell[1],floori(float(cell[2])/cell[1]))*extent
	var tile=AtlasTexture.new()
	tile.atlas=sheet
	tile.region=Rect2(pos,extent).grow(-3)
	tile.filter_clip=true
	return tile

static func fill(texture:Texture2D,r:Rect2)->Rect2:
	var ratio=r.size/texture.get_size()
	var size=texture.get_size()*maxf(ratio.x,ratio.y)
	return Rect2(r.get_center()-size*.5,size)

func attach(back:Sprite2D,where:String,quiet:bool):
	area=where.trim_prefix("lair_")
	reduced=quiet
	glow=K.pic("res://art/ui/fx_glow.png")
	back.add_child(self)
	# Use the same local coordinate system for the 2:1 and 16:9 paintings.
	scale=back.texture.get_size()/Vector2(1440,810)
	position=-back.texture.get_size()*.5
	set_process(not reduced)

func _process(dt):
	if not is_visible_in_tree():return
	time+=minf(dt,.08)
	queue_redraw()

func _draw():
	var light=LIGHT.get(area,LIGHT.lanterns)
	var color=light[0]
	var hot=area=="ember"
	var blooms=area in ["grove","garden"]
	var snow=area=="peaks"
	var beach=area=="coast"
	var i=0
	if not get_parent().has_meta("lair"):
		for lamp in light[1]:
			var p=lamp*Vector2(1440,810)
			var r=84.0 if area=="lanterns" else 178.0
			var amount=.28+.085*sin(time*2.3+i)+.035*cos(time*3.6+3*i)
			draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(color,amount))
			i+=1
	if reduced:return
	for j in (24 if beach else 32):
		var seed=j*73.67
		var speed=.56+fposmod(j*.269,.84)
		var depth=.4+fposmod(j*.71,1.0)
		var phase=time*speed+seed
		var a=.29+.28*sin(phase*1.86)
		var x=fposmod(seed*32+time*speed*23+sin(phase*.88)*24,1480)-20
		var y=fposmod(seed*37+time*speed*(46 if snow or blooms else -66 if hot else -12),850)-20
		if beach:
			var q=Vector2(360+fposmod(seed*33,920),313+fposmod(seed*79,100)+2*sin(phase))
			var length=pow(a*1.7,3)*depth*13
			if length>.5:draw_line(q-Vector2(length,0),q+Vector2(length,0),Color(1,1,.93,a),1.5,true)
		elif blooms:
			draw_set_transform(Vector2(x,y),phase*1.25,Vector2(depth,depth*(.18+.78*absf(sin(phase)))))
			draw_colored_polygon(PackedVector2Array([Vector2(-5,0),Vector2(-2,-3),Vector2(3,-2),Vector2(6,1),Vector2(0,3)]),Color(1,.78,.8,.57))
			draw_set_transform(Vector2.ZERO)
		else:
			var p=Vector2(x,y)
			var r=depth*(7.0 if snow else 12.0)
			draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),false,Color(color,a))
			draw_circle(p,depth*(2.0 if snow else 1.3),Color(color.lightened(.48),a+.1),true,-1,true)

class Contact extends Node2D:
	var age=0.0
	var tint=Color.WHITE
	var strength=1.0
	var side=-1.0
	var pace=1.0
	var glow
	func _process(dt):
		age+=dt*pace
		if age>=.46:queue_free()
		else:queue_redraw()
	func _draw():
		var f=age/.46
		var a=(1-f)*(1-f)
		var r=(52+112*f)*strength
		draw_texture_rect(glow,Rect2(-r,-r,r*2,r*2),false,Color(tint,.58*a))
		for i in 10:
			# Tiny fragments decelerate horizontally and fall under gravity.
			var v=Vector2.from_angle(i*2.4)*(.57+fmod(i*.289,.45))
			v.x+=side*.36
			v.y-=.27
			var dest=v*(1-a)*strength*94+Vector2.DOWN*age*age*340
			var start=dest-v*24*a
			draw_line(start,dest,Color(tint,a*.83),2.5*strength,true)
			draw_circle(dest,2.1*(1-f),Color(tint.lightened(.72),a),true,-1,true)

static func contact(parent,at:Vector2,color:Color,big:bool,foe:bool,rate:float):
	var burst=Contact.new()
	burst.position=at
	burst.tint=color
	burst.strength=1.35 if big else .86
	burst.side=-1 if foe else 1
	burst.pace=rate
	burst.glow=K.pic("res://art/ui/fx_glow.png")
	parent.add_child(burst)
