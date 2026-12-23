extends Node2D
## One sister as a jointed figure: real shoulders, elbows, knees and a fist closed on the weapon, posed in depth
## and painted from her own pictures. The origin is the floor between her feet.
const K=preload("res://src/realm/kit.gd")
const M=preload("res://src/realm/moves.gd")
const Casual=preload("res://src/realm/casual.gd")
const DB=preload("res://src/realm/db.gd")
var unarmed=false
const PIECE={"crown":0,"tunic":1,"cape":1,"pants":2,"gloves":3,"boots":4,"weapon":5}
enum {IDLE,WALK,RUN,ATTACK,JUMP}
enum {X,Y,Z,YAW,ROLL,LEAN,TILT,TW,NOD,TURN,HT,AR,AU,AF,AW,AB,BR,BU,BF,BW,BB,LR,LU,LF,LP,RR,RU,RF,RP,TWO,DRAW,ARR,GLOW,TRAIL,EYE,MOUTH,OB,LIFT,PROP}
# Storybook proportions: short legs and a big head. The painted limbs were cut for a taller figure (G0).
const G=[
 {"sh":84.0,"hip":56.0,"th":22.5,"ca":20.5,"ank":13.0,"neck":90.0,"sx":16.0,"hx":9.5,"up":17.5,"fo":15.0,"m":.90,"tip":68.0,"mid":30.0},
 {"sh":79.0,"hip":53.0,"th":21.0,"ca":19.5,"ank":12.5,"neck":85.5,"sx":14.8,"hx":9.0,"up":16.8,"fo":14.2,"m":.86,"tip":34.0,"mid":9.0},
 {"sh":68.0,"hip":47.0,"th":19.0,"ca":17.5,"ank":10.5,"neck":74.0,"sx":13.0,"hx":7.5,"up":14.6,"fo":12.8,"m":.667,"tip":30.0,"mid":10.0}]
const G0=[{"th":31.5,"ca":28.5,"up":20.0,"fo":17.0,"body":30.1},{"th":29.0,"ca":26.0,"up":19.0,"fo":15.5,"body":27.0},{"th":23.0,"ca":20.0,"up":15.3,"fo":13.4,"body":21.1}]
# Local coordinates relative to the neck anchor in each painted head.
# The rear quarter of the younger sisters has no visible eye.
const HEAD_SCALE=[1.17,1.15,1.05]
const EYES=[
 [[[-7.9,-21.9],[8.7,-21.9]],[[2.4,-22.2],[16.1,-22.8]],[[13.7,-22]],[]],
 [[[-7.5,-18.3],[6.8,-18.8]],[[1.2,-16.6],[13.6,-18.4]],[[12.8,-16.9]],[]],
 [[[-7.8,-19.7],[7.8,-20.2]],[[2,-18.5],[14.9,-19.5]],[[14.9,-19]],[]]]
const LIPS=[[[0,-7.4],[9.4,-9.4],[16.4,-9.9]],[[0,-5.9],[6.8,-5.9],[15.1,-6]],[[0,-6.2],[8.1,-6.6],[17.8,-7.6]]]
const SKIN=[Color("#f3a878"),Color("#f3a878"),Color("#f0a272")]
const HUE=[Color(.45,.72,1),Color(1,.5,.78),Color(.55,1,.62)]
static var atlas={}
var who=0                 # whose body moves: 0 casts, 1 runs in, 2 shoots
var hero=0                # whose picture is shown: 3-6 are friends, each one painted card
var outfit=0
var wear=[0,0,0,0,0,0]
var anim=IDLE
var clip="idle"
var time=0.0
var speed=1.0
var stay=false             # keeps the last pose of a clip
var then=""
var dir=0
var t=0.0                  # eighths of a step, for walking and for jumps the world drives
var rate=7.0
var loop=true
var moving=false           # when true the world advances the steps by distance, so feet never slide
var fighting=false
var lively=true            # plays little habits when nothing happens
var home_clip=""           # the pose she returns to after a movement
var calm=6.0
var air=0.0
var light=Color.WHITE
var aura=true
var shade=1.0
var prop                   # a picture held in the free hand
var sets=[]
var head
var blob
var pose:PackedFloat32Array
var past:PackedFloat32Array
var mix=1.0
var mixing=.12
var yaw=0.0
var head_angle=0.0
# Facing is continuous on the ground plane. Only the drawing layers are mirrored.
var bank=0.0
var breeze=0.0
var running_mix=0.0
var stride_origin=Vector2.ZERO
var mir=1.0
var P:PackedFloat32Array
var cloth=Vector2.ZERO
var cloth_v=Vector2.ZERO
var hair=Vector2.ZERO
var hair_v=Vector2.ZERO
var last=null
var pace=0.0
var blink=2.0
var eyelid=0.0
var polish=0
var sketch=null           # a frame-by-frame drawing that shows her instead (town and field)
# A portrait paints to the UI canvas so dialogue, tooltips and transitions can cover it.
var pen:Node2D
var frame_x=Transform2D.IDENTITY
var clock=0.0
var trails=[[],[]]
var gl
var cs=1.0
var sn=0.0
var B={}                   # solved joints of this moment
class Glow extends Node2D:
	var d
	func _draw():
		if d.sketch==null and d.hero<3:d.shine(self)
static func sheet(who_:int,set_:int)->Array:
	var key="%d_%s"%[who_,"head" if set_<0 else str(set_)]
	if not atlas.has(key):atlas[key]=[load("res://art/realm/rig/"+key+".webp"),JSON.parse_string(FileAccess.get_file_as_string("res://art/realm/rig/"+key+".json"))]
	return atlas[key]
