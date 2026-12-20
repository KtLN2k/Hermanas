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

func finish_walk():
	var limit=2100
	while world.path.size()>0 and limit>0:
		limit-=1
		await physics_frame
		if limit==2000:still("step"+str(world.stage))
		if limit==1840:still("road"+str(world.stage))
		if limit==1790:still("river"+str(world.stage))
		if limit==1680:still("far"+str(world.stage))
	check(limit>0,"route "+str(world.stage))
	await frames(15)

func exercise():
	if not "--verify" in OS.get_cmdline_user_args() and not "--capture" in OS.get_cmdline_user_args():
		quit(2)
		return
	if "--capture" in OS.get_cmdline_user_args():
		dir=OS.get_environment("VALLEY_CAPTURE")
		if dir!="":movie=FileAccess.open(dir+"/take.jsonl",FileAccess.WRITE)
	world=load("res://scenes/Valley.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	await frames(10)
	still("start")
	rec=dir!=""
	await frames(66)
	for k in 5:
		if world.required()>=0:world.choose(world.required())
		await frames(34)
		still("scene"+str(k))
		for j in (3 if k==2 else 1):
			world.guide()
			await finish_walk()
			await frames(23)
			still("arrive"+str(k)+"-"+str(j))
		if k==1 or k==3:
			check(world.page=="song","Song")
			await frames(259)
			for a in world.sequence.duplicate():
				world.strike(a)
				await frames(15)
		check(world.stage==k+1 and world.page=="dialog","Quest "+str(k))
		still("talk"+str(k))
		await frames(68)
		world.open_ui("")
	await frames(72)
	rec=false
	if movie:movie.flush()
	print("Captured frames ",seq)
	still("complete")
	world.open_ui("map")
	await frames(3)
	still("map")
	world.open_ui("")
	for v in 6:
		var box="box"+str(v)
		world.go(world.objective_point(box),box)
		await finish_walk()
	check(world.collected.size()==6,"six optional chests")
	world.hero().position=Vector2(2100,1420)
	world.test_vector=Vector2.RIGHT
	await frames(178)
	check(world.hero().position.x<2350,"river blocks off-bridge crossing")
	world.hero().position=Vector2(2280,835)
	await frames(202)
	check(world.hero().position.x>2900,"bridge carries player across")
	world.hero().position=Vector2(3514,2050)
	world.test_vector=Vector2.UP
	await frames(108)
	check(world.hero().height_level>.99,"terrace landing")
	world.test_vector=Vector2.ZERO
	print("RESULT ",not failed)
	quit(1 if failed else 0)
