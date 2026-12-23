extends SceneTree
## The third book: its story from end to end, the sewn creatures, what each keeper does, captains,
## the crowning powers, masteries and the new errands. "sim" also plays the five new keepers.
const DB=preload("res://src/realm/db.gd")
const Tales=preload("res://src/realm/tales.gd")
const Sewn=preload("res://src/realm/thread_book.gd")
const Craft=preload("res://src/realm/craft.gd")
const Tower=preload("res://src/realm/tower.gd")
const Fight=preload("res://src/realm/fight.gd")
class Trial extends Fight:
	func wait(_s:float):pass
	func win(_me):over="win"
	func lose(_me):over="lose"
var g
var bad=0
var checks=0
func check(ok,what:String):
	checks+=1
	if ok:return
	bad+=1
	print("BAD ",what)
func frames(n:int):for i in n:await process_frame
func talk_out():
	for i in 1500:
		await process_frame
		if g.talk.size()>0:
			g.talk_t=99
			g.next_line()
		elif g.popup.size()>0:
			g.popup[2]=-9
			g.close_popup()
		elif g.scr.name!="":g.scr.close()
		elif not g.busy and g.mode=="field":return
func grown(lv:int):
	for i in 3:
		var h=g.S.party[i]
		h.lv=lv
		h.pts=lv+9
		g.seasoned(i)
		for b in DB.BRANCH[i]:for k in b[1]:if g.learn_block(i,k)=="":g.learn(i,k)
		g.learn(i,DB.CROWN)
		for slot in 6:h.eq[slot]=[DB.TIER[9],2]
	g.heal_all()
func trial(id:int,tier:float,foes=null)->Trial:
	var f=Trial.new()
	f.sim=true
	f.g=g
	root.add_child(f)
	if foes==null:
		f.sky=Node2D.new()
		f.floor_=Node2D.new()
		f.add_child(f.sky)
		f.add_child(f.floor_)
	f.spec={"boss":id,"foes":[id],"tier":tier,"first":0,"arena":"grove"} if foes==null else foes
	return f
