extends SceneTree
## The browser build brings the game in packs. A place whose pictures are not here yet is waited for behind the veil, and only it.
const K=preload("res://src/realm/kit.gd")
const Shelf=preload("res://src/realm/shelf.gd")
var g
var bad=0
func check(ok,what:String):
	if ok:return
	bad+=1
	print("BAD ",what)
func frames(n:int):for i in n:await process_frame
func bring(n:String):
	var k=PCKPacker.new()
	k.pck_start("user://packs/%s.pck"%n)
	k.add_file("res://pack_%s.txt"%n,"res://project.godot")
	k.flush()
func clean():
	for f in DirAccess.get_files_at("user://packs"):DirAccess.remove_absolute("user://packs/"+f)
func run():
	DirAccess.make_dir_recursive_absolute("user://packs")
	clean()
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://packs_test.json"
	root.add_child(g)
	g.conf.music=0
	g.conf.sound=0
	await frames(10)
	check(not K.waiting and Shelf.needs("temple").is_empty(),"outside a browser nothing waits")
	var maps=Array(DirAccess.get_files_at("res://data/maps")).map(func(f):return f.get_basename())
	Shelf.table=JSON.parse_string(FileAccess.get_file_as_string("res://data/packs.json"))
	Shelf.folder="user://packs"
	Shelf.missing=["start","village"]+Shelf.table.places.keys()
	K.waiting=true
	check(Shelf.needs("meadow")==["start"] and Shelf.needs("village")==["start","village"] and Shelf.needs("lair_grove")==["start","village","grove"],"what each place needs")
	for n in Shelf.table.places:for m in Shelf.table.places[n]:check(m in maps,"a real place: "+m)
	check(K.pic("res://art/not_here_yet.webp")!=null and not K.held.has("res://art/not_here_yet.webp"),"a missing picture is an empty scrap, and is asked for again")
	check(Shelf.stage("grove",g.Scenery.VIEWS)==["start"] and Shelf.stage("ember",g.Scenery.VIEWS)==["start","village"] and Shelf.stage("lair_ember",g.Scenery.VIEWS).size()==3,"the first battle needs only what came with the meadow")
	# a new journey waits for the first pack only
	g.start(false)
	await frames(120)
	check(g.mode=="title" and g.veil==1 and "0%" in g.veil_text,"the notebook waits for its pictures")
	bring("start")
	await frames(140)
	check(g.mode=="prologue" and g.veil<1 and g.veil_text=="","and opens when they come")
	g.key(KEY_ESCAPE)
	for i in 300:
		await process_frame
		if g.mode=="field" and not g.busy:break
	check(g.S.map=="meadow","the meadow needs nothing more")
	g.talk=[]
	g.S.flags={"intro":1}
	for m in g.DB.STORY:g.S.flags["met:"+m]=1
	g.cross("village","meadow","e")
	await frames(150)
	check(g.S.map=="meadow" and g.busy and g.veil_text!="","the village is still on its way")
	bring("village")
	await frames(200)
	check(g.S.map=="village" and not g.busy and g.veil<.1,"and there it is")
	bring("grove")
	await frames(30)
	check(Shelf.needs("grove").is_empty(),"a pack that came in while walking is never waited for")
	g.cross("grove","village","e")
	await frames(120)
	check(g.S.map=="grove" and not g.busy,"straight into the grove")
	g.begin({"foes":[1],"tier":0.0,"first":0,"arena":"lair_temple"})
	await frames(150)
	check(g.mode=="field" and g.veil_text!="","a battle in a far place waits too")
	bring("temple")
	await frames(200)
	check(g.mode=="fight" and g.veil<.1,"and begins")
	Shelf.missing=[]
	K.waiting=false
	clean()
	print("PACKS %d bad"%bad)
	quit(1 if bad else 0)
func _initialize():run()
