extends SceneTree
## Walks the whole kingdom without a screen: every map, door, chest, shop, power and fight.
const DB=preload("res://src/realm/db.gd")
var g
var bad=[]
func check(ok,what:String):
	if not ok:
		bad.append(what)
		print("BAD ",what)
func _initialize():run()
func wait(s:float):await create_timer(s).timeout
func quiet():
	for k in 4000:
		await process_frame
		if g.popup.size()>0 and g.ui.t-g.popup[2]>.4:g.close_popup()
		elif g.talk.size()>0:g.next_line()
		elif g.scr.name=="ask":
			var a=g.scr.question[1][0]
			g.scr.close()
			if a[1].is_valid():a[1].call()
		elif not g.busy and g.mode=="field" and g.scr.name=="":return
		elif g.scr.name=="finale":g.scr.close()
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://realm_test.json"
	root.add_child(g)
	await wait(.5)
	g.fight.sim=true
	g.start(false)
	await wait(1.2)
	await quiet()
	check(g.S.map=="village","the story leads to the village, not "+g.S.map)
	# every picture and every effect the game may ask for
	for i in 3:
		for k in 12:
			for f in 3:check(ResourceLoader.exists("res://art/realm/fx/s%d_%d_%d.webp"%[i,k,f]),"fx %d %d"%[i,k])
			check(ResourceLoader.exists("res://art/realm/skill/%d_%d.webp"%[i,k]),"skill")
		for s in 10:for k in 6:check(ResourceLoader.exists(DB.gear_icon(i,k,s)),"gear")
	for id in DB.ITEM:check(ResourceLoader.exists(DB.item_icon(id)),"item "+id)
	for k in DB.STORY:for r in DB.STORY[k]:
		if r[0].length()>1:check(ResourceLoader.exists(DB.portrait(r[0])),"portrait "+r[0])
	# every window paints
	for n in ["bag","hero","tree","map","travel","journal","board","hall","words","menu","controls","finale"]:
		for tb in (4 if n=="journal" else 3):
			g.scr.open(n)
			g.scr.go(tb)
			await wait(.3)
		g.scr.close()
	for n in DB.SHOP:
		for tb in (3 if n=="smith" else 2):
			g.scr.open("shop",n)
			g.scr.go(tb)
			await wait(.3)
		g.scr.close()
	# the purse
	g.S.coins=5000
	g.scr.open("shop","potion")
	await wait(.3)
	var had=int(g.S.bag.get("b0",0))
	g.scr.count=3
	g.scr.buy(g.scr.wares()[0])
	check(int(g.S.bag.b0)==had+3 and int(g.S.coins)==5000-90,"buying potions")
	g.scr.count=2
	g.scr.sell(g.scr.goods(0).filter(func(q):return q.k=="item" and q.id=="b0")[0])
	check(int(g.S.bag.b0)==had+1 and int(g.S.coins)==5000-90+24,"selling potions: %d"%int(g.S.coins))
	g.scr.close()
	g.S.gear.append([1,7,5,0])
	var atk=g.stats(1).atk
	g.wear(1,g.S.gear.size()-1)
	check(g.stats(1).atk>atk and int(g.S.gear[-1][1])==0,"wearing new daggers")
	g.learn(0,3)
	check(g.rank(0,3)==0,"a power opens only at its level")
	g.S.party[0].lv=3
	g.learn(0,3)
	check(g.rank(0,3)==1,"learning a power")
	# windows for saved journeys, and a step through every way of using them
	for how in ["new","load","save"]:
		g.scr.open("slots",how)
		await wait(.3)
	g.scr.close()
	check(g.slot_info(0).has("map"),"slot summary")
	# Ginger the cat: asked for in the village, found in the grove, carried home
	g.take("cat")
	g.arrive("grove","")
	await process_frame
	check(g.world.cat!=null and g.world.cat.get_meta("mode")=="wild","the cat waits in the grove")
	var ps=g.world.spots.filter(func(q):return q.kind=="pet")
	check(ps.size()==1,"the cat can be picked up")
	if ps.size()==1:g.world.catch(ps[0])
	g.arrive("village","")
	await process_frame
	check(g.world.cat!=null and g.world.cat.get_meta("mode")=="follow","the cat walks behind the sister")
	check(g.quest_ready("cat"),"the cat quest is ready")
	g.chat(16)
	await quiet()
	check(int(g.S.quests.cat)==-1 and g.world.cat.get_meta("mode")=="home","the cat is home")
	# a lost fight wakes the sisters in a safe place
	g.S.rest=["village",1700,1480]
	g.arrive("grove","")
	await process_frame
	await g.fight_over(false,{})
	await quiet()
	check(g.S.map=="village","after losing they wake in the village, not "+g.S.map)
	# every map: stand at each door, chest and person
	for id in DB.REGION+["village","home","bakery","smithy","observatory","inn","potions","market","hall","bedroom"]+DB.REGION.map(func(r):return "lair_"+r):
		g.S.seals=9
		g.arrive(id,"")
		await process_frame
		var w=g.world
		check(w.fits(w.here()),"standing free in "+id)
		for s in w.spots:
			var r=w.route(w.here(),s.p)
			check(r.size()>0 and r[-1].distance_to(s.p)<=s.r+26,"way to %s in %s (%s)"%[s.kind,id,str(r[-1].distance_to(s.p)) if r.size()>0 else "none"])
		for e in w.m.exits+w.m.doors:
			g.arrive(e.to,id)
			await process_frame
			check(g.world.fits(g.world.here()),"arriving in %s from %s"%[e.to,id])
			for s in g.world.spots:if s.get("to","")==id:check(g.world.here().distance_to(s.p)<190,"arriving beside the way back %s>%s %d"%[id,e.to,g.world.here().distance_to(s.p)])
			g.arrive(id,"")
			await process_frame
	print("maps done")
	# the whole adventure by itself, with the gear a child would really have
	# Window coverage is complete. Keep the clock running without painting
	# identical HUD frames throughout the automatic battle simulation.
	if DisplayServer.get_name()=="headless":g.ui.hide()
	var deaths=0
	var bosslow=1.0
	var bossturns=0
	var left=[]
	var rounds=[]
	g.S=g.fresh()
	g.heal_all()
	g.S.flags["intro"]=1
	for t in 9:
		var region=DB.REGION[t]
		g.S.flags["met:"+region]=1
		var fights=0
		g.arrive(region,"")
		await quiet()
		for n in 9:
			for i in 3:
				for b in DB.BRANCH[i]:for k in b[1]:if g.learn_block(i,k)=="":g.learn(i,k)
			g.begin({"foes":[DB.BOSS_OF[region]%16,int(g.world.m.foes[n%g.world.m.foes.size()][0])].slice(0 if n%2 else 1)+[int(g.world.m.foes[0][0])],"tier":t,"first":0,"arena":region})
			var before=int(g.S.fights)
			await wait(1.2)
			var low=1.0
			for k in 3000:
				if g.mode=="field" and not g.busy:break
				for u in g.fight.units:if u.side==0:low=minf(low,u.hp/u.max)
				await process_frame
			left.append(low)
			rounds.append(g.fight.turn_count)
			await quiet()
			if int(g.S.fights)==before:deaths+=1
			fights+=1
			if n%3==2:g.heal_all()
			if int(g.S.coins)>150:
				g.add("b0",2);g.S.coins-=60
		# outfit: the pieces from the chests of this region
		for i in 3:for s in [1,2,3]:if (i+s+t)%2==0:g.S.party[i].eq[s]=[DB.TIER[t+1],0]
		g.heal_all()
		g.arrive("lair_"+region,"")
		await quiet()
		for l in 2:g.world.set_flag("lever%d"%l)
		g.world.set_flag("gate")
		var lv=int(g.S.party[0].lv)
		var tries=0
		while int(g.S.seals)<=t and tries<4:
			tries+=1
			g.heal_all()
			g.boss_meet(g.world.boss)
			for k in 4000:
				await process_frame
				if g.talk.size()>0:g.next_line()
				if g.mode=="fight":break
			var low=1.0
			for k in 9000:
				if g.mode=="field" and not g.busy:break
				for u in g.fight.units:if u.side==0:low=minf(low,u.hp/u.max)
				await process_frame
			bosslow=low
			bossturns=g.fight.turn_count
			await quiet()
		print("   lowest life of a sister in each fight ",left.map(func(v):return int(v*100))," turns ",rounds,"  boss ",int(bosslow*100)," turns ",bossturns)
		left=[]
		rounds=[]
		print("region %d %s  level %d  tries on boss %d  lost %d of %d  coins %d"%[t,region,lv,tries,deaths,fights,int(g.S.coins)])
		check(int(g.S.seals)==t+1,"seal %d"%(t+1))
		for i in 3:g.S.party[i].eq[5]=[DB.TIER[t+1],0]
		deaths=0
	check(int(g.S.seals)==9,"nine seals")
	await quiet()
	g.store()
	var saved=JSON.stringify(JSON.parse_string(JSON.stringify(g.S)))
	g.S=g.fresh()
	g.restore()
	check(JSON.stringify(JSON.parse_string(JSON.stringify(g.S)))==saved,"the save comes back whole")
	print("RESULT ",bad.is_empty()," problems ",bad.size())
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if bad.is_empty() else 1)
