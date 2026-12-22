extends SceneTree
## The paper theatre: figures, live windows and effects through fights, travel and losses.
## Run with --headless --fixed-fps 60 --script res://tests/paper_theatre.gd
const DB=preload("res://src/realm/db.gd")
const FX=preload("res://src/realm/fx.gd")
var g
var bad=0
func _initialize():run()
func check(ok:bool,what:String):
	print("ok  " if ok else "BAD ",what)
	if not ok:bad+=1
func frames(n:int):for k in n:await process_frame
func quiet():
	for k in 200:
		await process_frame
		if g.popup.size()>0:g.close_popup()
		elif g.talk.size()>0:g.end_talk()
		elif g.mode=="field" and not g.busy:return
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://paper_theatre.json"
	root.add_child(g)
	await create_timer(.4).timeout
	g.S=g.fresh()
	for r in DB.REGION+["village"]:g.S.flags["met:"+r]=1
	g.heal_all()
	g.mode="field"
	var p=g.paper
	for id in DB.REGION+["village","bakery","lair_grove"]:
		g.arrive(id,"")
		await frames(4)
		var stand=g.world.stage.get_children().filter(func(n):return n is Sprite2D or n.has_method("act")).size()
		check(p.shown.size()>=stand,"every figure of %s stands on the page (%d of %d)"%[id,p.shown.size(),stand])
	# animals survive a battle, fighters leave with it
	g.arrive("grove","")
	await frames(5)
	var wild=g.world.wild.size()
	check(wild>0,"animals live in the grove")
	g.fight.sim=true
	for round_ in 2:
		g.begin({"foes":[1,16],"tier":0.0,"first":0,"arena":"grove"})
		for k in 200:
			await process_frame
			if g.mode=="fight" and is_instance_valid(g.fight.stage) and is_same(p.duel_token,g.fight.stage):break
		check(p.duel_cards.size()==7,"three sisters, two creatures and the backdrop")
		check(p.slots.filter(func(q):return q!=null and q.has("duel")).size()==3,"three windows for the sisters")
		for k in 4000:
			await process_frame
			if g.mode=="field" and not g.busy:break
		await quiet()
		await frames(6)
		check(p.slots.filter(func(q):return q!=null and q.has("duel")).is_empty(),"the windows close after the battle")
		check(g.world.wild.size()==wild and g.world.wild.all(func(a):return is_instance_valid(a)),"the animals are still there")
	for k in 12:
		g.arrive(["grove","garden"][k%2],"")
		await frames(3)
	check(p.slots.filter(func(q):return q!=null).size()<=4,"travelling does not pile up windows")
	# every power and every effect has its scraps, and they all leave
	for w in 3:for k in 12:for ph in 3:FX.play(g.world.top,"s%d_%d_%d"%[w,k,ph],g.world.here(),{"size":200})
	for k in 18:FX.play(g.world.top,"act_%d"%k,g.world.here(),{"size":200})
	for k in 12:
		FX.play(g.world.top,"foe_%d"%k,g.world.here(),{"size":200})
		FX.play(g.world.top,"aid_%d"%k,g.world.here(),{"size":200})
	await frames(3)
	check(p.bits.size()>50,"powers throw paper")
	await create_timer(3.5).timeout
	check(p.bits.is_empty(),"the page is swept clean")
	# a finger on a standing figure finds it, a finger on the page finds the ground
	var f=g.world.foes[0]
	g.world.lead().position=g.world.nearest(f.position+Vector2(120,60))
	g.world.cam.position=f.position
	await frames(40)
	var on=p.project(f.position,60)
	check(p.touch(on).distance_to(f.position)<90,"touching a creature")
	print("PAPER ",bad," problems")
	quit(0 if bad==0 else 1)
