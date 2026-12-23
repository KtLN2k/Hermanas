extends SceneTree
## The six new friends and their stories, powers of two and three, friendship, practice, paired things,
## and the fourth book from end to end. "sim" also plays the five new keepers and every new hero.
const DB=preload("res://src/realm/db.gd")
const Tales=preload("res://src/realm/tales.gd")
const Friends=preload("res://src/realm/friends_book.gd")
const Chain=preload("res://src/realm/chain_book.gd")
const Craft=preload("res://src/realm/craft.gd")
const Together=preload("res://src/realm/together.gd")
const Journey=preload("res://src/realm/journey_file.gd")
const Fight=preload("res://src/realm/fight.gd")
class Trial extends Fight:
	func wait(_s:float):pass
	func win(_me):
		prize={"t":0.0}
		over="win"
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
func grown(lv:int,rank:=2):
	for i in DB.HEROES:
		var h=g.S.party[i]
		h.lv=lv
		h.pts=60
		g.seasoned(i)
		for r in rank:for b in DB.BRANCH[i]:for k in b[1]:if g.learn_block(i,k)=="" and g.rank(i,k)<=r:g.learn(i,k)
		g.learn(i,DB.CROWN)
		for slot in 6:h.eq[slot]=[DB.TIER[mini(9,lv/3)],2 if lv>20 else 0]
	g.heal_all()
## Plays one story with everything it holds, as a player would find it.
func play(key:String):
	var t=Tales.TALES[key]
	check(Tales.ready(g,key),key+" can begin")
	g.arrive(t.region)
	await talk_out()
	var teller=null
	for s in g.world.spots:if s.kind=="tale" and s.role=="teller" and s.key==key:teller=s
	check(teller!=null,key+" has a teller")
	if teller==null:return
	check(not g.world.route(g.world.here(),teller.p).is_empty(),key+" teller can be reached")
	check(Tales.cast(g,t.open,int(t.who)).size()>=mini(2,t.open.size()),key+" has something to say")
	g.use(teller)
	await talk_out()
	check(Tales.state(g,key)==1,key+" began")
	for i in 3:
		var item=null
		for s in g.world.spots:if s.kind=="tale" and s.role=="item" and s.key==key:item=s
		check(item!=null,"%s thing %d"%[key,i])
		if item==null:return
		check(not g.world.route(g.world.here(),item.p).is_empty(),"%s thing %d can be reached"%[key,i])
		check(item.node.tex!=null,key+" thing has a picture")
		g.use(item)
		await talk_out()
	if t.has("boss"):
		check(g.world.tale_boss!=null,key+" leader waits")
		if g.world.tale_boss==null:return
		check(not g.world.route(g.world.here(),g.world.tale_boss.position).is_empty(),key+" leader can be reached")
		for try_ in 8:
			g.heal_all()
			Tales.face(g,key)
			await talk_out()
			for i in 9000:
				await process_frame
				if g.mode=="fight":for u in g.fight.units:if u.side==0:
					u.hp=u.max                                          # the story is on trial here, not the party
					u.mp=u.mmax
				if g.mode=="field" and not g.busy:break
			await talk_out()
			if Tales.state(g,key)==2:break
	check(Tales.state(g,key)==2,key+" is told")
	if t.has("join"):check(int(t.join) in g.joined(),"%s joined"%DB.SIS[t.join])
	for id in t.get("gift",{}):check(int(g.S.bag.get(id,0))>0 or id=="b6",key+" gave "+id)
