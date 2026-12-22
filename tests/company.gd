extends SceneTree
## The growing company: an older journey opens, the team of four keeps its rules,
## everybody learns, and Dudido helps in battle.
const DB=preload("res://src/realm/db.gd")
const Tales=preload("res://src/realm/tales.gd")
const Files=preload("res://src/realm/journey_file.gd")
var g
var bad=0
func check(v,what:String):
	print("ok  " if v else "BAD ",what)
	if not v:bad+=1
func _initialize():call_deferred("run")
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://company-test.json"
	root.add_child(g)
	g.conf.sound=0
	g.conf.music=0
	# a journey written before the friends existed
	g.mode="field"
	g.S=g.fresh()
	g.S.flags.intro=1
	g.S.seals=3
	g.arrive("village")
	check(g.store(),"write a journey")
	var d=JSON.parse_string(FileAccess.get_file_as_string(g.save_path))
	d.party=d.party.slice(0,3)
	d.party[1].lv=9
	d.erase("joined")
	d.erase("team")
	var f=FileAccess.open(g.save_path,FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	g.S=g.fresh()
	check(g.restore() and g.S.party.size()==DB.HEROES and g.joined()==[0,1,2] and g.team()==[0,1,2] and int(g.S.party[1].lv)==9,"an older journey opens with three sisters")
	# while Avia is alone, a sister who has not been found yet says nothing
	g.S=g.fresh()
	g.S.joined=[2]
	g.S.team=[2]
	g.S.lead=2
	for kind in ["well","well","sword","sword","book"]:
		g.talk=[]
		g.use({"kind":kind,"p":Vector2.ZERO})
		check(not g.talk.is_empty() and g.talk.all(func(q):return str(q[0])=="2"),"alone at the "+kind)
		if kind=="sword":g.S.flags["sword"]=1
	for k in g.DB.MEET:
		g.talk=[]
		g.S.quests={k:0}
		g.chat(int(g.DB.QUEST[k][4]))
		check(not g.talk.is_empty() and g.talk.all(func(q):return str(q[0]).length()>1 or str(q[0])=="2"),"alone with the errand "+k)
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	g.talk=[]
	g.S.flags={}
	g.S.quests={}
	g.use({"kind":"well","p":Vector2.ZERO})
	check(str(g.talk[0][0])=="1","together, Arbel looks into the well")
	g.talk=[]
	g.talk_done=Callable()
	# the rules of the team
	g.S.joined=[0,1,2,3,4,5,6]
	g.set_team([2,3,4,6])
	check(g.team()==[2,3,4,6] and int(g.S.lead) in g.team(),"four walk together and one of them leads")
	g.set_team([0,1,2,3,4])
	check(g.team().size()<=4,"never more than four")
	g.set_team([])
	check(g.team().size()>=1,"never nobody")
	g.set_team([2,3,4,6])
	check(g.store() and Files.valid(Files.read(g.save_path)),"the company is written")
	g.S=g.fresh()
	check(g.restore() and g.team()==[2,3,4,6] and g.joined().size()==7,"and read back")
	# a won battle teaches those who rested too
	var xp=[]
	for i in 7:xp.append([int(g.S.party[i].lv),int(g.S.party[i].xp)])
	g.heal_all()
	g.fight.sim=true
	g.begin({"foes":[0,1],"tier":0,"first":1,"arena":"grove"})
	for k in 200:
		await process_frame
		if g.fight.units.size()>4:break
	check(g.fight.units.filter(func(u):return u.side==0).size()==4,"four in battle")
	for k in 6000:
		await process_frame
		if g.mode!="fight" or g.fight.over!="":break
		if g.fight.menu!="":g.fight.chosen.emit(g.fight.think(g.fight.now))
	for k in 240:
		await process_frame
	if g.mode=="fight":g.fight.finish()
	for k in 60:await process_frame
	check(range(7).all(func(i):return [int(g.S.party[i].lv),int(g.S.party[i].xp)]!=xp[i]),"everyone learned, also those who rested")
	# voices only from those who are here
	g.S.joined=[0,1,2]
	check(Tales.voices(g,"temple","post").is_empty(),"nobody speaks before joining")
	g.S.joined=[0,1,2,3]
	check(Tales.voices(g,"temple","post").all(func(q):return q[0]=="3") and Tales.voices(g,"temple","post").size()==1,"only those who joined speak")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("COMPANY ",bad," problems")
	await preload("res://tests/cleanup.gd").release_game(g)
	quit(0 if bad==0 else 1)
