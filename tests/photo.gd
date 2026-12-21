extends SceneTree
## Photo booth of the new game: Godot --script res://tests/photo.gd -- <folder> <shot> <shot>...   Never touches the real save.
const DB=preload("res://src/realm/db.gd")
var g
var out=""
func _initialize():run()
func wait(s:float):await create_timer(s).timeout
func snap(n:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/"+n+".png")
	print("SHOT ",n)
func rich():
	g.S=g.fresh()
	g.S.flags["intro"]=1
	for r in DB.REGION:g.S.flags["met:"+r]=1
	g.S.seals=4
	g.S.coins=2460
	for i in 3:
		var h=g.S.party[i]
		h.lv=11
		h.pts=3
		for b in DB.BRANCH[i]:for k in b[1].slice(0,3):h.sk[str(k)]=1+k%3
		for s in 6:h.eq[s]=[[5,8,6][i],2]
	g.S.gear=[[0,7,1,0],[1,9,5,1],[2,4,2,0],[0,2,5,0],[1,3,0,0]]
	g.S.bag={"b0":6,"b1":4,"b5":2,"b10":5,"b11":3,"b16":3,"c3":2,"c5":4}
	for id in DB.ITEM.keys().slice(0,22):g.S.bag[id]=2+randi()%5
	g.S.quests={DB.QUEST.keys()[0]:1,DB.QUEST.keys()[1]:2}
	g.S.letters=[0,3,4,7]
	g.S.portals=["village","grove","garden","desert","coast"]
	g.S.bond=.6
	g.heal_all()
func quiet():
	for k in 60:
		await process_frame
		if g.popup.size()>0:g.close_popup()
		elif g.talk.size()>0:
			g.talk=[]
	g.busy=false
	g.banner[1]=0
func place(map:String,at=null):
	g.mode="field"
	g.scr.close()
	g.arrive(map,"")
	await quiet()
	if at!=null:
		for i in g.world.dolls.size():g.world.dolls[i].position=Vector2(at[0]+i*-46,at[1]+i*8)
	await wait(1.2)
	await quiet()
	g.banner[1]=0
	await wait(.4)
func run():
	var a=OS.get_cmdline_user_args()
	out=a[0]
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://photo.json"
	root.add_child(g)
	g.conf.music=0
	g.conf.sound=0
	await wait(.4)
	for s in a.slice(1):
		var q=s.split(":")
		match q[0]:
			"title":
				g.title()
				await wait(2.6)
				await snap("title")
				for k in 4:
					await wait(1.6)
					await snap("title%d"%k)
			"map":                                   # map:grove[:x:y]
				rich()
				await place(q[1],[int(q[2]),int(q[3])] if q.size()>3 else null)
				await snap("map_"+q[1]+(q[2] if q.size()>3 else ""))
			"win":                                   # win:shop:potion:tab
				rich()
				await place("village")
				g.scr.open(q[1],q[2] if q.size()>2 and q[2]!="" else null) if q[1]=="shop" else g.scr.open(q[1])
				if q.size()>3:g.scr.go(int(q[3]))
				await wait(.9)
				await snap("win_"+q[1]+("_"+q[2] if q.size()>2 else "")+("_"+q[3] if q.size()>3 else ""))
				g.scr.close()
			"cat":                                   # cat:grove or cat:village — Ginger wild, or walking behind
				rich()
				g.S.quests["cat"]=0 if q[1]=="grove" else 1
				g.mode="field"
				g.scr.close()
				g.arrive(q[1],"",Vector2(1900,1500) if q[1]=="grove" else Vector2(1060,1640))
				for f in g.world.foes:f.queue_free()
				g.world.foes=[]
				await quiet()
				await wait(1.0)
				g.banner[1]=0
				if q[1]=="grove":
					g.world.lead().position=g.world.cat.position+Vector2(150,40)
					g.world.cat.walking=true
				else:g.world.cat.position=g.world.here()+Vector2(-70,10)
				await wait(.6)
				await snap("cat_"+q[1])
			"door":                                  # door:x:y — the sister steps up to a door, which swings open
				rich()
				await place("village",[int(q[1]),int(q[2])])
				await wait(.3)
				await snap("door_near")
				for sp in g.world.spots:
					if sp.kind=="door" and sp.p.distance_to(g.world.here())<200:
						sp.way.swing(g.world.here())
						g.world.lead().dir=4
						g.world.lead().position=sp.p+Vector2(0,-2)
				await wait(.3)
				await snap("door_open")
			"slots":
				rich()
				g.store()
				g.title()
				await wait(1.6)
				g.scr.page=1
				g.scr.open("slots","load")
				await wait(.6)
				await snap("slots")
				g.scr.close()
			"press":                                 # the opening menu, then a new journey from its first words
				g.title()
				await wait(2.0)
				g.scr.page=1
				g.cover.cheer()
				await wait(.5)
				await snap("press_menu")
				g.start(false)
				await wait(2.6)
				await snap("press_intro")
				g.talk=[]
				g.busy=false
			"spoils":
				rich()
				await place("grove")
				g.fight.sim=true
				g.begin({"foes":[0,1],"tier":0,"first":1,"arena":"grove"})
				for k in 2000:
					if g.fight.over in ["won","win","done"]:break
					g.fight.sim=g.fight.alive(1).size()>1 or g.fight.alive(1)[0].hp>90 if g.fight.alive(1).size()>0 else false
					if g.fight.menu!="" :g.fight.chosen.emit(g.fight.think(g.fight.now))
					await process_frame
				await wait(2.4)
				await snap("spoils")
				g.fight.sim=false
				if g.mode=="fight":g.fight.finish()
				await wait(1.5)
			"found":
				rich()
				await place("grove",[420,560])
				for x in g.world.spots:if x.kind=="chest":
					g.world.touch(x)
					break
				await wait(1.6)
				await snap("found")
				g.popup=[]
			"fps":
				rich()
				await place(q[1])
				var a0=Time.get_ticks_msec()
				for k in 120:await process_frame
				print("FPS ",q[1]," ",int(120000.0/(Time.get_ticks_msec()-a0)))
			"talk":
				rich()
				await place("village")
				g.speak(q[1],func():pass)
				await wait(2.2)
				await snap("talk_"+q[1])
				g.talk=[]
			"walk":                                  # a strip of steps
				rich()
				await place(q[1],[int(q[3]),int(q[4])] if q.size()>4 else null)
				g.world.camp=[]
				for k in 8:
					g.stick=Vector2(-1,0) if q.size()<3 else Vector2.from_angle(deg_to_rad(float(q[2])))
					for z in 5:await process_frame
					await snap("walk%s_%d"%[q[2],k])
				g.stick=Vector2.ZERO
			"fight":                                 # fight:arena:foe,foe:action:times   times in 1/100 s after the action starts
				rich()
				await place(q[1] if DB.REGION.has(q[1]) else "grove")
				var foes=Array(q[2].split(",")).map(func(x):return int(x))
				var sp={"foes":foes,"tier":4,"first":1,"arena":q[1]}
				if q[2].begins_with("b"):sp={"foes":[int(q[2].substr(1))],"boss":int(q[2].substr(1)),"tier":4,"first":1,"arena":q[1]}
				g.begin(sp)
				await wait(2.9)
				if q.size()<4:
					await snap("fight_"+q[1])
				else:
					var who=int(q[3].substr(0,1))
					var what=q[3].substr(1)
					var f=g.fight
					for k in 900:
						if f.now!=null and f.menu!="" and f.now.side==0:
							if f.now.who==who:break
							f.chosen.emit({"k":"guard"})
						await process_frame
					for u in f.units:if u.side==0:u.mp=u.mmax
					if what in ["main","skill","item","foe"]:
						if what!="main":f.choose("hit" if what=="foe" else what)
						await wait(.4)
						await snap("fight_"+what)
					else:
						g.S.bond=1.0
						var act={"k":"hit"} if what=="hit" else {"k":"bond"} if what=="bond" else {"k":"skill","n":int(what)}
						act["to"]=f.alive(1)[0] if what=="hit" or what=="bond" or DB.SKILL[who][int(what)][2]=="hit" else f.units[who]
						f.chosen.emit(act)
						var t0=Time.get_ticks_msec()
						for x in q[4].split(","):
							while Time.get_ticks_msec()-t0<int(x)*10:await process_frame
							await snap("act_%d_%s_%s"%[who,what,x])
				g.fight.clear()
				g.fight.visible=false
				g.mode="field"
				g.busy=false
	quit()
