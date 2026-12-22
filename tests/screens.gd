extends SceneTree
## The same game on every glass: phones, tablets, square and very long screens, upright and on their side.
## Real touches are sent in the coordinates of the glass, so the turning and the enlarging are checked as well.
const SIZES=[[844,390],[667,375],[932,430],[568,320],[800,360],[1024,768],[1180,820],[900,840],[1280,720],[1920,1080],[3440,1440],[390,844],[375,667],[768,1024],[412,915]]
var g
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		print("BAD ",what)
func settle(n:=6):
	for i in n:await process_frame
## From the page of 1440 by 810 to a point of the glass.
func on_glass(p:Vector2)->Vector2:return root.get_final_transform()*(g.glass*p)
func finger(p:Vector2,down:bool,i:=0):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=p
	e.pressed=down
	root.push_input(e)
func slide(p:Vector2,i:=0):
	var e=InputEventScreenDrag.new()
	e.index=i
	e.position=p
	root.push_input(e)
func zone(id:String):
	for z in g.ui.zones+(g.board.zones if g.board else []):if z.id==id:return z
	return null
func press(id:String):
	var z=zone(id)
	check(z!=null,"no zone "+id)
	if z==null:return
	finger(on_glass(z.r.get_center()),true)
	await settle(2)
	finger(on_glass(z.r.get_center()),false)
	await settle()