func _init():run()
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://fourth-%d.json"%Time.get_ticks_usec()
	root.add_child(g)
	g.conf.sound=0
	g.conf.music=0
	await frames(4)
	# tables and pictures
	for t in [DB.STYLE,DB.MALE,DB.FINISH,DB.SIS,DB.JOB,DB.TINT,DB.WEAPON,DB.SKILL,DB.BRANCH,DB.BASE]:check(t.size()==DB.HEROES,"thirteen of everything")
	for i in DB.HEROES:
		check(DB.SKILL[i].size()==13,"thirteen powers of %d"%i)
		var all=[]
		for b in DB.BRANCH[i]:all+=b[1]
		all.sort()
		check(all==range(12),"every power of %d has its place"%i)
		check(DB.SKILL[i][0][5]=="one" and DB.SKILL[i][0][3]<=5,"%d begins small"%i)
		for k in 13:check(ResourceLoader.exists("res://art/realm/skill/%d_%d.webp"%[i,k]),"picture of power %d %d"%[i,k])
		for s in 10:for slot in 6:check(ResourceLoader.exists(DB.gear_icon(i,slot,s)),"gear %d %d %d"%[i,s,slot])
		if i>2:for look in 3:check(ResourceLoader.exists("res://art/realm/friend/%d_%d.webp"%[i,look]) and ResourceLoader.exists("res://art/paper/face_%d%s.png"%[i,"" if look==0 else "_%d"%look]),"portrait %d"%i)
	for id in DB.ITEM:check(ResourceLoader.exists(DB.item_icon(id)),"picture of "+id)
	for id in DB.FOE.size():check(ResourceLoader.exists("res://art/realm/foe/%d.webp"%id),"creature %d"%id)
	for id in DB.BOSS.size():check(ResourceLoader.exists("res://art/realm/boss/%d.webp"%id) and DB.BOSS_TRAIT.size()>id,"keeper %d"%id)
	for k in DB.SHOP:for id in DB.SHOP[k][2]:check(DB.ITEM.has(id),"ware "+id)
	for id in Together.COMBO:
		var q=Together.COMBO[id]
		check(q[2].size()==q[10].size() and q[10].all(func(e):return DB.EL_NAME.has(e)) and q[9] in ["cross","join","fall","ring"] and (q[6]=="aid")==(q[7]=="party"),"shape of "+id)
	for i in DB.HEROES:check(Together.COMBO.values().filter(func(q):return q[2].has(i)).size()>=3,"%s shares at least three powers"%DB.SIS[i])
	# the slow road: one small power, and the next hides until it is practiced
	g.S=g.fresh()
	g.S.party[0].lv=12
	g.S.party[0].pts=9
	check(g.S.party[0].sk=={"0":1} and not g.shown(0,3) and g.learn_block(0,3)!="","one power, and a question mark after it")
	for i in 3:g.practice(0,0)
	check(not g.shown(0,3),"three times are not enough")
	g.S.quests["drill"]=0
	g.practice(0,0)
	check(g.shown(0,3) and g.learn_block(0,3)=="" and int(g.S.quests.drill)==1,"the fourth time uncovers it")
	check(g.learn_block(0,0)!="","the second rank wants more practice")
	for i in 2:g.practice(0,0)
	g.learn(0,0)
	check(g.rank(0,0)==2 and g.learn_block(0,0)!="","and the third even more")
	g.S.party[0].lv=3
	check(g.learn_block(0,3)!="","and a level")
	check(g.S.party.all(func(h):return h.use!=null),"everyone can practice")
	var was=g.drilled(1,0)
	g.rehearse(1)
	check(g.drilled(1,0)==was+1,"those who rest watch")
	# friendship
	check(Together.hearts(g.S,0,1)==0 and not Together.open(g.S,"star_shadow"),"sisters start with a little")
	Together.grow(g,[0,1,2],2)
	check(Together.hearts(g.S,1,0)==1 and Together.open(g.S,"star_shadow") and Together.open(g.S,"light_bow") and not Together.open(g.S,"three_sisters"),"a first heart, a first shared power")
	Together.grow(g,[0,1,2],40)
	check(Together.open(g.S,"three_sisters"),"three hearts all round open a power of three")
	Together.grow(g,[0,1,2],900)
	check(Together.points(g.S,0,1)==Together.LEVEL[5] and Together.hearts(g.S,0,2)==5,"and there is a top")
	check(not Together.open(g.S,"wood_song"),"nobody shares a power with someone who has not joined")
	for i in 6:Together.used(g,"star_shadow")
	check(Together.rank(g.S,"star_shadow")==2 and Together.strength(g.S,"star_shadow")>Together.COMBO.star_shadow[5],"shared powers grow with use")
	g.S.bag["e31"]=1
	g.S.bag["e30"]=1
	check(g.use_item("e30",0) and g.drilled(2,0)>=5 and not g.S.bag.get("e30",0),"the notebook")
	check(g.use_item("e31",0) and not g.S.bag.get("e31",0),"the basket")
	# paired things
	var alone=g.stats(0)
	g.S.bag["e0"]=1
	g.S.bag["e1"]=1
	g.S.quests["lens"]=0
	g.wear_acc(0,"e0")
	var one=g.stats(0)
	check(one.hp==alone.hp+30 and one.atk==alone.atk,"half a heart is half")
	g.wear_acc(1,"e1")
	check(g.stats(0).hp==alone.hp+100 and g.stats(0).atk==alone.atk+14 and g.quest_ready("lens"),"two halves are more")
	g.S.team=[0,2]
	check(g.stats(0).atk==alone.atk,"only side by side")
	# saves: a new one, and one from before all this
	var kept=JSON.parse_string(JSON.stringify(g.S))
	kept.map="village"
	kept.at=[1700,1480]
	check(Journey.valid(kept),"the save is a good save")
	var old=JSON.parse_string(JSON.stringify(kept))
	old.party=old.party.slice(0,7)
	old.erase("pals")
	old.erase("duo")
	old.fights=80
	old.joined=[0,1,2,3]
	old.team=[0,1,2,3]
	for h in old.party:h.erase("use")
	old.party[0].sk={"0":3,"1":2,"3":1}
	old=JSON.parse_string(JSON.stringify(old))
	check(Journey.valid(old),"seven heroes are still a good save")
	old=Journey.grow(old)
	check(old.party.size()==13 and int(old.party[0].use["1"])==DB.PRACTICE[3] and int(old.pals["0-1"])>30 and int(old.pals["0-3"])>=16,"what they knew they know, and they are friends")
	check(Journey.valid(old),"and it can be saved again")
	var odd=JSON.parse_string(JSON.stringify(kept))
	odd.party[0].use["99"]=3
	check(not Journey.valid(odd),"a broken one is refused")
	# every story of the friends
	g.S=g.fresh()
	g.S.seals=0
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	for k in ["intro"]:g.S.flags[k]=1
	for r in DB.REGION+["village"]:g.S.flags["met:"+r]=1
	grown(26)
	g.mode="field"
	g.arrive("village")
	await talk_out()
	g.fight.sim=true
	for key in ["sapir","gal","sahar","nurit","sela"]:
		var t=Friends.TALES[key]
		check(not Tales.ready(g,key),key+" waits for its seals")
		g.S.seals=t.need
		await play(key)
	g.S.seals=9
	for key in ["sapir2","gal2","sahar2","nurit2","sela2"]:await play(key)
	g.S.flags["end"]=1
	for k in Tales.TALES:if not Friends.TALES.has(k) and not Chain.TALES.has(k):g.S.flags["tale:"+k]=2
	await play("laila")
	await play("laila2")
	# the fourth book
	g.S.team=[0,1,2,12]
	for a in 13:for b in a:g.S.pals[Together.key(a,b)]=40
	for key in Chain.TALES:
		check(Tales.second(g)==key,key+" is followed")
		await play(key)
	check(Tales.second(g)=="","the fourth book is closed")
	g.S.joined=range(13)
	for i in Craft.NIGHT.size():check(Craft.night(g,i)>0,"talk by the fire %d"%i)
	for r in Chain.MORE:
		g.world.open(r)
		for f in Chain.MORE[r]:check(g.world.fits(Vector2(f[1],f[2])) and not g.world.route(g.world.here(),Vector2(f[1],f[2])).is_empty(),"a halved pack stands in %s"%r)
	# every hero can lead, and walks
	g.arrive("village")
	await talk_out()
	for i in range(3,13):
		g.set_team([i])
		await frames(2)
		check(g.world.lead().hero==i and g.world.lead().card().tex!=null,"%s leads"%DB.SIS[i])
	# every shared power, in a real battle
	for a in 13:for b in a:g.S.pals[Together.key(a,b)]=95
	for id in Together.COMBO:
		var who=Together.COMBO[id][2]
		var f=Trial.new()
		f.g=g
		root.add_child(f)
		g.S.team=who.duplicate()
		g.S.lead=who[0]
		g.heal_all()
		f.sim=false
		f.begin({"foes":[1,2],"tier":4.0,"first":1,"arena":"grove"},preload("res://src/realm/scenery.gd").backdrop("grove"))
		f.token+=1                                    # only the power itself, without the turns around it
		f.sim=true
		var u=f.by_who(who[0])
		check(f.shared(u).has(id) and f.ready_together(u,id),id+" is offered")
		var life=f.alive(1).reduce(func(s,x):return s+x.hp,0.0)
		for x in f.alive(0):x.hp=x.max*.5
		var mp=u.mp
		await f.share(u,id,f.alive(1)[0],f.token)
		if Together.COMBO[id][6]=="hit":check(f.alive(1).reduce(func(s,x):return s+x.hp,0.0)<life,id+" does something")
		else:check(f.alive(0).any(func(x):return x.hp>x.max*.51 or x.shield>0 or x.mp>mp-1),id+" helps")
		check(u.mp<mp or Together.COMBO[id][8].has("mana"),id+" costs mana")
		f.apart=2
		check(not f.ready_together(u,id),"the Scissors keep them apart")
		f.queue_free()
		await process_frame
	g.S.team=[0,1,2,3]
	g.S.lead=0
	g.heal_all()
	# the keepers of the book: alone is not enough
	var f=Trial.new()
	f.g=g
	f.sim=true
	root.add_child(f)
	f.sky=Node2D.new()
	f.add_child(f.sky)
	f.difficulty=1
	f.spec={"foes":[0],"tier":1.0}
	var hero={"side":0,"who":0,"node":Node2D.new(),"atk":100.0,"st":{},"crit":-9.0,"hp":500.0,"max":500.0,"tall":100.0,"stats":{"dodge":0,"block":0},"shield":0.0,"def":10.0,"ghost":1.0,"next":0.0}
	var keeper={"side":1,"id":17,"boss":true,"node":preload("res://src/realm/actor.gd").new(),"hp":90000.0,"max":90000.0,"def":0.0,"st":{},"shield":0.0,"weak":"fire","tough":"ice","known":true,"traits":["lone"],"tall":200.0,"ghost":1.0,"turns":0,"atk":50.0,"home":Vector2.ZERO,"next":0.0,"spd":10.0,"crit":0.0}
	check(f.strike(hero,keeper,1.0,"wind",1,{"duo":1})>2.2*f.strike(hero,keeper,1.0,"wind",1),"two together reach him")
	var friend=hero.duplicate(true)
	for i in 2:
		var d=preload("res://src/realm/doll.gd").new()
		root.add_child(d)
		d.dress(i,g.looks(i))
		[hero,friend][i].node=d
	friend["style"]=0
	friend.who=1
	f.units=[hero,friend]
	hero.hp=5.0
	f.strike(keeper,hero,3.0,"",0)
	check(hero.hp>=1 and f.saved and friend.hp<500,"a friend for life stands in the way")
	f.strike(keeper,hero,3.0,"",0)
	check(hero.hp<=0,"once")
	f.queue_free()
	if "sim" in OS.get_cmdline_user_args():await sim()
	print("FOURTH BOOK %d checks, %d problems"%[checks,bad])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	quit(0 if bad==0 else 1)
func sim():
	for mode in ["","hard","legend"]:
		g.conf.hard=mode=="hard"
		g.conf.legend=mode=="legend"
		print("Mode ",DB.DIFFICULTY[g.difficulty()])
		for id in range(14,19):
			var wins=0
			var turns=0
			for n in 12:
				seed(400+n*7+id)
				g.S.team=[[0,1,2,3],[0,1,2,12],[2,6,10,1],[1,7,9,8]][n%4]
				g.S.lead=g.S.team[0]
				for a in 13:for b in a:g.S.pals[Together.key(a,b)]=62
				g.S.bag={"b0":5,"b5":1}
				grown(32)
				var f=Trial.new()
				f.sim=true
				f.g=g
				root.add_child(f)
				f.begin({"boss":id,"foes":[id],"tier":[12.2,12.6,12.9,13.1,13.4][id-14],"first":0,"arena":"grove"},preload("res://src/realm/scenery.gd").backdrop("grove"))
				for k in 4000:
					if f.over!="":break
					await process_frame
				if f.over=="win":wins+=1
				turns+=f.turn_count
				f.queue_free()
			print("  %s  %d/12  turns %d"%[DB.BOSS[id][0],wins,turns/12])
