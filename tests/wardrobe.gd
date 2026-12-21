extends SceneTree
## Verify the visible outfit, the actual stats and the inventory together.
const DB=preload("res://src/realm/db.gd")
var g
var failures=0
var checks=0
func _initialize():call_deferred("run")
func check(value,what:String):
	checks+=1
	if not value:
		failures+=1
		print("BAD ",what)
func frames(n:int):
	for i in n:await process_frame
func touch(p:Vector2):
	for down in [true,false]:
		var e=InputEventScreenTouch.new()
		e.position=g.glass*p
		e.index=0
		e.pressed=down
		g._input(e)
func use(id:String):
	for z in g.ui.choices():
		if z.id==id:
			touch(z.r.get_center())
			return
	check(false,"missing "+id)
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://wardrobe-test.json"
	root.add_child(g)
	g.conf.sound=0
	g.conf.music=0
	g.mode="field"
	g.S=g.fresh()
	g.S.flags.intro=1
	g.heal_all()
	g.arrive("village")
	g.key(KEY_P)
	await frames(8)
	check(g.scr.name=="sisters","open the group by keyboard")
	use("sister2")
	await frames(2)
	check(g.S.lead==0 and g.scr.who==2,"browsing is independent of leadership")
	use("inspect")
	await frames(8)
	check(g.scr.name=="hero" and g.scr.who==2,"follow selected archer")
	g.scr.close()
	g.key(KEY_P)
	await frames(8)
	use("sister1")
	await frames(2)
	use("lead")
	check(g.S.lead==1 and g.world.lead().who==1,"confirm a new leader")
	for i in 3:
		for set_id in 10:
			var h=g.S.party[i]
			for slot in 6:h.eq[slot]=[(set_id+slot)%10,(i+set_id)%6]
			g.scr.open("hero")
			g.scr.who=i
			g.scr.spin=set_id%8
			await frames(5)
			var d=g.ui.models[i]
			check(d.wear==g.looks(i) and d.polish==h.eq[5][1],"outfit %d/%d"%[i,set_id])
			for slot in 6:
				check(d.sets[slot][0].resource_path.ends_with("%d_%d.webp"%[i,h.eq[slot][0]]),"atlas %d/%d/%d"%[i,set_id,slot])
			check(d.dir==set_id%8 and d.tip(0,20).is_finite(),"pose")
		g.scr.close()
	g.S=g.fresh()
	g.S.flags.intro=1
	# A pre-prologue save with a full starter set.
	for h in g.S.party:
		for slot in 6:h.eq[slot]=[0,0]
	g.world.refresh()
	g.S.gear=[[1,2,0,0],[1,3,0,1]]
	g.gift({"b11":2},"ציוד",[[1,6,0]])
	await frames(28)
	touch(g.scr.FOUND_GEAR.get_center())
	await frames(8)
	check(g.scr.name=="hero" and g.scr.who==1 and g.scr.slot_pick==0,"inspect chest on touch")
	var trial=g.stats(1,{"set":6,"slot":0,"up":0})
	check(trial.set==1 and g.stats(1).set==2 and g.looks(1)[0]==0,"comparison leaves the real set untouched")
	use("w0")
	await frames(5)
	check(g.looks(1)[0]==6 and g.stats(1)==trial,"top item is the drop and stats match")
	check(g.S.gear[2]==[1,0,0,0] and g.ui.models[1].wear==g.looks(1),"old crown retained")
	var stock=g.S.gear.duplicate(true)
	g.wear(2,2)
	check(g.S.gear==stock and g.looks(2)[0]==0,"cannot give someone else's gear")
	g.scr.close()
	g.S.coins=9999
	g.S.bag={"b11":30}
	check(not g.upgrade(0,5,0,0) and g.S.coins==9999,"insufficient iron")
	g.S.bag.b25=30
	for level in DB.MAX_UP:
		var before=g.S.coins
		var ore=g.S.bag.b11
		var iron=g.S.bag.b25
		var cost=DB.upgrade_cost(0,level)
		check(g.upgrade(0,5,0,level),"upgrade %d"%level)
		check(not g.upgrade(0,5,0,level),"stale quote %d"%level)
		check(g.S.coins==before-cost.coins and g.S.bag.b11==ore-cost.ore and g.S.bag.b25==iron-cost.iron,"pay once")
		check(g.world.lead().polish==level+1,"weapon light follows forge")
	check(not g.upgrade(0,5,0,DB.MAX_UP),"five stars is the cap")
	g.S.seals=4
	g.scr.open("shop","smith")
	var staff=g.scr.wares()[0]
	var money=g.S.coins
	g.scr.buy(staff)
	g.scr.buy(staff)
	check(g.S.coins==money-staff.price,"duplicate gear purchase")
	g.scr.close()
	g.store()
	g.S=g.fresh()
	g.restore()
	check(g.S.party[0].eq[5][1]==DB.MAX_UP and g.looks(1)[0]==6,"restore mixed equipment")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("WARDROBE ",checks," checks, ",failures," failures")
	await preload("res://tests/cleanup.gd").release_game(g)
	quit(0 if failures==0 else 1)