static func tidy(keep:Array):
	for k in atlas.keys():if not k in keep:atlas.erase(k)
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	blob=K.pic("res://art/ui/fx_glow.png")
	material=K.alive()
	gl=Glow.new()
	gl.d=self
	gl.material=K.glow()
	gl.z_index=1
	add_child(gl)
	clock=randf()*9
	blink=randf_range(.8,4.2)
func dress(w:int,eq:Array,weapon_up:=0):
	polish=weapon_up
	hero=w
	who=DB.STYLE[w]
	wear=eq.duplicate()
	if w>2:
		var t=DB.tier_of(int(eq[1])) if int(eq[1])>=0 else 0
		outfit=0 if t<4 else 1 if t<7 else 2
	sets=[]
	for i in 6:sets.append(sheet(who,maxi(0,wear[i]) if w<3 else 0))
	head=sheet(who,-1)
	P=M.base(who,fighting).duplicate()
	pose=P.duplicate()
	past=P.duplicate()
	aim_at()
	yaw=goal()
	head_angle=yaw
	solve()
	queue_redraw()
func keys()->Array:
	var out=["%d_head"%who]
	for i in 6:out.append("%d_%d"%[who,maxi(0,wear[i]) if hero<3 else 0])
	return out
## The old simple calls: standing, walking, running, her own attack and a jump.
func play(a:int,again:=true,r:=0.0):
	if anim==a and loop and again and clip in ["idle","walk","run"]:return
	var was=anim
	anim=a
	loop=again
	rate=r if r>0 else [6.5,9.0,12.0,12.0,12.0][a]
	if not (a in [WALK,RUN] and was in [WALK,RUN]):
		t=0.0
		stride_origin=position
	start(["idle","walk","run",["zap","slash","shoot"][who],"jump"][a],1.0,.1 if a in [WALK,RUN] else .14)
## Plays a movement by name; afterwards she returns to standing unless told to stay.
func act(n:String,s:=1.0,hold:=false,after:=""):
	anim=ATTACK
	loop=false
	moving=false
	t=0
	stay=hold
	start(n,s,.07 if fighting else .12)
	then=after
func start(n:String,s:float,m:float):
	past=P.duplicate()
	clip=n
	time=0
	speed=s
	mix=0
	mixing=m
	then=""
	if n in ["idle","walk","run"]:stay=false
	calm=randf_range(4.5,9.5)
	if M.CLIPS.has(n):pose=M.at(M.clip(who,n),0,pose)
	elif n=="idle":pose=M.base(who,fighting).duplicate()
	for c in [AW,BW,YAW,ROLL]:past[c]=pose[c]+wrapf(past[c]-pose[c],-180,180)
func done()->bool:return not M.CLIPS.has(clip) or time>=M.clip(who,clip)[1]
func frame()->int:return int(t)%8 if loop else mini(7,int(t))
func flash(d:=.3):
	material.set_shader_parameter("flash",.75)
	create_tween().tween_method(func(v):material.set_shader_parameter("flash",v),.75,0.0,d)
func goal()->float:return (8-dir if dir>4 else dir)*45.0
func aim_at():mir=-1.0 if dir>4 else 1.0
func snap_facing(direction:int):
	dir=posmod(direction,8)
	aim_at()
	yaw=goal()
	head_angle=yaw

func steer(dt:float):
	var heading=yaw*mir
	var delta=wrapf(dir*45.0-heading,-180.0,180.0)
	if absf(delta)<.45:heading+=delta
	else:heading+=delta*(1.0-exp(-dt*21.0))
	heading=wrapf(heading,-180.0,180.0)
	var side=signf(heading)
	# Keep the previous hand at a pole, where either mirror is equivalent.
	if absf(heading)<.01 or absf(heading)>179.99:side=mir
	if side!=mir:
		mir=side
		cloth.x*=-1
		cloth_v.x*=-1
		hair.x*=-1
		hair_v.x*=-1
		last=null
		trails=[[],[]]
	yaw=absf(heading)
	var lean=clampf(delta*.11,-8.0,8.0) if moving and anim in [WALK,RUN] else 0.0
	bank=lerpf(bank,lean,1.0-exp(-dt*12.0))

func _process(dt):
	if not is_visible_in_tree():return
	advance(dt)
	queue_redraw()
	gl.queue_redraw()
func advance(dt):
	dt=minf(dt,.05)
	clock+=dt
	steer(dt)
	think(dt)
	mix=minf(1,mix+dt/maxf(.01,mixing))
	var q=mix*mix*(3-2*mix)
	if P.size()!=pose.size():P=pose.duplicate()
	for i in P.size():P[i]=past[i]+(pose[i]-past[i])*q
	blinking(dt)
	solve()
	swing(dt)
