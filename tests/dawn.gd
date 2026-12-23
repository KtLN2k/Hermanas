extends SceneTree
const Files=preload("res://src/realm/journey_file.gd")
var g
var failures=0
var checks=0
func _initialize():call_deferred("run")
func check(ok,what:String):
	checks+=1
	if not ok:
		failures+=1
		print("BAD ",what)
func frames(n:int):
	for i in n:await process_frame
## Where something pinned to a corner of the screen is on the page (a small screen enlarges it).
func pinned(p:Vector2,side:=-1.0)->Vector2:return (p+Vector2(side*g.hud_extra.x,g.hud_extra.y)-Vector2(720,405))*g.hud+Vector2(720,405)
func touch(at:Vector2,down:bool,index:=0):
	var e=InputEventScreenTouch.new()
	e.index=index
	e.position=g.glass*at
	e.pressed=down
	g._input(e)
func press(id:String,index:=0):
	for z in g.ui.zones:
		if z.id==id:
			touch(z.r.get_center(),true,index)
			touch(z.r.get_center(),false,index)
			return
	check(false,"missing touch target "+id)
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	var path="user://dawn-%d.json"%Time.get_ticks_usec()
	g.save_path=path
	root.add_child(g)
	g.conf.music=0
	g.conf.sound=0
	g.touch_mode=true
	g.layout(Vector2(1800,810),Vector2(86,24))
	await g.start(false)
	await frames(25)
	check(g.mode=="prologue" and g.talk.is_empty() and not g.store(),"no early checkpoint")
	for i in 3:
		check(g.looks(i)==[-1,-1,-1,-1,-1,0] and g.stats(i).set==0,"everyday clothes")
		var h=g.S.party[i].duplicate(true)
		check(Files.sister(h),"new format")
		h.eq[5]=[-1,0]
		check(not Files.sister(h),"weapon required")
		h.eq[5]=[0,0]
		h.eq[1]=[-1,1]
		check(not Files.sister(h),"no phantom upgrades")
	for page in g.prologue.PAGES.size():
		check(g.prologue.page==page,"notebook page %d"%page)
		if page==1:g.key(KEY_ENTER)
		else:press("book" if page==2 else "next_page")
		await frames(20)
	check(g.mode=="prologue" and g.prologue.gone>0 and g.paper.tremor>0,"the page takes them")
	for i in 900:
		await process_frame
		if g.mode=="field" and not g.busy:break
	await frames(10)
	check(g.mode=="field" and g.S.map=="meadow" and g.talk.size()>0 and g.team()==[2],"Avia wakes alone in the meadow")
	g.key(KEY_ESCAPE)
	await frames(10)
	# From here on the older checks need all three sisters, together in the village.
	g.S.flags.open=0
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	g.S.lead=0
	g.S.coins=120
	g.S.quests={}
	g.arrive("village","")
	await frames(10)
	check(g.S.map=="village" and not g.world.lead().unarmed,"weapons in the village")
	g.key(KEY_ESCAPE)
	if g.scr.name!="":g.scr.close()
	await frames(5)
	for size in [Vector2(1440,1080),Vector2(1920,810),Vector2(1440,810)]:
		g.touch_mode=true
		g.layout(size,Vector2(45,15))
		await frames(4)
		check((g.glass*Vector2(720,405)).is_equal_approx(size/2),"center")
		for z in g.ui.zones:
			if z.id in ["jump","mmenu","p0","p2","mbag","mini"]:
				var bounds=Rect2(Vector2(45,15),size-Vector2(90,30)).grow(.1)
				check(bounds.encloses(g.glass*z.r),"safe area "+z.id)
		var p=pinned(Vector2(174,640))
		touch(p,true)
		check(g.stick_id==0 and g.hudded(p).distance_to(g.stick_from)<.1,"thumb position")
		touch(p,false)
		press("mhero")
		await frames(5)
		check(g.scr.name=="hero","translated menu button")
		g.scr.close()
		await frames(3)
	check(not g.upgrade(0,1,-1,0),"cannot forge fabric")
	g.scr.open("shop","market")
	g.scr.who=0
	var stock=g.scr.wares().filter(func(q):return q.k=="gear")
	check(stock.size()==5 and stock.all(func(q):return q.who==g.scr.who),"five purchasable slots for the chosen one")
	var coat=stock.filter(func(q):return q.slot==1)[0]
	var before=g.stats(0)
	g.scr.buy(coat)
	check(g.scr.name=="ask" and g.S.coins==120-coat.price,"market quote")
	g.scr.question[1][0][1].call()
	check(g.S.gear.is_empty() and g.looks(0)==[-1,0,-1,-1,-1,0],"no fake clothes stashed")
	check(g.stats(0).hp>before.hp and g.stats(0).set==0,"piece alone")
	g.scr.close()
	g.S.party[1].eq=[[0,0],[0,0],[0,0],[0,0],[0,0],[0,0]]
	check(g.store() and Files.valid(Files.read(path)),"mixed checkpoint")
	g.title()
	await g.start(true)
	await frames(8)
	check(g.mode=="field" and g.S.map=="village","resume bypass")
	check(g.looks(0)[1]==0 and g.stats(1).set==2 and g.stats(2).set==0,"legacy and casual stats")
	g.title()
	await g.start(false)
	await frames(22)
	press("skip")
	await frames(50)
	check(g.mode=="field" and g.S.map=="meadow","touch skip")
	await preload("res://tests/cleanup.gd").release_game(g)
	for suffix in ["",".previous",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("DAWN %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
