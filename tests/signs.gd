extends SceneTree
## Names of places: quiet at the foot of the page near a way out, a title on arrival that fades, and nothing on the doors.
var g
var bad=0
func check(ok,what:String):
	if ok:return
	bad+=1
	print("BAD ",what)
func frames(n:int):for i in n:await process_frame
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://signs_test.json"
	root.add_child(g)
	g.conf.music=0
	g.conf.sound=0
	await frames(10)
	g.S=g.fresh()
	g.S.flags={"intro":1}
	for m in g.DB.STORY:g.S.flags["met:"+m]=1
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	g.heal_all()
	g.mode="field"
	g.veil=0
	g.veil_to=0
	var u=g.scr
	g.arrive("village","",Vector2(1700,1480))
	check(g.banner[0]==g.world.m.name and g.banner[1]>3,"a title on arrival")
	await frames(230)
	check(g.banner[1]<=0,"the title goes away by itself")
	check(u.sign_a==0,"nothing in the middle of the village")
	var door=g.world.spots.filter(func(s):return s.get("to","")=="home")[0]
	g.world.lead().position=g.world.nearest(door.p+Vector2(0,130))
	await frames(40)
	check(u.sign_to=="home" and u.sign_a==1,"near the door the name of the house comes up")
	g.travel("home","village")
	for i in 200:
		await process_frame
		if not g.busy:break
	check(g.S.map=="home" and g.veil_text=="" and g.banner[1]>2.8,"the title waits for the page to open")
	await frames(230)
	check(u.sign_a==0,"the door just used stays quiet")
	g.world.lead().position=g.world.nearest(Vector2(720,480))
	await frames(20)
	var out=g.world.spots.filter(func(s):return s.get("to","")=="village")[0]
	g.world.lead().position=g.world.nearest(out.p+Vector2(0,-120))
	await frames(40)
	check(u.sign_to=="village" and u.sign_a==1,"on the way out, the name of where it leads")
	g.world.lead().position=g.world.nearest(Vector2(720,480))
	await frames(40)
	check(u.sign_a==0,"and it fades when she walks away")
	print("SIGNS %d bad"%bad)
	quit(1 if bad else 0)
func _initialize():run()
