extends SceneTree
## Walks the whole kingdom without a screen: every map, door, chest, shop, power and fight.
const DB=preload("res://src/realm/db.gd")
const Trail=preload("res://src/realm/trail.gd")
const Tales=preload("res://src/realm/tales.gd")
const DENS=["meadow","abbey","citadel","kiln","grotto"]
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
		elif g.mode=="prologue":g.key(KEY_ESCAPE)
		elif g.talk.size()>0:g.next_line()
		elif g.scr.name=="ask":
			var a=g.scr.question[1][0]
			g.scr.close()
			if a[1].is_valid():a[1].call()
		elif g.mode=="field" and not g.locked():return
		elif g.scr.name in ["finale","drawing","tower","camp"]:g.scr.close()
# Use real inventory, chest rolls and vendor prices. Skip travel time between
# the field, a free healing stop and the shops. No injected gear or gold.
func collect_boxes():
	for s in g.world.spots.duplicate():
		if s.kind!="chest":continue
		var key={3:"b8",4:"b9"}.get(s.type,"")
		if key!="" and not g.S.map.begins_with("lair_") and int(g.S.bag.get(key,0))==0:
			shop_item("market",key,1)
		if key=="" or g.S.map.begins_with("lair_") or int(g.S.bag.get(key,0))>0:
			await g.chest(s)
			await quiet()
	equip()
func equip():
	for at in range(g.S.gear.size()-1,-1,-1):
		var q=g.S.gear[at]
		var old=g.S.party[q[0]].eq[q[2]]
		if DB.tier_of(q[1])>DB.tier_of(old[0]):g.wear(q[0],at)
func shop_item(shop:String,item:String,count:int):
	g.scr.open("shop",shop)
	for q in g.scr.wares():
		if q.get("id","")==item:
			g.scr.count=count
			g.scr.buy(q)
			break
	g.scr.close()
func outfit(t:int):
	equip()
	# Prioritise weapons, then armour within budget. Keep some money for supplies.
	for slot in [5,1,2]:
		for i in g.team():
			var e=g.S.party[i].eq[slot]
			if DB.tier_of(e[0])>=t:continue
			g.scr.open("shop","smith" if slot==5 else "market")
			g.scr.who=i
			for q in g.scr.wares():
				if q.k=="gear" and q.slot==slot and q.who==i and q.set==DB.TIER[t] and q.price+100<g.S.coins:
					g.scr.buy(q)
					break
			g.scr.close()
			equip()
	check(g.S.coins>=0,"no debt")
func fight_through():
	await wait(1.2)
	for k in 6000:
		if g.mode=="field" and not g.busy:break
		await process_frame
	await quiet()
## Plays the five steps of a region's chapter through the same doors a player uses.
func chapter(region:String)->int:
	var lost=0
	if g.S.map!=region:g.arrive(region,"")
	await quiet()
	check(Trail.step(g,region)==0 and not Trail.lair_open(g,region),"the lair of %s waits for its chapter"%region)
	var lair=g.world.spots.filter(func(q):return q.kind=="lair")[0]
	g.world.enter(lair)
	check(not g.busy and g.S.map==region,"a closed lair keeps the sisters outside in "+region)
	for turn in 40:
		var n=Trail.step(g,region)
		if n==Trail.DONE:break
		if g.S.map!=region:g.arrive(region,"")
		await quiet()
		if g.S.map!=region:
			print("   a lost fight in %s, awake again in %s"%[region,g.S.map])
			continue
		check(not Trail.target(g).is_empty(),"the arrow knows step %d of %s"%[n,region])
		if int(g.S.bag.get("b0",0))<3:shop_item("potion","b0",3)
		match n:
			0,3:
				var guide=Trail.BOOK[region].guide
				if guide.begins_with("npc/"):g.chat(int(guide.substr(4)))
				else:g.use(g.world.spots.filter(func(q):return q.get("role","")=="guide")[0])
			1:
				var pages=g.world.spots.filter(func(q):return q.get("role","")=="page")
				check(pages.size()==3-Trail.count(g,region,"page"),"every missing page lies in "+region)
				for q in pages:check(not g.world.route(g.world.here(),q.p).is_empty(),"way to a page in "+region)
				g.use(pages[0])
			2:
				var packs=g.world.foes.filter(func(q):return q.has_meta("trail"))
				check(not packs.is_empty(),"a pack to soothe in "+region)
				g.encounter(packs[0],0)
				await fight_through()
				g.heal_all()
			4:
				check(g.world.elite!=null,"the leader waits in "+region)
				g.heal_all()
				Trail.face(g)
				for k in 900:
					await process_frame
					if g.talk.size()>0:g.next_line()
					if g.mode=="fight":break
				check(g.mode=="fight" and g.fight.spec.has("elite"),"leader fight started in "+region)
				await fight_through()
				if Trail.step(g,region)==4:lost+=1
				g.heal_all()
		await quiet()
	check(Trail.lair_open(g,region),"the chapter of %s ends with an open lair"%region)
	check(Trail.count(g,region,"page")==3,"three pages from "+region)
	return lost
