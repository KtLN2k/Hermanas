extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/route.gd -- --verify
var world
var failed := false
var dir := ""
var rec := false
var seq := 0
var movie
var counter := 0

func _initialize():
	call_deferred("exercise")

func frame_dump() -> Array:
	var all = []
	var cam = world.get_node("Follow")
	var z = cam.zoom.x
	for n in world.get_node("Garden/Ground").get_children():
		sprite_cmd(n,all,cam,z)
	var sort_list = world.get_node("Garden/Scenery").get_children()
	sort_list.sort_custom(func(a,b):return a.position.y<b.position.y)
	for n in sort_list:
		if not n.visible:continue
		if absf(cam.position.x-n.position.x)>1340 or absf(cam.position.y-n.position.y)>1240:continue
		for sp in n.get_children():
			if sp is Sprite2D:sprite_cmd(sp,all,cam,z)
	all.append_array(world.overlay.commands.duplicate(true))
	return all

func sprite_cmd(sp,all,cam,z):
	var size=sp.texture.get_size()*sp.scale*Vector2(z/sp.hframes,z/sp.vframes)
	var pos=(sp.global_position-cam.position)*z+Vector2(720,405)
	if pos.x+size.x*.5<0 or pos.y+size.y*.5<0 or pos.x-size.x*.5>1440 or pos.y-size.y*.5>810:return
	var id=sp.texture.resource_path.get_file().get_basename()
	all.append([id,snappedf(pos.x,.1),snappedf(pos.y,.1),size.x,size.y,sp.modulate.a,sp.rotation,sp.frame_coords.x,sp.frame_coords.y,sp.hframes,sp.vframes,sp.flip_h])

func still(key):
	if dir=="" :return
	world.sync_ui()
	var dest = FileAccess.open(dir+"/"+key+".json",FileAccess.WRITE)
	dest.store_string(JSON.stringify(frame_dump()))

func frames(n):
	for i in n:
		await physics_frame

func _physics_process(_delta):
	if rec:
		counter+=1
		if counter%2==0:
			movie.store_line(JSON.stringify(frame_dump()))
			seq+=1
	return false

func check(condition,reason):
	if not condition:
		printerr("FAILED: ",reason)
		failed=true
	print(reason, " ", condition, "  step ",world.stage," x,y ",world.hero().position, " path ",world.path.size())

var selected=[0,1,2,3,4,7,8,12,13,14,15,16,17,18,19,22,25,26,28,31,34,35,36,38,40,42,44,49,53,56,59,63,65,69,70,72,73,74]

func walk():
	var n=740
	while not world.path.is_empty() and n>0:
		n-=1
		await physics_frame
	await frames(3)
	if n==0:
		check(false,"Timeout "+str(world.destination)+" "+str(world.path[0]))
		quit(2)
		await frames(2)
## Plays a whole battle through the same buttons the player uses.
func win_fight():
	var b=world.battle
	var limit=9000
	var turns=0
	while world.page=="fight" and limit>0:
		limit-=1
		if b.phase=="menu":
			turns+=1
			var i=b.actor.i
			var low=b.units.filter(func(u):return u.side==0 and u.hp<u.max*.45)
			if i==2 and not low.is_empty() and world.skill_open(2,1) and world.state.mp[2]>=12:b.skill(1)
			elif not low.is_empty() and world.state.bread>0:b.item("bread")
			elif b.alive(1)[0].gentle:
				if i==2 and world.state.mp[2]>=14:b.skill(2)
				elif i==0 and world.state.mp[0]>=10:b.skill(1)
				else:b.pick(3)
			elif b.bond>=100 and b.alive(0).size()==3:b.pick(5)
			elif world.state.mp[i]>=8 and turns%2==0:b.skill(0)
			else:b.pick(0)
			if b.phase=="menu" and b.menu=="aim":b.target(b.alive(1)[0])
			if b.phase=="menu" and b.menu!="aim":b.pick(3)
		elif b.phase=="won":b.done()
		elif b.phase=="lost":
			check(false,"battle lost at "+str(world.stage))
			return
		await frames(1)
	check(limit>0,"battle ends in "+str(turns)+" turns, life left "+str(world.state.hp))
