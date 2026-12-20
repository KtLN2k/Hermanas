extends RefCounted
## Turn-based battles. Faster fighters act sooner, a well-timed tap strengthens a blow or softens a hit,
## and when the shadow leaves a creature it becomes a friend again.
const G=preload("res://src/gear.gd")
const CREAM="#fff1cf"
const HONEY="#ffd98a"
var w
var kind="wild"
var units=[]
var phase="intro"
var menu="root"
var choice=[]
var actor=null
var time=0.0
var until=0.0
var events=[]
var fxs=[]
var pops=[]
var text=""
var taps=[]
var impact=-9.0
var press=-9.0
var bond=0.0
var shake=0.0
var bird=false
var prize=[]
var leveled=[]
var backdrop="arena"
var waves=[]
var rng=RandomNumberGenerator.new()

func begin(world,id:String,how:String):
	w=world
	kind=how
	rng.randomize()
	if w.test_mode:rng.seed=7
	bond=w.state.bond
	backdrop="arena" if w.area==2 else "dream"+str(w.area)
	for i in 3:
		var place=[Vector2(1118,448),Vector2(972,520),Vector2(1206,574)][i]
		units.append({"side":0,"i":i,"name":w.NAMES[i],"max":w.hpmax(i),"hp":w.state.hp[i],"atk":w.stat(i,"atk"),"def":w.stat(i,"def"),"spd":w.stat(i,"spd"),"crit":w.stat(i,"crit"),"home":place,"pos":place+Vector2(520,0),"clip":"idle","size":[205,178,158][i]})
	var list=[]
	if how=="wild":
		var sets=G.WILD[clampi(w.area,2,6)]
		list=sets[rng.randi()%sets.size()].duplicate()
	else:
		list=[id]
		if w.stage>40 and id!="shadepet":list.append(["wisp","bat","thorn"][w.stage%3])
		if how=="rare":list=[id,["wisp","bat","thorn","wisp","bat","thorn","bat"][w.area]]
	if id=="storm":waves=[["queen"]]
	summon(list)
	for u in units:u.turn=rng.randf_range(.2,.7)*100.0/u.spd
	move(1.0)
	text="צללים בדרך!" if how=="wild" else ("הצל אחז ב"+G.FOES[id][0]+". עזרו לו להשתחרר!" if id!="shadepet" else "צל־רך רק מפחד. שיר, מגן וחלום רגוע יעזרו לו.")
	until=1.25
func summon(list):
	var spots=[[Vector2(372,520)],[Vector2(256,440),Vector2(440,584)],[Vector2(216,418),Vector2(462,486),Vector2(236,598)]][list.size()-1]
	var grow=(1.45 if kind=="wild" else 1.9)*(1.0+.5*maxi(0,w.area-2)+.06*maxi(0,w.level(1)-5))
	for n in list.size():
		var f=G.FOES[list[n]]
		var gain=1.0+.42*maxi(0,w.area-2)+.04*maxi(0,w.level(1)-5)
		var hp=int(f[2]*grow)
		units.append({"side":1,"i":n,"id":list[n],"name":f[0],"art":f[1],"max":hp,"hp":hp,"atk":int(f[3]*gain),"def":int(f[4]*gain),"spd":f[5],"weak":f[6],"size":f[7],"home":spots[n],"pos":spots[n]-Vector2(480,0),"crit":.05,"clip":"","gentle":list[n]=="shadepet","turn":6.0,"known":false})
	for u in units:
		for k in ["flash","shake","guard","shield","hide","sleep","burst","fade","freed"]:
			if not u.has(k):u[k]=0.0
func move(seconds):
	for u in units:slide(u,u.home,seconds)
func slide(u,to:Vector2,seconds:float,arc:=0.0,delay:=0.0):
	u.path=[u.pos if delay==0 else null,to,time+delay,time+delay+seconds,arc]
func alive(side):return units.filter(func(u):return u.side==side and u.hp>0)
func unit(i):return units[i]
func later(t:float,fn:Callable):events.append([time+t,fn])
func finish(t:float):
	phase="act"
	until=time+t
func order(n:int)->Array:
	var sim=[]
	for u in units:
		if u.hp>0:sim.append([u.turn,u])
	var out=[]
	if phase in ["menu","act"] and actor!=null and actor.hp>0:
		out.append(actor)
		for s in sim:
			if s[1]==actor:s[0]+=100.0/actor.spd
	while out.size()<n and not sim.is_empty():
		sim.sort_custom(func(a,b):return a[0]<b[0])
		out.append(sim[0][1])
		sim[0][0]+=100.0/sim[0][1].spd
	return out

