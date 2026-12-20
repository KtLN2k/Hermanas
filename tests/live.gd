extends SceneTree
## Plays with real transitions, the way a player does: title, new game, a wild battle, defeat, retreat, next land.
var w
var good=true
func check(ok,what):
	print(what," ",ok)
	if not ok:good=false
func frames(n):
	for i in n:await physics_frame
func settle(limit=400):
	while (w.busy() or w.veil_go==1) and limit>0:
		limit-=1
		await physics_frame
	check(limit>0,"curtain opened")
func fight(win:bool):
	var limit=12000
	while w.page=="fight" and limit>0:
		limit-=1
		await physics_frame
		if w.battle==null or w.busy():continue
		var b=w.battle
		if not win:
			for u in b.units:
				if u.side==0:u.hp=0
		if b.phase=="menu":
			b.skill(0)
			if b.menu=="aim" and b.phase=="menu":b.target(b.alive(1)[0])
			if b.phase=="menu":
				b.menu="root"
				b.pick(3)
		elif b.phase in ["won","lost"]:b.done()
	check(limit>0,"battle closed")
func _initialize():
	w=load("res://scenes/Dreams.tscn").instantiate()
	w.set_script(load("res://tests/live_world.gd"))
	w.file_name="user://live-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(w.file_name))
	root.add_child(w)
	await frames(100)
	check(w.page=="title" and not w.gate_open,"waiting on the title")
	w.push(Vector2(700,400),-1)
	await frames(80)
	check(w.gate_open,"press to continue")
	w.push(Vector2(332,319),-1)
	await frames(10)
	await settle()
	check(w.began and w.page=="","new game")
	w.stage=22
	w.area=-1
	w.build()
	w.heal()
	await frames(80)
	check(w.prowl.size()==3,"shadows roam")
	w.truce=0
	w.prowl[0].home=w.hero().position+Vector2(90,20)
	w.prowl[0].node.position=w.prowl[0].home
	var limit=400
	while w.page!="fight" and limit>0:
		limit-=1
		await physics_frame
	check(w.page=="fight","a shadow caught the sisters")
	await fight(true)
	await settle()
	check(w.page=="" and w.battle==null and w.truce>0,"back in the forest")
	w.wild()
	await frames(60)
	await fight(false)
	await settle()
	check(w.page=="dialog" and w.state.hp.min()>0,"rest at the lantern")
	w.push(Vector2(720,600),-1)
	await frames(3)
	w.push(Vector2(720,600),-1)
	await frames(3)
	check(w.page=="","talk closes")
	w.wild()
	while w.battle==null or w.battle.phase!="menu":await physics_frame
	await settle()
	w.retreat()
	await frames(50)
	await settle()
	check(w.page=="","retreat")
	for n in range(22,27):
		w.stage=n
		w.build()
		w.page=""
		w.complete()
		await frames(60)
		await settle()
		if w.page=="dialog":w.page=""
	check(w.area==3,"crossed to the sea, stage "+str(w.stage))
	w.main_title()
	await frames(50)
	await settle()
	check(w.page=="title","main menu")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(w.file_name))
	print("RESULT ",good)
	quit(0 if good else 1)