func think(dt):
	match clip:
		"idle":
			time+=dt
			pose=M.base(who,fighting).duplicate()
			var b=sin(clock*(3.4 if fighting else 2.1))
			pose[Y]+=(-1.6-1.6*b if fighting else -.5-.5*b)
			pose[LEAN]+=b*.9
			pose[AU]+=b*.022
			pose[BU]+=b*.028
			pose[AW]+=b*1.6
			pose[BW]+=b*1.6
			pose[TILT]+=sin(clock*.8)*1.3
			pose[X]+=sin(clock*.8)*.9
			pose[HT]+=sin(clock*.63+1)*2.2
			pose[NOD]+=sin(clock*1.05)*1.2
			# Stagger the hand and shoulder arcs. The weapon hand casts, balances
			# the paired blades, or carries the bow clear of the archer's face.
			var phase=clock*(2.8 if fighting else 1.45)+who*2.2
			var glide=sin(phase)
			var follow=sin(phase-.55)
			pose[TW]+=glide*(2.3 if fighting else 1.25)
			pose[TURN]-=follow*2.0
			match who:
				0:
					pose[AU]+=.04*glide
					pose[AB]+=follow*2.0
					pose[BR]+=.028*follow
				1:
					pose[AW]+=glide*4.0
					pose[BW]-=follow*4.0
					pose[TILT]+=follow*1.2
					pose[AF]+=.046*glide
				2:
					pose[AR]+=.045+.028*glide
					pose[BF]+=.042*follow
					pose[AB]+=1.9*follow
			if unarmed:
				pose[AR]=.18+.025*glide
				pose[BR]=.18-.025*follow
				pose[AU]=-.92+b*.015
				pose[BU]=-.92-b*.015
				pose[AF]=.13+.06*glide
				pose[BF]=.13-.06*follow
			if lively and not fighting and time>calm:act(["fidget%d"%who,"look","stretch","fidget%d"%who][randi()%4])
		"walk","run":
			if fighting and not moving:
				# Combat tweens ease in and out. Match the boots to the traversed arc.
				var cycle=140.0*scale.x*lerpf(.65,1.0,G[who].m)
				t+=position.distance_to(stride_origin)*8.0/cycle
				stride_origin=position
			elif not moving:t+=dt*rate
			running_mix=move_toward(running_mix,1.0 if clip=="run" else 0.0,dt*6.5)
			stride(t/8.0)
			pose[TILT]+=bank
			pose[HT]-=bank*.6
			pose[TURN]+=bank*.8
		_:
			var c=M.clip(who,clip)
			if moving:time=clampf(t/8.0,0,1)*c[1]
			else:time+=dt*speed
			if c[0] and not moving:pose=M.at(c,fmod(time,c[1]),pose)
			else:
				pose=M.at(c,time,pose)
				if time>=c[1] and not stay and not moving:
					if then!="":
						var n=then
						act(n,speed,true)
					elif home_clip!="":act(home_clip,1,true)
					else:play(IDLE)
## Walking and running grow out of the legs: each foot rolls, pushes off and swings through.
func stride(p:float):
	pose=M.base(who,false).duplicate()
	var a=lerpf(21,30,running_mix)
	var st=lerpf(.56,.4,running_mix)
	for side in 2:
		var f=fposmod(p+side*.5,1.0)
		var z
		var u=0.0
		var pit
		if f<st:
			var q=f/st
			z=a*(1-2*q)
			pit=lerpf(-12,0,minf(1,q*3)) if q<.6 else lerpf(0,34,smoothstep(.6,1,q))
			if q>.6:u=(q-.6)*8
		else:
			var q=(f-st)/(1-st)
			z=-a*cos(PI*q)
			u=3.2*(1-q)+sin(PI*(q+.15*sin(PI*q)))*lerpf(7,19,running_mix)
			pit=lerpf(34,-12,q)+sin(PI*q)*lerpf(9,29,running_mix)
		pose[RF if side==0 else LF]=z
		pose[RU if side==0 else LU]=u
		pose[RP if side==0 else LP]=pit
		pose[RR if side==0 else LR]=-2.5
	var w=cos(p*TAU)
	var b=cos(p*TAU*2)
	# Blend the upper body at the same gait phase as the legs, even if
	# the player releases sprint in the middle of a stride.
	var base=pose.duplicate() if running_mix>0 and running_mix<1 else PackedFloat32Array()
	var sprint=PackedFloat32Array()
	if running_mix>0:
		pose[Y]=-6.5-4.0*cos((p-.2)*TAU*2)
		pose[LEAN]=[14,25,15][who]
		pose[NOD]=[-5,-12,-5][who]
		pose[TW]=-w*[13,7,15][who]
		pose[TILT]=sin(p*TAU)*2.0
		pose[LIFT]=.55
		pose[BR]=.3
		pose[BU]=-.5+absf(w)*.12
		pose[BF]=.1+w*.62
		match who:
			0:
				pose[AR]=.4
				pose[AU]=-.5
				pose[AF]=.36-w*.22
				pose[AW]=34-w*6
				pose[AB]=6
			1:
				pose[AR]=.42
				pose[AU]=-.34+b*.04
				pose[AF]=-.66
				pose[AW]=-98+b*4
				pose[AB]=16
				pose[BR]=.42
				pose[BU]=-.34-b*.04
				pose[BF]=-.66
				pose[BW]=-98-b*4
				pose[BB]=16
			2:
				pose[AR]=.38
				pose[AU]=-.66
				pose[AF]=.2-w*.26
				pose[AW]=8-w*6
	if running_mix<1:
		if running_mix>0:
			sprint=pose
			pose=base
		pose[Y]=-3.4-1.7*b
		pose[LEAN]=3
		pose[TW]=-w*9
		pose[TILT]=sin(p*TAU)*2.4
		pose[X]=sin(p*TAU)*1.4
		pose[NOD]=b*1.4
		pose[HT]=-sin(p*TAU)*1.5
		pose[LIFT]=.16
		pose[BU]=-.86
		pose[BF]=.08+w*.42
		if who==1:
			pose[AF]=.1-w*.36
			pose[AU]=-.82
			pose[AW]=50-w*12
			pose[BW]=50+w*12
		else:
			pose[AF]=pose[AF]-w*.14
			pose[AW]=pose[AW]+w*5
		if not sprint.is_empty():
			var blend=smoothstep(0,1,running_mix)
			for j in pose.size():pose[j]=lerpf(pose[j],sprint[j],blend)
func blinking(dt):
	blink-=dt
	if blink<0:blink=randf_range(2.0,5.0)
	# A fast close, a short hold, and a slower return. Keep the authored joy/sleep pose.
	eyelid=maxf(clampf(P[EYE],0,1),smoothstep(.205,.128,blink)*smoothstep(.0,.105,blink))