func tick(delta:float):
	time+=delta
	shake=maxf(0,shake-delta*2.6)
	for u in units:
		for k in ["flash","shake","burst"]:u[k]=maxf(0,u[k]-delta*3.0)
		if u.hp<=0:u.fade=minf(1,u.fade+delta*1.5)
		if u.has("path") and not u.path.is_empty() and time>=u.path[2]:
			if u.path[0]==null:u.path[0]=u.pos
			var k=clampf((time-u.path[2])/maxf(.001,u.path[3]-u.path[2]),0,1)
			var s=k*k*(3-2*k)
			u.pos=u.path[0].lerp(u.path[1],s)-Vector2(0,u.path[4]*sin(k*PI))
			if k>=1:u.path=[]
	for e in events.duplicate():
		if time>=e[0]:
			events.erase(e)
			e[1].call()
	fxs=fxs.filter(func(f):return time<f.t1)
	pops=pops.filter(func(p):return time<p[2]+1.25)
	if phase in ["intro","act"] and time>=until and events.is_empty():turn()

func turn():
	if phase=="act" and actor!=null:
		actor.turn+=100.0/actor.spd
		actor.clip="idle"
	impact=-9
	if alive(1).is_empty():
		if waves.is_empty():win()
		else:
			units=units.filter(func(u):return u.side==0)
			summon(waves.pop_front())
			for u in alive(1):
				slide(u,u.home,1.0)
				u.turn=12
			text="מתוך הענן יצאה מלכת הצללים!"
			w.sound("shadow")
			shake=1
			phase="intro"
			until=time+1.8
		return
	if alive(0).is_empty():
		phase="lost"
		until=time+1
		text="ננוח רגע, וננסה שוב יחד."
		return
	var line=units.filter(func(u):return u.hp>0)
	line.sort_custom(func(a,b):return a.turn<b.turn)
	actor=line[0]
	var pass_by=actor.turn
	for u in line:u.turn-=pass_by
	actor.guard=0
	if actor.sleep>0:
		actor.sleep-=1
		pop(actor,"ישן…","#b9c8ff")
		finish(.7)
		return
	if actor.shield>0:actor.shield-=1
	if actor.side==0:
		w.active=actor.i
		w.state.mp[actor.i]=mini(w.mpmax(actor.i),w.state.mp[actor.i]+2)
		menu="root"
		text="מה "+actor.name+" תעשה?"
		phase="menu"
	else:foe_turn()

# ---- what the player chooses ---------------------------------------------------------------------------
func pick(k:int):
	if phase!="menu":return
	w.sound("open",-12)
	match k:
		0:aim(["attack"])
		1:menu="skill"
		2:menu="item"
		3:
			actor.guard=1
			w.state.mp[actor.i]=mini(w.mpmax(actor.i),w.state.mp[actor.i]+6)
			pop(actor,"מגנה","#bfe8ff")
			w.sound("guard")
			finish(.65)
		4:
			if not w.state.bird:text="דודידו יצטרף אחרי שתתקנו לו את הקן."
			elif bird:text="דודידו כבר עזר בקרב הזה."
			else:call_bird()
		5:
			if bond<100:text="מד האחיות מתמלא בכל מכה. כשהוא זוהר, שלושתכן תוקפות יחד!"
			elif alive(0).size()<3:text="החיבור עובד רק כששלושתכן על הרגליים."
			else:trio()
func skill(k:int):
	if phase!="menu":return
	if not w.skill_open(actor.i,k):
		text="הכוח הזה יתגלה בהמשך המסע."
		return
	var s=G.SKILLS[actor.i][k]
	if w.state.mp[actor.i]<s[1]:
		text="חסר כוח. הגנה או טיפת טל יעזרו."
		return
	if s[2] in ["bolt","shadow","arrow","calm"]:aim(["skill",k])
	else:run(["skill",k],null)
func aim(what):
	choice=what
	var list=alive(1)
	if list.size()==1:run(choice,list[0])
	else:
		menu="aim"
		text="על מי?"
func target(u):
	if phase=="menu" and menu=="aim" and u.hp>0:run(choice,u)
func item(id:String):
	if phase!="menu":return
	if w.state[id]<=0:
		text="לא נשאר בתיק."
		return
	w.state[id]-=1
	var who=actor
	if id=="bread":
		for u in alive(0):
			if float(u.hp)/u.max<float(who.hp)/who.max:who=u
		mend(who,60+int(who.max*.25))
	else:
		w.state.mp[actor.i]=mini(w.mpmax(actor.i),w.state.mp[actor.i]+35)
		pop(actor,"+35 כוח","#9cd0ff")
		ring(actor,Color("#6db4ff"))
	w.sound("heal")
	finish(.9)
func back():
	if phase=="menu" and menu!="root":menu="root"
func run(what,foe):
	if what[0]=="attack":attack(foe)
	else:
		var s=G.SKILLS[actor.i][what[1]]
		w.state.mp[actor.i]-=s[1]
		banner(s[0])
		call("do_"+s[2],foe,s[3])
