extends Node2D
## Draws the interface from a list of commands, rebuilt every frame by the game.
##  [id,x,y,w,h,alpha,turn,(tint),(squash)]  picture        ["$",text,x,y,size,w,colour,(align)]  words
##  ["9",id,x,y,w,h,alpha,margin]            stretchy frame  ["s",x,y,w,h,radius,fill,edge,width,glow,blur]  card
##  ["#",id,x,y,w,h,tint,region]             cut-out         ["c",id,x,y,r,u,v,ru,rv]  round window
##  ["l",a,b,colour,width]                   line            ["o",x,y,r,from,to,colour,width]  arc
var host
var font
var commands: Array = []
static var boxes={}
func attach(world):
	host=world
	font=load("res://fonts/NotoSansHebrew-Bold.ttf")
	font.fallbacks=[load("res://fonts/NotoSans-Bold.ttf")]
func stretch(id,margin):
	var key="9"+id
	if not boxes.has(key):
		var b=StyleBoxTexture.new()
		b.texture=host.assets[id]
		b.texture_margin_left=margin.x
		b.texture_margin_right=margin.x
		b.texture_margin_top=margin.y
		b.texture_margin_bottom=margin.y
		boxes[key]=b
	return boxes[key]
func card(a):
	var key=str(a.slice(5))
	if not boxes.has(key):
		if boxes.size()>500:boxes.clear()
		var b=StyleBoxFlat.new()
		b.set_corner_radius_all(a[5])
		b.corner_detail=8
		b.bg_color=Color(a[6])
		b.border_color=Color(a[7])
		b.set_border_width_all(a[8])
		if a.size()>10:
			b.shadow_color=Color(a[9])
			b.shadow_size=a[10]
		boxes[key]=b
	return boxes[key]
func _draw():
	for a in commands:
		match a[0]:
			"$":
				var at=Vector2(a[2]-a[5]*.5,a[3]+a[4]*.34)
				var how=a[7] if a.size()>7 else HORIZONTAL_ALIGNMENT_CENTER
				var tint=Color(a[6])
				if tint.get_luminance()>.42:draw_string_outline(font,at+Vector2(0,1.5),a[1],how,a[5],a[4],maxi(3,int(a[4]*.2)),Color(.03,.02,.12,.62*tint.a),3,TextServer.DIRECTION_RTL)
				draw_string(font,at,a[1],how,a[5],a[4],tint,3,TextServer.DIRECTION_RTL)
			"9":
				var k=minf(.5,a[5]/(2.15*a[7].y))
				draw_set_transform(Vector2(a[2]-a[4]*.5,a[3]-a[5]*.5),0,Vector2(k,k))
				var b=stretch(a[1],a[7])
				b.modulate_color=Color(1,1,1,a[6])
				draw_style_box(b,Rect2(Vector2.ZERO,Vector2(a[4],a[5])/k))
				draw_set_transform(Vector2.ZERO,0)
			"s":draw_style_box(card(a),Rect2(a[1]-a[3]*.5,a[2]-a[4]*.5,a[3],a[4]))
			"#":draw_texture_rect_region(host.assets[a[1]],Rect2(a[2]-a[4]*.5,a[3]-a[5]*.5,a[4],a[5]),a[7],a[6])
			"l":draw_line(a[1],a[2],Color(a[3]),a[4],true)
			"o":draw_arc(Vector2(a[1],a[2]),a[3],a[4],a[5],48,Color(a[6]),a[7],true)
			"c":
				var pts=PackedVector2Array()
				var uvs=PackedVector2Array()
				for i in 48:
					var d=Vector2.from_angle(TAU*i/48)
					pts.append(Vector2(a[2],a[3])+d*a[4])
					uvs.append(Vector2(a[5],a[6])+d*Vector2(a[7],a[8]))
				draw_colored_polygon(pts,Color.WHITE,uvs,host.assets[a[1]])
			_:
				if a.size()>8:draw_set_transform_matrix(Transform2D(0,Vector2(1,a[8]),0,Vector2(a[1],a[2]))*Transform2D(a[6],Vector2.ZERO))
				else:draw_set_transform(Vector2(a[1],a[2]),a[6])
				draw_texture_rect(host.assets[a[0]],Rect2(-absf(a[3])*.5,-a[4]*.5,a[3],a[4]),false,a[7] if a.size()>7 else Color(1,1,1,a[5]))
				draw_set_transform(Vector2.ZERO,0)
