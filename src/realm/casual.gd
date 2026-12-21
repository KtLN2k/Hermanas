extends RefCounted
## The travelling clothes live in joint space, so the original armour pieces
## can replace them independently on the same animated skeleton.
const KNIT=[Color("#ffda85"),Color("#f099be"),Color("#e96b67")]
const TRIM=[Color("#b5583d"),Color("#945184"),Color("#a23448")]
const DENIM=[Color("#42588a"),Color("#584875"),Color("#35606c")]
const LINING=Color("#fff2d7")
const INK=Color("#422b49")

static func seam(d,a:Vector2,b:Vector2,r:float,col:Color):
	if a.distance_squared_to(b)>.01:d.pen.draw_line(a,b,col*d.light,r*2,true)
	d.pen.draw_circle(a,r,col*d.light,true,-1,true)
	d.pen.draw_circle(b,r,col*d.light,true,-1,true)

static func tube(d,w:Transform2D,a:Vector2,b:Vector2,r:float,col:Color):
	d.pen.draw_set_transform_matrix(d.frame_x*w)
	seam(d,a,b,r+1,INK)
	seam(d,a,b,r,col.darkened(.23))
	var offset=Vector2(-.8,-1.0)
	seam(d,a+offset,b+offset,r-.9,col)

static func tunic(d,w:Transform2D,base:Vector2,axis:Vector2):
	var i=d.who
	var width=(.73+.27*absf(d.cs))*[1.0,.93,.8][i]
	var height=clampf(axis.length()/30,.55,1.13)
	d.pen.draw_set_transform_matrix(d.frame_x*w*Transform2D(axis.angle()+PI*.5,Vector2(width,height),0,base))
	var cloth=KNIT[i]
	var trim=TRIM[i]
	var points=PackedVector2Array([Vector2(-18,-28),Vector2(-11,-32),Vector2(11,-32),Vector2(18,-28),Vector2(16,-10),Vector2(20,7),Vector2(11,10),Vector2(-11,10),Vector2(-20,7),Vector2(-16,-10),Vector2(-18,-28)])
	d.pen.draw_colored_polygon(points.slice(0,-1),cloth*d.light)
	d.pen.draw_polyline(points,INK*d.light,2,true)
	d.pen.draw_polyline(PackedVector2Array([Vector2(-17,5),Vector2(-9,7),Vector2(9,7),Vector2(17,5)]),trim*d.light,3,true)
	seam(d,Vector2(-10,-29),Vector2(10,-29),4.4,trim)
	seam(d,Vector2(-9,-30),Vector2(9,-30),2.6,LINING)
	if d.cs<-.1:
		seam(d,Vector2(-7,-24),Vector2(7,-24),7,trim)
		seam(d,Vector2(-7,-26),Vector2(7,-26),6,cloth.lightened(.16))
		return
	var pin=Vector2(d.sn*10,-16)
	if i==0:
		var star=PackedVector2Array()
		for k in 10:star.append(pin+Vector2.UP.rotated(k*PI/5)*(7.0 if k%2==0 else 3.3))
		d.pen.draw_colored_polygon(star,trim*d.light)
		d.pen.draw_circle(pin,1.7,LINING*d.light)
	elif i==1:
		for side in [-1,1]:seam(d,pin+Vector2(3*side,-2),pin+Vector2(0,2),3.5,LINING)
	else:
		d.pen.draw_circle(pin,6,LINING*d.light,true,-1,true)
		d.pen.draw_circle(pin+Vector2(3,-2),5,cloth*d.light,true,-1,true)
	seam(d,Vector2(-8,-1),Vector2(8,-1),1.4,trim)

static func sleeve(d,w:Transform2D,a:Vector2,b:Vector2,cuff:bool):
	var size=[1.0,.94,.8][d.who]
	tube(d,w,a,b,6.6*size,KNIT[d.who])
	if cuff:
		seam(d,a.lerp(b,.83),b,6.5*size,TRIM[d.who])
		seam(d,a.lerp(b,.94),b,5.8*size,LINING)

static func hand(d,w:Transform2D,p:Vector2,skin:Color):
	d.pen.draw_set_transform_matrix(d.frame_x*w)
	var r=[5.4,5.1,4.5][d.who]
	d.pen.draw_circle(p,r+1,INK*d.light,true,-1,true)
	d.pen.draw_circle(p,r,skin*d.light,true,-1,true)
	d.pen.draw_circle(p+Vector2(-2,-2),2,skin.lightened(.34)*d.light,true,-1,true)

static func leggings(d,w:Transform2D,a:Vector2,k:Vector2,f:Vector2):
	var size=[1.0,.94,.81][d.who]
	tube(d,w,a,k,8.2*size,DENIM[d.who])
	tube(d,w,k,f,6.6*size,DENIM[d.who])
	seam(d,k.lerp(f,.87),f,6.7*size,LINING)

static func trainer(d,w:Transform2D,p:Vector2,turn:float):
	var size=[1.0,.93,.76][d.who]
	d.pen.draw_set_transform_matrix(d.frame_x*w*Transform2D(turn,Vector2.ONE*size,0,p))
	var toe=Vector2(12*d.sn,7)
	var heel=Vector2(-3*d.sn,6)
	seam(d,heel,toe,8.3,INK)
	seam(d,heel,toe,7.3,LINING)
	seam(d,heel-Vector2(0,3),toe-Vector2(0,3),6.9,TRIM[d.who])
	if d.cs>-.45:
		for y in [1,4]:seam(d,Vector2(-3+4*d.sn,y),Vector2(3+4*d.sn,y),.9,LINING)
