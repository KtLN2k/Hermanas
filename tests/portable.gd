extends SceneTree
## Use a disposable path. Never write the player's three slots or settings.
const Files=preload("res://src/realm/journey_file.gd")
var g
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		print("BAD ",what)
func settle():
	for i in 8:await process_frame
func run():
	g=load("res://scenes/Realm.tscn").instantiate()
	var path="user://portable-%d.json"%Time.get_ticks_usec()
	g.save_path=path
	root.add_child(g)
	await settle()
	check(not g.store(),"no title saves")
	g.mode="field"
	g.S.flags.intro=1
	g.arrive("village")
	await settle()
	check(Files.read(path).get("coins")==120,"fresh arrival")
	g.S.coins=501
	g.S.gear.append([2,3,5,2])
	g.S.party[1].eq[1]=[3,1]
	g.S.flags.feather_misses=3
	g.S.quests.cat=-1
	g.S.lights=["0","2"]
	g.S.song=8
	g.S.fights=17
	g.S.seals=4
	g.S.sky_time=321
	check(g.store(),"save upgraded party")
	var expected=Files.read(path)
	check(expected.get("coins")==501,"saved")
	check(Files.read(path+".previous").get("coins")==120,"rotated")
	g.S.coins=999
	g.mode="fight"
	check(not g.store() and not g.safe_checkpoint(),"no mid-battle writes")
	g.mode="field"
	g.busy=true
	check(not g.safe_checkpoint(),"transition cannot checkpoint")
	g.busy=false
	g.checkpoint=45
	await settle()
	check(Files.read(path).get("coins")==999,"timed checkpoint")
	g.S.coins=1000
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(Files.read(path).get("coins")==1000,"focus checkpoint")
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	check(g.restore() and g.S.coins==999,"recover interrupted save")
	check(g.store() and Files.read(path+".previous").get("coins")==999,"keep good fallback")
	for broken in ["", "{", "[]", "null", " ".repeat(Files.MAX_BYTES+1)]:
		check(Files.parse(broken).is_empty(),"invalid JSON")
	for field in [["v",4],["map","../../bad"],["lead",-1],["at",[1e7,1]],["party",[]],["gear",[[0,99,5,0]]],["song",40],["seals",11],["bag",{"unknown":1}]]:
		var bad=expected.duplicate(true)
		bad[field[0]]=field[1]
		check(not Files.write(path,bad) and Files.read(path).get("coins")==999,"reject "+field[0])
	g.scr.open("transfer")
	await settle()
	g.transfer.outgoing=expected
	g.transfer._reply([g.transfer.request_id,"ready",JSON.stringify(expected),2])
	check(g.scr.name=="ask" and g.scr.safe_choice==1,"confirm cloud overwrite")
	g.scr.close()
	g.title()
	g.scr.page=1
	g.scr.open("transfer")
	await settle()
	g.transfer._reply([g.transfer.request_id-1,"load",JSON.stringify(expected),2])
	check(g.scr.name=="transfer","ignore stale callbacks")
	g.transfer._reply([g.transfer.request_id,"load","not a journey",2])
	check(g.scr.name=="transfer" and g.transfer.message!="","reject damaged file")
	g.transfer.preview(expected)
	await settle()
	check(g.scr.name=="slots" and g.scr.arg=="import","pick a destination")
	g.transfer.pick(0)
	await settle()
	check(g.scr.name=="ask" and g.scr.safe_choice==1,"cancel is the default")
	g.key(KEY_ESCAPE)
	check(Files.read(path).get("coins")==999,"cancel leaves current save")
	g.scr.open("transfer")
	g.transfer.preview(expected)
	g.transfer.pick(0)
	var accept=g.scr.question[1][0][1]
	g.scr.close()
	accept.call()
	await settle()
	check(g.scr.saved_slots[0].get("coins")==501,"title refreshed after import")
	check(Files.read(path+".previous").get("coins")==999,"local fallback after import")
	check(g.restore() and g.S.gear[0][3]==2 and g.S.party[1].eq[1][1]==1,"equipment")
	check(g.S.fights==17 and g.S.quests.cat==-1 and g.S.flags.feather_misses==3 and g.S.song==8 and g.S.seals==4,"progress")
	for suffix in ["",".previous",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	await preload("res://tests/cleanup.gd").release_game(g)
	print("PORTABLE ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