func v3(i:int)->Vector3:return Vector3(P[i],P[i+1],P[i+2])
func pj(v:Vector3)->Vector2:return Vector2(v.x*cs+v.z*sn,-v.y+(v.z*cs-v.x*sn)*.2)
func depth(v:Vector3)->float:return v.z*cs-v.x*sn
static func bend(a:Vector3,b:Vector3,l1:float,l2:float,pole:Vector3)->Array:
	var d=b-a
	var n=d.length()
	var u=d/maxf(n,.001)
	n=clampf(n,absf(l1-l2)+.6,l1+l2-.15)
	var x=(l1*l1-l2*l2+n*n)/(2*n)
	var h=sqrt(maxf(0,l1*l1-x*x))
	var p=(pole-u*pole.dot(u)).normalized()
	return [a+u*x+p*h,a+u*n]
## Works out where every joint is.
func solve():
	var g=G[who]
	var m=g.m
	var th=deg_to_rad(yaw+P[YAW])
	cs=cos(th)
	sn=sin(th)
	var root=Vector3(P[X]*m,g.hip+P[Y]*m,P[Z]*m)
	var foot=[Vector3(g.hx+P[RR]*m,g.ank+P[RU]*m,P[RF]*m),Vector3(-g.hx-P[LR]*m,g.ank+P[LU]*m,P[LF]*m)]
	var full=g.th+g.ca-.2
	if P[Y]<1:
		for i in 2:
			var h=root+Vector3(g.hx*(1-2*i),0,0)-foot[i]
			root.y=minf(root.y,foot[i].y+sqrt(maxf(1,full*full-h.x*h.x-h.z*h.z)))
	var le=deg_to_rad(P[LEAN])
	var ti=deg_to_rad(P[TILT])
	var up=Vector3(sin(ti),cos(le)*cos(ti),sin(le)).normalized()
	var tw=deg_to_rad(P[TW])
	var R=Vector3(cos(tw),0,sin(tw))
	var F=Vector3(-sin(tw),0,cos(tw))
	var chest=root+up*(g.sh-g.hip)
	var neck=root+up*(g.neck-g.hip-1.35)
	var arm=g.up+g.fo+5.0
	var sa=chest+R*g.sx
	var sb=chest-R*g.sx
	var ha=sa+(R*P[AR]+Vector3.UP*P[AU]+F*P[AF])*arm
	var hb=sb+(-R*P[BR]+Vector3.UP*P[BU]+F*P[BF])*arm
	var aw=deg_to_rad(P[AW])
	var ab=deg_to_rad(P[AB])
	var wa=R*sin(ab)+(Vector3.UP*cos(aw)+F*sin(aw))*cos(ab)
	var ea=bend(sa,ha,g.up,g.fo+5.0,R*.6-Vector3.UP*.75-F*.6)
	ha=ea[1]
	var pb=-R*.6-Vector3.UP*.75-F*.6
	var aimv=F*cos(aw)-Vector3.UP*sin(aw)
	var nock=ha
	if who==2:
		nock=ha-aimv*lerpf(-sets[5][1].string[4],arm*1.0,P[DRAW])
		pb=pb.lerp(-R*.9+Vector3.UP*.12-F*.5,P[TWO])
	if P[TWO]>0:hb=hb.lerp(nock if who==2 else ha-wa*11.0,P[TWO])
	var eb=bend(sb,hb,g.up,g.fo+5.0,pb)
	hb=eb[1]
	var bw=deg_to_rad(P[BW])
	var bb=deg_to_rad(P[BB])
	var wb=-R*sin(bb)+(Vector3.UP*cos(bw)+F*sin(bw))*cos(bb)
	var legs=[]
	for i in 2:
		var h=root+Vector3(g.hx*(1-2*i),0,0)
		var k=bend(h,foot[i],g.th,g.ca,Vector3(.12*(1-2*i),0,1))
		legs.append([h,k[0],k[1]])
	B={"root":root,"up":up,"R":R,"F":F,"chest":chest,"neck":neck,"a":[sa,ea[0],ha],"b":[sb,eb[0],hb],"wa":wa,"wb":wb,"aim":aimv,"nock":nock,"legs":legs}
func whole()->Transform2D:
	var x=Transform2D(0,Vector2(mir,1),0,Vector2(0,-air))
	if P[ROLL]!=0:
		var c=pj(B.root)
		x=x*Transform2D(deg_to_rad(P[ROLL]),c)*Transform2D(0,-c)
	return x
func tip(b:int,far:float)->Vector2:
	var h=B.a[2] if b==0 else B.b[2]
	var w=B.wa if b==0 else B.wb
	return whole()*pj(h+w*far)
## Cloth and hair follow with a delay, and the weapons leave a ribbon of light.
func swing(dt):
	if not is_inside_tree():return
	var x=get_global_transform()
	var now=x*(whole()*pj(B.chest))
	var v=Vector2.ZERO
	if last!=null and dt>0:v=(now-last)/dt/maxf(.05,absf(x.get_scale().x))
	if v.length()>2600:v=Vector2.ZERO
	last=now
	v.x*=mir
	pace=lerpf(pace,clampf(v.length()/330.0,0,1.4),1.0-exp(-dt*9))
	var gust=sin(clock*1.7)*.6+sin(clock*2.9+1)*.4
	var to=Vector2(-v.x*.085,-v.y*.05).limit_length(34)+Vector2(gust*1.6+breeze*mir*9,0)
	var locks=Vector2(-v.x*.045,-v.y*.04).limit_length(15)+Vector2(gust*.6+breeze*mir*3,0)
	# Integrate the two springs at the same cadence on 30/60/120 Hz screens.
	var steps=maxi(1,ceili(dt*120-.0001))
	var h=dt/steps
	for j in steps:
		cloth_v+=((to-cloth)*120.0-cloth_v*11.0)*h
		cloth=(cloth+cloth_v*h).limit_length(46)
		hair_v+=((locks-hair)*170.0-hair_v*10.0)*h
		hair=(hair+hair_v*h).limit_length(20)
	var want=int(round(P[TRAIL]))
	for b in 2:
		var l=trails[b]
		if aura and (want==b+1 or want==3):l.push_front([x*tip(b,G[who].tip),x*tip(b,G[who].mid),0.0])
		var i=0
		while i<l.size():
			l[i][2]+=dt
			if l[i][2]>.17:
				l.resize(i)
				break
			i+=1
