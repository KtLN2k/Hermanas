extends SceneTree
## A repeatable mid-game encounter and equipment walkthrough.
## godot --fixed-fps 24 --script res://tests/showcase.gd
## Add --write-movie <path>.avi on a machine with a display to record it.
const DB=preload("res://src/realm/db.gd")
var g
var t=0
var passed=true
func _initialize():call_deferred("run")
func frames(n:int):
	for i in n:
		await process_frame
		t+=1
func mark(label:String):print("SCENE ",t," ",label)
func check(ok,what:String):
	if not ok:
		passed=false
		push_error("Showcase: "+what)
func click(id:String):
	for z in g.ui.choices():
		if z.id==id:
			g.ui.press(z.r.get_center())
			g.ui.down_id=""
			return
	check(false,"missing button "+id)
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://showcase-test.json"
	root.add_child(g)
	seed(32257)
	g.conf.ease=false
	g.conf.hard=false
	g.conf.reduce=false
	g.mode="field"
	g.S=g.fresh()
	g.S.flags.intro=1
	g.S.seals=4
	g.S.coins=1250
	g.S.bag.merge({"b11":5,"b25":5})
	for i in 3:
		var h=g.S.party[i]
		h.lv=10
		h.xp=DB.xp_need(10)-30
		h.pts=0
		for slot in 6:h.eq[slot]=[[5,7,2][i],2]
		for branch in DB.BRANCH[i]:
			for k in branch[1].slice(0,3):h.sk[str(k)]=1
		h.sk[str([10,3,6][i])]=2
	g.heal_all()
	g.arrive("lanterns","",Vector2(495,692))
	g.banner[1]=0
	g.world.lead().snap_facing(7)
	g.scr.open("sisters")
	await frames(12)
	mark("party")
	await frames(48)
	g.scr.close()
	g.begin({"foes":[6,4,3],"tier":2,"first":1,"arena":"lanterns"})
	var f=g.fight
	await frames(20)
	mark("battle")
	var used=[]
	for step in 900:
		if f.over=="win":break
		if f.ring.has("t") and f.ring.s-f.ring.t<.1:f.tap()
		if f.menu=="main":
			var i=f.now.who
			var n=[10,3,6][i]
			mark("turn %d skill %d"%[i,n] if not i in used else "attack %d"%i)
			if not i in used:
				used.append(i)
				await frames(5)
				f.choose("skill")
				check(n in f.known() and f.usable(n),"known power")
				f.cursor=f.known().find(n)
				await frames(14)
				f.choose(n)
			else:
				f.choose("hit")
				f.choose(f.alive(1)[0])
		await frames(1)
	check(used.size()==3 and f.over=="win","three sisters won")
	if f.over!="win":
		quit(1)
		return
	check(g.S.coins>1250 and g.S.party[0].pts>0,"victory rewards")
	mark("prize")
	await frames(52)
	f.tap()
	await frames(24)
	mark("chest")
	var boxes=g.world.spots.filter(func(s):return s.kind=="chest" and s.i==0)
	if boxes.is_empty():
		push_error("Missing lantern chest")
		quit(1)
		return
	var before=g.S.gear.size()
	await frames(12)
	g.use(boxes[0])
	await frames(27)
	check(g.S.gear.size()==before+1 and g.popup.size()>0,"equipment from chest")
	mark("loot")
	await frames(36)
	var found=g.S.gear.back().duplicate()
	g.key(KEY_C)
	await frames(8)
	check(g.scr.name=="hero" and g.scr.who==found[0] and g.scr.slot_pick==found[2],"chest shortcut")
	mark("compare")
	await frames(25)
	click("w0")
	await frames(30)
	check(g.looks(found[0])[found[2]]==found[1],"wear the find")
	g.scr.close()
	g.arrive("village")
	g.banner[1]=0
	g.scr.open("shop","smith")
	await frames(12)
	mark("smith")
	g.scr.who=0
	var item=g.scr.wares()[0]
	var money=g.S.coins
	await frames(36)
	click("buy")
	await frames(19)
	check(g.S.coins==money-item.price,"purchase")
	click("a0")
	await frames(6)
	check(g.looks(0)[5]==item.set,"wear purchased staff")
	g.scr.open("shop","smith")
	g.scr.go(2)
	g.scr.who=0
	await frames(10)
	mark("forge")
	var attack=g.stats(0).atk
	await frames(32)
	click("forge")
	await frames(35)
	check(g.S.party[0].eq[5][1]==1 and g.stats(0).atk>attack,"upgrade changes power")
	g.scr.open("hero")
	g.scr.slot_pick=5
	await frames(12)
	mark("equipment")
	check(g.ui.models[0].wear==g.looks(0) and g.ui.models[0].polish==1,"matching rig")
	await frames(20)
	for step in 8:
		click("spin_next")
		await frames(9)
	await frames(12)
	g.scr.open("tree")
	await frames(8)
	click("k11")
	await frames(4)
	mark("powers")
	await frames(27)
	click("learn")
	await frames(45)
	check(g.rank(0,11)==1 and g.S.party[0].pts==0,"learned ultimate")
	g.scr.open("sisters")
	await frames(10)
	mark("return")
	await frames(40)
	g.store()
	var state=JSON.parse_string(FileAccess.get_file_as_string(g.save_path))
	check(int(state.party[0].eq[5][1])==1 and int(state.party[0].sk["11"])==1,"save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("SHOWCASE ",passed," frames ",t)
	await preload("res://tests/cleanup.gd").release_game(g)
	quit(0 if passed else 1)
