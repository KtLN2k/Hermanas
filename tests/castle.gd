extends SceneTree
## The Folding Castle from the first tremor to the open window, in both languages, with the real battle at the top.
const DB=preload("res://src/realm/db.gd")
const L=preload("res://src/realm/lang.gd")
var g
var bad=0
var checks=0
func check(ok,what:String):
	checks+=1
	if ok:return
	bad+=1
	print("BAD ",what)
func talk_out(n:=2500):
	for i in n:
		await process_frame
		if g.talk.size()>0:
			if L.on:for q in g.talk:check(not RegEx.create_from_string("[א-ת]").search(str(q[1])),"english: "+str(q[1]))
			g.talk_t=99
			g.next_line()
		elif g.popup.size()>0:
			g.popup[2]=-9
			g.close_popup()
		elif not g.busy and g.mode=="field":return
	check(false,"stuck in a talk")
func role(name:String):
	for s in g.world.spots:if str(s.get("role","")).begins_with("castle:"+name):return s
	return null
func visit(name:String):
	var s=role(name)
	check(s!=null,"there is a %s in %s"%[name,g.S.map])
	if s==null:return
	check(g.world.free_at(s.p) or g.world.nearest(s.p).distance_to(s.p)<90,"%s can be reached"%name)
	g.Tales.visit(g,s)
	await talk_out()
func go(map:String):
	g.arrive(map,g.S.map)
	await process_frame
	g.greet()
	await talk_out()
func story():
	var C=g.Tales.Castle
	g.S=g.fresh()
	g.heal_all()
	g.mode="field"
	for k in g.S.flags.keys():if str(k).begins_with("open"):g.S.flags.erase(k)
	g.S.flags["intro"]=1
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	g.S.seals=4
	await go("lanterns")
	check(C.step(g)==0,"nothing shakes before the fifth seal")
	check(not g.world.spots.any(func(s):return s.get("to","")=="castle"),"no castle yet")
	g.S.seals=5
	g.arrive("lanterns","")
	g.greet()
	check(g.talk.size()>0 and g.talk[0].size()==3,"the first line carries the earthquake")
	check(g.paper.tremor>0,"the ground moved")
	await talk_out()
	check(C.step(g)==1,"step 1")
	check(g.world.spots.any(func(s):return s.get("to","")=="castle"),"the castle stands in the forest")
	check(C.target(g)[0]=="castle","the arrow leads there")
	await go("castle")
	check(C.step(g)==2,"Tippy was met")
	check(C.blocks(g,"castlehall")!="","the door is shut")
	await visit("clock")
	check(C.step(g)==3,"three hands to find")
	for i in 3:await visit("hand")
	check(C.step(g)==4,"all the hands")
	await visit("clock")
	check(C.step(g)==5 and C.blocks(g,"castlehall")=="","the door opened")
	await go("castlehall")
	check(C.blocks(g,"castletower")!="","the stairs are folded")
	await visit("queen")
	check(C.step(g)==6,"the search")
	await visit("memory2")
	await go("castlesew")
	await visit("memory0")
	check(C.target(g)[0]=="castlenursery","the arrow goes on to the nursery")
	await go("castlenursery")
	await visit("memory1")
	check(C.step(g)==7,"three memories")
	await go("castlehall")
	for n in 3:await visit("talk")
	await visit("queen")
	check(C.step(g)==8 and C.blocks(g,"castletower")=="","she remembered")
	await go("castletower")
	check(g.world.tale_boss!=null,"the storm waits at the top")
	g.Tales.face(g,"castle")
	for i in 900:
		await process_frame
		if g.talk.size()>0:
			g.talk_t=99
			g.next_line()
		if g.mode=="fight":break
	check(g.mode=="fight" and g.fight.units.any(func(u):return u.side==1 and u.boss),"the storm fights")
	var coins=int(g.S.gold) if g.S.has("gold") else 0
	var pts=int(g.S.party[0].pts)
	for i in 60:await process_frame
	for u in g.fight.units:if u.side==1:u.hp=0
	g.fight.win(g.fight.token)
	for i in 3000:
		await process_frame
		if g.mode=="fight":
			g.fight.tap()
			g.key(KEY_ENTER)
		else:break
	await talk_out(6000)
	check(C.step(g)==9,"the castle is open")
	check(g.S.map=="castlehall","home in the hall")
	check(int(g.S.party[0].pts)>=pts+2,"two points each")
	check(role("talk")!=null and not C.active(g),"everybody stays")
	for s in g.world.spots.filter(func(s):return str(s.get("role","")).begins_with("castle:")):
		g.Tales.visit(g,s)
		await talk_out()
	await go("castle")
	check(role("hand")==null,"nothing left to pick")
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://castle_test.json"
	root.add_child(g)
	g.conf.music=0
	g.conf.sound=0
	for i in 20:await process_frame
	for tongue in ["he","en"]:
		g.speak_in(tongue)
		await story()
	g.speak_in("he")
	print("CASTLE %d checks, %d bad"%[checks,bad])
	quit(1 if bad else 0)
func _initialize():run()