# ---------------------------------------------------------------- painting
static func seen(a:float)->Array:
	var k=posmod(int(round(a/45.0)),8)
	return [k,1.0] if k<=4 else [8-k,-1.0]
func part(src:Array,n:String,x:Transform2D):
	var r=src[1][n]
	pen.draw_set_transform_matrix(frame_x*x)
	pen.draw_texture_rect_region(src[0],Rect2(-r[4]/r[6],-r[5]/r[6],r[2]/r[6],r[3]/r[6]),Rect2(r[0],r[1],r[2],r[3]),light)
func limb(src:Array,n:String,a:Vector2,b:Vector2,l:float,w:Transform2D,f:=1.0):
	var d=b-a
	part(src,n,w*Transform2D(d.angle()-PI*.5,Vector2(f,clampf(d.length()/l,.3,1.15)),0,a))
func _draw():
	if sketch==null:paint(self,Transform2D.IDENTITY)
const TALL=[0,0,0,150.0,160.0,140.0,138.0]+DB.More.TALL
const WALKS=[3,5,6]                # who has a painted walk; the others hop along
## How a friend's card leans, hops and turns for the movement the hidden puppet is playing.
## `cell` is the part of the picture, `size` the height of the whole picture on the map.
func card()->Dictionary:
	var o={"tex":K.pic("friend/%d_%d.webp"%[hero,outfit]),"cell":Rect2(0,0,1,1),"size":TALL[hero],"foot":.012,"tilt":0.0,"lift":air,"st":Vector2.ONE,"flip":false}
	var going=anim in [WALK,RUN,JUMP] and clip in ["walk","run","jump"]
	var side="S" if dir in [0,1,7] and not going else ["S","E","E","E","N","W","W","W"][dir]
	if hero in WALKS and (going or side!="S"):
		o.tex=K.pic("friend/%d_%d_walk.webp"%[hero,outfit])
		var f=int(fposmod(t,8.0)*.5)%4 if going else 1
		o.cell=Rect2(f*.25,{"S":0,"E":1,"N":2,"W":3}[side]*.25,.25,.25)
		o.size=TALL[hero]*1.07
		o.foot=.043
	elif dir in [5,6,7]:o.flip=true
	if hero==12:                       # a shadow never quite touches the ground
		o.lift+=16.0+4.0*sin(clock*2.1)
	if going:
		var s=t/8.0*TAU
		o.tilt=sin(s*2.0)*(5.0 if clip=="run" else 3.2)
		o.lift+=absf(sin(s))*(9.0 if clip=="run" else 5.0)
		return o
	var k=clampf(time/maxf(.05,M.clip(who,clip)[1]),0,1) if M.CLIPS.has(clip) else 0.0
	var way=-1.0 if dir>4 else 1.0
	match clip:
		"down":
			o.tilt=-82.0*smoothstep(0,.6,k)
			o.st=Vector2(1,1-.1*k)
		"rise":o.tilt=-82.0*(1.0-smoothstep(0,.8,k))
		"hit":o.tilt=-way*15.0*sin(k*PI)
		"spin":o.st=Vector2(cos(k*TAU*2.0),1)
		"slash","slash2","dash","swing","throw","shoot","loose","zap","cast","grand0","aid","wish":
			o.tilt=way*(-9.0*sin(minf(1,k*2.6)*PI) if k<.385 else 19.0*sin((k-.385)/.615*PI))
			o.lift+=10.0*sin(k*PI)
			o.st=Vector2(1.0-.05*sin(k*PI),1.0+.07*sin(k*PI))
		"leap":o.lift+=74.0*sin(k*PI)
		"back0","back1","back2":o.tilt=-way*10.0*sin(k*PI)
		"hold0","aim","aimup","fade":
			o.st=Vector2(.97,1.05+.012*sin(clock*17.0))
			o.lift+=4.0
			o.tilt=sin(clock*15.0)*1.1
		"guard0","guard1","guard2":o.st=Vector2(1.05,.95+.008*sin(clock*3.0))
		"tired":
			o.tilt=way*6.0
			o.st=Vector2(1.02,.95+.02*sin(clock*3.0))
		"cheer0","cheer1","cheer2","wave","show","surprise":
			o.lift+=absf(sin(clock*6.0))*20.0
			o.tilt=sin(clock*6.0)*7.0
		_:
			o.st=Vector2(1,1.0+.012*sin(clock*2.4))
			o.tilt=sin(clock*1.3)*1.2
	return o
func paint_card():
	var q=card()
	var s=q.size
	pen.draw_set_transform_matrix(frame_x)
	pen.draw_texture_rect(blob,Rect2(-50,-15,100,33),false,Color(.07,.04,.18,.6*shade))
	pen.draw_set_transform_matrix(frame_x*Transform2D(deg_to_rad(q.tilt),Vector2(q.st.x*(-1 if q.flip else 1),q.st.y),0,Vector2(0,-q.lift)))
	var px=q.tex.get_size()
	pen.draw_texture_rect_region(q.tex,Rect2(-s*.5,-s*(1-q.foot),s,s),Rect2(q.cell.position*px,q.cell.size*px),light)
	pen.draw_set_transform(Vector2.ZERO)
	pen=null