func banner(t):pops.append([t,Vector2(720,152),time,G.GLOW[actor.i].to_html(),44])

# ---- blows ---------------------------------------------------------------------------------------------
func blow(by,foe,power:float,el:int,calm:=false):
	if foe.hp<=0:
		var rest=alive(foe.side)
		if rest.is_empty():return
		foe=rest[0]
	var timed=absf(press-impact)<.17
	if foe.gentle and not calm:
		foe.shake=1
		pop(foe,"הוא רק מפחד…","#d9c8ff")
		return
	var dmg=by.atk*power-foe.def*.6
	var crit=rng.randf()<by.crit+(.35 if by.hide>0 else 0.0)
	if by.hide>0:
		dmg*=2.0
		by.hide=0
	if timed:dmg*=1.4
	if crit:dmg*=1.5
	if foe.side==1 and el==foe.weak:
		dmg*=1.35
		foe.known=true
	dmg=maxi(1,int(dmg*rng.randf_range(.93,1.07)))
	foe.hp=maxi(0,foe.hp-dmg)
	foe.flash=1
	foe.shake=1
	shake=maxf(shake,.8 if crit or timed else .35)
	burst(foe,G.GLOW[el],16 if timed or crit else 9)
	pop(foe,str(dmg),"#ffe07a" if crit or timed else CREAM,46 if crit or timed else 36)
	if timed:
		pop(by,"מושלם!","#ffe07a",30)
		w.sound("perfect")
	elif foe.side==1 and el==foe.weak:pop(foe,"חולשה!","#ffb0d8",26,-44)
	w.sound("hit")
	bond=minf(100,bond+(9 if timed else 6))
	if foe.hp<=0:
		w.sound("magic",-9)
		for n in 14:fly("fx_smoke",foe.pos-Vector2(0,foe.size*.4),foe.pos+Vector2(rng.randf_range(-130,130),-rng.randf_range(120,320)),1.2,90,20,Color(.55,.35,1,.8),rng.randf()*.25)
func cue(t:float):impact=time+t
func attack(foe):
	text="לחצי כשהטבעת נסגרת!"
	match actor.i:
		0:
			actor.clip="cast"
			ring(actor,G.GLOW[0])
			fly("fx_glow",hand(actor),foe.pos-Vector2(0,foe.size*.5),.42,70,110,Color("#ffd870"),.42,60)
			fly("fx_spark",hand(actor),foe.pos-Vector2(0,foe.size*.5),.42,60,90,Color.WHITE,.42,60,7)
			later(.1,w.sound.bind("magic",-8))
			cue(.84)
			later(.9,blow.bind(actor,foe,1.0,0))
			finish(1.5)
		1:
			actor.clip="run"
			slide(actor,foe.pos+Vector2(foe.size*.42,8),.36)
			later(.34,func():
				actor.clip="cast"
				slash(foe,0)
				slash(foe,.16,true))
			cue(.5)
			later(.42,blow.bind(actor,foe,.5,1))
			later(.58,blow.bind(actor,foe,.62,1))
			later(.82,home.bind(actor))
			finish(1.4)
		2:
			actor.clip="aim"
			fly("fx_arrow",hand(actor),foe.pos-Vector2(0,foe.size*.5),.2,190,190,Color("#ffe9a8"),.55)
			later(.5,w.sound.bind("arrow"))
			cue(.72)
			later(.78,blow.bind(actor,foe,1.04,2))
			finish(1.4)
func home(u):
	u.clip="run"
	slide(u,u.home,.34,46)
func hand(u):return u.pos+Vector2(-u.size*.28,-u.size*.52)
func do_bolt(foe,power):
	actor.clip="cast"
	ring(actor,G.GLOW[0])
	for n in 7:fly("fx_spark",actor.pos+Vector2(cos(n*.9)*90,-100+sin(n*.9)*70),hand(actor)-Vector2(0,40),.55,44,12,G.GLOW[0],n*.03)
	fly("fx_glow",hand(actor)-Vector2(0,40),foe.pos-Vector2(0,foe.size*.5),.4,170,250,Color("#ffc850"),.62,90)
	fly("fx_rune",hand(actor)-Vector2(0,40),foe.pos-Vector2(0,foe.size*.5),.4,90,170,Color("#fff0b0"),.62,90,9)
	later(.05,w.sound.bind("magic",-4))
	cue(1.02)
	later(1.08,blow.bind(actor,foe,power,0))
	finish(1.75)
func do_shield(_foe,_power):
	actor.clip="cast"
	w.sound("guard")
	w.sound("heal",-8)
	for u in alive(0):
		u.shield=3
		ring(u,G.GLOW[0])
		pop(u,"מגן","#ffe3a0")
	soothe(34)
	finish(1.2)
