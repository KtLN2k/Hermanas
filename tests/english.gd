extends SceneTree
## The whole game in English: every table, every window, every kind of battle. Nothing in Hebrew may reach the glass.
const DB=preload("res://src/realm/db.gd")
const L=preload("res://src/realm/lang.gd")
const Tales=preload("res://src/realm/tales.gd")
const Craft=preload("res://src/realm/craft.gd")
const Together=preload("res://src/realm/together.gd")
const Tower=preload("res://src/realm/tower.gd")
const Chimes=preload("res://src/realm/chimes.gd")
const Trail=preload("res://src/realm/trail.gd")
var g
var said=0
func _init():run()
func frames(n:int):for i in n:await process_frame
func all(v):
	if v is String:
		if L.hebrew(v) and not v.begins_with("foe/"):
			said+=1
			L.t(v)
	elif v is Array:for q in v:all(q)
	elif v is Dictionary:for k in v:all(v[k])
func quiet():
	for k in 400:
		await process_frame
		if g.popup.size()>0:
			g.popup[2]=-9
			g.close_popup()
		elif g.talk.size()>0:
			await frames(2)
			g.talk_t=99
			g.next_line()
		elif g.mode=="field" and not g.busy:return
func window(n:String,a:="",tabs:=1):
	g.scr.open(n,a)
	for t in tabs:
		if tabs>1:g.scr.go(t)
		await frames(3)
		for i in 3:
			g.scr.pick=i
			await frames(2)
		for z in g.ui.zones.duplicate():                 # every slip that explains something
			g.ui.mouse=z.r.get_center()
			await process_frame
		g.ui.mouse=Vector2(-99,-99)
	g.scr.close()