func paint(target:Node2D,at:Transform2D):
	if hero>2:
		pen=target
		frame_x=at
		paint_card()
		return
	if sets.is_empty() or B.is_empty():return
	pen=target
	frame_x=at
	var s=1.0-clampf((air+maxf(0,P[Y]))/260.0,0,.55)
	pen.draw_set_transform_matrix(frame_x)
	var k=G[who].m*.4+.6
	pen.draw_texture_rect(blob,Rect2(-54*s*k,-18*s*k+3,108*s*k,36*s*k),false,Color(.07,.04,.18,.62*shade*s))
	var w=whole()
	# Keep the collar connected when leaning back. Draw behind the tunic.
	pen.draw_set_transform_matrix(frame_x*w)
	pen.draw_line(pj(B.chest),pj(B.neck)+Vector2.UP*5,SKIN[who].darkened(.22)*light,10*HEAD_SCALE[who],true)
	var todo=[[0.0,0],[10.0,1],[-40.0 if cs>.2 else 7.0 if cs<-.35 else -9.0,2]]
	for i in 2:
		var a=B.a if i==0 else B.b
		todo.append([depth((a[0]+a[1])*.5-B.root)+1.6,3+i])
		todo.append([depth(a[2]-B.root)*.9+2.2,5+i])
		var l=B.legs[i]
		var z=depth(l[1]-B.root)
		todo.append([-20.0+depth(l[0]-B.root)*.2 if z<13 or cs<.5 else 1.0,7+i])
	todo.sort_custom(func(a,b):return a[0]<b[0])
	for q in todo:
		match q[1]:
			0:trunk(w)
			1:face(w)
			2:cape(w)
			3,4:upper(q[1]-3,w)
			5,6:lower(q[1]-5,w)
			7,8:leg(q[1]-7,w)
	pen.draw_set_transform_matrix(frame_x)
	if pen!=self:lustre(pen)
	pen.draw_set_transform(Vector2.ZERO)
	pen=null
func trunk(w:Transform2D):
	var v=seen(yaw+P[YAW]+P[TW]*.4)
	var a=pj(B.root)
	var d=pj(B.chest)-a
	if wear[1]<0:
		Casual.tunic(self,w,a,d)
		return
	part(sets[1],"body%d"%v[0],w*Transform2D(d.angle()+PI*.5,Vector2(v[1],clampf(d.length()/G0[who].body,.6,1.1)),0,a))
func leg(i:int,w:Transform2D):
	var l=B.legs[i]
	var a=pj(l[0])
	var k=pj(l[1])
	var f=pj(l[2])
	var v=seen(yaw+P[YAW])
	var side=1.0 if a.x>=pj(B.root).x else -1.0
	if v[0]==2:side=v[1]
	if wear[2]<0:Casual.leggings(self,w,a,k,f)
	else:
		limb(sets[2],"thigh",a,k,G0[who].th,w,side)
		limb(sets[2],"shin",k,f,G0[who].ca,w,side)
	var pit=deg_to_rad(P[RP] if i==0 else P[LP])
	var n="boot0" if v[0]==0 else "boot4" if v[0]==4 else "boot2"
	var sx=side if v[0] in [0,4] else v[1]*(1.0 if v[0]==2 else .9)
	var turn=pit*(sn if v[0] in [1,2,3] else 0.0)
	if wear[4]<0:Casual.trainer(self,w,f,turn)
	else:part(sets[4],n,w*Transform2D(turn,Vector2(sx,1.0-absf(sin(pit))*.22*absf(cs)),0,f))
func upper(i:int,w:Transform2D):
	var a=B.a if i==0 else B.b
	var p=pj(a[0])
	if wear[1]<0:
		Casual.sleeve(self,w,p,pj(a[1]),false)
		return
	limb(sets[1],"upper",p,pj(a[1]),G0[who].up,w)
	part(sets[1],"pad",w*Transform2D((pj(a[1])-p).angle()*.35-PI*.175,Vector2(1.0 if p.x>=pj(B.chest).x else -1.0,1),0,p))
func lower(i:int,w:Transform2D):
	var a=B.a if i==0 else B.b
	var g=G[who]
	var e=a[1]
	var d=(a[2]-e).normalized()
	var p=pj(e)
	var h=pj(a[2])
	var q=h-p
	if wear[1]<0:Casual.sleeve(self,w,p,pj(e+d*g.fo),true)
	else:limb(sets[1],"fore",p,pj(e+d*g.fo),g.fo,w)
	var empty=unarmed or (i==1 and P[OB]>.5)
	var gx=w*Transform2D(q.angle()-PI*.5,Vector2(-1.0 if i==0 else 1.0,clampf(q.length()/(g.fo+5.0),.45,1)),0,pj(e+d*(g.fo-6.0)))
	if empty:
		if wear[3]<0:Casual.hand(self,w,h,SKIN[who])
		else:part(sets[3],"open",gx)
		if i==1 and P[PROP]>.5 and prop:held(w,h+q.normalized()*9)
		return
	if wear[3]>=0:part(sets[3],"cuff",gx)
	var an=q.angle()-PI*.5
	if i==0 or who==1:
		var v=B.wa if i==0 else B.wb
		var s=pj(v)-pj(Vector3.ZERO)
		an=s.angle()+PI*.5
		var long=clampf(s.length(),.5,1.08)
		if who==2:
			var ax=B.aim.x*cs+B.aim.z*sn
			var wide=(1.0 if ax>=-.12 else -1.0)*clampf(absf(ax),.62,1.0)
			var bow=w*Transform2D(an,Vector2(wide*(1+P[DRAW]*.1),long*(1-P[DRAW]*.07)),0,h)
			var st=sets[5][1].string
			var top=bow*Vector2(st[4],st[5])
			var low=bow*Vector2(st[4],st[6])
			var mid=w*pj(B.nock) if P[TWO]>.6 else (top+low)*.5
			pen.draw_set_transform_matrix(frame_x)
			for c in [[2.4,Color(.2,.08,.12,light.a)],[1.1,Color(1,.95,.8,light.a)]]:pen.draw_polyline(PackedVector2Array([top,mid,low]),c[1],c[0],true)
			part(sets[5],"weapon",bow)
			if P[ARR]>.5:
				var to=w*h-mid
				part(sets[5],"arrow",Transform2D(to.angle(),Vector2(1,1),0,mid))
		else:part(sets[5],"weapon",w*Transform2D(an,Vector2(1,long),0,h))
	elif P[PROP]>.5 and prop:held(w,h+Vector2(0,-12))
	if wear[3]<0:Casual.hand(self,w,h,SKIN[who])
	else:part(sets[3],"fist",w*Transform2D(an,Vector2(1.0 if i==0 else -1.0,1)*[.90,.86,.76][who],0,h))