func do_rain(_foe,power):
	actor.clip="cast"
	ring(actor,G.GLOW[0])
	w.sound("magic")
	var list=alive(1)
	for n in 22:
		var to=list[n%list.size()].pos+Vector2(rng.randf_range(-90,90),rng.randf_range(-60,14))
		fly("fx_spark",to+Vector2(330,-620),to,.5,70,96,Color("#ffe08a"),.35+n*.045,0,4)
	cue(1.2)
	for u in list:later(1.26,blow.bind(actor,u,power,0))
	later(1.2,func():shake=1)
	finish(2.0)
func do_shadow(foe,power):
	puff(actor)
	actor.burst=1
	w.sound("shadow",-4)
	later(.28,func():
		actor.pos=foe.pos+Vector2(-foe.size*.5,6)
		actor.path=[]
		actor.clip="cast"
		actor.mirror=true
		puff(actor)
		slash(foe,.12,true)
		slash(foe,.3))
	cue(.56)
	later(.46,blow.bind(actor,foe,power*.5,1))
	later(.64,blow.bind(actor,foe,power*.55,1))
	later(1.0,func():
		actor.mirror=false
		puff(actor)
		actor.pos=actor.home
		puff(actor))
	finish(1.5)
func do_hide(_foe,_power):
	puff(actor)
	actor.hide=2
	w.sound("shadow",-5)
	pop(actor,"נעלמה!","#b6f5e8")
	finish(1.0)
func do_storm(_foe,power):
	actor.clip="run"
	w.sound("shadow",-6)
	cue(.5)
	for n in 5:
		later(.1+n*.22,func():
			var list=alive(1)
			if list.is_empty():return
			var foe=list[rng.randi()%list.size()]
			puff(actor)
			actor.pos=foe.pos+Vector2(foe.size*.45*(1 if n%2==0 else -1),6)
			actor.mirror=n%2==1
			actor.clip="cast"
			slash(foe,0,n%2==1)
			blow(actor,foe,power,1))
	later(1.35,func():
		puff(actor)
		actor.mirror=false
		actor.pos=actor.home)
	finish(1.9)
func do_arrow(foe,power):
	actor.clip="aim"
	ring(actor,G.GLOW[2])
	for n in 9:fly("fx_spark",hand(actor)+Vector2.from_angle(n*.7)*110,hand(actor),.6,40,10,G.GLOW[2],n*.02)
	fly("fx_arrow",hand(actor),foe.pos-Vector2(0,foe.size*.5),.2,320,320,Color("#cfe4ff"),.74)
	fly("fx_glow",hand(actor),foe.pos-Vector2(0,foe.size*.5),.2,150,190,Color("#7ab0ff"),.74)
	later(.68,w.sound.bind("arrow"))
	cue(.92)
	later(.98,blow.bind(actor,foe,power,2))
	finish(1.7)
func do_heal(_foe,_power):
	actor.clip="cast"
	w.sound("heal")
	for u in units.filter(func(v):return v.side==0):
		if u.hp<=0:
			u.hp=1
			u.fade=0
		mend(u,28+int(u.max*.34))
	soothe(40)
	finish(1.35)
func do_calm(foe,power):
	actor.clip="cast"
	ring(actor,G.GLOW[2])
	w.sound("heal",-3)
	for n in 10:fly("i_heart2" if n%3==0 else "fx_glow",hand(actor),foe.pos+Vector2(rng.randf_range(-70,70),-rng.randf_range(30,foe.size)),.8,24,44,Color("#ffc4e6"),n*.05,50)
	cue(.94)
	later(1.0,func():
		blow(actor,foe,power,2,true)
		if foe.hp>0:
			foe.sleep=1
			pop(foe,"נרגע","#ffc4e6",28,-44))
	finish(1.75)
func soothe(amount):
	for u in alive(1):
		if u.gentle:
			u.hp=maxi(0,u.hp-int(amount*(1+.35*(w.area-2))))
			pop(u,"קצת יותר רגוע","#ffc4e6")
func call_bird():
	bird=true
	w.sound("perfect")
	banner("דודידו!")
	fly("i_parrot",Vector2(1500,120),Vector2(-100,300),1.2,120,120,Color.WHITE,0,-120)
	for u in alive(1):
		u.known=true
		u.sleep=1
		later(.6,pop.bind(u,"מבולבל!","#ffe07a"))
	for n in 18:fly("i_feather",Vector2(1200-n*60,180),Vector2(1150-n*62,520),1.3,30,24,Color.WHITE,n*.04,0,3)
	for i in 3:w.state.mp[i]=mini(w.mpmax(i),w.state.mp[i]+6+w.state.feather)
	text="דודידו גילה את נקודות החולשה וחיזק את כולן."
	finish(1.7)
