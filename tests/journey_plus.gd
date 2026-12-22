extends SceneTree
## godot --headless --fixed-fps 60 --script res://tests/journey_plus.gd
## Uses only a disposable save, independent of all three journeys.
const Chimes=preload("res://src/realm/chimes.gd")
const DB=preload("res://src/realm/db.gd")
const Doll=preload("res://src/realm/doll.gd")
var failures=[]
var count=0
var g
var w

func _initialize():call_deferred("run")
func check(ok,what:String):
	count+=1
	if not ok:
		failures.append(what)
		print("BAD ",what)
func frames(n:int):
	for i in n:await process_frame
func press(k:int):
	var key=InputEventKey.new()
	key.physical_keycode=k
	key.pressed=true
	g._input(key)
## Where something pinned to a corner of the screen is on the page (a small screen enlarges it).
func pinned(p:Vector2,side:=-1.0)->Vector2:return (p+Vector2(side*g.hud_extra.x,g.hud_extra.y)-Vector2(720,405))*g.hud+Vector2(720,405)
func touch(i:int,p:Vector2,down:bool):
	var event=InputEventScreenTouch.new()
	event.index=i
	event.position=g.glass*p
	event.pressed=down
	g._input(event)
func release():
	g.release_stick()
	w.halt()
func chime():
	for s in w.spots:
		if s.kind=="chime":return s
	return null