func _init():run()
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://third-%d.json"%Time.get_ticks_usec()
	root.add_child(g)
	g.conf.sound=0
	g.conf.music=0
	await frames(4)
	g.S=g.fresh()
	g.S.seals=9
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	for k in ["intro","end"]:g.S.flags[k]=1
	for r in DB.REGION+["village"]:g.S.flags["met:"+r]=1
	for n in g.People.ALL:g.S.flags["friend:%d"%n]=1
	for k in Tales.TALES:if not Sewn.TALES.has(k):g.S.flags["tale:"+k]=2
	grown(30)
	g.mode="field"
	g.arrive("village")
	await talk_out()
	# pictures and tables
	for i in range(58,68):check(ResourceLoader.exists("res://art/realm/foe/%d.webp"%i) and DB.FOE.size()>i,"creature %d"%i)
	for i in DB.BOSS.size():check(ResourceLoader.exists("res://art/realm/boss/%d.webp"%i) and DB.BOSS_TRAIT.size()>i,"keeper %d"%i)
	for i in 3:check(DB.SKILL[i].size()==13 and DB.SKILL[i][12].size()==9 and ResourceLoader.exists("res://art/realm/skill/%d_12.webp"%i),"crown %d"%i)
	for id in DB.ITEM:check(ResourceLoader.exists(DB.item_icon(id)),"picture of "+id)
	for r in DB.MORE5:
		g.world.open(r)
		for f in DB.MORE5[r]:check(g.world.fits(Vector2(f[1],f[2])) and not g.world.route(g.world.here(),Vector2(f[1],f[2])).is_empty(),"a sewn pack stands in %s"%r)
	# the story, chapter by chapter
	g.fight.sim=true
	for key in Sewn.TALES:
		var t=Sewn.TALES[key]
		check(Tales.ready(g,key),key+" is next")
		check(Tales.second(g)==key,key+" is followed")
		g.arrive(t.region)
		await talk_out()
		var teller=null
		for s in g.world.spots:if s.kind=="tale" and s.role=="teller" and s.key==key:teller=s
		check(teller!=null,key+" has a teller")
		if teller==null:continue
		check(not g.world.route(g.world.here(),teller.p).is_empty(),key+" teller can be reached")
		g.use(teller)
		await talk_out()
		check(Tales.state(g,key)==1,key+" began")
		for i in 3:
			var item=null
			for s in g.world.spots:if s.kind=="tale" and s.role=="item" and s.key==key:item=s
			check(item!=null,"%s thing %d"%[key,i])
			if item==null:break
			check(not g.world.route(g.world.here(),item.p).is_empty(),"%s thing %d can be reached"%[key,i])
			check(item.node.tex!=null,"%s thing has a picture"%key)
			g.use(item)
			await talk_out()
		if t.has("boss"):
			check(g.world.tale_boss!=null,key+" leader waits")
			if g.world.tale_boss==null:continue
			check(not g.world.route(g.world.here(),g.world.tale_boss.position).is_empty(),key+" leader can be reached")
			g.heal_all()
			for try_ in 8:
				Tales.face(g,key)
				await talk_out()
				for i in 6000:
					await process_frame
					if g.mode=="fight" and g.fight.units.size()>0:
						for u in g.fight.units:if u.side==0:u.hp=u.max          # the story is on trial here, not the party
					if g.mode=="field" and not g.busy:break
				await talk_out()
				if Tales.state(g,key)==2:break
		check(Tales.state(g,key)==2,key+" is told")
	check(Tales.second(g)=="","the third book is closed")
	for i in Craft.White.NIGHT.size()+Sewn.NIGHT.size():check(Craft.night(g,i)>0,"talk by the fire %d"%i)
	g.fight.sim=false
	# keepers
	var f=trial(0,2.0)
	var hero={"side":0,"who":0,"node":Node2D.new(),"atk":100.0,"st":{},"crit":-9.0,"hp":500.0,"max":500.0,"tall":100.0,"stats":{"dodge":0,"block":0},"shield":0.0,"def":10.0,"ghost":1.0}
	var other=hero.duplicate(true)
	other.node=Node2D.new()
	other.who=1
	var keeper=func(id:int):return {"side":1,"id":id,"boss":true,"node":preload("res://src/realm/actor.gd").new(),"hp":10000.0,"max":10000.0,"def":0.0,"st":{},"shield":0.0,"weak":"fire","tough":"ice","known":true,"traits":DB.BOSS_TRAIT[id],"tall":200.0,"ghost":1.0,"turns":0,"atk":50.0,"home":Vector2.ZERO,"next":0.0,"spd":10.0,"crit":0.0}
	var hit=func(v,el:String,q:=1)->float:
		var sum=0.0
		for i in 60:
			v.hp=9000.0
			sum+=f.strike(hero,v,1.0,el,q)
		return sum/60
	f.difficulty=1
	f.spec={"foes":[0],"tier":1.0}
	var v=keeper.call(0)
	f.turn_count=1
	f.last_el=["",-1]
	var first=hit.call(v,"wind")
	f.turn_count=2
	check(f.strike(hero,v,1.0,"wind",1)<first*.75,"the same element again is an echo")
	f.turn_count=3
	check(f.strike(hero,v,1.0,"rose",1)>first*.8,"another element is not")
	v=keeper.call(5)
	v["high"]=true
	var high=hit.call(v,"wind")
	v["high"]=false
	check(hit.call(v,"wind")>high*1.5,"low tide is the moment")
	v=keeper.call(3)
	hero.hp=500.0
	f.strike(hero,v,1.0,"wind",0)
	check(hero.hp<500,"a careless blow comes back")
	hero.hp=500.0
	f.strike(hero,v,1.0,"wind",1)
	check(hero.hp==500,"a careful one does not")
	v=keeper.call(4)
	v.hp=1.0
	f.strike(hero,v,1.0,"wind",1)
	check(v.hp>3000 and v.risen,"rises once")
	v.hp=1.0
	f.units=[hero,v]
	f.strike(hero,v,1.0,"wind",1)
	check(v.hp<=0,"and only once")
	f.bound=[hero,other]
	hero.hp=400.0
	other.hp=400.0
	f.strike(v,hero,1.0,"",0)
	check(other.hp<400,"a thread carries the pain")
	v=keeper.call(13)
	f.strike(hero,v,1.0,"wind",2)
	check(f.bound.is_empty(),"a perfect blow cuts it")
	f.free()
	# captains, deeds, masteries
	g.S.quests={"beat":0,"ribbon":0,"kitchen":0,"deep":0,"peak":0}
	for i in 12:g.deed("perfect")
	check(g.quest_ready("beat") and int(g.S.quests.beat)==10,"ten perfect hits")
	g.deed("captain")
	check(not g.quest_ready("ribbon"),"one captain is not two")
	g.S.bag={"b16":20,"b29":10}
	Craft.make(g,Craft.COOK[0],5)
	check(g.quest_ready("kitchen"),"five meals")
	var h=g.S.party[0]
	h.sk["0"]=3
	h.pts=3
	check(not g.master(0,1,"pow") or g.rank(0,1)==3,"only the highest rank")
	var before=g.mana(0,11)
	h.sk["11"]=3
	check(g.master(0,11,"sav") and g.mana(0,11)<before and h.pts==1 and g.quest_ready("deep"),"a mastery costs two and saves mana")
	check(g.master(0,11,"ech") and h.pts==0 and g.mana(0,11)==before,"and is changed for one")
	check(not g.master(0,11,"pow"),"never for nothing")
	g.S.party[2].sk={"0":1}
	g.S.party[2].pts=5
	check(g.learn_block(2,DB.CROWN)!="","no crown without a finished branch")
	g.S.party[2].sk["11"]=1
	check(g.learn_block(2,DB.CROWN)=="","a finished branch opens it")
	g.learn(2,DB.CROWN)
	check(g.quest_ready("peak"),"the errand saw it")
	check(Tower.limit(g)==40,"the tower grew")
	for n in range(31,41):check(Tower.foes(n).size()>0 and not Tower.prize(n).is_empty(),"floor %d"%n)
	# what is new is kept: a crown, a mastery, a sewn thing in the bag
	check(preload("res://src/realm/journey_file.gd").valid(JSON.parse_string(JSON.stringify(g.S))),"the save with a crown and a mastery is a good save")
	var odd=JSON.parse_string(JSON.stringify(g.S))
	odd.party[0].mas["11"]="nonsense"
	check(not preload("res://src/realm/journey_file.gd").valid(odd),"and a broken one is refused")
	# a save from before all this still works
	for p in g.S.party:p.erase("mas")
	check(g.mastery(0,0)=="" and g.mana(0,0)==5,"an old save has no masteries and does not mind")
	if "sim" in OS.get_cmdline_user_args():await sim()
	print("THIRD BOOK %d checks, %d problems"%[checks,bad])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	quit(0 if bad==0 else 1)
func sim():
	for mode in [1,2,3]:
		g.conf.ease=false
		g.conf.hard=mode==2
		g.conf.legend=mode==3
		for id in range(9,14):
			var wins=0
			var turns=0
			for n in 12:
				g.S.team=[0,1,2]
				for p in g.S.party:
					p.sk={}
					p.lv=29
				grown(29+id-9)
				g.S.bond=0.0
				g.S.bag={"b0":6,"b5":2}
				seed(900+n)
				var f=trial(id,0)
				var tier=[10.4,10.8,11.2,11.8,12.2][id-9]
				f.begin({"boss":id,"foes":[id],"tier":tier,"first":0,"arena":"grove"},preload("res://src/realm/scenery.gd").backdrop("grove"))
				for k in 9000:
					if f.over!="":break
					await process_frame
				wins+=int(f.over=="win")
				turns+=f.turn_count
				f.free()
			print(DB.DIFFICULTY[mode]," ",DB.BOSS[id][0]," ",wins,"/12 turns ",turns/12)
