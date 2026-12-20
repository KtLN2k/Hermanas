extends "res://tests/campaign.gd"
func visit(tag):
	if not world.things.has(tag):
		check(false,"missing "+tag)
		return
	world.navigate(tag)
	await walk()
func exercise():
	if not "--verify" in OS.get_cmdline_user_args():
		quit(2)
		return
	world=load("res://scenes/Dreams.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	await frames(3)
	world.start(true)
	world.stage=75
	world.state.skills=[5,5,5]
	world.state.bird=true
	world.state.stars=5
	world.state.pages=["המגלשה"]
	world.state.stone=4
	world.state.feather=2
	for area in range(2,7):
		world.return_to(area)
		await frames(5)
		world.open_ui("map")
		await frames(3)
		world.close()
		for k in range(1 if area<=3 else 0,5):await visit("pen"+str(k))
		for tag in ["memory","gift","friend","chest","race"]:
			await visit(tag)
			if world.page=="dialog":world.close()
		for i in 3:
			world.guide()
			await walk()
		check(world.has("race") and world.has("sent") and world.has("memory") and world.has("chest"),"side quests "+str(area))
		if world.page=="dialog":world.close()
		world.weather_tick=[0,0,26,78,52,104,104][area]
		await frames(3)
		check(world.things.rare.visible,"rare visible "+str(area))
		await visit("rare")
		check(world.page=="fight","rare page")
		await win_fight()
		check(world.has("rare"),"rare calm")
		world.close()
	await visit("castle")
	check(world.has("castle") and world.state.feather==25 and 5 in world.state.owned,"castle & feathers")
	world.close()
	world.return_to(2)
	world.encounter("pillow",false)
	for u in world.battle.units:
		if u.side==0:u.hp=0
	for k in 400:
		await frames(1)
		if world.battle!=null and world.battle.phase=="lost":world.battle.done()
	check(world.page=="dialog" and world.state.hp.min()>1,"safe revival")
	world.close()
	for how in 3:
		world.wild()
		await win_fight()
		check(world.page=="","wild battle "+str(how))
	world.state.spark=4000
	for i in 3:
		for n in range(1,4):
			world.buy("arms",i,n)
			world.buy("outfit",i,n)
		check(world.state.arms[i]==3 and world.state.outfit[i]==3,"gear for "+str(i)+" attack "+str(world.stat(i,"atk")))
		world.equip("wear",i,4)
	check(world.state.spark>=0 and world.state.spark<4000,"sparks left "+str(world.state.spark))
	for id in ["sisters","bag","shop","journal","map","pause","settings","album","help","again"]:
		world.open_ui(id)
		for k in 5:
			world.set_tab(k)
			world.pickd=k
			world.slot_open=["","arms","outfit","wear",""][k]
			await frames(2)
		world.page=""
	world.stage=44
	world.gate=.008
	world.state.held=[1]
	world.build()
	world.gate=.008
	await frames(4)
	check(world.stage==43 and world.state.held.is_empty(),"gate retry")
	print("RESULT ",not failed)
	quit(1 if failed else 0)