func held(w:Transform2D,p:Vector2):
	var s=30.0/maxf(prop.get_width(),prop.get_height())
	pen.draw_set_transform_matrix(frame_x*w*Transform2D(0,Vector2(s*mir,s),0,p))
	pen.draw_texture(prop,-prop.get_size()*.5,light)
func net(tex:Texture2D,r:Array,cols:int,rows:int,f:Callable):
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	var ids=PackedInt32Array()
	var z=tex.get_size()
	for y in rows+1:
		for x in cols+1:
			var q=Vector2(float(x)/cols,float(y)/rows)
			pts.append(f.call(q))
			uv.append(Vector2(r[0]+q.x*r[2],r[1]+q.y*r[3])/z)
			if x<cols and y<rows:
				var i=y*(cols+1)+x
				ids.append_array([i,i+1,i+cols+1,i+1,i+cols+2,i+cols+1])
	RenderingServer.canvas_item_add_triangle_array(pen.get_canvas_item(),ids,pts,PackedColorArray([light]),uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
func cape(w:Transform2D):
	if wear[1]<0:return
	var r=sets[1][1]["back" if cs<-.35 else "cape"]
	var wd=r[2]/r[6]
	var hg=r[3]/r[6]
	var top=B.chest+B.up*1.5-B.F*5.0
	var rx=B.R.x*cs+B.R.z*sn
	var wf=sqrt(rx*rx+.3*(1-rx*rx))*(1.0 if rx>=-.05 else -1.0)
	var back=pj(-B.F)-pj(Vector3.ZERO)
	var o=pj(top)
	var lift=P[LIFT]*.3+pace*.16
	var hang=Vector2(0,1).lerp(Vector2((pj(B.root)-pj(B.chest)).x,30).normalized(),.35)
	var fl=.8+pace*3.4+P[LIFT]*2.2
	pen.draw_set_transform_matrix(frame_x*w)
	net(sets[1][0],r,5,7,func(q):
		var v=q.y
		var c=v*v*(1.6-.6*v)
		var wave=sin(clock*(4.2+pace*5)-v*4.2+q.x*2.4)*fl*v
		var p=o+hang*hg*v*(1.0-lift*v*.55)+Vector2((q.x-.5)*wd*wf*(1+lift*.25*v),0)
		p+=back*Vector2(1,.7)*(v*hg*(.1+lift*.95)+3*v)
		return p+cloth*c*Vector2(1,.6)+Vector2(wave*.7,absf(wave)*-.35+wave*(q.x-.5)*.9))
func face(w:Transform2D):
	var heading=yaw+P[YAW]+P[TW]*.5+P[TURN]
	# A few degrees of hysteresis keep adjacent painted views from
	# flickering when a breathing or thinking pose crosses their boundary.
	if absf(wrapf(heading-head_angle,-180,180))>25.5:
		head_angle=roundf(heading/45)*45
	var v=seen(head_angle)
	var n=int(v[0])
	var f=v[1]
	var o=pj(B.neck)
	var up=pj(B.neck)-pj(B.chest)
	var tilt=(up.angle()+PI*.5)*.35+deg_to_rad(P[HT]*maxf(.35,absf(cs))+P[NOD]*sn)
	o.x+=sin(deg_to_rad(heading))*2.1
	o.y+=P[NOD]*.12*cs
	var x=w*Transform2D(tilt,Vector2(f,1)*HEAD_SCALE[who],0,o)
	var r=head[1]["head%d"%n]
	var a=Vector2(-r[4],-r[5])/r[6]
	var z=Vector2(r[2],r[3])/r[6]
	var h=Vector2(hair.x*f,hair.y)
	pen.draw_set_transform_matrix(frame_x*x)
	net(head[0],r,6,6,func(q):
		var p=a+q*z
		var k=0.0
		match who:
			0:k=clampf((-13.0-p.x)/12.0,0,1)*clampf((p.y+26)/26.0,0,1) if n in [1,2,3] else clampf((p.y+20)/22.0,0,1) if n==4 else clampf((absf(p.x)-10)/5.0,0,1)*clampf((p.y+13)/12.0,0,1)
			1:k=clampf((-15.0-p.x)/11.0,0,1)*clampf((p.y+44)/34.0,0,1) if n in [1,2,3] else clampf((p.y+40)/36.0,0,1)*clampf((9-absf(p.x))/5.0,0,1) if n==4 else 0.0
			2:k=clampf((-46.0-p.y)/10.0,0,1)*.6
		return p+h*k*Vector2(1,.6))
	if n<4:look_out(n)
	if wear[0]>=0 and sets[0][1].has("crown%d"%n):part(sets[0],"crown%d"%n,x)
## Roll the upper lid down over the iris. The lower lid rises slightly in a smile.
func look_out(n:int):
	var ink=Color("#4d2824")*light
	var skin=SKIN[who]*light
	var joy=smoothstep(1.15,1.9,P[EYE])
	for e in EYES[who][n]:
		var c=Vector2(e[0],e[1])
		var far=n==1 and e[0]>10
		var r=Vector2(2.65 if far or n>=2 else 4.1,3.5 if who!=2 else 4.1)
		if eyelid>.025:
			var lid=PackedVector2Array()
			var lash=PackedVector2Array()
			for i in 11:
				var q=i*.2-1.0
				var top=-r.y*sqrt(maxf(0,1-q*q))
				var end=lerpf(1.55-1.6*q*q,1.25*q*q-1.05,joy)
				var p=c+Vector2(q*r.x,lerpf(top,end,eyelid))
				lid.append(c+Vector2(q*r.x,top-.35))
				lash.append(p)
			var edge=lash.duplicate()
			edge.reverse()
			lid.append_array(edge)
			pen.draw_colored_polygon(lid,skin)
			if eyelid>.55:
				pen.draw_colored_polygon(oval(c+Vector2.DOWN*.45,r+Vector2(.2,.2)),Color(skin,skin.a*smoothstep(.55,.92,eyelid)))
			pen.draw_polyline(lash,Color(ink,ink.a*smoothstep(.05,.55,eyelid)),1.02,true)
		if eyelid<.5:
			var highlight=c+Vector2(-.65,-1.05)
			pen.draw_circle(highlight,.73 if n<2 else .52,Color(1,.97,.88,light.a*.91*(1-2*eyelid)))
			if n<2:pen.draw_circle(c+Vector2(.95,1.15),.43,Color(HUE[who],light.a*.75))
	if P[MOUTH]>.1 and n<3:
		var c=Vector2(LIPS[who][n][0],LIPS[who][n][1])
		var r=Vector2(3.55 if n<2 else 1.45,.52+1.72*P[MOUTH])
		pen.draw_colored_polygon(oval(c+Vector2.DOWN*.24,r),Color("#692e35")*light)
		pen.draw_colored_polygon(oval(c+Vector2.DOWN*r.y*.64,Vector2(r.x*.67,r.y*.39)),Color("#df7a73")*light)
		if P[MOUTH]>.58:pen.draw_colored_polygon(oval(c+Vector2.UP*r.y*.45,Vector2(r.x*.74,r.y*.28)),Color(1,.96,.88)*light)
static func oval(c:Vector2,r:Vector2)->PackedVector2Array:
	var o=PackedVector2Array()
	for i in 14:o.append(c+Vector2(cos(i*TAU/14),sin(i*TAU/14))*r)
	return o
## Forged weapons carry the owner's colour. Keep the light on the moving weapon,
## including the second blade, and reserve the strongest light for actual casts.
func lustre(n:Node2D):
	if unarmed or polish<=0 or not aura:return
	var power=clampf(float(polish)/5.0,0,1)
	for hand in (2 if who==1 else 1):
		var p=tip(hand,[51.0,23.0,22.0][who])
		var pulse=.82+.18*sin(clock*3.6+hand*PI)
		var radius=(12+power*12)*pulse
		n.draw_texture_rect(blob,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),false,Color(HUE[who],(.3+.48*power)*light.a))
		if polish>=3:
			var glint=pow(maxf(0,sin(clock*2.2+hand)),6)*power
			for axis in [Vector2.UP,Vector2.RIGHT]:
				var extent=axis*glint*(7 if axis.y!=0 else 4)
				n.draw_line(p-extent,p+extent,Color(1,.97,.82,glint*light.a),1.1,true)
