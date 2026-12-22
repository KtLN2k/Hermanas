extends SceneTree
## Economy, settings and keeper rules. Uses a disposable save and no player settings.
const DB=preload("res://src/realm/db.gd")
var problems=[]
var checks=0
var g
func check(ok,what:String):
	checks+=1
	if not ok:
		problems.append(what)
		print("BAD ",what)
func _initialize():call_deferred("run")
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://challenge-%d.json"%Time.get_ticks_usec()
	root.add_child(g)
	g.conf.music=0
	g.conf.sound=0
	g.mode="field"
	g.S.flags.intro=1
	g.arrive("village")
	g.scr.open("menu")
	for i in [2,0,1]:
		for n in 12:await process_frame
		var pressed=false
		for z in g.ui.choices():
			if z.id=="difficulty%d"%i:
				pressed=g.ui.press(z.r.get_center())
				break
		check(pressed and g.difficulty()==i,"choose mode %d"%i)
	g.scr.close()
	g.S.lead=2
	check(g.keeper_weapons(1).size()==3,"early weapons")
	check(g.keeper_weapons(2)==[[2,DB.TIER[3],5]],"lead chooses the new weapon")
	g.grant({},g.keeper_weapons(2))
	check(g.keeper_weapons(2).is_empty(),"no duplicate weapon")
	g.S.seals=6
	g.scr.open("shop","smith")
	var later=[]
	for i in [0,1]:
		g.scr.who=i
		later+=g.scr.wares().filter(func(q):return q.k=="gear" and q.set==DB.TIER[3])
	check(later.size()==2,"both older weapons remain for sale")
	check(g.scr.wares().all(func(q):return q.get("id","")!="b28"),"rare materials cannot be bought")
	g.S.bag={"b11":50,"b25":50,"b30":1,"b10":1}
	g.S.coins=5000
	g.S.party[0].eq[5]=[DB.TIER[4],3]
	check(not g.upgrade(0,5,DB.TIER[4],3) and g.S.coins==5000 and g.S.bag.b11==50,"no partial payment")
	g.S.bag.b28=3
	check(g.scr.surplus().map(func(q):return q.id)==["b30"],"preserve forging materials")
	var offer=g.scr.surplus()[0]
	g.scr.sell(offer)
	var coins=g.S.coins
	g.scr.sell(offer)
	check(g.S.coins==coins,"stale sale does not create gold")
	for level in [3,4]:
		check(g.upgrade(0,5,DB.TIER[4],level),"temper with feathers")
		check(g.S.bag.get("b28",0)==(2 if level==3 else 0),"correct feather cost")
	g.scr.close()
	var loot={}
	for i in 3:g.track_feather([4,6],loot)
	g.track_feather([3],loot)
	check(loot.is_empty() and g.S.flags.feather_misses==3,"count eligible fights, not targets")
	g.store()
	g.S=g.fresh()
	g.restore()
	g.track_feather([6],loot)
	check(loot.get("b28",0)==1 and g.S.flags.feather_misses==0,"fourth win across saves")
	g.track_feather([6],{})
	g.track_feather([4],{"b28":1})
	check(g.S.flags.feather_misses==0,"natural feather resets the count")
	var normal=DB.rewards(3,3,false,2)
	var farm=DB.rewards(3,7,false,2)
	check(normal==DB.rewards(3,4,false,2) and farm.xp<normal.xp and farm.coins<normal.coins,"older regions")
	check(DB.armour(8,[DB.TIER[6],0])==24 and DB.armour(8,[DB.TIER[6],4])==0,"tempering bridges two tiers")
	var f=g.fight
	var v={"node":Node2D.new(),"weak":"shadow","tall":80.0,"next":0.0}
	f.spec={"boss":8,"tier":8.25}
	f.turn_count=2
	f.arm_charge(v)
	var power=f.charged_power()
	f.charge.braced=true
	check(is_equal_approx(f.charged_power(),power*.4),"guard shelters all three")
	for i in 3:f.counter_charge(v,"rose",2)
	check(not f.charge.broken and f.charge.precise==1,"multi-hit counts once")
	f.turn_count+=1
	f.counter_charge(v,"rose",2)
	check(f.charged_power()==0,"two distinct perfect attacks interrupt")
	f.arm_charge(v)
	f.counter_charge(v,"shadow",0)
	check(not f.charge.broken,"matching basic hit alone cannot interrupt")
	f.charge.skill_turn=f.turn_count
	f.counter_charge(v,"shadow",0)
	check(f.charge.broken,"matching skill interrupts")
	f.difficulty=2
	f.arm_charge(v)
	f.charge.skill_turn=f.turn_count
	power=f.charged_power()
	f.charge.braced=true
	check(is_equal_approx(f.charged_power(),power*.65),"reduced party guard in late challenge")
	f.counter_charge(v,"shadow",0)
	check(not f.charge.broken,"late challenge requires timing")
	f.counter_charge(v,"shadow",1)
	check(f.charge.broken,"good timing suffices on challenge")
	check(not v.has("fury"),"first wind-up leaves attack unchanged")
	v["prepare_at"]=5
	for fury in [15,30,45,45]:
		f.arm_charge(v)
		check(v.fury==fury,"bounded fury")
	v.node.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("CHALLENGE ",checks," checks, ",problems.size()," problems")
	await preload("res://tests/cleanup.gd").release_game(g)
	quit(0 if problems.is_empty() else 1)
