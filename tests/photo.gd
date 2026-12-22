extends SceneTree
## Photo booth of the new game: Godot --script res://tests/photo.gd -- <folder> <shot> <shot>...   Never touches the real save.
const DB=preload("res://src/realm/db.gd")
var g
var out=""
var team=[0,1,2,3]
func _initialize():run()
func wait(s:float):await create_timer(s).timeout
func snap(n:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/"+n+".png")
	print("SHOT ",n)
func rich():
	g.S=g.fresh()
	g.S.flags["intro"]=1
	g.S.joined=[0,1,2,3,4,5,6]
	g.S.team=team.duplicate()
	g.S.lead=team[0]
	for r in DB.REGION:g.S.flags["met:"+r]=1
	g.S.seals=4
	g.S.coins=2460
	for i in 7:
		var h=g.S.party[i]
		h.lv=11
		h.pts=3
		for b in DB.BRANCH[i]:for k in b[1].slice(0,3):h.sk[str(k)]=1+k%3
		for s in 6:h.eq[s]=[[5,8,6,2,3,4,5][i],2]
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
			"team":                                  # team:3,4,5,6 — who walks in the next shots
				team=Array(q[1].split(",")).map(func(v):return int(v))
			"open":                                  # the real beginning, step by step
				g.start(false)
				for k in 400:
					await process_frame
					if g.mode=="prologue":
						await wait(1.4)
						await snap("open_book%d"%g.prologue.page)
						g.key(KEY_ENTER)
					elif g.talk.size()>0:break
				await wait(1.6)
				await snap("open_wake")
				await quiet()
				await wait(.6)
				await snap("open_field")
				for spot in g.world.spots.duplicate():if spot.kind=="tale":
					g.world.lead().position=g.world.nearest(spot.p+Vector2(-110,10))
					await wait(1.5)
					await snap("open_bow")
					g.use(spot)
					await wait(1.3)
					await snap("open_bow_talk")
					while g.talk.size()>0:
						g.talk_t=9
						g.next_line()
						await process_frame
				await wait(.5)
				for f in g.world.foes:if f.has_meta("open"):
					g.world.lead().position=g.world.nearest(f.position+Vector2(-220,40))
					await wait(1.3)
					await snap("open_slime")
					g.encounter(f,1)
					break
				while g.talk.size()>0:
					g.talk_t=9
					g.next_line()
					await process_frame
				await wait(3.4)
				await snap("open_fight")
				g.fight.clear()
				g.fight.visible=false
				g.mode="field"
				g.busy=false
			"step":                                  # step:n — the opening at that step, on its map
				g.alone()
				g.S.flags["open"]=int(q[1])
				if int(q[1])>5:
					g.S.joined=[2,1]
					g.S.team=[2,1]
				await place(preload("res://src/realm/tales_book.gd").OPEN_MAP[int(q[1])])
				var aim=g.scr.way_goal()
				if aim.size()==2 and aim[1]!=null:
					g.world.lead().position=g.world.nearest(aim[1]+Vector2(-140,60))
					g.world.frozen=true
					await wait(1.2)
				await snap("step_"+q[1])
				g.world.frozen=false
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
				print("FPS ",q[1]," ",int(120000.0/(Time.get_ticks_msec()-a0)),"  script ms ",snappedf(Performance.get_monitor(Performance.TIME_PROCESS)*1000,.1),"  draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," nodes ",g.paper.shown.size())
			"talk":
				rich()
				await place("village")
				g.speak(q[1],func():pass)
				await wait(2.2)
				await snap("talk_"+q[1])
				g.talk=[]
			"trail":                                 # trail:region:step — the running chapter on its map
				rich()
				g.S.seals=DB.REGION.find(q[1])
				g.S.flags["trail:"+q[1]]=int(q[2])
				await place(q[1])
				for f in g.world.foes.duplicate():
					if not f.has_meta("trail"):
						g.world.foes.erase(f)
						f.queue_free()
				var aim=g.scr.way_goal()
				if g.world.elite:g.world.elite.set_meta("met",true)
				if aim.size()==2 and aim[1]!=null:
					g.world.lead().position=g.world.nearest(aim[1]+Vector2(-150,40))
					g.world.frozen=true
					await wait(1.1)
				if q[2]!="1":g.world.lead().act("wave")
				await wait(.3)
				await snap("trail_%s_%s"%[q[1],q[2]])
				g.world.frozen=false
			"line":                                  # line:region:scene:index — one sentence of a chapter
				rich()
				await place(q[1])
				g.say(preload("res://src/realm/trail_book.gd").BOOK[q[1]][q[2]].slice(int(q[3])))
				await wait(2.4)
				await snap("line_%s_%s"%[q[1],q[2]])
				g.talk=[]
			"tale":                                  # tale:key:scene:index — one line of a personal story
				rich()
				var q3=preload("res://src/realm/tales.gd").TALES[q[1]]
				await place(q3.region,q3.at)
				g.talk=q3[q[2]]
				g.talk_at=int(q[3])
				g.talk_t=.55
				await wait(.35)
				await snap("tale_%s_%s"%[q[1],q[3]])
				g.talk=[]
			"ffps":                                  # ffps:arena:foe,foe — how fast a battle runs
				rich()
				await place(q[1])
				g.begin({"foes":Array(q[2].split(",")).map(func(v):return int(v)),"tier":4,"first":1,"arena":q[1]})
				g.fight.sim=true
				await wait(4)
				var n0=Engine.get_frames_drawn()
				var m0=Time.get_ticks_msec()
				var slow=0
				while Time.get_ticks_msec()-m0<8000:
					var was=Time.get_ticks_msec()
					await process_frame
					slow=maxi(slow,Time.get_ticks_msec()-was)
				print("BATTLE FPS ",q[1]," ",roundi((Engine.get_frames_drawn()-n0)*1000.0/(Time.get_ticks_msec()-m0)),"  slowest frame ms ",slow)
				g.fight.sim=false
				g.fight.clear()
				g.fight.visible=false
				g.mode="field"
				g.busy=false
			"notebook":
				rich()
				g.S.kind={"0":3,"1":2,"16":1,"17":4,"22":1,"28":2,"31":1}
				await place("village")
				g.scr.open("journal")
				for tb in [4,1,5,0,2,3]:
					g.scr.go(tb)
					await wait(.6)
					await snap("journal_%d"%tb)
				g.scr.scroll=2
				await wait(.4)
				await snap("journal_low")
				g.scr.close()
			"white":                                 # white:key — the pencil creature of a chapter of the second book, in the open
				rich()
				g.S.seals=9
				g.S.flags["end"]=1
				for k in preload("res://src/realm/white_book.gd").TALES:
					if k==q[1]:break
					g.S.flags["tale:"+k]=2
				g.S.flags["tale:"+q[1]]=1
				for k in 3:g.S.flags["tale:%s:%d"%[q[1],k]]=1
				var q4=preload("res://src/realm/tales.gd").TALES[q[1]]
				for k in 60:g.S.calm[q4.region+str(k)]=1.0e9
				await place(q4.region,[q4.boss.at[0]-230,q4.boss.at[1]+70] if q4.has("boss") else q4.at)
				for f in g.world.foes.duplicate():
					g.world.foes.erase(f)
					f.queue_free()
				if g.mode=="fight":g.fight.clear()
				await wait(.6)
				await snap("white_"+q[1])
				g.talk=[]
			"ended":                                 # the windows after the end of the first book
				rich()
				g.S.seals=9
				g.S.flags["end"]=1
				g.S.flags["tale:white0"]=2
				g.S.flags["tower"]=17
				for k in preload("res://src/realm/tales_book.gd").TALES:g.S.flags["tale:"+k]=2
				g.S.party[0].acc["gem"]="d30"
				for id in ["d20","d21","d31","d44"]:g.S.bag[id]=1
				await place("village")
				g.scr.open("journal")
				g.scr.go(5)
				g.scr.scroll=2
				await wait(.6)
				await snap("ended_tales")
				g.scr.go(1)
				g.scr.scroll=5
				await wait(.6)
				await snap("ended_foes")
				g.scr.close()
				g.scr.open("tower")
				await wait(.6)
				await snap("ended_tower")
				g.scr.close()
				g.scr.open("hero")
				g.scr.slot_pick=14
				await wait(.6)
				await snap("ended_hero")
				g.scr.close()
				g.scr.open("drawing")
				await wait(4.0)
				await snap("ended_drawing")
				g.scr.close()
				await wait(.6)
				await snap("ended_village")
			"touch":                                 # everything after this is seen as on a phone or a tablet
				g.touch_mode=true
				g.density=1.0
				g.resize()
			"soft":g.sharpen(float(q[1]))             # soft:0.6 — the world drawn smaller, as on a slow device
			"dense":                                 # dense:3 — so many pixels to a point, as on a phone
				g.touch_mode=true
				g.density=float(q[1])
				g.resize()
			"walk_ui":                               # walk_ui:region:x:y — the field with its buttons, and nobody to bump into
				rich()
				for k in 90:g.S.calm[q[1]+str(k)]=1.0e9
				await place(q[1],[int(q[2]),int(q[3])])
				for f in g.world.foes.duplicate():
					g.world.foes.erase(f)
					f.queue_free()
				await wait(.6)
				await snap("ui_"+q[1])
			"throw":                                 # throw:item — something from the bag used in a battle, a few moments of it
				rich()
				g.S.bag[q[1]]=1
				await place("grove")
				g.begin({"foes":[49,52,48],"tier":4,"first":1,"arena":"grove"})
				await wait(2.9)
				g.fight.act={"k":"item","id":q[1]}
				g.fight.chosen.emit({"k":"item","id":q[1],"to":g.fight.now})
				for k in 5:
					await wait(.32)
					await snap("throw_%s_%d"%[q[1],k])
				g.fight.clear()
				g.fight.visible=false
				g.mode="field"
				g.busy=false
			"leader":                                # leader:region — the fight before the lair
				rich()
				await place(q[1])
				var b=preload("res://src/realm/trail_book.gd").BOOK[q[1]]
				g.begin({"foes":[int(b.elite.id)]+b.elite.with,"elite":q[1],"tier":3.0,"first":0,"arena":q[1]})
				await wait(3.6)
				await snap("leader_"+q[1])
				g.fight.clear()
				g.fight.visible=false
				g.world.visible=true
				g.busy=false
				g.mode="field"
			"zoo":                                   # every creature walking, in a few moments
				rich()
				await place("grove",[1600,1200])
				for f in g.world.foes:f.queue_free()
				g.world.foes=[]
				g.world.set_process(false)
				g.world.cam.position=Vector2(1600,1150)
				var all=[]
				for i in DB.FOE.size():
					all.append(g.world.person("foe",i,Vector2(1010+(i%8)*168,900+(i/8)*165),.4))
				for k in 4:
					for z in 9:
						for beast in all:
							beast.walking=true
							beast.position.x+=2.2
						await process_frame
					await snap("zoo%d"%k)
				g.world.set_process(true)
			"sis":                                   # sis:who:angle — one sister walking, then a jump
				rich()
				await place("village")
				g.world.camp=[]
				g.swap(int(q[1]))
				for k in 6:
					g.stick=Vector2.from_angle(deg_to_rad(float(q[2])))
					for z in 4:await process_frame
					await snap("sis%s_%s_%d"%[q[1],q[2],k])
				g.stick=Vector2.ZERO
				await wait(.4)
				g.world.jump()
				await wait(.2)
				await snap("sis%s_%s_jump"%[q[1],q[2]])
				await wait(.8)
				await snap("sis%s_%s_still"%[q[1],q[2]])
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
						act["to"]=f.alive(1)[0] if what=="hit" or what=="bond" or DB.SKILL[who][int(what)][2]=="hit" else f.by_who(who)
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
