extends RefCounted
## The travelling clothes live in joint space, so the original armour pieces
## can replace them independently on the same animated skeleton. They are the
## clothes of the walking pictures: a white vest and striped trousers for Abigail,
## the unicorn shirt for Arbel, the umbrella shirt for Avia.
const KNIT=[Color("#fdf8ef"),Color("#fbd0ee"),Color("#e8305c")]
const TRIM=[Color("#d8cdbd"),Color("#f0a9d8"),Color("#b81f45")]
const DENIM=[Color("#efe8dc"),Color("#fb77b9"),Color("#fbeadc")]
const SHOE=[Color("#ece4d8"),Color("#ef6db0"),Color("#f3dccb")]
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
	var pin=Vector2(d.sn*10,-15)
	if i==0:                          # three wooden buttons
		for y in [-21,-14,-7]:
			d.pen.draw_circle(pin+Vector2(0,y+15),2.0,INK*d.light,true,-1,true)
			d.pen.draw_circle(pin+Vector2(0,y+15),1.4,Color("#c9a274")*d.light,true,-1,true)
	elif i==1:                        # the unicorn
		seam(d,pin+Vector2(-1,1),pin+Vector2(3,3),4.0,Color.WHITE)
		seam(d,pin+Vector2(-4,-2),pin+Vector2(-6,0),2.2,Color.WHITE)
		seam(d,pin+Vector2(-4,-6),pin+Vector2(-5,-9),.9,Color("#f6c453"))
		var mane=[Color("#ff8fc0"),Color("#ffd166"),Color("#7fcdf0"),Color("#b79bf0")]
		for k in 4:d.pen.draw_circle(pin+Vector2(-2.5+k*2.1,-5+k*1.5),1.9,mane[k]*d.light,true,-1,true)
		d.pen.draw_circle(pin+Vector2(-4,-2),.8,INK*d.light,true,-1,true)
	else:                             # the umbrella and its cloud
		var top=PackedVector2Array()
		for k in 9:top.append(pin+Vector2(3,-2)+Vector2.LEFT.rotated(k*PI/8)*6.0)
		d.pen.draw_colored_polygon(top,LINING*d.light)
		seam(d,pin+Vector2(3,-2),pin+Vector2(3,5),.8,LINING)
		seam(d,pin+Vector2(-7,-6),pin+Vector2(-3,-6),1.9,LINING)

static func sleeve(d,w:Transform2D,a:Vector2,b:Vector2,cuff:bool):
	var size=[1.0,.94,.8][d.who]
	if d.who==0:                      # bare arms under the vest
		tube(d,w,a,b,5.6,Color("#f5b184"))
		return
	tube(d,w,a,b,6.6*size,KNIT[d.who])
	if cuff:
		seam(d,a.lerp(b,.83),b,6.5*size,TRIM[d.who])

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
	if d.who==0:                      # thin grey stripes
		for q in [[a,k,7.0],[k,f,5.4]]:
			var side=(q[1]-q[0]).orthogonal().normalized()
			for z in [-.62,0.0,.62]:d.pen.draw_line(q[0]+side*z*q[2],q[1]+side*z*q[2],Color("#9d958c")*d.light,1.1,true)

static func trainer(d,w:Transform2D,p:Vector2,turn:float):
	var size=[1.0,.93,.76][d.who]
	d.pen.draw_set_transform_matrix(d.frame_x*w*Transform2D(turn,Vector2.ONE*size,0,p))
	var toe=Vector2(12*d.sn,7)
	var heel=Vector2(-3*d.sn,6)
	seam(d,heel,toe,8.3,INK)
	seam(d,heel,toe,7.3,LINING)
	seam(d,heel-Vector2(0,3),toe-Vector2(0,3),6.9,SHOE[d.who])
	if d.cs>-.45:
		for y in [1,4]:seam(d,Vector2(-3+4*d.sn,y),Vector2(3+4*d.sn,y),.9,LINING)
