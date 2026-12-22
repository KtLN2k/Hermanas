extends SceneTree
## What the second family of creatures does for its pack: mend, ward, twin and rage.
## Run with --headless --fixed-fps 60 --script res://tests/pack_roles.gd
const DB=preload("res://src/realm/db.gd")
var g
var bad=0
func _initialize():run()
func check(ok:bool,what:String):
	print("ok  " if ok else "BAD ",what)
	if not ok:bad+=1
## A frozen fight against two creatures of one kind: nobody acts unless the test asks.
func face(id:int):
	var f=g.fight
	f.begin({"foes":[id,id],"tier":3.0,"first":0,"arena":"grove"},load("res://art/realm/arena/grove.webp"))
	f.token+=1
	return f.units.filter(func(u):return u.side==1)
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://pack_roles.json"
	root.add_child(g)
	await create_timer(.4).timeout
	var f=g.fight
	f.sim=true
	g.S=g.fresh()
	g.heal_all()
	for id in range(16,32):
		var role=DB.FOE[id][8]
		var pack=face(id)
		var sisters=f.units.filter(func(u):return u.side==0)
		var used=false
		match role:
			"mend":
				pack[1].hp=pack[1].max*.3
				used=await f.pack_help(pack[0],role,sisters,DB.FOE[id],f.token)
				check(used and pack[1].hp>pack[1].max*.45,"%s heals the weakest"%DB.FOE[id][0])
				for k in 5:
					pack[1].hp=pack[1].max*.3
					used=await f.pack_help(pack[0],role,sisters,DB.FOE[id],f.token)
				check(not used,"and no more than twice")
			"ward":
				used=await f.pack_help(pack[0],role,sisters,DB.FOE[id],f.token)
				check(used and pack[0].shield>0 and pack[1].shield>0,"%s shields the pack"%DB.FOE[id][0])
			"twin":
				var before=sisters.map(func(u):return u.hp)
				for k in 4:used=await f.pack_help(pack[0],role,sisters.duplicate(),DB.FOE[id],f.token)
				var hurt=0
				for i in 3:if sisters[i].hp<before[i]:hurt+=1
				check(used and hurt>=2,"%s strikes two sisters"%DB.FOE[id][0])
			"rage":
				pack[0].hp=pack[0].max*.4
				await f.pack_help(pack[0],role,sisters,DB.FOE[id],f.token)
				check(pack[0].st.has("might"),"%s grows stronger when hurt"%DB.FOE[id][0])
		f.clear()
	print("ROLES ",bad," problems")
	quit(0 if bad==0 else 1)