func shine(n:Node2D):
	if unarmed or not aura or B.is_empty():return
	lustre(n)
	var hue=HUE[who]
	for b in 2:
		var l=trails[b]
		if l.size()<2:continue
		var back=n.get_global_transform().affine_inverse()
		for i in l.size()-1:
			var a=(1-l[i][2]/.17)*light.a
			var c=(1-l[i+1][2]/.17)*light.a
			if l[i][0].distance_squared_to(l[i+1][0])<.3:continue
			n.draw_primitive(PackedVector2Array([back*l[i][0],back*l[i][1],back*l[i+1][1],back*l[i+1][0]]),PackedColorArray([Color(1,1,1,a*.9),Color(hue,a*.15),Color(hue,c*.1),Color(hue.lightened(.4),c*.8)]),PackedVector2Array())
	if P[GLOW]>.05 and who==0:
		var p=tip(0,52)
		var q=P[GLOW]*(.92+.08*sin(clock*21))
		n.draw_texture_rect(blob,Rect2(p-Vector2.ONE*34*q,Vector2.ONE*68*q),false,Color(hue,.75*light.a))
		n.draw_texture_rect(blob,Rect2(p-Vector2.ONE*15*q,Vector2.ONE*30*q),false,Color(1,1,1,.9*light.a))
		for i in 4:
			var d=Vector2.from_angle(clock*2.2+i*PI*.5)
			var o=d.orthogonal()*1.6*q
			n.draw_primitive(PackedVector2Array([p+o,p+d*(24 if i%2==0 else 16)*q,p-o]),PackedColorArray([Color(1,1,1,.8*light.a),Color(hue,0),Color(1,1,1,.8*light.a)]),PackedVector2Array())
	elif P[DRAW]>.5 and who==2:
		var p=whole()*pj(B.a[2]+B.aim*9)
		var q=P[DRAW]*(.9+.1*sin(clock*25))
		n.draw_texture_rect(blob,Rect2(p-Vector2.ONE*17*q,Vector2.ONE*34*q),false,Color(hue,.75*light.a))
## Nearest of the eight directions: S,SE,E,NE,N,NW,W,SW.
static func facing(v:Vector2)->int:return posmod(int(roundf((PI*.5-v.angle())/(PI*.25))),8)
static func toward(from:int,to:int)->int:
	var d=posmod(to-from+4,8)-4
	return posmod(from+signi(d),8)
