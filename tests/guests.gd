extends SceneTree
## The eight houses on the way: whoever lives there, their errand, the creature that sometimes stands in between,
## the keepsake and what it changes, in both languages. Also that every house can be walked into and out of.
const DB=preload("res://src/realm/db.gd")
const L=preload("res://src/realm/lang.gd")
var g
var bad=0
var checks=0
var he=RegEx.create_from_string("[א-ת]")
func check(ok,what:String):
	checks+=1
	if ok:return
	bad+=1
	print("BAD ",what)
func talk_out(n:=2500):
	for i in n:
		await process_frame
		if g.talk.size()>0:
			if L.on:for q in g.talk:check(not he.search(str(q[1])+L.t(DB.speaker(str(q[0])))),"english: "+str(q))
			for q in g.talk:check(ResourceLoader.exists("res://art/realm/npc/%s.webp"%q[0].get_slice("/",1)) if str(q[0]).begins_with("npc/") else true,"a picture for "+str(q[0]))
			g.talk_t=99
			g.next_line()
		elif g.popup.size()>0:
			g.popup[2]=-9
			g.close_popup()
		elif not g.busy and g.mode=="field":return
	check(false,"stuck in a talk")
func spot(key:String,role:String):
	for s in g.world.spots:if s.get("key","")==key and s.get("role","")==role:return s
	return null
func near(s,what:String):
	check(g.world.free_at(s.p) or g.world.nearest(s.p).distance_to(s.p)<90,what+" can be reached")
func reach(a:Vector2,b:Vector2)->bool:
	var w=g.world
	var to=w.nearest(b)
	var from=w.nearest(a)
	return w.grid.get_id_path(Vector2i(from/w.cell),Vector2i(to/w.cell)).size()>0
func go(map:String,from:=""):
	g.arrive(map,from if from!="" else g.S.map)
	await process_frame
	g.talk=[]
	g.busy=false
func fresh():
	g.S=g.fresh()
	g.heal_all()
	g.mode="field"
	for k in g.S.flags.keys():if str(k).begins_with("open"):g.S.flags.erase(k)
	g.S.flags["intro"]=1
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
func story(key:String):
	var T=g.Tales
	var t=T.TALES[key]
	fresh()
	g.S.seals=int(t.need)-1
	var home=T.home(key)
	if int(t.need)>0:
		await go(home)
		check(spot(key,"teller")==null and spot(key,"guest")!=null,key+": they are at home, but it is not time yet")
		T.visit(g,spot(key,"guest"))
		await talk_out()
	g.S.seals=int(t.need)
	if home!=t.region:
		await go(t.region,home)
		var door=null
		for s in g.world.spots:if s.get("to","")==home:door=s
		check(door!=null,key+": the house stands in "+t.region)
		if door:
			check(reach(Vector2(g.world.m.spawn[0],g.world.m.spawn[1]) if g.world.m.get("spawn") else Vector2(g.world.m.exits[0].at[0],g.world.m.exits[0].at[1]),door.p+Vector2(0,20)),key+": the door can be walked to")
			check(g.world.here().distance_to(door.p)<200,key+": one comes out of the door")
	await go(home,t.region)
	var s=spot(key,"teller")
	check(s!=null,key+": somebody has a story")
	if s==null:return
	near(s,key+": the teller")
	var target=T.followed(g)
	T.visit(g,s)
	await talk_out()
	check(T.state(g,key)==1,key+": begun")
	check(T.followed(g)==key and T.target(g)[0]==t.region,key+": the arrow leads to the things")
	T.visit(g,spot(key,"guest"))
	await talk_out()
	await go(t.region)
	var before=g.stats(0)
	for i in 3:
		var it=spot(key,"item")
		check(it!=null,key+": thing %d"%i)
		if it==null:return
		check(reach(g.world.here(),it.p),key+": the way to thing %d"%i)
		T.visit(g,it)
		await talk_out()
	check(T.count(g,key)==3,key+": all three")
	if t.has("boss"):
		check(g.world.tale_boss!=null,key+": somebody stands in between")
		T.face(g,key)
		for i in 900:
			await process_frame
			if g.talk.size()>0:
				if L.on:for q in g.talk:check(not he.search(str(q[1])+L.t(DB.speaker(str(q[0])))),"english: "+str(q))
				g.talk_t=99
				g.next_line()
			if g.mode=="fight":break
		check(g.mode=="fight",key+": the fight")
		for i in 60:await process_frame
		for u in g.fight.units:if u.side==1:u.hp=0
		g.fight.win(g.fight.token)
		for i in 3000:
			await process_frame
			if g.mode=="fight":
				g.fight.tap()
				g.key(KEY_ENTER)
			else:break
	else:
		check(T.target(g)[0]==home,key+": the arrow leads back")
		if home!=t.region:await go(home,t.region)
		T.visit(g,spot(key,"guest"))
	await talk_out(6000)
	check(T.state(g,key)==2,key+": told")
	check(g.People.met(g,int(t.who)),key+": a new acquaintance")
	var now=g.stats(0)
	check(["hp","mp","healing","walk","bond","mpregen","dodge","luck"].any(func(k):return now[k]>before[k]),key+": the keepsake helps")
	await go(t.settle[0] if t.has("settle") else home)
	s=spot(key,"guest")
	check(s!=null,key+": they stay")
	if s:
		T.visit(g,s)
		await talk_out()
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://guests_test.json"
	root.add_child(g)
	g.conf.music=0
	g.conf.sound=0
	for i in 20:await process_frame
	for tongue in ["he","en"]:
		g.speak_in(tongue)
		for key in DB.Guests.TALES:await story(key)
	g.speak_in("he")
	fresh()
	for key in DB.Guests.TALES:g.S.flags["tale:"+key]=2
	g.scr.open("pals")
	for i in 3:
		g.scr.scroll=i*2
		for k in 6:await process_frame
	g.scr.close()
	print("GUESTS %d checks, %d bad"%[checks,bad])
	quit(1 if bad else 0)
func _initialize():run()