func trio():
	bond=0
	banner("שלוש אחיות, לב אחד!")
	w.sound("start",-3)
	for u in alive(0):
		u.clip="cast"
		ring(u,G.GLOW[u.i])
	var centre=Vector2(380,460)
	for n in 36:fly("fx_spark",units[n%3].pos-Vector2(0,110),centre,.7,60,30,G.GLOW[n%3],n*.02,120)
	fly("fx_rune",centre,centre,1.5,60,600,Color(1,.62,.2,.8),.5,0,1.4)
	fly("fx_glow",centre,centre,.9,80,1100,Color(1,.72,.4,.75),1.15)
	cue(1.34)
	later(1.4,func():
		shake=1.6
		for u in alive(1):
			for i in 3:
				if u.hp>0:blow(units[i],u,1.15,i,true))
	finish(2.4)
func mend(u,amount):
	u.hp=mini(u.max,u.hp+amount)
	pop(u,"+"+str(amount),"#a8f5b0")
	ring(u,Color("#7df0a0"))
	for n in 8:fly("fx_spark",u.pos+Vector2(rng.randf_range(-50,50),0),u.pos+Vector2(rng.randf_range(-60,60),-190),.9,30,12,Color("#9dffc0"),n*.05)

# ---- what the shadows do -------------------------------------------------------------------------------
func foe_turn():
	var seen=alive(0).filter(func(u):return u.hide<=0)
	for u in alive(0):
		if u.hide>0 and rng.randf()<.5:u.hide-=1
	if seen.is_empty():
		pop(actor,"איפה כולן?","#d9c8ff")
		finish(.8)
		return
	var prey=seen[rng.randi()%seen.size()]
	text=actor.name+" מתקרב. לחצי ברגע המכה כדי להתגונן!"
	var big=actor.id=="queen" and rng.randf()<.4
	slide(actor,prey.pos-Vector2(prey.size*.6,-6) if not big else actor.home+Vector2(60,0),.5,30,.25)
	cue(.86)
	later(.74,w.sound.bind("shadow",-8))
	if big:
		ring(actor,Color("#a060ff"))
		for u in seen:
			fly("fx_smoke",actor.pos-Vector2(0,170),u.pos-Vector2(0,70),.4,120,210,Color(.6,.3,1,.9),.5,60)
			later(.92,bite.bind(actor,u,.75))
	else:
		later(.92,bite.bind(actor,prey,1.0))
	var who=actor
	later(1.1,func():
		if who.hp>0:slide(who,who.home,.42))
	finish(1.65)
func bite(by,prey,power):
	if prey.hp<=0:return
	var timed=absf(press-impact)<.2
	var dmg=by.atk*power*rng.randf_range(.9,1.1)-prey.def*.55
	if prey.guard>0:dmg*=.45
	if prey.shield>0:dmg*=.5
	if timed:dmg*=.5
	dmg=maxi(1,int(dmg))
	prey.hp=maxi(0,prey.hp-dmg)
	w.state.hp[prey.i]=prey.hp
	prey.flash=1
	prey.shake=1
	shake=maxf(shake,.2 if timed else .5)
	burst(prey,Color("#b080ff"),7)
	pop(prey,str(dmg),"#ff9db0",34)
	if timed:
		pop(prey,"חסימה!","#bfe8ff",28,-44)
		bond=minf(100,bond+6)
	w.sound("guard" if timed or prey.guard>0 or prey.shield>0 else "hit")
func tap():
	if phase=="act":
		press=time
		fly("fx_spark",w.click_at,w.click_at,.3,20,70,Color("#ffe9a8"))

# ---- endings -------------------------------------------------------------------------------------------
func win():
	phase="won"
	until=time+.5
	w.sound("victory",-2)
	w.state.bond=int(bond)
	var foe_count={"wild":1,"rare":2,"story":2}[kind]
	var sparks=3+w.area*2*foe_count+rng.randi()%4
	w.state.spark+=sparks
	prize=[["i_goldstar",str(sparks)+" ניצוצות"]]
	var gift=rng.randf()
	if kind!="wild" or gift<.34:
		w.state.bread+=1
		prize.append(["i_loaf","לחם חם"])
	if kind!="wild" or gift>.72:
		w.state.dew+=1
		prize.append(["i_potion","טיפת טל"])
	if kind!="wild":prize.append(["i_heart2","לב אחריות"])
	leveled=[]
	for i in 3:
		var before=w.level(i)
		var u=units[i]
		w.state.hp[i]=maxi(1,u.hp)
		w.grant(i,{"wild":2,"rare":4,"story":3}[kind])
		w.state.hp[i]=mini(w.hpmax(i),w.state.hp[i]+int(w.hpmax(i)*.25))
		if w.level(i)>before:leveled.append(i)
		u.hp=maxi(1,u.hp)
		u.fade=0
		u.clip="idle"
