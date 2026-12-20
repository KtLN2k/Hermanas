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
		world.fight(7)
		world.fight(4)
		for j in 3:
			if world.fear>2:world.fight(0)
		world.fight(2)
		check(world.has("rare"),"rare calm")
		world.close()
	await visit("castle")
	check(world.has("castle") and world.state.feather==25 and 5 in world.state.owned,"castle & feathers")
	world.close()
	world.return_to(2)
	world.state.hp=[1,1,1]
	world.encounter("pillow",false)
	world.fight(5)
	world.fight(0)
	world.fight(0)
	check(world.page=="dialog" and world.state.hp.min()>1,"safe revival")
	world.close()
	world.stage=44
	world.gate=.008
	world.state.held=[1]
	world.build()
	world.gate=.008
	await frames(4)
	check(world.stage==43 and world.state.held.is_empty(),"gate retry")
	print("RESULT ",not failed)
	quit(1 if failed else 0)