func wait_show(n):
	if rec:await frames(n)
	else:await frames(2)
func exercise():
	if not "--verify" in OS.get_cmdline_user_args():
		quit(2)
		return
	if "--capture" in OS.get_cmdline_user_args():
		dir=OS.get_environment("VALLEY_CAPTURE")
		if dir!="":movie=FileAccess.open(dir+"/take.jsonl",FileAccess.WRITE)
	world=load("res://scenes/Dreams.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	await frames(3)
	still("Title")
	rec=dir!=""
	await wait_show(124)
	print("CLIP title ",seq)
	world.push(Vector2(332,318),-1)
	await frames(6)
	still("Bedroom")
	await wait_show(73)
	for n in 75:
		rec=dir!="" and n in selected
		print("CLIP ",n," ",seq)
		if n!=world.stage or world.page!="":
			check(false,"stage error at "+str(n)+" page="+world.page)
			break
		still("field"+str(n))
		if n==0:world.push(Vector2(888,741),-1)
		else:
			if n==19 or n==32 or n==44 or n==66:
				var pinned=world.state.held.duplicate()
				var pin=world.sisters[pinned[0]].position
				world.guide()
				await walk()
				check(world.sisters[pinned[0]].position==pin,"held "+str(n))
			else:
				world.guide()
				await walk()
		await wait_show(13)
		still("reached"+str(n))
		print("EVENT ",n," ",world.page," ",seq)
		if n==31:
			var speaker=world.speaker
			var line=world.line
			world.file_name="user://test-"+str(Time.get_ticks_usec())+".json"
			world.persist()
			var old=world.sisters[0].position
			world.state=world.blank()
			world.stage=0
			world.restore()
			world.start(false)
			check(world.stage==32 and world.state.held==[0,1] and world.sisters[0].position.distance_to(old)<1,"restore during raft")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(world.file_name))
			world.file_name=world.STORY_SAVE
			world.say(speaker,line)
		if n==16 or n==29:
			for k in 2:
				world.guide()
				await walk()
		match world.page:
			"bag":
				for i in 6:
					world.set_tab(i)
					still("bag"+str(i))
				world.close()
			"cast":
				if n==19:
					world.cast()
					check(world.skill_n==0,"early jump")
				for i in world.skill_track.duplicate():
					await wait_show(28)
					if world.active==1:
						while absf(world.wind_cursor()-world.landing_x())>world.safe_half()*.86:await frames(1)
					world.skill_hit(i)
			"help":world.bird_help(0)
			"clock":
				world.strike((world.sequence[0]+1)%3)
				check(world.answer==0,"clock reset")
				for i in world.sequence.duplicate():
					await wait_show(54)
					world.strike(i)
			"song":
				for verse in (3 if n==72 else 1):
					if n==72:check(world.active==verse,"sister verse "+str(verse))
					await frames(60+world.sequence.size()*51)
					for i in world.sequence.duplicate():
						await wait_show(30)
						world.strike(i)
			"dive":
				for i in 3:
					await wait_show(55)
					world.sync_ui()
					world.push(world.dive_point(i),-1)
			"listen":
				world.listen(0)
				await wait_show(60)
				world.listen(1)
			"shop":
				world.purchase(2 if n==36 else 4)
				await wait_show(84)
				world.close()
			"fight":
				if n==59:
					var h=world.battle.alive(1)[0].hp
					world.battle.blow(world.battle.units[1],world.battle.alive(1)[0],1.0,1)
					check(world.battle.alive(1)[0].hp==h,"shadow protected")
				await win_fight()
		still("finished"+str(n))
		await wait_show(96 if n in [12,13,15,19,25,70,71,73,74] else 38)
		check(world.page=="dialog" and world.stage==n+1,"completed "+str(n))
		if failed:break
		world.close()
		await frames(3)
	rec=dir!=""
	await wait_show(80)
	still("Return")
	print("END ",seq)
	rec=false
	if movie:movie.close()
	check(world.ended() and world.state.stars==5 and world.state.skills==[5,5,5],"all powers")
	print("RESULT ",not failed," ",world.state)
	quit(1 if failed else 0)
