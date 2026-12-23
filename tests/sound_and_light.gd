extends SceneTree
## Check independent controls, suppression of double clicks, track changes,
## landscape regions, ambient layers and short-lived impact particles.
const DB=preload("res://src/realm/db.gd")
const Scenery=preload("res://src/realm/scenery.gd")
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("BAD ",label)
func frames(n):
	for i in n:await process_frame
func _initialize():call_deferred("run")
func run():
	var g=load("res://scenes/Realm.tscn").instantiate()
	g.save_path="user://sound-preview-%s.json"%Time.get_ticks_usec()
	root.add_child(g)
	g.conf.sound=.9
	g.conf.clicks=.72
	g.conf.music=.7
	await frames(4)
	check(g.tune=="theme" and g.tune_player.stream.loop,"opening music")
	var seq=g.cue_count
	g.ui.invoke({"id":"menu","act":func():g.scr.open("menu"),"snd":"sfx_open"})
	check(g.cue_count==seq+1,"one cue despite menu and button")
	await frames(10)
	check(g.ui.zones.any(func(z):return z.id=="sclicks"),"click volume slider")
	var tap=g.players.sfx_open
	check(tap.stream.get_length()<.16 and tap.max_polyphony==1,"short monophonic click")
	var before=g.last_cue.paper
	g.conf.clicks=0
	g.sound("sfx_open")
	g.sound("sfx_hit")
	check(g.last_cue.paper==before and g.players.has("sfx_hit"),"quiet menus keep hits")
	g.conf.clicks=.75
	g.sound("sfx_page")
	g.sound("sfx_open")
	check(g.last_cue.paper>before and tap.pitch_scale>=.95,"page debounce")
	for i in 3:
		g.sound("sfx_leaf%d"%(i+1))
		check(g.players["sfx_leaf%d"%(i+1)].pitch_scale==1.0,"pitched page")
	g.scr.close()
	for track in ["town","field","desert","night","battle","battle2","boss","boss2","theme","victory"]:
		g.music(track)
		var current=g.tune_player
		check(current.stream.resource_path.begins_with("res://music/soft/"),track)
		check(current.stream is AudioStreamOggVorbis and current.stream.loop==(track!="victory") and current.stream.get_length()>(80 if track!="victory" else 5),track+" format")
		g.music(track)
		check(g.tune_player==current,"does not restart")
		await frames(3)
	await frames(100)
	check(g.old_tunes.is_empty(),"crossfade frees old streams")
	g.music("theme")
	await frames(6)
	check(g.tune_player.volume_linear<.05,"the opening comes in slowly")
	g.music("field")
	g.tune_player.seek(20)
	await frames(3)
	g.music("battle")
	await frames(2)
	g.music("field")
	check(g.left_at.field>19,"a tune goes on from where it stopped")
	g.S.fights=0
	check(g.fight_tune()=="battle","first fight")
	g.S.fights=1
	check(g.fight_tune()=="battle2","second fight")
	g.conf.music=0
	await frames(2)
	check(g.tune_player.volume_linear<.0001,"mute")
	for place in ["bedroom"]+DB.REGION:
		var tex=Scenery.backdrop(place)
		check(tex is AtlasTexture and tex.get_width()>800 and tex.get_height()>450,place)
		check(Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(tex.region),place+" region")
		for size in [Vector2(1440,810),Vector2(1440,1080),Vector2(1960,810)]:
			var r=Rect2(Vector2.ZERO,size)
			check(Scenery.fill(tex,r).grow(.1).encloses(r),place+" crop")
		var bg=Sprite2D.new()
		bg.texture=tex
		root.add_child(bg)
		Scenery.new().attach(bg,place,false)
		await frames(2)
		bg.queue_free()
	var layer=Node2D.new()
	root.add_child(layer)
	Scenery.contact(layer,Vector2(200,180),Color.GOLD,true,false,1.0)
	await frames(3)
	check(layer.get_child_count()==1,"spark")
	await frames(32)
	check(layer.get_child_count()==0,"spark cleanup")
	layer.queue_free()
	await preload("res://tests/cleanup.gd").release_game(g)
	print("SOUND AND LIGHT %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