func done():
	if time<until:return
	if phase=="won":w.battle_won(kind)
	elif phase=="lost":w.battle_lost()

# ---- effects -------------------------------------------------------------------------------------------
func pop(u,t,col=CREAM,size=32,rise=0):pops.append([t,u.pos-Vector2(0,u.size*.92-rise),time,col,size])
func fly(id,from:Vector2,to:Vector2,dur:float,s0:float,s1:float,col:Color,delay:=0.0,arc:=0.0,spin:=0.0):
	fxs.append({"id":id,"a":from,"b":to,"t0":time+delay,"t1":time+delay+dur,"s0":s0,"s1":s1,"col":col,"arc":arc,"spin":spin})
func burst(u,col,n):
	var p=u.pos-Vector2(0,u.size*.5)
	fly("fx_glow",p,p,.35,90,330,col)
	for k in n:
		var d=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(60,170)
		fly("fx_spark",p,p+d,rng.randf_range(.35,.7),rng.randf_range(26,64),6,col.lerp(Color.WHITE,.35),0,-30,5)
func ring(u,col):
	fxs.append({"id":"fx_ring","a":u.pos,"b":u.pos,"t0":time,"t1":time+1.25,"s0":40,"s1":250,"col":col,"arc":0.0,"spin":1.2,"flat":.34})
func slash(u,delay,flip:=false):
	var p=u.pos-Vector2(0,u.size*.48)
	fxs.append({"id":"fx_slash","a":p+Vector2(40,-30) ,"b":p-Vector2(30,-24),"t0":time+delay,"t1":time+delay+.26,"s0":230,"s1":330,"col":Color("#a8fff0"),"arc":0.0,"spin":-5.0 if flip else 5.0,"turn":2.2 if flip else -.6})
	later(delay,w.sound.bind("slash",-4))
func puff(u):
	for n in 9:fly("fx_smoke",u.pos-Vector2(0,u.size*.4),u.pos+Vector2(rng.randf_range(-90,90),-rng.randf_range(20,170)),.55,70,130,Color(.45,.36,.8,.75))

# ---- picture -------------------------------------------------------------------------------------------
func jolt(u):return Vector2(sin(time*70+u.i)*9*u.shake,0)
func draw():
	var sway=Vector2(sin(time*61),cos(time*53))*9*shake
	w.use_layer("back")
	if backdrop=="arena":w.icon("arena",Vector2(720,405)+sway,850,1,0,1511)
	else:
		var tex=w.assets[backdrop].get_size()
		w.ink.append(["#",backdrop,720+sway.x,405+sway.y,1470,830,Color(.62,.62,.9),Rect2(tex*Vector2(.26,.34),tex*Vector2(.48,.44))])
		w.icon("vignette",Vector2(720,405),830,1,0,1475)
	var queue=units.duplicate()
	queue.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	for u in queue:
		var a=(1-u.fade)*(.55 if u.side==0 else .62)
		w.icon("shade",u.pos+sway+Vector2(0,4),u.size*.24,a,0,u.size*.95)
	w.use_layer("lights")
	w.use_layer("back")
	if phase=="menu" and actor!=null:w.ink.append(["fx_ring",actor.pos.x+sway.x,actor.pos.y+sway.y,172,172,1,time*.6,G.GLOW[actor.i],.36])
	w.use_layer("lights")
	for u in queue:
		if u.side==0 and u.shield>0:w.shine("fx_glow",u.pos-Vector2(0,u.size*.48)+sway,u.size*1.2,u.size*1.35,Color(1,.8,.35,.34+.08*sin(time*5)))
	for u in queue:
		var at=u.pos+jolt(u)+sway
		if u.side==0:girl(u,at)
		elif u.fade<1:
			var mood=Color(.74,.62,1) if u.art.begins_with("foe")==false else Color.WHITE
			var bob=sin(time*2.6+u.i*1.7)*7
			var tone=mood.lerp(Color(2.4,2.2,2.6),u.flash)
			tone.a=1-u.fade
			w.prop(u.art,at-Vector2(0,u.size*.5+bob-10*0),u.size*(1+.03*sin(time*3+u.i)),tone,0,false)
	w.use_layer("lights")
	for f in fxs:
		if time<f.t0:continue
		var k=(time-f.t0)/(f.t1-f.t0)
		var p=f.a.lerp(f.b,k*k*(3-2*k) if f.s1>f.s0 else k)-Vector2(0,f.arc*sin(k*PI))+sway
		var s=lerpf(f.s0,f.s1,sqrt(k))
		var col=f.col
		col.a*=minf(1,(1-k)*2.6)
		var turn=f.get("turn",0.0)+f.spin*(time-f.t0)
		var tex=w.assets[f.id].get_size()
		if f.id=="fx_arrow":turn=(f.b-f.a).angle()
		if f.id in ["fx_smoke","i_feather","i_parrot","i_heart2"]:w.front_picture(f.id,p,s*tex.x/tex.y,s,col,turn)
		else:w.shine(f.id,p,s,s*tex.y/tex.x if f.id=="fx_arrow" else s,col,turn,f.get("flat",1.0))
	if impact>time-.1 and phase=="act" and impact-time<.62:
		var u=actor
		var left=clampf((impact-time)/.6,0,1)
		var goal=units.filter(func(v):return v.side==(1-u.side) and v.hp>0)
		if not goal.is_empty():
			var p=Vector2(720,330)
			w.use_layer("front")
			w.ink.append(["o",p.x,p.y,34,0,TAU,"#fff1cf",5])
			w.ink.append(["o",p.x,p.y,34+left*92,0,TAU,"#ffcf5a" if left>.2 else "#8dffb0",6])
			w.icon("sparkle",p,44,1,time*2)
	w.use_layer("front")
	status()
	for p in pops:
		var k=(time-p[2])/1.25
		var c=Color(p[3])
		c.a=minf(1,(1-k)*2.4)
		w.label(p[0],p[1].x,p[1].y-64*(1-pow(1-k,3)),int(p[4]*(1+.5*maxf(0,1-k*9))),560,c.to_html())
