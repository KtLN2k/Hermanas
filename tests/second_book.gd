extends SceneTree
## Cooking, weapon stones, talks by the fire, the tower and the rules of the second book.
const DB=preload("res://src/realm/db.gd")
const Craft=preload("res://src/realm/craft.gd")
const Tower=preload("res://src/realm/tower.gd")
const Tales=preload("res://src/realm/tales.gd")
const White=preload("res://src/realm/white_book.gd")
const Journey=preload("res://src/realm/journey_file.gd")
const Doll=preload("res://src/realm/doll.gd")
var g
var failed=0
func check(ok:bool,what:String):
	if ok:return
	failed+=1
	print("FAIL ",what)
func frames(n:int):for i in n:await process_frame
func talk_out():
	for i in 900:
		await process_frame
		if g.talk.size()>0:g.next_line()
		elif g.popup.size()>0:g.close_popup()
		elif not g.busy:return
func duel(foes:Array,extra:={}):
	var s={"foes":foes,"tier":4.0,"first":1,"arena":"grove"}
	s.merge(extra,true)
	g.begin(s)
	for i in 400:
		await process_frame
		if g.mode=="fight" and g.fight.units.size()>0:return
func _init():run()
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://second_test.json"
	root.add_child(g)
	await frames(5)
	g.start(false)
	await frames(90)
	g.alone()
	g.S=g.fresh()
	g.S.flags["intro"]=1
	g.S.seals=6
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	for h in g.S.party:h.lv=20
	g.heal_all()
	if g.mode!="field":g.enter_field(true)
	g.arrive("village","")
	await talk_out()
	# recipes: everything exists, costs what it says, and is never made for free
	for r in Craft.COOK+Craft.MAKE:
		check(DB.ITEM.has(r[0]) and ResourceLoader.exists(DB.item_icon(r[0])),"dish "+r[0])
		g.S.bag={}
		check(not Craft.make(g,r),"nothing comes from an empty bag: "+r[0])
		for k in r[2]:
			check(DB.ITEM.has(k),"ingredient "+k)
			g.S.bag[k]=int(r[2][k])
		var open_=Craft.open(r,g.S)
		check(Craft.make(g,r)==open_,"recipe %s opens with its seal"%r[0])
		if open_:check(g.S.bag.size()==1 and int(g.S.bag.get(r[0],0))==int(r[1]),"%s is in the bag and the rest is used up"%r[0])
		var cost=0
		for k in r[2]:cost+=DB.ITEM[k][3]*int(r[2][k])
		check(DB.sell_price(r[0])*int(r[1])<=cost,"no profit from selling "+r[0])
	for id in DB.ITEM:check(ResourceLoader.exists(DB.item_icon(id)),"picture of "+id)
	# a weapon stone: worn by its owner only, counted in the numbers, kept in the file
	g.S.bag={"d30":1,"d20":1,"d24":1}
	g.wear_acc(1,"d30")
	check(g.S.party[1].acc.gem=="" and g.S.bag.has("d30"),"a heart stone knows its owner")
	var before=g.stats(0)
	g.wear_acc(0,"d30")
	check(g.stats(0).mpregen==before.mpregen+6 and g.stats(0).gem.el=="light","the heart stone works")
	before=g.stats(1).atk
	g.wear_acc(1,"d20")
	check(g.stats(1).atk>before,"the fire stone adds strength")
	check(g.store(),"stones are saved")
	var saved=Journey.read(g.save_path)
	check(saved.party[0].acc.gem=="d30","and read back")
	var raw=JSON.parse_string(FileAccess.get_file_as_string(g.save_path))
	for h in raw.party:h.acc.erase("gem")
	var old=Journey.parse(JSON.stringify(raw))
	check(not old.is_empty() and old.party[2].acc.gem=="","a journey from before the stones still opens")
	raw.party[0].acc["gem"]="c0"
	check(Journey.parse(JSON.stringify(raw)).is_empty(),"a ring is not a stone")
	# a whole outfit gives its own gift
	for s in DB.TIER:
		for k in 6:g.S.party[1].eq[k]=[s,0]
		var whole=g.stats(1)
		g.S.party[1].eq[0]=[-1,0]
		var part=g.stats(1)
		for k in DB.SET_PERK[s]:check(whole[k]>part[k],"the gift of "+DB.SET_NAME[s])
		check(whole.set==2 and part.set==1,"six pieces, five pieces")
	# in battle
	g.fight.sim=false
	g.add("d33")
	g.wear_acc(2,"d33")
	await duel([1,1,1])
	var f=g.fight
	f.sim=true
	var me=f.token
	var us=f.alive(0)
	check(us.all(func(x):return x.shield>0),"the oath opens the battle with a shield")
	var foes=f.alive(1)
	var hp=foes.map(func(x):return x.hp)
	for x in foes:
		x.max=99999.0
		x.hp=99999.0
	g.S.bag["d10"]=1
	await f.use(us[0],"d10",us[0],me)
	check(foes.all(func(x):return x.hp<99999.0 and x.st.has("burn")),"a pouch of fire reaches them all")
	check(not g.S.bag.has("d10"),"and it is used up")
	for x in foes:x.hp=99999.0
	await f.plain(us[0],foes[0],me)
	check(foes.all(func(x):return x.hp<99999.0),"the heart of the star spreads")
	for x in us:x.hp=x.max*.3
	us[1].hp=0
	g.S.bag["d7"]=1
	await f.use(us[0],"d7",us[0],me)
	check(us[1].hp>0 and us[0].hp>us[0].max*.5,"the bread of home wakes and heals")
	g.S.bag["d6"]=1
	await f.use(us[0],"d6",us[0],me)
	check(us.all(func(x):return x.st.has("might")),"the feast strengthens everyone")
	f.clear()
	f.visible=false
	g.mode="field"
	g.busy=false
	g.world.visible=true
	# the tower
	check(Tower.foes(7)==Tower.foes(7),"a floor does not change")
	for n in range(1,Tower.TOP+1):
		var s=Tower.spec(n)
		check(s.foes.size()>0 and (s.has("boss") or s.foes.all(func(i):return i<DB.FOE.size())),"floor %d"%n)
		check(ResourceLoader.exists("res://data/maps/%s.json"%s.arena),"arena of floor %d"%n)
		for k in Tower.prize(n):check(k=="b6" or DB.ITEM.has(k),"prize of floor %d"%n)
	g.S.flags.erase("tower")
	Tower.climb(g,5)
	check(g.mode=="field" and not g.busy,"no skipping floors")
	var coins=int(g.S.coins)
	Tower.won(g,1)
	await frames(2)
	check(Tower.best(g)==1 and int(g.S.coins)>coins,"the first win pays")
	await talk_out()
	coins=int(g.S.coins)
	g.scr.close()
	Tower.won(g,1)
	check(int(g.S.coins)==coins,"the second does not")
	g.scr.close()
	# talks by the fire
	for i in White.NIGHT.size():
		var q=White.NIGHT[i]
		for d in q.gift:check(DB.ITEM.has(d),"gift of talk %d"%i)
		for row in q.rows:check(row[0].length()>1 or int(row[0]) in q.who,"only those by the fire speak in %d"%i)
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	check(Craft.night(g,2)==0 and Craft.night(g,0)==1,"a talk waits for everyone in it")
	Craft.listen(g,0)
	await talk_out()
	check(Craft.night(g,0)==2 and g.S.bond==1.0,"a talk brings them closer")
	# the second book waits for the end of the first
	g.S.seals=9
	check(Tales.second(g)=="","not before the end")
	g.S.flags["end"]=1
	check(Tales.second(g)=="white0" and Tales.followed(g)=="white0","then the arrow turns to it by itself")
	g.arrive("village","")
	await talk_out()
	check(Tales.target(g).size()==2 and Tales.target(g)[1]!=null,"and knows where")
	check(Tales.cast(g,White.TALES.white9.post).all(func(q):return not q[0] in ["3","4","5","6"]),"those who did not join stay silent")
	var from=Tales.TALES.keys().find("white0")
	check(Tales.TALES.keys().slice(from,from+White.TALES.size())==White.TALES.keys() and Tales.TALES.keys().slice(-DB.Guests.TALES.size())==DB.Guests.TALES.keys(),"new stories stand at the end of the list")
	print("second book ","passed" if failed==0 else "FAILED %d"%failed)
	quit(1 if failed else 0)