## Avia alone, step by step, through the same doors a player uses.
func opening():
	var lost=0
	check(g.joined()==[2] and g.team()==[2] and g.S.map=="meadow","the journey begins with Avia alone in the meadow, not in "+g.S.map)
	for turn in 60:
		var n=Tales.opening(g)
		if n==0:break
		await quiet()
		n=Tales.opening(g)
		if n==0:break
		var map=Tales.Book.OPEN_MAP[n]
		if g.S.map!=map:
			check(not Tales.target(g).is_empty(),"the arrow leaves %s at step %d"%[g.S.map,n])
			check(g.scr.way_step(g.S.map,map)!=null,"a way from %s to %s"%[g.S.map,map])
			g.arrive(map,g.S.map)
			g.greet()
			await quiet()
			continue
		var aim=g.scr.way_goal()
		check(aim.size()==2,"the arrow knows step %d of the opening"%n)
		if aim.size()==2 and aim[1]!=null:check(not g.world.route(g.world.here(),aim[1]).is_empty(),"a way to step %d of the opening"%n)
		match n:
			1,5,6,7:
				var at=g.world.spots.filter(func(q):return q.kind=="tale")
				check(at.size()==1,"one thing to touch at step %d"%n)
				g.use(at[0])
			2:g.encounter(g.world.foes.filter(func(q):return q.has_meta("open"))[0],1)
			3:g.arrive("village","meadow");g.greet()
			4:g.chat(6)
		for k in 900:
			await process_frame
			if g.talk.size()>0:g.next_line()
			elif g.mode=="fight":break
			elif g.popup.size()>0 or not g.locked():break
		if g.mode=="fight":
			var before=int(g.S.fights)
			await fight_through()
			if int(g.S.fights)==before:lost+=1
			g.heal_all()
			for i in g.joined():for b in DB.BRANCH[i]:for k in b[1]:if g.learn_block(i,k)=="":g.learn(i,k)
	await quiet()
	check(Tales.opening(g)==0 and g.joined().size()==3 and g.team().size()==3,"three sisters stand together at the end of the opening, at step %d"%Tales.opening(g))
	print("opening done  level %d  lost %d  coins %d"%[int(g.S.party[2].lv),lost,int(g.S.coins)])
## Every personal story that can be told now.
## The castle that rises after the fifth seal, played by following the arrow.
func castle():
	var C=Tales.Castle
	if int(g.S.seals)<C.NEED or C.step(g)==9:return
	for turn in 40:
		if C.step(g)==9:break
		if C.step(g)==0:
			g.arrive("village","")
			g.greet()
			await quiet()
			check(C.step(g)==1,"the ground shakes after the fifth seal")
			continue
		var aim=C.target(g)
		check(aim.size()==2,"the arrow knows step %d of the castle"%C.step(g))
		if aim.size()<2:return
		if g.S.map!=aim[0]:
			g.arrive(aim[0],g.S.map)
			g.greet()
			await quiet()
			continue
		if C.step(g)==8:
			await collect_boxes()
			for l in 2:g.world.set_flag("lever%d"%l)
			g.world.set_flag("gate")
			g.arrive("castletower","")
			await quiet()
			check(not g.world.route(g.world.here(),g.world.tale_boss.position).is_empty(),"a way to the storm")
			if int(g.S.bag.get("b0",0))<4:shop_item("potion","b0",4)
			g.heal_all()
			Tales.face(g,"castle")
			for k in 900:
				await process_frame
				if g.talk.size()>0:g.next_line()
				if g.mode=="fight":break
			check(g.mode=="fight","the storm fights")
			await fight_through()
			g.heal_all()
			await quiet()
			print("   castle  %s  level %d  turns %d"%["open" if C.step(g)==9 else "lost",int(g.S.party[0].lv),g.fight.turn_count])
			continue
		var s=g.world.spots.filter(func(q):return q.p==aim[1] and str(q.get("role","")).begins_with("castle:"))
		check(s.size()>0 and not g.world.route(g.world.here(),aim[1]).is_empty(),"a way to step %d of the castle"%C.step(g))
		if s.is_empty():return
		g.use(s[0])
		await quiet()
	check(C.step(g)==9,"the castle is open")