func reachable(s):
	if not s:return false
	var path=w.route(w.here(),s.p)
	return path.size()>0 and path[-1].distance_to(s.p)<s.r and w.fits(s.p)
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://journey-test-%d.json"%Time.get_ticks_usec()
	root.add_child(g)
	g.conf.sound=0
	w=g.world
	await frames(5)
	press(KEY_ENTER)
	await frames(5)
	check(g.ui.focus_id=="t0","title first item")
	press(KEY_DOWN)
	check(g.ui.focus_id=="t1","the title menu goes down")
	press(KEY_ENTER)
	await frames(8)
	check(g.scr.name=="controls","keyboard opens controls")
	press(KEY_ESCAPE)
	await frames(5)
	press(KEY_ENTER)
	await frames(8)
	check(g.scr.name=="slots" and not g.busy,"new journey selects a slot")
	g.scr.close()
	g.scr.pick_slot(0,"new",true)
	await frames(8)
	check(g.ui.focus_id=="a1","cancel is selected on overwrite")
	press(KEY_ENTER)
	check(g.scr.name=="" and not g.busy,"cancel leaves saves intact")
	g.mode="field"
	g.S.flags.intro=1
	g.arrive("village")
	g.banner[1]=0
	await frames(4)
	press(KEY_F1)
	await frames(8)
	check(g.scr.name=="controls","field controls")
	press(KEY_ESCAPE)
	touch(3,pinned(Vector2(170,620)),true)
	g.drive_stick(Vector2(177,624)+Vector2(-g.hud_extra.x,g.hud_extra.y))
	check(g.stick==Vector2.ZERO,"dead zone")
	g.drive_stick(Vector2(210,620)+Vector2(-g.hud_extra.x,g.hud_extra.y))
	check(w.desired(g.stick).length()<150,"slow walk")
	g.drive_stick(Vector2(282,620)+Vector2(-g.hud_extra.x,g.hud_extra.y))
	await frames(6)
	check(w.run>150 and g.stick_id==3,"analog run")
	touch(4,pinned(Vector2(1270,721),1),true)
	touch(4,pinned(Vector2(1270,721),1),false)
	check(w.leap>=0 and g.stick_id==3,"second finger jumps")
	touch(3,pinned(Vector2(170,620)),false)
	check(g.stick_id==-1 and g.stick.is_zero_approx(),"stick releases")
	await frames(43)
	check(w.leap<0 and w.air==0,"land")
	touch(1,pinned(Vector2(152,623)),true)
	touch(2,pinned(Vector2(447,741),0),true)
	check(g.scr.name=="menu" and g.stick_id==-1,"menu clears stick")
	g.scr.close()
	g.touch_mode=false
	for who in 3:
		g.swap(who)
		var d=w.lead()
		for dir in 8:
			var axis=Vector2.from_angle(PI*.5-dir*PI*.25)
			d.snap_facing(posmod(dir-1,8))
			var last=d.yaw*d.mir
			w.turn(d,axis,.016)
			for j in 30:
				d.steer(1.0/60)
				if absf(wrapf(d.yaw*d.mir-last,-180,180))>16:check(false,"long turn %d"%dir)
				last=d.yaw*d.mir
			check(d.dir==dir and absf(wrapf(last-45*dir,-180,180))<.6,"direction %d/%d"%[who,dir])
			var start=Vector2(1710,2070)
			d.position=start
			g.stick=axis
			for j in 16:w.step(1.0/60)
			check(start.distance_to(d.position)>49 and d.anim==Doll.RUN and d.moving,"running %d/%d"%[who,dir])
			release()
		d.act("wave")
		w.step(.016)
		check(d.clip=="wave","a gesture is not cancelled by idle")
	var wall=w.nearest(Vector2(0,0))
	w.lead().position=wall
	for n in 12:w.slide(Vector2(-24,0))
	check(w.fits(w.here()),"cannot step through the edge of the map")
	print("controls and motion done")
	for hz in [30,60,120]:
		var origin=Vector2(1710,2070)
		w.lead().position=origin
		g.stick=Vector2.UP
		for i in hz/2:w.step(1.0/hz)
		check(absf(w.here().distance_to(origin)-122)<5,"speed at %d fps"%hz)
		release()
	w.lead().position=Vector2(1710,2070)
	w.path=w.route(w.here(),Vector2(1630,1850))
	var expected=w.path.back()
	for n in 300:
		w.step(1.0/60)
		if w.path.is_empty():break
	check(w.here().distance_to(expected)<9,"stop on last waypoint")
	g.S.sky_time=63.0
	g.sky.sample()
	check(g.sky.front=="rain" and g.sky.rain>.95,"rain")
	await frames(2)
	g.S.sky_time=310.0
	g.sky.sample()
	check(g.sky.evening>.7,"night")
	await frames(3)
	check(w.lanterns.active,"evening gathering")
	var before=int(g.S.coins)
	for pos in w.lanterns.positions:
		check(w.fits(pos) and not w.route(w.here(),pos).is_empty(),"reachable light")
		w.lead().position=pos
		await frames(2)
	check(g.S.lights.size()==5 and int(g.S.coins)==before+60,"evening reward")
	g.popup=[]
	await frames(2)
	check(int(g.S.coins)==before+60,"no duplicate on the same night")
	g.S.sky_time=479.99
	await frames(4)
	check(g.S.lights.is_empty() and not w.lanterns.active,"lights return the following evening")
	g.arrive("grove")
	for who in 3:
		g.swap(who)
		w.swing()
		check(w.strike>=0 and w.lead().clip==["swing","slash","shoot"][who],"class action")
		w.advance_strike(w.impact-.01)
		check(not w.launched,"wait for the weapon")
		w.advance_strike(.02)
		check(w.launched,"action at contact frame")
		w.advance_strike(.55)
		check(w.strike<0,"action recovers")
	g.S.lead=0
	g.arrive("home")
	check(g.sky.rain==0 and g.sky.evening==0 and g.sky.wind==0,"shelter")
	g.S.sky_time=42
	g.store()
	var saved_position=w.here()
	g.S=g.fresh()
	g.restore()
	check(g.S.sky_time==42 and Vector2(g.S.at[0],g.S.at[1])==saved_position,"clock and coordinates")
	g.S.erase("lights")
	g.S.erase("song")
	g.S.erase("track_song")
	g.S.erase("sky_time")
	g.store()
	g.S=g.fresh()
	g.restore()
	check(g.S.song==0 and not g.S.track_song and g.S.sky_time==0,"old v3 defaults")
	g.S.track_song=true
	for i in 9:
		g.S.seals=i
		g.arrive(DB.REGION[i])
		var spot=chime()
		check(reachable(spot),"guide reachable "+w.id)
		if not spot:break
		check(g.scr.way_goal()[0]==w.id,"guide tracking")
		w.lead().position=spot.p
		w.touch(spot)
		g.end_talk()
		check(g.S.song==2*i+1,"guide clue")
		if i==0:
			g.S=g.fresh()
			g.restore()
			g.arrive(DB.REGION[i],"",Vector2(g.S.at[0],g.S.at[1]))
			check(int(g.S.song)==1 and g.S.track_song,"saved clue")
		spot=chime()
		check(reachable(spot),"bell reachable "+w.id)
		if not spot:break
		w.lead().position=spot.p
		for correct in [false,true]:
			w.touch(spot)
			g.end_talk()
			check(g.scr.name=="ask","riddle "+w.id)
			var option=int(Chimes.VERSES[i][7])
			var action=g.scr.question[1][option if correct else 1-option][1]
			g.scr.close()
			action.call()
			g.end_talk()
			if not correct:check(g.S.song==2*i+1 and chime()!=null,"retry")
		check(g.S.song==2*i+2 and chime()==null,"bell collected")
		var balance=int(g.S.coins)
		Chimes.finish(g,spot,2*i+1)
		check(int(g.S.coins)==balance,"one reward only")
		g.popup=[]
		g.scr.open("journal")
		g.scr.go(3)
		await frames(6)
		g.scr.close()
		if i<8:check(not Chimes.ready(g),"no tracking past locked door")
	print("nine verses done")
	g.S.seals=9
	g.arrive("bedroom")
	check(w.spots.any(func(s):return s.kind=="return" and reachable(s)),"way out after finale")
	w.lead().position=Vector2(760,720)
	w.sense()
	check(w.near!=null and w.near.kind=="return","return action at the rug")
	if w.near:
		w.touch(w.near)
		await frames(63)
		check(g.S.map=="village","back in the village")
		if not g.talk.is_empty():g.end_talk()
	g.arrive("observatory")
	var final_spot=chime()
	check(reachable(final_spot),"observatory epilogue")
	if final_spot:
		w.lead().position=final_spot.p
		w.touch(final_spot)
		g.end_talk()
		g.popup=[]
	g.S=g.fresh()
	g.restore()
	check(Chimes.step(g)==19 and not g.S.track_song,"epilogue saved")
	g.arrive("village")
	g.scr.open("map")
	await frames(8)
	g.scr.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	await preload("res://tests/cleanup.gd").release_game(g)
	print("JOURNEY ",count," checks, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