func girl(u,at):
	var i=u.i
	var down=u.hp<=0
	var tone=Color.WHITE.lerp(Color(2.2,1.6,1.8),u.flash)
	tone.a=(.34 if u.hide>0 else 1.0)*(.62 if down else 1.0)
	var walking=u.has("path") and not u.path.is_empty() and u.path[0]!=null
	var clip="run" if (u.clip=="run" or walking) and not down else "idle"
	var head=2 if u.get("mirror",false) or (u.clip=="run" and walking and u.path[1]==u.home and u.pos.x<u.home.x) else 6
	if phase=="won":head=0
	var k=[.96,.96,.96][i]
	var bounce=absf(sin(time*6+i))*16 if phase=="won" else 0.0
	var tool=u.clip in ["cast","aim"] or phase!="won"
	var side=1 if head==2 else -1
	var lean=sin(time*3+i)*.05
	if u.clip=="cast":lean=-.5*side+sin(time*16)*.12
	if not down and tool:w.weapon(i,at+Vector2(side*u.size*[.2,.17,.31][i],-u.size*[.42,.36,.42][i]-bounce),u.size*[.78,.36,.62][i],(lean+side*.16) if i==0 else ((side*1.15+lean*2) if i==1 else 0.0),tone,side<0)
	w.doll(i,clip,head,at-Vector2(0,bounce),k,tone,time+i*.3,down)
	if i==1 and not down and tool:w.weapon(i,at+Vector2(side*u.size*.04,-u.size*.34-bounce),u.size*.34,side*1.5+lean,tone,side<0)
func status():
	# who acts next
	var line=order(7)
	w.frame("box",720,52,562,70,.94)
	for n in line.size():
		var u=line[n]
		var x=958-n*78
		var r=29 if n==0 else 24
		if n==0:w.card(x,50,66,66,33,"#00000000","#ffcf5a",3,"#ffb83c99",12)
		if u.side==0:w.icon("chip"+str(u.i),Vector2(x,50),r*2)
		else:
			w.card(x,50,r*2,r*2,r,"#3a2568","#b493ff",2)
			w.icon(u.art,Vector2(x,50),r*1.65)
	for u in units:
		if u.side==1 and u.hp>0 and phase!="won":
			var p=u.pos-Vector2(0,u.size+26)
			w.words(u.name,p.x,p.y-16,18,260,CREAM)
			w.bar(p.x,p.y+6,118,12,float(u.hp)/u.max,"#b878ff" if not u.gentle else "#ff9fd0")
			if u.known:
				w.shine("fx_glow",Vector2(p.x-74,p.y+6),54,54,G.GLOW[u.weak])
				w.words(G.ELEMENT[u.weak],p.x-80,p.y+6,14,60,HONEY)
			if menu=="aim" and phase=="menu":
				w.icon("arrow",Vector2(u.pos.x,p.y-52+sin(time*6)*6),38)
				w.hit(u.pos.x,u.pos.y-u.size*.5,maxf(130,u.size),u.size+80,target.bind(u))
	if phase in ["won","lost"]:
		result()
		return
	for n in 3:
		var u=units[n]
		var x=752-n*262
		var on=actor==u and phase=="menu"
		w.frame("box_on" if on else "box",x,727,250,112,.96)
		w.icon("chip"+str(n),Vector2(x+78,725),76,1.0 if u.hp>0 else .4)
		w.words(u.name,x-34,694,22,120,HONEY if on else CREAM)
		w.bar(x-38,720,138,19,float(u.hp)/u.max,"#58c26a",str(u.hp)+"/"+str(u.max))
		w.bar(x-38,747,138,17,float(w.state.mp[n])/w.mpmax(n),"#4b9bea",str(w.state.mp[n])+"/"+str(w.mpmax(n)))
		var notes=[]
		if u.shield>0:notes.append("מגן")
		if u.hide>0:notes.append("נסתרת")
		if u.guard>0:notes.append("מתגוננת")
		if not notes.is_empty():w.words(" · ".join(notes),x-38,769,13,140,"#bfe8ff")
	w.frame("pill",490,637,770,44,.92)
	w.words(text,490,636,20,720,CREAM)
	commands()