func stories():
	for turn in 340:
		var keys=Tales.TALES.keys().filter(func(k):return Tales.state(g,k)==1 or Tales.ready(g,k))
		if keys.is_empty():return
		var key=keys[0]
		var q=Tales.TALES[key]
		var den=q.get("den","")
		var place=den if Tales.state(g,key)==1 and den!="" else q.region
		var home=Tales.guest(key) and (Tales.state(g,key)==0 or Tales.count(g,key)==3 and not q.has("boss"))
		if home:place=Tales.home(key)
		if g.S.map!=place:
			if place==den:
				g.arrive(q.region,"")
				await quiet()
				check(g.world.spots.any(func(s):return s.get("to","")==den),"the way into %s is open"%den)
			g.arrive(place,q.region)
			await quiet()
		if place==den:
			await collect_boxes()
			for l in 2:g.world.set_flag("lever%d"%l)
			g.world.set_flag("gate")
			g.arrive(den,"")
			await quiet()
			await collect_boxes()
			check(g.world.tale_boss!=null,"the leader waits in "+den)
			if g.world.tale_boss==null:return
			check(not g.world.route(g.world.here(),g.world.tale_boss.position).is_empty(),"a way to the leader of "+den)
			if int(g.S.bag.get("b0",0))<4:shop_item("potion","b0",4)
			g.heal_all()
			Tales.face(g,key)
			for k in 900:
				await process_frame
				if g.talk.size()>0:g.next_line()
				if g.mode=="fight":break
			check(g.mode=="fight","the fight of "+key)
			await fight_through()
			g.heal_all()
			print("   story %s  %s  team %s  turns %d"%[key,"told" if Tales.state(g,key)==2 else "lost",g.team(),g.fight.turn_count])
			if g.scr.name=="sisters":g.scr.close()
			continue
		Tales.follow(g,key)
		var aim=Tales.target(g)
		check(aim.size()==2 and aim[1]!=null,"the arrow knows "+key)
		var at=g.world.spots.filter(func(s):return s.get("key","")==key and (not Tales.guest(key) or (str(s.role)=="item")!=home))
		if Tales.waits(g,key):               # the second book: the leader stands in the open
			check(g.world.tale_boss!=null and not g.world.route(g.world.here(),g.world.tale_boss.position).is_empty(),"a way to the leader of "+key)
			if int(g.S.bag.get("b0",0))<4:shop_item("potion","b0",4)
			g.heal_all()
			Tales.face(g,key)
			for k in 900:
				await process_frame
				if g.talk.size()>0:g.next_line()
				if g.mode=="fight":break
			check(g.mode=="fight","the fight of "+key)
			var low=1.0
			await fight_through()
			for h in g.team():low=minf(low,g.S.party[h].hp/g.stats(h).hp)
			g.heal_all()
			await quiet()
			print("   story %s  %s  level %d  turns %d  lowest at the end %d"%[key,"told" if Tales.state(g,key)==2 else "lost",int(g.S.party[0].lv),g.fight.turn_count,int(low*100)])
			continue
		check(not at.is_empty(),"something to touch for "+key)
		if at.is_empty():return
		check(not g.world.route(g.world.here(),at[0].p).is_empty(),"a way to "+key)
		g.use(at[0])
		await quiet()
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://realm_test.json"
	root.add_child(g)
	await wait(.5)
	g.fight.sim=true
	g.start(false)
	await wait(1.2)
	await quiet()
	seed(77)
	if DisplayServer.get_name()=="headless":g.ui.hide()
	await opening()
	g.ui.show()
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	g.arrive("village","")
	await quiet()
	# every picture and every effect the game may ask for
	for i in DB.HEROES:
		for k in 12:
			check(DB.TRICK_NAME!=null and DB.SKILL[i][k].size()==9,"power %d %d"%[i,k])
			for f in (3 if i<3 else 0):check(ResourceLoader.exists("res://art/realm/fx/s%d_%d_%d.webp"%[i,k,f]),"fx %d %d"%[i,k])
			check(ResourceLoader.exists("res://art/realm/skill/%d_%d.webp"%[i,k]),"skill")
		for s in 10:for k in 6:check(ResourceLoader.exists(DB.gear_icon(i,k,s)),"gear")
	for id in DB.ITEM:check(ResourceLoader.exists(DB.item_icon(id)),"item "+id)
	for k in DB.STORY:for r in DB.STORY[k]:
		if r[0].length()>1:check(ResourceLoader.exists(DB.portrait(r[0])),"portrait "+r[0])
	# every window paints
	for n in ["bag","sisters","hero","tree","map","travel","journal","board","hall","words","menu","controls","finale"]:
		for tb in (6 if n=="journal" else 3):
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
	g.S.party[0].lv=DB.NEED_LV[1]
	g.learn(0,3)
	check(g.rank(0,3)==0,"and after practice")
	g.practice(0,0,DB.REVEAL)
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
	# errands that continue others stay hidden until the first one is done
	check(not DB.quest_open("blanket",{"quests":{},"seals":9}) and DB.quest_open("blanket",{"quests":{"cat":-1},"seals":9}),"an errand waits for the one before it")
	for k in DB.QUEST:
		var q=DB.QUEST[k]
		check(q.size()<11 or q[10]=="" or DB.QUEST.has(q[10]),"errand before "+k)
		check(q[3]!="meet" or DB.MEET.has(k),"words for "+k)
		for d in q[7]:check(DB.ITEM.has(d),"gift of "+k)
	for k in DB.PIN:check(DB.REGION_NAME.has(k),"the map knows the name of "+k)
	for f in DB.FOE.size():check(ResourceLoader.exists("res://art/realm/foe/%d.webp"%f),"creature %d"%f)
	for reg in DB.MORE:
		var land=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json"%reg))
		check(land.foes.size()>0,"creatures in "+reg)
	for reg in Trail.BOOK:
		var b=Trail.BOOK[reg]
		for scene in ["open","found","back","pre","post"]:for row in b[scene]:
			check(row[0].length()==1 or ResourceLoader.exists(DB.portrait(row[0])),"speaker %s in %s"%[row[0],reg])
	# a lost fight wakes the sisters in a safe place
	g.S.rest=["village",1700,1480]
	g.arrive("grove","")
	await process_frame
	await g.fight_over(false,{})
	await quiet()
	check(g.S.map=="village","after losing they wake in the village, not "+g.S.map)
	# every map: stand at each door, chest and person
	for id in DB.REGION+["village","home","bakery","smithy","observatory","inn","potions","market","hall","bedroom"]+DENS+DB.REGION.map(func(r):return "lair_"+r):
		g.S.seals=9
		if id in DENS:g.S.flags[id+":gate"]=1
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
	for key in Tales.TALES:
		var q=Tales.TALES[key]
		for scene in ["open","found","end","pre","post"]:for row in q.get(scene,[]):
			check(row[0].length()==1 or ResourceLoader.exists(DB.portrait(row[0])),"speaker %s in %s"%[row[0],key])
		for d in q.get("gift",{}):check(DB.ITEM.has(d),"gift of "+key)
	print("maps done")
	# A complete run on the default difficulty, independent of local settings.
	# Window coverage is complete. Keep the clock running without painting
	# identical HUD frames throughout the automatic battle simulation.
	if DisplayServer.get_name()=="headless":g.ui.hide()
	seed(4701)
	g.conf.ease=false
	g.conf.hard=false
	var deaths=0
	var bosslow=1.0
	var bossturns=0
	var left=[]
	var rounds=[]
	g.S=g.fresh()
	g.heal_all()
	g.S.flags["intro"]=1
	g.S.quests={"cat":-1}
	for t in 9:
		var region=DB.REGION[t]
		g.S.flags["met:"+region]=1
		var fights=0
		g.arrive(region,"")
		await quiet()
		await collect_boxes()
		outfit(t)
		for n in 11:
			if g.S.map!=region:g.arrive(region,"")
			if g.world.foes.is_empty():
				g.arrive("lair_"+region,"")
			if g.world.foes.is_empty():break
			for i in g.joined():
				for b in DB.BRANCH[i]:for k in b[1]:if g.learn_block(i,k)=="":g.learn(i,k)
			g.encounter(g.world.foes[0],0)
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
			# The hall offers free healing. Visit when a sister is low.
			for i in g.team():
				if g.S.party[i].hp<g.stats(i).hp*.45:
					g.heal_all()
					break
			if int(g.S.bag.get("b0",0))<3:shop_item("potion","b0",3)
			equip()
		var before_chapter=int(g.S.party[0].lv)
		var stumbles=await chapter(region)
		print("   chapter of %s  level %d to %d  leader beat them %d times"%[region,before_chapter,int(g.S.party[0].lv),stumbles])
		g.heal_all()
		g.arrive("lair_"+region,"")
		await quiet()
		await collect_boxes()
		outfit(t)
		for l in 2:g.world.set_flag("lever%d"%l)
		g.world.set_flag("gate")
		var lv=int(g.S.party[0].lv)
		var tries=0
		while int(g.S.seals)<=t and tries<4:
			tries+=1
			if g.S.map!="lair_"+region:g.arrive("lair_"+region,"")
			if int(g.S.bag.get("b0",0))<4:shop_item("potion","b0",4)
			if int(g.S.bag.get("b5",0))<1:shop_item("potion","b5",1)
			g.heal_all()
			await quiet()
			g.boss_meet(g.world.boss)
			for k in 4000:
				await process_frame
				if g.talk.size()>0:g.next_line()
				if g.mode=="fight":break
			check(g.mode=="fight" and g.fight.spec.has("boss"),"boss fight started in "+region)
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
		equip()
		deaths=0
		await stories()
		await castle()
	check(int(g.S.seals)==9,"nine seals")
	check(g.joined().size()==3 and g.People.ALL.all(func(i):return g.People.met(g,i)),"three sisters, and everybody they helped")
	for k in Tales.TALES:check(Tales.state(g,k)==2,"the story %s is told"%k)
	# the tower, as far as the company of the end of the story can climb it
	const Tower=preload("res://src/realm/tower.gd")
	g.scr.close()
	for n in range(1,Tower.TOP+1):
		g.heal_all()
		Tower.climb(g,n)
		await fight_through()
		if g.scr.name!="":g.scr.close()
		print("   floor %d  %s  turns %d"%[n,"won" if Tower.best(g)==n else "lost",g.fight.turn_count])
		if Tower.best(g)<n:break
	print("the tower was climbed to floor %d, level %d"%[Tower.best(g),int(g.S.party[0].lv)])
	check(Tower.best(g)>=18,"the end of the story is enough for eighteen floors")
	check(int(g.S.flags.get("dudu",0))>=2,"Dudido grew braver")
	await quiet()
	for k in g.S.calm.keys():if g.S.calm[k]<g.S.time:g.S.calm.erase(k)      # packs that woke up meanwhile are not kept
	g.store()
	var saved=JSON.stringify(JSON.parse_string(JSON.stringify(g.S)))
	g.S=g.fresh()
	g.restore()
	var back=JSON.stringify(JSON.parse_string(JSON.stringify(g.S)))
	if back!=saved:
		for i in back.length():if i>=saved.length() or back[i]!=saved[i]:
			print("   differs at ",i,": ",saved.substr(maxi(0,i-60),140)," | ",back.substr(maxi(0,i-60),140))
			break
	check(back==saved,"the save comes back whole")
	print("RESULT ",bad.is_empty()," problems ",bad.size())
	await preload("res://tests/cleanup.gd").release_game(g)
	quit(0 if bad.is_empty() else 1)