func rich():
	g.S=g.fresh()
	g.S.seals=6
	g.S.joined=[0,1,2]
	g.S.team=[0,1,2]
	g.S.coins=99999
	for k in ["intro","end"]:g.S.flags[k]=1
	for r in DB.REGION+["village"]:g.S.flags["met:"+r]=1
	for i in 3:
		var h=g.S.party[i]
		h.lv=30
		h.pts=60
		for k in 13:h.use[str(k)]=99 if i%3>0 or k==0 else 0
		for b in DB.BRANCH[i]:for k in b[1]:while g.learn_block(i,k)=="" and g.rank(i,k)<2+k%2:g.learn(i,k)
		for s in 6:h.eq[s]=[DB.TIER[6],s%4]
	for id in DB.ITEM:g.S.bag[id]=3
	for k in 14:g.S.quests[DB.QUEST.keys()[k*3]]=k%3-1
	g.S.letters=[0,1,2,3]
	g.S.words=[0,2]
	g.S.gear=[[0,7,1,0],[1,9,5,1],[2,4,2,0]]
	g.S.portals=DB.PIN.keys()
	for k in 60:g.S.kind[str(k)]=k
	g.heal_all()
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://english-%d.json"%Time.get_ticks_usec()
	root.add_child(g)
	g.conf.sound=0
	g.conf.music=0
	await frames(4)
	g.speak_in("en")
	for t in [DB.SIS,DB.JOB,DB.SET_NAME,DB.SET_WORDS,DB.SLOT_NAME,DB.WEAPON,DB.RARITY_NAME,DB.REGION_NAME,DB.DIFFICULTY,DB.RULES,DB.EL_NAME,DB.SKILL,DB.MASTERY,DB.BRANCH,DB.STAT_NAME,DB.ITEM,DB.KIND_NAME,DB.SHOP,DB.FOE,DB.BOSS,DB.TRAIT,DB.CAPTAIN,DB.TRICK_NAME,DB.WORDS,DB.QUEST,DB.GOAL,DB.MEET,DB.NPC,DB.STORY,Tales.TALES,Craft.NIGHT,Together.COMBO,Together.LEVEL_NAME,Together.LEVEL_GIFT,Tower.NAME,Chimes.VERSES,Trail.BOOK,Tales.Book.OPEN,Tales.Book.OPEN_GOAL,Tales.Book.VOICES,Tales.Book.FAREWELL,g.prologue.PAGES]:all(t)
	for w in 13:for s in 6:for k in 10:all(DB.gear_name(w,s,k))
	for f in DirAccess.get_files_at("res://data/maps"):if f.ends_with(".json"):all(JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/"+f)).name)
	g.intro=9
	await frames(3)
	g.scr.page=1
	await frames(5)
	for n in ["controls","menu","transfer"]:await window(n)
	for how in ["new","load"]:await window("slots",how)
	g.mode="prologue"
	for p in 5:
		g.prologue.page=p
		await frames(2)
	rich()
	g.mode="field"
	g.scr.page=0
	g.arrive("village")
	await quiet()
	for m in ["village","grove","desert","peaks","lair_temple","bedroom"]:
		g.arrive(m)
		await quiet()
		for s in g.world.spots:
			g.world.near=s
			if s.text!="":all(s.text)
			await process_frame
	g.arrive("village")
	await quiet()
	await window("bag","",4)
	await window("camp","",3)
	await window("journal","",6)
	for i in 3:
		g.scr.open("hero")
		g.scr.who=i
		for s in 6:
			g.scr.slot_pick=s
			await frames(2)
		g.scr.open("tree")
		g.scr.who=i
		for k in 13:
			g.scr.pick=k
			await frames(2)
	g.S.party[0].sk["0"]=3
	await window("tree")
	for a in DB.SHOP:await window("shop",a,3 if a=="smith" else 2)
	for n in ["sisters","map","travel","board","hall","words","menu","tower","finale","drawing","slots","transfer"]:await window(n,"save" if n=="slots" else "")
	for a in 3:for b in a:g.S.pals["%d-%d"%[b,a]]=(a*b*7)%100
	g.S.duo={"star_shadow":20,"light_bow":7}
	for i in 3:
		g.scr.open("pals")
		g.scr.go(i)
		for z in 5:
			g.scr.scroll=z*2
			await frames(1)
	g.scr.open("chain")
	await frames(3)
	g.scr.open("string")
	for k in 8:
		g.scr.since=g.ui.t-2.7*k
		await frames(2)
	g.scr.close()
	# the arrow, whatever it follows
	for key in Tales.TALES:
		g.S.flags["tale:"+key]=1
		Tales.follow(g,key)
		await frames(1)
		all(Tales.hint(g,key))
		g.S.flags.erase("tale:"+key)
	Tales.follow(g,"")
	for n in 8:
		g.S.flags["open"]=n
		await frames(2)
	g.S.flags.erase("open")
	for n in 20:
		g.S.song=n
		g.S.track_song=n%2==0
		all(Chimes.hint(g))
		await frames(1)
	for s in 9:
		g.S.seals=s
		for step in 6:
			g.S.flags["trail:"+DB.REGION[s]]=step
			g.S.map=DB.REGION[s]
			all(Trail.hint(g))
	g.S.map="village"
	g.S.seals=6
	# battles: words that fly, chips, windows, traits and charges
	g.conf.hard=true
	for spec in [{"foes":[1,16,48,62],"tier":3.0,"first":1,"arena":"grove","captain":0},{"foes":[13],"boss":13,"tale":"thread8","tier":6.0,"first":0,"arena":"lair_temple"},{"foes":[5],"boss":5,"tier":5.0,"first":0,"arena":"lair_coast"}]:
		g.heal_all()
		g.begin(spec)
		for k in 1500:
			await process_frame
			if g.mode=="fight" and g.fight.menu!="" and g.fight.now!=null and g.fight.now.get("side",1)==0:break
		if g.fight.now==null or g.fight.now.get("side",1)!=0:
			print("HEBREW nobody had a turn ",[g.mode,g.fight.menu,g.busy,g.talk.size(),g.popup.size(),g.fight.over,g.fight.now.get("name","") if g.fight.now!=null else "-"])
			continue
		var kept=g.S.pals
		for m in ["skill","duo","duo!","item","main"]:
			if m=="duo!":g.S.pals={}               # and with nothing shared yet
			else:g.S.pals=kept
			g.fight.menu=m.trim_suffix("!")
			for i in 4:
				g.fight.cursor=i
				await frames(2)
		for q in ["poison","burn","weak","sleep","stun","slow","mark","might","haste","regen","veil","guard","dodge","taunt"]:for u in g.fight.units:u.st[q]=2
		await frames(3)
		for u in g.fight.units:u.st={}
		if spec.has("boss"):
			var b=g.fight.units.filter(func(u):return u.side==1)[0]
			b["high"]=true
			b["fury"]=15
			g.fight.arm_charge(b)
			for state in [["precise",1],["braced",true],["broken",true]]:
				await frames(2)
				g.fight.charge[state[0]]=state[1]
			await frames(2)
			g.fight.charge.clear()
		g.fight.auto=true
		if g.fight.now!=null and g.fight.menu!="":g.fight.chosen.emit(g.fight.think(g.fight.now))
		g.fight.fast=true
		for k in 20000:                                 # to its real end, by themselves
			await process_frame
			if k==1500:for u in g.fight.units:if u.side==1:u.hp=minf(u.hp,1)
			if g.talk.size()>0:
				g.talk_t=99
				g.next_line()
			if g.mode=="field" and not g.busy:break
			if g.fight.over=="win" and g.fight.prize.get("t",0.0)>1:g.fight.finish()
		if g.mode!="field":print("HEBREW a battle never ended")
		g.fight.auto=false
		g.fight.fast=false
		g.popup=[]
		for w in g.fight.words:all(w.s)
		g.talk=[]
		g.popup=[]
		await frames(3)
	# questions and notes made of parts
	for k in DB.QUEST:for q in [DB.QUEST[k][1]+": לקחת את המשימה?","משימה חדשה: "+DB.QUEST[k][1],"ולא לשכוח: "+DB.QUEST[k][2]]:all(q)
	for n in DB.NPC.slice(0,17):
		all("לחזור אל "+n[0].split(" ")[0])
		all("לדבר עם "+n[0])
	all(DB.NPC[3][2]+" לילה טוב עולה 30 מטבעות.")
	for t in DB.TRAIT:all("%s. %s"%DB.TRAIT[t])
	for n in range(1,41):all(Tower.spec(n).get("leader",""))
	for i in 27:all("מצאתן את האות %s! (%d מתוך 27)"%[DB.LETTERS[i],i])
	for w in DB.WORDS:all("המילה „%s” הושלמה: %s"%[w[0],w[3]])
	for m in L.missing:print("HEBREW ",m.replace("\n","\\n"))
	L.t("שלום עולם לא מתורגם")                 # and the net itself catches what it should
	if not L.missing.has("שלום עולם לא מתורגם"):print("HEBREW the net has a hole")
	L.missing.erase("שלום עולם לא מתורגם")
	print("ENGLISH %d sentences, %d without English"%[said,L.missing.size()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	quit(0 if L.missing.is_empty() else 1)