func commands():
	var x=1160
	w.frame("box",x,706,512,188,.97)
	var on=phase=="menu"
	if not on:
		w.words("מד האחיות",x,664,20,300,HONEY)
		w.bar(x,700,400,24,bond/100.0,"#ff7fb6",str(int(bond))+"%")
		w.words("לחיצה בזמן הנכון מחזקת את המכה ומרככת פגיעה",x,742,17,470,CREAM)
		return
	if menu in ["root","aim"]:
		var names=["התקפה","כוחות","תיק","הגנה","דודידו","אחיות יחד"]
		var pics=["w%d%d"%[actor.i,w.state.arms[actor.i]],"i_star2","i_pack2","i_shield","i_parrot","i_heart2"]
		for k in 6:
			var bx=x+164-164*(k%3)
			var by=666+78*(k/3)
			var hot=(k==5 and bond>=100)
			w.frame("box_on" if hot or (k==0 and menu=="aim") else "box",bx,by,154,66)
			var pic=w.assets[pics[k]].get_size()
			var h=minf(46,46*pic.y/maxf(pic.x,pic.y))
			w.icon(pics[k],Vector2(bx+48,by),h,1.0 if not (k==4 and (bird or not w.state.bird)) else .35)
			w.words(names[k],bx-20,by,19,96,CREAM)
			w.hit(bx,by,154,66,pick.bind(k))
		if menu=="aim":w.words("לחצי על יריב",x-330,598,20,200,HONEY)
	elif menu=="skill":
		for k in 3:
			var s=G.SKILLS[actor.i][k]
			var ok=w.skill_open(actor.i,k)
			var by=650+50*k
			w.frame("pill_on" if w.hover(x,by,470,44) else "pill",x,by,470,43,1.0 if ok else .5)
			w.words(s[0] if ok else "עוד לא התגלה",x+148,by,19,150,HONEY if ok else "#9a93b8")
			w.words(s[4] if ok else "",x-36,by,14,232,CREAM)
			w.words(str(s[1]) if ok else "",x-192,by,18,60,"#9cd0ff")
			w.hit(x,by,470,44,skill.bind(k))
		back_button(x)
	else:
		for k in 2:
			var by=664+58*k
			w.frame("pill_on" if w.hover(x,by,470,50) else "pill",x,by,470,50)
			w.icon(["i_loaf","i_potion"][k],Vector2(x+190,by),36)
			w.words(["לחם חם  •  מחזיר חיים","טיפת טל  •  מחזירה כוח"][k],x+10,by,19,300,CREAM)
			w.words("× "+str(w.state[["bread","dew"][k]]),x-186,by,20,70,HONEY)
			w.hit(x,by,470,50,item.bind(["bread","dew"][k]))
		back_button(x)
func back_button(x):
	w.words("חזרה",x,787,17,120,HONEY)
	w.hit(x,787,160,30,back)
func result():
	var good=phase=="won"
	w.card(720,405,1440,810,0,"#0a0a2c8c","#00000000",0)
	w.panel_at(720,438,640,452)
	w.title_plate("ניצחון!" if good else "ננוח רגע",720,222,420)
	if good:
		for n in prize.size():
			var px=720+(prize.size()-1)*70-n*140
			w.slot(px,344,104,96,false)
			w.icon(prize[n][0],Vector2(px,342),62)
			w.words(prize[n][1],px,408,18,136,CREAM)
		for i in 3:
			var x=900-i*180
			w.icon("chip"+str(i),Vector2(x,480),72,1)
			w.words("דרגה "+str(w.level(i)),x,530,19,160,CREAM)
			if i in leveled:w.words("עלתה דרגה!",x,552,17,160,HONEY)
			else:w.bar(x,553,120,10,fmod(w.state.xp[i],6)/6.0,"#ffcf5a")
	else:w.paragraph(text,720,400,520,28)
	w.btn("ממשיכות" if good else "אל הפנס",720,598,260,done,"gold",62,25)
	w.hit(720,405,1440,810,done)
