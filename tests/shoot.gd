extends Node
## Photo booth: run tests/Shoot.tscn from the editor. Reads tools/painter/shots.json, never touches the real save.
func _ready():
	var list=JSON.parse_string(FileAccess.get_file_as_string("res://tools/painter/shots.json"))
	var w=load("res://scenes/Dreams.tscn").instantiate()
	w.file_name="user://photo-booth.json"
	w.instant=not list[0].has("play") and not list[0].has("tour")
	if not w.instant and not list[0].get("keep",false):DirAccess.remove_absolute(ProjectSettings.globalize_path(w.file_name))
	add_child(w)
	if list[0].has("tour"):
		await tour(w)
		list=JSON.parse_string(FileAccess.get_file_as_string("res://tools/painter/shots_all.json"))
		w.instant=true
	if list[0].has("play"):
		if list[0].has("stage"):
			w.begin(true)
			w.stage=int(list[0].stage)
			w.state.skills=[1,1,1]
			w.area=-1
			w.build()
			w.heal()
			w.truce=2
			if not w.prowl.is_empty():w.prowl[0].home=w.hero().position+Vector2(260,60)
			if not w.prowl.is_empty():w.prowl[0].node.position=w.hero().position+Vector2(260,60)
		return
	await get_tree().process_frame
	w.sound_on=false
	w.play_music=false
	for p in list:
		w.battle=null
		w.slot_open=""
		w.tip=""
		if p.has("title"):
			w.began=false
			w.page="title"
			w.instant=p.title!="press"
			w.saved=true
			w.gate_open=p.title!="press"
			w.title_at=w.clock-float(p.get("t",4.4))
		else:
			w.instant=true
			w.start(true)
			w.sound_on=false
			w.play_music=false
			w.stage=int(p.stage)
			w.area=-1
			w.build()
			w.page=""
			w.route_title=float(p.get("sign",0))
			w.active=int(p.get("who",0))
			w.state.spark=128
			w.state.bread=3
			w.state.dew=2
			w.state.button=4
			w.state.feather=3
			w.state.skills=[3,3,3]
			w.state.xp=[40,31,27]
			w.state.bird=w.stage>30
			w.state.owned=[0,1,2,3]
			w.state.wear=[1,2,3]
			w.state.arsenal=[[0,1,2],[0,1,3],[0,1,2]]
			w.state.wardrobe=[[0,1,2,3],[0,1,2,3],[0,1,2,3]]
			w.state.arms=p.get("arms",[0,0,0]).map(func(v):return int(v))
			w.state.outfit=p.get("outfit",[0,0,0]).map(func(v):return int(v))
			w.wear_all()
			w.heal()
			if p.has("x"):w.hero().position=w.at(p.x,p.y)
			for i in 3:
				var k=(i-w.active+3)%3
				if k>0 and p.has("x"):w.sisters[i].position=w.hero().position+Vector2(-62*k,-14+26*(k-1))*w.BULK[w.area]
				w.sisters[i].heading=int(p.get("head",0))
			w.get_node("Follow").position=w.focus()
			if p.has("say"):w.dialog(p.say[0],p.say[1])
			if p.has("fight"):
				w.fight_begin(p.fight,p.get("how","story"))
				for i in 90:await get_tree().physics_frame
				for a in p.get("do",[]):
					var b=w.battle
					while b.phase!="menu":await get_tree().physics_frame
					if a[0]=="who":
						b.actor=b.units[int(a[1])]
					elif a[0]=="bond":b.bond=100
					elif a[0]=="menu":b.menu=a[1]
					elif a[0]=="win":
						for u in b.units:if u.side==1:u.hp=0
						b.pick(3)
					else:
						b.call(a[0],int(a[1]))
						if b.menu=="aim":b.target(b.alive(1)[0])
			elif p.has("page"):w.open_ui(p.page)
			w.slot_open=p.get("slot","")
			if p.has("tab"):w.set_tab(int(p.tab))
			w.pickd=int(p.get("pick",0))
		for i in int(p.get("wait",45)):await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://tools/painter/out/shot_"+p.name+".png")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://photo-booth.json"))
	print("photo booth done")
	get_tree().quit()

func snap(id):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tools/painter/out/tour_"+id+".png")
func rest(seconds:float):await get_tree().create_timer(seconds).timeout
## A real run with the transitions on: title, forest, a battle to its end, and back to the forest.
func tour(w):
	await rest(4.2)
	w.open_gate()
	await rest(1.5)
	w.start(true)
	await rest(2.5)
	w.stage=22
	w.state.skills=[3,3,3]
	w.area=-1
	w.build()
	w.heal()
	await rest(1.2)
	w.wild()
	await rest(.3)
	await snap("iris")
	while w.page!="fight" or w.busy():await get_tree().physics_frame
	var b=w.battle
	var turn=0
	var shots={}
	while w.page=="fight":
		await get_tree().physics_frame
		if b.phase=="menu":
			turn+=1
			b.skill([0,2][turn%2] if w.state.mp[b.actor.i]>=22 else 0)
			if b.phase=="menu" and b.menu=="aim":b.target(b.alive(1)[0])
			if b.phase=="menu":
				b.menu="root"
				b.pick(3)
			if turn<7:
				await rest(.95)
				await snap("turn"+str(turn))
		elif b.phase in ["won","lost"] and not shots.has("end"):
			shots.end=1
			await rest(1.2)
			await snap("end")
			b.done()
	await rest(1.6)
	await snap("back")
	print("tour finished in ",turn," turns, page '",w.page,"', veil ",w.veil_k)