## Everything that can be pressed is wholly on the glass.
func inside(where:String,size:Vector2):
	var glass=Rect2(Vector2.ZERO,size).grow(3)
	for z in g.ui.zones+(g.board.zones if g.board else []):
		if z.id in ["veil","pop","talk","scroll","book"] or not z.act.is_valid():continue
		var a=on_glass(z.r.position)
		var r=Rect2(a,Vector2.ZERO).expand(on_glass(z.r.end))
		check(glass.encloses(r),"%s: %s is off the glass %s"%[where,z.id,r])
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://screens-%d.json"%Time.get_ticks_usec()
	g.density=1.0
	root.add_child(g)
	await settle()
	g.touch_mode=true
	for i in 7:if not i in g.S.joined:g.S.joined.append(i)
	g.S.team=[0,1,2,3]
	g.S.flags.intro=1
	g.S.seals=4
	g.mode="field"
	g.arrive("village")
	await settle(20)
	for s in SIZES:
		var size=Vector2(s[0],s[1])
		var at="%dx%d"%s
		root.size=Vector2i(size)
		g.resize()
		await settle(10)
		check(g.sideways==(size.y>size.x*1.05),at+" turned")
		check(g.view_size.x>g.view_size.y,at+" page lies on its side")
		check(g.small==(minf(size.x/1440,size.y/810)<.62 if not g.sideways else minf(size.y/1440,size.x/810)<.62),at+" small")
		# the page is spread over the whole glass
		var corner=on_glass(g.screen.position)
		var other=on_glass(g.screen.end)
		check(Rect2(corner,Vector2.ZERO).expand(other).size.distance_to(size)<4,"%s spread %s %s"%[at,corner,other])
		g.scr.close()
		await settle()
		inside(at+" field",size)
		# a figure and the place where a finger looks for it are the same
		var here=g.world.here()
		check(g.paper.unproject(g.paper.project(here)).distance_to(here)<12,"%s project %s"%[at,g.paper.unproject(g.paper.project(here))-here])
		# the stick
		var c=Vector2(-g.hud_extra.x,g.hud_extra.y)+Vector2(180,640)
		var p=(c-Vector2(720,405))*g.hud+Vector2(720,405)
		finger(on_glass(p),true,3)
		slide(on_glass(p+Vector2(90,0)),3)
		await settle(1)
		check(g.stick.x>.5 and absf(g.stick.y)<.2,"%s stick %s"%[at,g.stick])
		finger(on_glass(p+Vector2(90,0)),false,3)
		check(g.stick==Vector2.ZERO,at+" stick let go")
		for name in ["menu","bag","hero","tree","journal","map","sisters","controls","camp","tower"]:
			g.scr.open(name)
			await settle(4)
			inside(at+" "+name,size)
			g.scr.close()
		g.world.frozen=false
		await settle()
		g.scr.open("menu")
		await settle()
		await press("breduce")
		check(g.conf.reduce,at+" a touch turns a setting on")
		await press("breduce")
		check(not g.conf.reduce,at+" and off")
		# next to the button, but closer to it than to anything else
		var z=zone("breduce")
		if z!=null:
			finger(on_glass(Vector2(z.r.position.x-7.0/g.phys,z.r.get_center().y)),true)
			finger(on_glass(Vector2(z.r.position.x-7.0/g.phys,z.r.get_center().y)),false)
			await settle()
			check(g.conf.reduce,at+" a wide finger")
			g.conf.reduce=false
		g.scr.close()
		await settle()
		g.begin({"foes":[0,1],"tier":1,"first":1,"arena":"grove"})
		for k in 400:
			await process_frame
			if g.mode=="fight" and g.fight.now!=null and g.fight.menu!="" and g.fight.now.side==0:break
		await settle()
		check(zone("cmd0")!=null,at+" battle orders")
		inside(at+" battle",size)
		if zone("cmd1")!=null:
			await press("cmd1")
			check(g.fight.menu=="skill",at+" powers "+g.fight.menu)
			inside(at+" powers",size)
			await press("undo")
			check(g.fight.menu=="main",at+" back "+g.fight.menu)
		g.fight.clear()
		g.fight.visible=false
		g.mode="field"
		g.busy=false
		g.popup=[]
		g.talk=[]
		await settle()
	# a long list follows the finger, and a swipe is not a tap
	root.size=Vector2i(844,390)
	g.resize()
	for id in g.DB.ITEM:g.S.bag[id]=2
	g.scr.open("bag")
	await settle()
	check(g.scr.scroll_max>0,"long bag")
	var a=zone("g0").r.get_center()+Vector2(0,250)
	var before=g.scr.pick
	finger(on_glass(a),true)
	for i in 12:slide(on_glass(a-Vector2(0,i*22)))
	finger(on_glass(a-Vector2(0,242)),false)
	await settle()
	check(g.scr.scroll>0 and g.scr.pick==before,"swipe %d %d"%[g.scr.scroll,g.scr.pick])
	g.scr.close()
	# big letters on a big screen, for whoever wants them
	root.size=Vector2i(1440,810)
	g.resize()
	check(not g.small and g.hud==1.0,"a computer is not a phone")
	g.conf.big=true
	g.resize()
	check(g.small and g.ui.bump(14)>14,"big letters")
	g.conf.big=false
	g.resize()
	# a narrow window of a computer stays as it is
	g.touch_mode=false
	root.size=Vector2i(500,900)
	g.resize()
	check(not g.sideways,"a mouse window does not turn")
	root.size=Vector2i(1440,810)
	g.resize()
	# a slow device: fewer things in the air, then a softer picture, and never softer for nothing
	g.pace(60)
	check(not g.thrifty and g.sharp==1.0,"a quick device keeps everything")
	g.pace(25)
	check(g.thrifty and g.sharp==1.0,"first the air")
	for fps in [25,30,33]:g.pace(fps)
	check(g.sharp<.85,"then the picture %s"%g.sharp)
	g.sharpen(1)
	g.ease_was=[0.0,1.0]
	for fps in [25,25,25,25,25]:g.pace(fps)
	check(is_equal_approx(g.sharp,1.0),"no use, so it is sharp again %s"%g.sharp)
	g.thrifty=false
	# a game pad
	await settle()
	var b=InputEventJoypadButton.new()
	b.pressed=true
	b.button_index=JOY_BUTTON_START
	root.push_input(b)
	await settle()
	check(g.scr.name=="menu","pad opens the menu")
	b=b.duplicate()
	b.button_index=JOY_BUTTON_B
	root.push_input(b)
	await settle()
	check(g.scr.name=="","pad closes it")
	print("SCREENS %d checks, %d failures"%[checks,failures])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	quit(1 if failures else 0)
