extends SceneTree
## The studio letter: it opens by itself, a press skips it, and either way the title follows.
var g
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		print("BAD ",what)
func settle(n:=8):
	for i in n:await process_frame
## Frames until the letter is gone, or -1.
func wait_gone(most:int)->int:
	for i in most:
		if g.studio==null:return i
		await process_frame
	return -1
func press():
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=Vector2(400,300)
		root.push_input(e)
		await process_frame
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://studio-%d.json"%Time.get_ticks_usec()
	root.add_child(g)
	await settle()
	check(g.studio==null,"tests start without the letter")
	g.presents()
	await settle()
	check(g.studio!=null,"the letter is on the table")
	var alone=await wait_gone(720)
	check(alone>240 and alone<600,"opens and leaves by itself, took %d frames"%alone)
	check(g.mode=="title" and g.cover.visible,"the title follows")
	await settle(30)
	g.presents()
	await settle(60)
	await press()
	var skipped=await wait_gone(240)
	check(skipped>=0 and skipped<90,"a press skips, took %d frames"%skipped)
	check(g.mode=="title" and g.cover.visible,"the title follows a skip")
	await settle(30)
	check(g.scr.name=="" or g.scr.name=="title","the press opened nothing else, got %s"%g.scr.name)
	g.conf.reduce=true
	g.presents()
	check(await wait_gone(720)>=0,"the still version leaves too")
	print("studio checks ",checks," failures ",failures)
	quit(1 if failures else 0)
