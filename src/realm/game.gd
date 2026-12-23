extends Node2D
## Hermanas • Dreams. The root: holds the story so far, moves between places, opens windows, plays the music.
const Scenery=preload("res://src/realm/scenery.gd")
const K=preload("res://src/realm/kit.gd")
const Chimes=preload("res://src/realm/chimes.gd")
const Together=preload("res://src/realm/together.gd")
const DB=preload("res://src/realm/db.gd")
const L=preload("res://src/realm/lang.gd")
const FX=preload("res://src/realm/fx.gd")
const World=preload("res://src/realm/world.gd")
const Fight=preload("res://src/realm/fight.gd")
const Ui=preload("res://src/realm/ui.gd")
const Screens=preload("res://src/realm/screens.gd")
const Weather=preload("res://src/realm/weather.gd")
const Paper=preload("res://src/realm/paper.gd")
const Trail=preload("res://src/realm/trail.gd")
const People=preload("res://src/realm/people.gd")
const Shelf=preload("res://src/realm/shelf.gd")
const Tales=preload("res://src/realm/tales.gd")
const Tower=preload("res://src/realm/tower.gd")
const Cover=preload("res://src/realm/cover.gd")
const Journey=preload("res://src/realm/journey_file.gd")
const Transfer=preload("res://src/realm/transfer.gd")
var prologue=preload("res://src/realm/prologue.gd").new()
const BASE=Vector2(1440,810)
# The camera fills the viewport. Authored menus stay centred in a safe
# rectangle. All hit tests use the inverse of the same layer transform.
var view_size=BASE
var screen=Rect2(Vector2.ZERO,BASE)
var extra=Vector2.ZERO
var wide_extra=Vector2.ZERO     # how far the corners are from the middle page
var hud_extra=Vector2.ZERO      # the same, seen through the lens of a small screen
var hud=1.0                     # how much the pinned things are enlarged
var phys=1.0                    # how big one unit of the page is for the eye (1 is a computer screen)
var crisp=0.0                   # how sharp the enlarged letters are drawn
var small=false                 # a phone, or whoever asked for big letters
var sideways=false              # an upright phone: the page is turned for whoever holds it on its side
var density=0.0                 # pixels to a point; 0 asks the system
var left_pad=Vector2.ZERO
var glass=Transform2D.IDENTITY
var transfer
var checkpoint=0.0
var save_failed=false
var save_path="user://hermanas-v3.json"
var S={}
var conf={"music":.8,"sound":.9,"clicks":.72,"reduce":false,"ease":false,"hard":false,"legend":false,"full":false,"big":false,"slot":0,"lang":"he"}
var world
var fight
var ui
var scr
var sky
var cover
var veil=1.0
var veil_to=0.0
var veil_text=""
var busy=false
var board                  # what is pinned round the page, painted now and then
var board_view
var paper                  # the pop-up book everything is shown in
var mode="title"          # title, prologue, field, fight
var talk=[]
var talk_at=0
var talk_t=0.0
var talk_done=Callable()
var toasts=[]
var popup=[]
var touch_mode=DisplayServer.is_touchscreen_available()
var drag_id=-1
var stick=Vector2.ZERO
var stick_id=-1
var stick_from=Vector2.ZERO
var banner=["",0.0]
var players={}
var cue_count=0
var last_cue={}
var dynamics=RandomNumberGenerator.new()
var mix_time=0.0
const MENU_CUES=["sfx_open","sfx_page","sfx_start","sfx_leaf1","sfx_leaf2","sfx_leaf3"]
const SOFT="res://music/soft/"

var tune=""
var tune_player
var old_tunes=[]
var air_player                  # the sound of the place under the music
var air_name=""
var intro=0.0
var shut=false
# Keep the existing "ease" preference on machines with an older configuration.
func difficulty()->int:return 0 if conf.ease else 3 if conf.legend else 2 if conf.hard else 1
func set_difficulty(level:int):
	conf.ease=level==0
	conf.hard=level==2
	conf.legend=level==3
	store_conf()
## Hebrew or English. A new player gets the language of the device; a button on the title changes it.
func speak_in(lang:String):
	conf.lang=lang
	L.choose(lang)
	names_changed()
	store_conf()
func names_changed():
	if ui==null:return
	ui.marks={}
	if cover:cover.words()
	var api=transfer.bridge()
	if api and api.setLang!=null:api.setLang(conf.lang)
func first_language()->String:
	if DisplayServer.get_name()=="headless":return "he"
	var api=transfer.bridge()
	if api and api.lang!=null:return str(api.lang)
	var bias=int(Time.get_time_zone_from_system().bias)
	return "he" if OS.get_locale_language() in ["he","iw"] or bias in [120,180] and OS.get_locale().ends_with("IL") else "en"
# -1 is an unarmoured slot. Everyday clothes are drawn by the rig,
# never sold, upgraded or counted as part of an armour set.
func fresh()->Dictionary:
	var party=[]
	for i in DB.HEROES:party.append(DB.hero(i))
	return {"v":3,"sky_time":0.0,"lights":[],"song":0,"track_song":false,"map":"bedroom","at":null,"coins":120,"seals":0,"lead":0,"party":party,"joined":[0,1,2],"team":[0,1,2],"bag":{"b0":4,"b1":2,"b16":3},"gear":[],"flags":{},"quests":{},"letters":[],"words":[],"calm":{},"seen":{},"bond":0.0,"pals":{"0-1":3,"0-2":3,"1-2":3},"duo":{},"time":0.0,"portals":["village"],"fights":0,"kind":{},"fresh":[],"rest":null,"saved":0}
## A new journey: the youngest wakes up alone in the meadow, and has to find the others.
func alone():
	S=fresh()
	S.joined=[2]
	S.team=[2]
	S.lead=2
	S.coins=40
	S.bag={"b0":3,"b16":2}
	S.map="meadow"
	S.flags={"open":1,"intro":1}
	var m=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/meadow.json"))
	S.rest=["meadow",float(m.spawn[0]),float(m.spawn[1])]
	heal_all()
## Everyone who has joined, and the four at most who walk and fight together.
func joined()->Array:return S.joined.map(func(i):return int(i))
func team()->Array:return S.team.map(func(i):return int(i))
## Words for one girl, for girls only, and for a mixed company.
func crew(one:String,girls:String,mixed:String)->String:
	var t=team()
	return one if t.size()==1 else mixed if t.any(func(i):return DB.MALE[i]) else girls
func set_team(list:Array):
	if list.is_empty() or list.size()>4:return
	S.team=list.filter(func(i):return int(i)<DB.HEROES)
	if not int(S.lead) in list:
		S.lead=int(list[0])
		if mode=="field" and not world.dolls.is_empty():world.refresh()
	sound("sfx_equip")
func _ready():
	transfer=Transfer.new(self)
	Shelf.setup(transfer.bridge())
	Shelf.look()
	randomize()
	S=fresh()
	heal_all()
	load_conf()
	world=World.new()
	world.g=self
	add_child(world)
	paper=Paper.new()
	paper.g=self
	add_child(paper)
	var l=CanvasLayer.new()
	l.layer=2
	add_child(l)
	sky=Weather.new()
	sky.g=self
	l.add_child(sky)
	var f=Node2D.new()              # battles are played on the flat map too, and shown by the theatre
	paper.veil(f)
	add_child(f)
	fight=Fight.new()
	fight.g=self
	fight.visible=false
	f.add_child(fight)
	var u=CanvasLayer.new()
	u.layer=5
	add_child(u)
	ui=Ui.new()
	ui.g=self
	u.add_child(ui)
	board_view=SubViewport.new()
	board_view.transparent_bg=true
	board_view.size=Vector2i(1440,810)
	board_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(board_view)
	board=Ui.new()
	board.g=self
	board.board=true
	board_view.add_child(board)
	scr=Screens.new()
	scr.g=self
	get_viewport().size_changed.connect(resize)
	title()
	resize()
	if DisplayServer.get_name()!="headless":stock()
	if get_tree().get_script()==null:presents()      # the tests go straight to the title
## Katalan Studio Presents: once, when the game is opened.
var studio
func presents():
	studio=load("res://src/realm/studio.gd").new()
	studio.g=self
	hush()
	if cover:cover.visible=false
	add_child(studio)
	studio.transform=glass
	studio.done.connect(func():
		studio.queue_free()
		studio=null
		title())
func hush():
	if tune_player:tune_player.queue_free()
	tune_player=null
	tune=""
func resize():
	var win=get_window()
	var upright=touch_mode and win.size.y>win.size.x*1.05
	var want=Vector2i(810,1440) if upright else Vector2i(1440,810)
	if win.content_scale_size!=want:       # letters stay sharp only when the window knows which way it is read
		sideways=upright
		win.content_scale_size=want
	sideways=upright
	var size=get_viewport().get_visible_rect().size
	var safe=Vector2.ZERO
	var api=transfer.bridge()
	if api and api.safeX!=null:safe=Vector2(api.safeX,api.safeY)*size
	elif OS.has_feature("mobile"):
		var clear=Rect2(DisplayServer.get_display_safe_area())
		var all=Vector2(DisplayServer.screen_get_size())
		if clear.has_area() and all.x>0:
			safe=clear.position.max(all-clear.end).max(Vector2.ZERO)/all*size
	var turn=Transform2D.IDENTITY
	if sideways:
		turn=Transform2D(Vector2(0,1),Vector2(-1,0),Vector2(size.x,0))
		size=Vector2(size.y,size.x)
		safe=Vector2(safe.y,safe.x)
	get_viewport().global_canvas_transform=turn
	layout(size,safe)
	if not is_equal_approx(get_viewport().oversampling_override,crisp):get_viewport().oversampling_override=crisp
func layout(size:Vector2,safe:=Vector2.ZERO):
	if size.x<1 or size.y<1:return
	view_size=size
	var usable=size-safe*2
	var factor=maxf(.1,minf(usable.x/BASE.x,usable.y/BASE.y))
	var inset=(size-BASE*factor)*.5
	glass=Transform2D(0,Vector2.ONE*factor,0,inset)
	screen=Rect2(-inset/factor,size/factor)
	wide_extra=((inset-safe)/factor).max(Vector2.ZERO)
	var win=get_window()
	var dots=density if density>0 else maxf(1.0,DisplayServer.screen_get_scale())
	var stretch=minf(win.size.x,win.size.y)/maxf(1,minf(size.x,size.y)) if win else 1.0
	phys=clampf(factor*stretch/dots,.1,4)
	small=conf.big or phys<.62
	hud=clampf((size.x-safe.x*2)/factor/1348.0,1.0,1.32) if small else 1.0
	hud_extra=(size*.5-safe)/factor/hud-BASE*.5 if hud>1 else wide_extra
	crisp=stretch*factor*hud if hud>1 else 0.0
	extra=wide_extra
	left_pad=Vector2(-extra.x,extra.y)
	if board:board.zones=[]
	ui.get_parent().transform=glass
	if cover:cover.transform=glass
	if studio:studio.transform=glass
	sky.scale=size/BASE
	sharpen(sharp)
	release_stick()
	drag_id=-1
	swipe=[]
	scr.drag=Callable()
	if not world.m.is_empty():world.fit_camera()
	if is_instance_valid(fight.bg):fight.fit_stage()
static func slot_path(i:int)->String:return "user://hermanas-v3.json" if i==0 else "user://hermanas-v3-%d.json"%i
## What a saved journey looks like from outside: where, how far, how long ago.
func path_for(i:int)->String:
	if save_path.begins_with("user://hermanas-v3"):return slot_path(i)
	return save_path
func slot_info(i:int)->Dictionary:
	var d=Journey.load_slot(path_for(i))
	if d.is_empty():return {}
	return describe(d)
func describe(d:Dictionary)->Dictionary:
	var lv=0
	for h in d.get("party",[]):lv=maxi(lv,int(h.get("lv",1)))
	var nm=str(d.get("map","village"))
	if ResourceLoader.exists("res://data/maps/%s.json"%nm) or FileAccess.file_exists("res://data/maps/%s.json"%nm):nm=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json"%nm)).name
	return {"map":nm,"lv":lv,"seals":int(d.get("seals",0)),"time":float(d.get("time",0)),"saved":float(d.get("saved",0)),"lead":int(d.get("lead",0)),"coins":int(d.get("coins",0))}
func use_slot(i:int):
	conf.slot=i
	if save_path.begins_with("user://hermanas-v3"):save_path=slot_path(i)
	store_conf()
func title():
	release_stick()
	scr.page=0
	scr.load_slots()
	mode="title"
	intro=0
	scr.close()
	S=fresh()
	heal_all()
	world.visible=false
	if cover==null:
		cover=Cover.new()
		add_child(cover)
		cover.transform=glass
	cover.visible=true
	sky.set_biome("night")
	air("night")
	music("theme")
	veil=1
	veil_to=0
## Waits behind the veil until the pictures of a new page are in place and frames run evenly again.
func steady():
	if DisplayServer.get_name()=="headless":return
	var good=0
	var from=Time.get_ticks_msec()
	while good<3 and Time.get_ticks_msec()-from<900:
		await get_tree().process_frame
		good=good+1 if get_process_delta_time()<.040 else 0
## Pictures and sounds that the first battle needs, fetched one at a time while the title is shown.
var larder=[]
func stock():
	larder=Paper.shapes().map(func(n):return "res://art/paper/%s.png"%n)
	for n in ["sfx_hit","sfx_slash","sfx_magic","sfx_arrow","sfx_guard","sfx_perfect","sfx_heal","sfx_burst","sfx_battle","sfx_jump","sfx_shadow","sfx_beam","sfx_open","sfx_page","sfx_step","sfx_coin","sfx_chest","sfx_door","sfx_spot"]:larder.append(SOFT+n+".wav")
	for n in ["field","battle","victory"]:larder.append(SOFT+n+".ogg")
func fetch():
	var path=larder.pop_back()
	if path.ends_with(".png"):K.pic(path)
	elif ResourceLoader.exists(path):kept.append(load(path))
var kept=[]
func locked()->bool:return busy or mode!="field" or talk.size()>0 or scr.name!="" or popup.size()>0
func safe_checkpoint()->bool:
	return mode=="field" and not busy and world!=null and not world.frozen and world.id==S.map and talk.is_empty() and popup.is_empty() and scr.name in ["","menu","transfer","slots"] and world.leap<0
## The painted world is drawn a little smaller on a slow or a very dense screen. Letters and buttons stay sharp.
var sharp=1.0
var ease_t=0.0
var ease_n=0
var ease_was=[0.0,1.0]          # how fast it ran before the last step, and how sharp it was
var thrifty=false               # fewer petals, drops and beams of light
func ease_load(dt:float):
	if mode=="title" or veil>.01 or dt>.5:      # loading a map is not slowness
		ease_t=0
		ease_n=0
		return
	ease_t+=dt
	ease_n+=1
	if ease_t<2.5:return
	var fps=ease_n/ease_t
	ease_t=0
	ease_n=0
	pace(fps)
## One step at a time: first fewer things in the air, then a softer picture. If a softer picture did not help, it comes back.
func pace(fps:float):
	if ease_was[0]>0 and sharp<=ease_was[1]-.19:
		if fps<ease_was[0]*1.07:
			sharpen(ease_was[1])
			ease_was=[-1.0,sharp]
		else:ease_was=[0.0,sharp]
	if fps>=38:return
	if not thrifty:thrifty=true
	elif ease_was[0]>=0 and sharp>.55:
		if ease_was[0]==0:ease_was=[fps,sharp]
		sharpen(sharp-.1)
func sharpen(v:float):
	sharp=clampf(v,.5,1)
	var px=Vector2(get_window().size)
	var most=sqrt(2600000.0/maxf(1,px.x*px.y))
	get_viewport().scaling_3d_scale=clampf(minf(sharp,most),.45,1)
func _process(dt):
	if K.waiting and Engine.get_process_frames()%12==0 and Shelf.look() and DisplayServer.get_name()!="headless":stock()
	if DisplayServer.get_name()!="headless":ease_load(dt)
	if safe_checkpoint():
		checkpoint+=dt
		if checkpoint>=45:store()
	S.time=float(S.time)+(dt if mode=="field" and scr.name=="" else 0.0)
	intro+=dt
	dim=move_toward(dim,dim_to,dt*1.6)
	if mode=="prologue":
		prologue.age+=dt
		prologue.pass_time(self,dt)
	if not larder.is_empty() and Engine.get_process_frames()%4==0:fetch()
	var even=minf(dt,.034)
	veil=move_toward(veil,veil_to,even*2.6)
	if talk.size()>0:talk_t+=dt
	for q in toasts:q[1]-=dt
	toasts=toasts.filter(func(q):return q[1]>0)
	if mode=="field" and not busy and veil<.35 and scr.name=="":banner[1]=maxf(0,banner[1]-minf(dt,.05))       # the name waits until the page is there to be seen
	# Crossfade perceptually without restarting the score when a menu opens.
	mix_time+=dt
	for p in old_tunes.duplicate():
		p.volume_linear=move_toward(p.volume_linear,0.0,dt*.36)
		if p.volume_linear<.0004 or conf.music<=.001:
			old_tunes.erase(p)
			p.queue_free()
	if air_player:air_player.volume_db=move_toward(air_player.volume_db,linear_to_db(maxf(.0001,conf.sound))-(15.0 if mode=="field" else 60.0),dt*(20 if mode=="field" else 40))
	if tune_player:
		var target=conf.music*db_to_linear(-4.0-(4.0 if not talk.is_empty() else 2.0 if scr.name!="" else 0.0))
		if tune_age<tune_rise:                   # a new tune comes up from nothing, once the browser lets it be heard
			if heard():tune_age=minf(tune_rise,tune_age+even)
			tune_player.volume_linear=target*pow(tune_age/tune_rise,1.6)
		else:tune_player.volume_linear=lerpf(tune_player.volume_linear,target,1.0-exp(-dt*(6 if target<tune_player.volume_linear else 3)))
		if conf.music<=.001:tune_player.volume_linear=0.0
# ------------------------------------------------------------------ input
func release_stick():
	stick_id=-1
	stick=Vector2.ZERO
func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and scr and not busy:
		if mode=="title" and scr.name=="" and scr.page==0:
			get_tree().quit()
		elif not talk.is_empty() or not popup.is_empty():key(KEY_ENTER)
		else:key(KEY_ESCAPE)
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST] and scr and safe_checkpoint():
		store()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_stick()
		drag_id=-1
		swipe=[]
		if scr:scr.drag=Callable()

func _input(e):
	if studio:
		if e is InputEventScreenTouch and not touch_mode:
			touch_mode=true
			resize()
		elif e.is_pressed() and not e.is_echo() and not (e is InputEventMouseButton and e.button_index>MOUSE_BUTTON_MIDDLE):studio.skip()
		return
	var point=Vector2.ZERO
	if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
		point=glass.affine_inverse()*e.position
	if e is InputEventMouseMotion:
		ui.pointer(point)
		if scr.drag.is_valid():scr.drag.call(point)
	elif e is InputEventMouseButton:
		ui.pointer(point)
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:tap(point)
			else:scr.drag=Callable()
		elif e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:back()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:scr.roll(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
	elif e is InputEventScreenTouch:
		if not touch_mode:
			touch_mode=true
			resize()
			if sideways:return              # the page has just turned under the finger
		ui.pointer(point)
		if e.pressed and not e.canceled:
			var pad=mode=="field" and not locked() and not world.frozen and hudded(point).x<380-hud_extra.x and hudded(point).y>440+hud_extra.y
			if pad:
				if stick_id<0:
					stick_id=e.index
					var corner=Vector2(-hud_extra.x,hud_extra.y)
					stick_from=(hudded(point)-corner).clamp(Vector2(106,524),Vector2(280,700))+corner
					drive_stick(hudded(point))
			elif drag_id<0:
				if scr.name!="" and scr.scroll_max>0 and talk.is_empty() and popup.is_empty() and not ui.on_slider(point):
					drag_id=e.index            # it may be a tap, and it may be the beginning of a swipe
					swipe=[point,point.y,false]
				else:
					swipe=[]
					tap(point)
					if scr.drag.is_valid():drag_id=e.index
		else:
			if e.index==stick_id:release_stick()
			if e.index==drag_id and not swipe.is_empty():
				var moved=swipe[2]
				swipe=[]
				if not moved and not e.canceled:tap(point)
			if e.index!=stick_id and mode=="field" and scr.name=="":ui.mouse=Vector2(-99,-99)
			if e.index==drag_id:
				drag_id=-1
				scr.drag=Callable()
	elif e is InputEventScreenDrag:
		ui.pointer(point)
		if e.index==stick_id:drive_stick(hudded(point))
		elif e.index==drag_id and not swipe.is_empty():
			if point.distance_to(swipe[0])>12.0/phys:swipe[2]=true
			var row=maxf(44,34.0/phys)
			while swipe[2] and absf(point.y-swipe[1])>row:
				var d=signf(swipe[1]-point.y)
				scr.roll(int(d))
				swipe[1]-=d*row
		elif e.index==drag_id and scr.drag.is_valid():scr.drag.call(point)
	elif e is InputEventJoypadButton and e.pressed:pad_button(e.button_index)
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:pad_stick(e.axis,e.axis_value)
	elif e is InputEventKey and e.pressed and not e.echo:
		if touch_mode:
			touch_mode=false
			resize()
		ui.keyboard=true
		ui.mouse=Vector2(-99,-99)
		ui.over=null
		key(e.physical_keycode if e.physical_keycode else e.keycode)
var swipe=[]
## From the middle page to the things pinned in the corners.
func hudded(p:Vector2)->Vector2:return (p-BASE*.5)/hud+BASE*.5
## A game pad speaks the same words as the keyboard.
const PAD={JOY_BUTTON_X:KEY_X,JOY_BUTTON_Y:KEY_I,JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_J,JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_BACK:KEY_M,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN}
var pad_was={}
func pad_button(b:int):
	if touch_mode:
		touch_mode=false
		resize()
	ui.keyboard=true
	ui.mouse=Vector2(-99,-99)
	ui.over=null
	var free=mode=="field" and not locked()
	if b==JOY_BUTTON_A:key(KEY_SPACE if free else KEY_ENTER)
	elif b==JOY_BUTTON_B:
		if not free:key(KEY_ESCAPE)
	elif PAD.has(b):key(PAD[b])
## Pushing the stick once moves one step in a menu or a battle. In the open it walks.
func pad_stick(axis:int,v:float):
	var now=0 if absf(v)<.55 else int(signf(v))
	if now==pad_was.get(axis,0):return
	pad_was[axis]=now
	if now==0 or (mode=="field" and not locked()):return
	ui.keyboard=true
	ui.mouse=Vector2(-99,-99)
	ui.over=null
	key(([KEY_LEFT,KEY_RIGHT] if axis==JOY_AXIS_LEFT_X else [KEY_UP,KEY_DOWN])[0 if now<0 else 1])
func drive_stick(p:Vector2):
	var delta=p-stick_from
	var strength=clampf((delta.length()-13.0)/80.0,0,1)
	stick=delta.normalized()*strength
func tap(p:Vector2):
	if mode!="fight" and (busy or (mode=="field" and world.frozen)):return
	if popup.size()>0:
		if popup.size()>4 and scr.FOUND_GEAR.has_point(p):inspect_found()
		else:close_popup()
		return
	if talk.size()>0:
		next_line()
		return
	if ui.press(p):return
	if mode=="title" and scr.name=="" and intro>1.0 and scr.page==0:
		scr.page=1
		if cover:cover.cheer()
		sound("sfx_start")
	elif mode=="fight":fight.tap()
	elif mode=="field" and not locked():world.tap(paper.touch(glass*p))
func key(k:int):
	if mode!="fight" and (busy or (mode=="field" and world.frozen)):return
	var go=k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]
	if mode=="prologue":
		if go or k==KEY_LEFT or k==KEY_ESCAPE:prologue.turn(self,k==KEY_ESCAPE)
		return
	if popup.size()>0:
		if k==KEY_C and popup.size()>4:inspect_found()
		elif go or k==KEY_ESCAPE:close_popup()
	elif talk.size()>0:
		if go:next_line()
		elif k==KEY_ESCAPE:end_talk()
	elif mode=="fight":fight.key(k,go)
	elif scr.name!="":
		if k==KEY_ESCAPE or (k==KEY_H and scr.name=="controls") or {"bag":KEY_I,"hero":KEY_C,"sisters":KEY_P,"tree":KEY_K,"map":KEY_M,"journal":KEY_J,"controls":KEY_F1}.get(scr.name,-1)==k:
			scr.close()
		elif k==KEY_B and scr.name=="bag":scr.close()
		else:ui.navigate(k,go)
	elif k in [KEY_F1,KEY_H]:
		if mode=="title":scr.page=1
		scr.open("controls")
	elif mode=="title":
		if scr.page==0:
			scr.page=1
			if cover:cover.cheer()
			sound("sfx_start")
		elif k==KEY_ESCAPE:scr.page=0
		else:ui.navigate(k,go)
	elif go:
		if world.near:world.touch(world.near)
		elif k==KEY_SPACE:world.jump()
	elif k in [KEY_X,KEY_F]:world.swing()
	elif k==KEY_TAB or k==KEY_Q:swap(team()[(team().find(int(S.lead))+1)%team().size()])
	elif k>=KEY_1 and k<=KEY_4:
		if k-KEY_1<team().size():swap(team()[k-KEY_1])
	elif k==KEY_I or k==KEY_B:scr.open("bag")
	elif k==KEY_C:scr.open("hero")
	elif k==KEY_P:scr.open("sisters")
	elif k==KEY_K:scr.open("tree")
	elif k==KEY_M:scr.open("map")
	elif k==KEY_J:scr.open("journal")
	elif k==KEY_ESCAPE:scr.open("menu")
func back():
	if busy:return
	if mode=="prologue":
		prologue.turn(self,true)
		return
	if scr.name!="":scr.close()
	elif mode=="fight":fight.back()
func swap(i:int):
	if i==int(S.lead) or not i in team() or locked() or world.frozen or world.strike>=0:return
	S.lead=i
	world.refresh()
	FX.play(world.stage,"act_14",world.here()+Vector2(0,-60),{"size":200,"fps":30,"z_index":4})
	sound("sfx_perfect",-8)
# ------------------------------------------------------------------ the drawing order of the glass
func paint(u):
	if mode=="title":scr.title(u)
	elif mode=="prologue":prologue.paint(u)
	elif mode=="field":scr.hud(u)
	elif mode=="fight":fight.paint(u)
	scr.paint(u)
	if talk.size()>0:scr.talking(u)
	if popup.size()>0:scr.found(u)
	scr.notes(u)
	if veil>0:
		var e=veil*veil*(3-2*veil)
		u.draw_rect(screen.grow(5),Color(.02,.02,.09,e))
		if veil_text!="" and e>.6:
			u.night=true
			u.say(veil_text,Vector2(720,392),42,Color(1,.93,.78,(e-.6)*2.5),0,0,false)
			u.night=false
			u.divider(Vector2(720,440),460,(e-.6)*2.5)
# ------------------------------------------------------------------ places
func start(resume:bool):
	if busy:return
	busy=true
	sound("sfx_start")
	veil_to=1
	await get_tree().create_timer(.6).timeout
	S=fresh()
	heal_all()
	if resume and not restore():
		busy=false
		veil_to=0
		scr.load_slots()
		toast("לא ניתן לקרוא את המסע. בחרו שמירה אחרת או ייבאו גיבוי.")
		return
	await gate(str(S.map) if resume else "meadow")
	scr.close()
	scr.page=0
	if not resume:
		mode="prologue"
		prologue.page=0
		prologue.age=0
		prologue.gone=-1.0
		if cover:cover.visible=false
		alone()
		for i in 3:ui.models[i].dress(i,looks(i))
		prologue.gesture(self)
		veil_to=0
		busy=false
		return
	await enter_field(true)
func finish_prologue():
	if mode!="prologue" or busy:return
	busy=true
	veil_to=1
	sound("sfx_perfect",-9)
	await get_tree().create_timer(.46).timeout
	for d in ui.models:d.play(0)
	prologue.room=null
	await enter_field(false)
func enter_field(resume:bool):
	mode="field"
	world.focus=null
	arrive(S.map,"",Vector2(S.at[0],S.at[1]) if S.at is Array else null)
	await get_tree().create_timer(.2).timeout
	await steady()
	veil_to=0
	busy=false
	if S.flags.get("open",0)>0:Tales.open_greet(self)
	elif resume and S.map=="bedroom" and int(S.seals)>=9:greet()
	elif S.map=="bedroom" and S.flags.get("intro",0)==0:
		S.flags["intro"]=1
		speak("start",wake)
func travel(to:String,from:String):
	if busy:return
	busy=true
	sound("sfx_page",-3)
	veil_to=1
	await get_tree().create_timer(.42).timeout
	await gate(to)
	arrive(to,from)
	await get_tree().create_timer(.3).timeout
	await steady()
	veil_to=0
	busy=false
	greet()
## Walking over the edge of a page: the old page slides away on one side, the next one comes in from the other,
## and the walk simply goes on.
const WAY={"e":Vector2.RIGHT,"w":Vector2.LEFT,"n":Vector2.UP,"s":Vector2.DOWN,"in":Vector2.UP,"out":Vector2.DOWN}
var old_page:CanvasLayer
func cross(to:String,from:String,side:String):
	if conf.reduce or sideways or not WAY.has(side) or DisplayServer.get_name()=="headless" or not Shelf.needs(to).is_empty():
		await travel(to,from)
		return
	if busy:return
	busy=true
	release_stick()
	sound("sfx_leaf%d"%(randi()%3+1),-3)
	var hide_=create_tween()
	hide_.tween_property(ui,"modulate:a",0.0,.09)
	await hide_.finished
	await RenderingServer.frame_post_draw
	var full=get_viewport().get_visible_rect().size
	var over=TextureRect.new()
	over.texture=ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	over.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	over.mouse_filter=Control.MOUSE_FILTER_IGNORE
	over.size=full
	var way=WAY[side]
	for q in [[Color(.1,.04,.14,.22),26.0],[Color("#fff6e2"),9.0]]:       # the edge of the sheet that leaves, and its shadow on the one below
		var r=ColorRect.new()
		r.color=q[0]
		r.size=Vector2(q[1],full.y) if way.x!=0 else Vector2(full.x,q[1])
		r.position=Vector2(full.x if way.x>0 else -q[1],0) if way.x!=0 else Vector2(0,full.y if way.y>0 else -q[1])
		over.add_child(r)
	if old_page==null:
		old_page=CanvasLayer.new()
		old_page.layer=4
		add_child(old_page)
	old_page.add_child(over)
	paper.slide=way
	arrive(to,from)
	await get_tree().process_frame
	await steady()
	var go=create_tween().set_parallel()
	go.tween_method(func(k):
		over.position=-way*full*k
		paper.slide=way*(1.0-k),0.0,1.0,.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if side in ["e","w","n","s"]:world.path=[world.nearest(world.here()+way*150)]
	await go.finished
	over.queue_free()
	paper.slide=Vector2.ZERO
	create_tween().tween_property(ui,"modulate:a",1.0,.22)
	busy=false
	greet()
## Waits, behind the veil, for the pictures of a place that have not come down yet. Hardly ever: they are fetched while playing.
func gate(place:String,ask:=Shelf.needs):
	if ask.call(place).is_empty():return
	var api=transfer.bridge()
	var all=",".join(ask.call(place))
	veil_to=1
	while true:
		var left=ask.call(place)
		if left.is_empty():break
		var part=0
		if api and api.want!=null:part=int(api.want(all))       # these first, and how much of them is here
		veil_text="הדף הבא עוד מצטייר… %d%%"%part if part>=0 else "אין חיבור לאינטרנט. הדף יחכה."
		await get_tree().create_timer(.2).timeout
		if Shelf.look():stock()
	veil_text=""
func arrive(to:String,from:="",at=null):
	world.visible=true
	if cover:
		cover.queue_free()
		cover=null
	world.open(to,from,at)
	S.map=to
	if to in DB.PIN and not to in S.portals:S.portals.append(to)
	sky.set_biome(world.m.biome)
	air(world.m.biome)
	music("boss" if to.begins_with("lair_") else world.m.tune)
	banner=[world.m.name,3.2]
	scr.sign_quiet=from
	scr.sign_a=0.0
	S.at=[world.here().x,world.here().y]
	if world.m.safe and not to.begins_with("lair_"):S.rest=[to,S.at[0],S.at[1]]
	store()
func greet():
	if Tales.open_greet(self) or Tales.Castle.greet(self):return
	var m=S.map
	if S.flags.get("met:"+m,0)==0 and DB.STORY.has(m):
		S.flags["met:"+m]=1
		speak(m)
	elif m=="bedroom" and int(S.seals)>=9 and S.flags.get("end",0)==0:
		S.flags["end"]=1
		store()
		speak("end",func():scr.open("finale"))
func wake():
	await travel("village","")
# ------------------------------------------------------------------ talking
## Small talk along the way: a sister who is not with us yet leaves her line to the leader.
func among(rows:Array)->Array:
	return rows.map(func(q):
		if not str(q[0]) in ["0","1","2"] or int(q[0]) in joined():return q
		var line=q.duplicate()
		line[0]=str(int(S.lead))
		return line)
func speak(id:String,then:=Callable()):say(DB.STORY[id].duplicate()+Tales.voices(self,"story",id),then)
func say(rows:Array,then:=Callable()):
	release_stick()
	talk=rows if not L.on else rows.map(func(q):return [q[0],L.t(str(q[1]))]+q.slice(2))
	talk_at=0
	talk_t=0
	talk_done=then
	sound("sfx_page",-8)
	speaking()
## the one who speaks moves with her words: the leader talks, waves, wonders, gasps
func speaking():
	if talk_at<talk.size() and talk[talk_at].size()>2:happen(str(talk[talk_at][2]))
	if mode!="field" or talk_at>=talk.size() or world.dolls.is_empty():return
	var who=str(talk[talk_at][0])
	var line=str(talk[talk_at][1])
	var d=world.lead()
	if who==str(S.lead):
		var n="talk"
		if "!" in line:n=["surprise","talk","nod"].pick_random() if line.length()<30 else "talk"
		elif "?" in line:n=["think","look"].pick_random()
		elif line.length()<18:n=["nod","wave"].pick_random()
		d.act(n,1.1)
	elif who.length()==1 and randf()<.5:d.act("nod",1.0)
	elif d.clip in ["talk","think"]:d.play(0)
	for s in world.spots:
		if s.kind=="npc" and s.has("who") and is_instance_valid(s.who) and s.who.position.distance_to(world.here())<260:
			s.who.act("talk" if who.length()>1 else "look")
## What happens around them while a line is spoken: the third word of a row.
var dim=0.0                  # how far the light has gone down for a quiet line
var dim_to=0.0
func happen(what:String):
	dim_to=0.0
	match what:
		"quake":quake(1.0)
		"thunder":
			lightning()
			quake(.5)
		"flash":sky.bolt=1.0
		"bell":
			sound("sfx_spot",-2)
			sound("sfx_perfect",-9)
			if not conf.reduce:world.shake=maxf(world.shake,3)
		"knock":
			sound("sfx_door",-2)
			quake(.25)
		"gust":sky.blow=2.6
		"hush":dim_to=1.0
## The ground moves: the table trembles, the cut-outs sway, and scraps of paper come loose.
func quake(power:float):
	sound("sfx_burst",-8)
	sound("sfx_shadow",-3)
	paper.quake(power)
	if conf.reduce:return
	world.shake=maxf(world.shake,16*power)
	if Input.get_connected_joypads().size()>0:Input.start_joy_vibration(0,.3*power,.6*power,.6)
	if touch_mode:Input.vibrate_handheld(int(260*power))
func lightning():
	sound("sfx_beam",-4)
	sky.bolt=1.0
	if not conf.reduce:scr.flash=maxf(scr.flash,.5)
func next_line():
	var full=talk[talk_at][1].length()/42.0
	if talk_t<full:
		talk_t=full
		return
	talk_at+=1
	talk_t=0
	sound("sfx_page",-10)
	if talk_at>=talk.size():end_talk()
	else:speaking()
func end_talk():
	talk=[]
	dim_to=0.0
	if mode=="field" and not world.dolls.is_empty() and world.lead().clip in ["talk","think"]:world.lead().play(0)
	var f=talk_done
	talk_done=Callable()
	if f.is_valid():f.call()
func toast(s:String,icon:=""):
	for q in toasts:if q[0]==s:
		q[1]=3.4
		return
	toasts.append([s,3.4,icon])
	if toasts.size()>4:toasts.pop_front()
## How many come at once: alone she meets one at a time, near the village they come in pairs, and far away in whole packs.
func pack_size(tier:float,crowd:int,seen:int)->int:
	if crowd==1 or int(S.fights)<3:return 1 if crowd==1 else mini(2,seen)
	var luck=randf()
	if tier<1:return 1 if luck<.18 else 2 if luck<.85 else 3
	if tier<3:return 2 if luck<.55 or crowd<3 else 3
	if tier<6:return 2 if luck<.28 or crowd<3 else 3 if luck<.80 else 4
	return 2 if luck<.14 else 3 if luck<.60 else 4
## A treasure card: [[icon,name,tint,count],…]
func show_found(title_:String,rows:Array,then:=Callable()):
	release_stick()
	popup=[title_,rows,ui.t,then]
	sound("sfx_perfect")
func close_popup():
	if ui.t-popup[2]<.35:return
	var f=popup[3]
	popup=[]
	if f.is_valid():f.call()
# ------------------------------------------------------------------ touching the world
func use(s):
	match s.kind:
		"chime":Chimes.visit(self,s)
		"trail":Trail.visit(self,s)
		"tale":Tales.visit(self,s)
		"return":travel("village","")
		"npc":
			if s.has("who"):s.who.act("talk")
			world.lead().act("wave" if randf()<.4 else "talk",1.2)
			chat(s.i)
		"pet":world.catch(s)
		"friend":say([["boss/%d"%s.i,["החול שקט היום.","לילה טוב, ציידות חלומות.","הגן פורח. תודה לכן.","האביר שומר עליכן.","עוד בוקר. איזה יופי.","לה… לה… לה.","השלג רך מתמיד.","קחו רימון לדרך.","הזמן זז. ואני רגוע."][s.i]]])
		"lever":world.pull(s)
		"chest":chest(s)
		"portal":scr.open("travel")
		"shrine":
			heal_all()
			S.at=[world.here().x,world.here().y]
			S.rest=[S.map,S.at[0],S.at[1]]
			world.lead().act("wish",1.4)
			store()
			FX.play(world.top,"act_16",s.p+Vector2(0,-100),{"size":320})
			for d in world.dolls:FX.play(world.top,"aid_1",d.position+Vector2(0,-40),{"size":150})
			sound("sfx_heal")
			toast("החיים והמאנה מלאים, והמסע נשמר.","loot/b10.webp")
			if Tales.opening(self)==0:scr.open("camp")
		"notice":scr.open("board")
		"bed":ask("לישון עד הבוקר? זה ממלא חיים ומאנה.",[["לילה טוב",func():sleep(0)],["עוד לא",Callable()]])
		"scope":scr.open("words")
		"fountain":
			if int(S.coins)<1:toast("אין מטבע לזרוק. אבל משאלה אפשר בחינם.")
			else:
				S.coins-=1
				sound("sfx_coin")
				FX.play(world.top,"act_5",s.p+Vector2(0,-70),{"size":200})
				S.bond=minf(1,S.bond+.1)
				toast((["אביגיל ביקשה ספר שלא נגמר.","ארבל ביקשה לדעת לעוף.","אביה ביקשה שהכוכב יאיר תמיד.","שלושתן ביקשו את אותו הדבר, ולא גילו."] if joined().size()>2 else ["אביה ביקשה שהכוכב יאיר תמיד.","אביה ביקשה למצוא את האחיות שלה."]).pick_random(),"loot/b6.webp")
		"well":
			if S.flags.get("well",0):say(among([["1","הֵד־הֵד־הֵד. נחמד כאן."]]))
			else:
				S.flags["well"]=1
				say(among([["1","יש משהו נוצץ בדלי!"]]),func():gift({"b6":35,"c2":0,"b10":1},"בתוך הדלי"))
		"book":say(among([["0","כתוב כאן: מי שעוצר את הזמן, עוצר גם את החלום."],["2","ומי שהולך הלאה, לוקח את החלום איתו."]]),func():once("book",{"c24":1}))
		"sword":
			if S.flags.get("sword",0):say(among([["1","כבר שלפתי. מי חזקה?"]]))
			else:say(among([["1","זוזי, זוזי. אני מנסה."],["1","אחת… שתיים…"]]),func():once("sword",{"c8":1}))
func once(k:String,gifts:Dictionary):
	if S.flags.get(k,0):return
	S.flags[k]=1
	gift(gifts,"מתנה עתיקה")
func ask(q:String,answers:Array):scr.ask(q,answers)
func chat(i:int):
	if Tales.talk(self,i):return
	if Trail.talk(self,i):return
	var me="npc/%d"%i
	for k in S.quests:                       # a letter brought by hand
		var q=DB.QUEST[k]
		if q[3]=="meet" and q[4]==i and int(S.quests[k])==0:
			S.quests[k]=1
			say(among(DB.MEET[k]))
			sound("sfx_perfect")
			return
	for k in DB.QUEST:
		if DB.QUEST[k][0]==i and S.quests.has(k) and int(S.quests[k])>=0 and quest_ready(k):
			finish(k)
			return
	for k in DB.QUEST:
		var q=DB.QUEST[k]
		if q[0]==i and DB.quest_open(k,S):
			say([[me,q[2]]],func():ask(q[1]+": לקחת את המשימה?",[["בטח!",func():take(k)],["אחר כך",func():serve(i)]]))
			return
	serve(i)
func serve(i:int):
	var n=DB.NPC[i]
	if n[1]=="":
		var open_q=""
		for k in S.quests:if DB.QUEST[k][0]==i and int(S.quests[k])>=0:open_q=DB.QUEST[k][2]
		say([["npc/%d"%i,n[2]]]+([["npc/%d"%i,"ולא לשכוח: "+open_q]] if open_q!="" else []))
	elif n[1]=="inn":ask(n[2]+" לילה טוב עולה %d מטבעות."%inn_price(),[["לישון",func():sleep(inn_price())],["לא עכשיו",Callable()]])
	elif n[1]=="words":scr.open("words")
	elif n[1]=="hall":scr.open("hall")
	else:scr.open("shop",n[1])
func inn_price()->int:return 12+6*int(S.party[int(S.lead)].lv)
func sleep(cost:int):
	if int(S.coins)<cost:
		toast("חסרים מטבעות. גם בבית יש מיטות, והן בחינם.")
		return
	S.coins-=cost
	S.sky_time=0.0
	S.lights=[]
	busy=true
	veil_text="לילה טוב…"
	veil_to=1
	sound("sfx_rest")
	await get_tree().create_timer(1.9).timeout
	heal_all()
	S.at=[world.here().x,world.here().y]
	S.rest=[S.map,S.at[0],S.at[1]]
	store()
	veil_to=0
	busy=false
	toast("בוקר טוב! כולן ערניות והמסע נשמר.","loot/b10.webp")
	await get_tree().create_timer(.5).timeout
	veil_text=""
# ------------------------------------------------------------------ errands
func take(k:String):
	S.quests[k]=0
	sound("sfx_perfect")
	toast("משימה חדשה: "+DB.QUEST[k][1],"loot/b20.webp")
func quest_have(k:String)->int:
	var q=DB.QUEST[k]
	match q[3]:
		"bring":return mini(q[5],int(S.bag.get(q[4],0)))
		"seal":return mini(q[5],int(S.seals))
		"tower":return mini(q[5],Tower.best(self))
	return mini(q[5],int(S.quests.get(k,0)))
func quest_ready(k:String)->bool:return quest_have(k)>=DB.QUEST[k][5]
func finish(k:String):
	var q=DB.QUEST[k]
	if q[3]=="bring":spend(q[4],q[5])
	S.quests[k]=-1
	S.bond=minf(1,S.bond+.25)
	if k=="cat":world.cat_home()
	for s in world.spots:if s.kind=="npc" and int(s.i)==int(q[0]) and s.has("who"):s.who.act("happy")
	var d=q[7].duplicate()
	d["b6"]=q[6]
	for i in joined():gain(S.party[i],20+q[6]/3)
	say([["npc/%d"%q[0],q[9]]],func():gift(d,"תודה על העזרה"))
func marker(i:int)->String:
	if Trail.wants(self,i):return "!"
	var best=""
	for k in DB.QUEST:
		var q=DB.QUEST[k]
		if q[3]=="meet" and q[4]==i and S.quests.has(k) and int(S.quests[k])==0:return "?"
		if q[0]!=i:continue
		if S.quests.has(k) and int(S.quests[k])>=0:
			if quest_ready(k):return "?"
			if best=="":best="…"
		elif DB.quest_open(k,S):best="!"
	return best
# ------------------------------------------------------------------ treasure and goods
func add(idn:String,n:=1):
	if idn=="b6":
		S.coins=int(S.coins)+n
		return
	if n<1:return
	if not S.bag.has(idn) and not idn in S.fresh:S.fresh.append(idn)
	S.bag[idn]=int(S.bag.get(idn,0))+n
func spend(idn:String,n:=1):
	S.bag[idn]=int(S.bag.get(idn,0))-n
	if S.bag[idn]<=0:S.bag.erase(idn)
func grant(d:Dictionary,gear:Array)->Array:
	var rows_=[]
	for k in d:
		if d[k]<1:continue
		add(k,d[k])
		rows_.append(["loot/b6.webp","מטבעות",Color("#ffe07a"),d[k]] if k=="b6" else [DB.item_icon(k),DB.ITEM[k][0],DB.item_tint(k),d[k]])
	for q in gear:
		S.gear.append([q[0],q[1],q[2],0])
		rows_.append([DB.gear_icon(q[0],q[2],q[1]),DB.gear_name(q[0],q[2],q[1]),Color(DB.RARITY[DB.tier_of(q[1])]),1])
	return rows_
func gift(d:Dictionary,title_:String,gear:=[],then:=Callable()):
	var rows_=grant(d,gear)
	if d.get("b6",0)>0:sound("sfx_coin",-4)
	show_found(title_,rows_,then)
	# Only a lone, unconditional find can interrupt the journey for a fitting.
	# Story rewards with a continuation always return to the story.
	if gear.size()==1 and not then.is_valid() and mode=="field":popup.append(S.gear.size()-1)
func inspect_found():
	if popup.size()<5 or ui.t-popup[2]<.35:return
	var at=int(popup[4])
	close_popup()
	if at<0 or at>=S.gear.size():return
	var q=S.gear[at]
	scr.open("hero")
	scr.who=int(q[0])
	scr.slot_pick=int(q[2])
	scr.found_at=at
func has_gear(i:int,set_:int,slot:int)->bool:
	if int(S.party[i].eq[slot][0])==set_:return true
	for q in S.gear:if int(q[0])==i and int(q[1])==set_ and int(q[2])==slot:return true
	return false
func chest(s):
	var lock={3:"b8",4:"b9"}.get(s.type,"")
	if lock!="" and not S.map.begins_with("lair_"):
		if int(S.bag.get(lock,0))<1:
			sound("sfx_guard",-8)
			toast("התיבה נעולה. צריך %s. בשוק ובעגלת הכורה מוכרים מפתחות."%DB.ITEM[lock][0],DB.item_icon(lock))
			return
		spend(lock)
	await world.open_chest(s)
	var t=DB.place_tier(S.map)
	match s.loot:
		"gold":gift({"b6":40+45*t+randi()%20,"b10":1 if t>1 else 0},"אוצר!")
		"potions":gift({"b0":2+t/3,"b1":1+t/3,"b5":1 if t>1 else 0},"תיבת שיקויים")
		"food":gift({"b14":1+t/4,["b16","b13","b15","b12"][t%4]:3,"b4":1},"סלסלת אוכל")
		_:
			var set_=DB.TIER[mini(9,t+1)]
			var left=[]
			for i in joined():for slot in 5:if not has_gear(i,set_,slot):left.append([i,set_,slot])
			left.sort_custom(func(a,b):return hash(str(a)+S.map+str(s.i))<hash(str(b)+S.map+str(s.i)))
			var d={"b11":1+t/3}
			if left.is_empty():gift({"b6":120+80*t,"b10":2},"אוצר!")
			else:gift(d,"ציוד חדש!",left.slice(0,1))
func take_letter(k:int,node):
	S.letters.append(k)
	sound("sfx_perfect")
	FX.play(world.top,"aid_7",node.position+Vector2(0,-60),{"size":220})
	node.queue_free()
	var words=[]
	for i in DB.WORDS.size():
		if i in S.words.map(func(v):return int(v)):continue
		var ok=true
		for c in DB.WORDS[i][0]:if c!=" " and not DB.LETTERS.find(c) in S.letters.map(func(v):return int(v)):ok=false
		if ok:
			S.words.append(i)
			words.append(DB.WORDS[i])
	toast("מצאתן את האות %s! (%d מתוך 27)"%[DB.LETTERS[k],S.letters.size()],"letter/%d.webp"%k)
	for w in words:toast("המילה „%s” הושלמה: %s"%[w[0],w[3]],"loot/c20.webp")
	fill_caps()
# ------------------------------------------------------------------ sisters
func looks(i:int)->Array:return S.party[i].eq.map(func(e):return int(e[0]))
func stats(i:int,trial:Dictionary={})->Dictionary:
	var h=S.party[i]
	var b=DB.BASE[i]
	var o={}
	for k in b:o[k]=b[k][0]+b[k][1]*(int(h.lv)-1)
	for k in ["healing","mpregen","hpregen","coins","walk","block","bond","luck","dodge","allup"]:o[k]=0.0
	var sets={}
	for s in 6:
		var e=[trial.set,trial.get("up",0)] if trial.get("slot",-1)==s else h.eq[s]
		if int(e[0])<0:continue
		sets[int(e[0])]=sets.get(int(e[0]),0)+1
		var d=DB.gear_stats(s,int(e[0]),int(e[1]))
		for k in d:o[k]+=d[k]
	for a in DB.ACC:
		if h.acc[a]!="":
			var d=DB.ITEM[h.acc[a]][4]
			for k in d:if o.has(k):o[k]+=d[k]
			if d.has("twin") and paired(i,d.twin):for k in d.both:o[k]+=d.both[k]
	o["gem"]=DB.ITEM[h.acc.gem][4] if h.acc.gem!="" else {}
	for w in S.words:
		var q=DB.WORDS[int(w)]
		o[q[1]]+=q[2]
	o["set"]=0
	for s in sets:
		if sets[s]>=6:
			o.set=2
			for k in DB.SET_PERK[s]:o[k]+=DB.SET_PERK[s][k]
		elif sets[s]>=4:o.set=maxi(o.set,1)
	var m=1.0+o.allup+[0.0,.05,.1][o.set]+(.05 if S.flags.get("bless",0)>0 else 0.0)
	for k in ["hp","mp","atk","def"]:o[k]*=m
	People.share(self,o)
	for k in ["hp","mp","atk","def"]:o[k]=roundf(o[k])
	return o
## Whether somebody else in the party wears the other half.
func paired(i:int,other:String)->bool:
	var list=team()
	return i in list and list.any(func(j):return j!=i and S.party[j].acc[DB.ITEM[other][2]]==other)
func heal_all():
	for i in DB.HEROES:
		var s=stats(i)
		S.party[i].hp=int(s.hp)
		S.party[i].mp=int(s.mp)
func fill_caps():
	for i in DB.HEROES:
		var s=stats(i)
		S.party[i].hp=clampi(int(S.party[i].hp),0,int(s.hp))
		S.party[i].mp=clampi(int(S.party[i].mp),0,int(s.mp))
func gain(h:Dictionary,xp:int)->int:
	h.xp=int(h.xp)+xp
	var up=0
	while int(h.lv)<DB.MAX_LV and int(h.xp)>=DB.xp_need(int(h.lv)):
		h.xp-=DB.xp_need(int(h.lv))
		h.lv=int(h.lv)+1
		h.pts=int(h.pts)+1
		up+=1
	if up:
		var i=0
		while not is_same(S.party[i],h):i+=1
		var s=stats(i)
		h.hp=int(s.hp)
		h.mp=int(s.mp)
	return up
func walk_bonus()->float:
	for i in team():if S.party[i].acc.charm=="a14":return 1.15
	return 1.0
func sum(k:String)->float:
	var o=0.0
	for i in team():o+=stats(i)[k]
	return o
func rank(i:int,k:int)->int:return int(S.party[i].sk.get(str(k),0))
## How many times this power was used, or practiced by watching.
func drilled(i:int,k:int)->int:return int(S.party[i].get("use",{}).get(str(k),0))
## The power before this one in its branch, or -1.
func before(i:int,k:int)->int:
	for b in DB.BRANCH[i]:
		var at=b[1].find(k)
		if at>0:return b[1][at-1]
	return -1
## A power stays hidden until the one before it is known and has been practiced.
func shown(i:int,k:int)->bool:
	if rank(i,k)>0:return true
	if k==DB.CROWN:return DB.BRANCH[i].any(func(b):return rank(i,b[1][3])>0)
	var p=before(i,k)
	return p<0 or rank(i,p)>0 and drilled(i,p)>=DB.REVEAL
## One more use. The fourth uncovers what comes next in the branch.
func practice(i:int,k:int,n:=1):
	var h=S.party[i]
	if not h.has("use"):h["use"]={}
	var was=drilled(i,k)
	if was>=99:return
	h.use[str(k)]=mini(99,was+n)
	if was<DB.REVEAL and was+n>=DB.REVEAL:
		for b in DB.BRANCH[i]:
			var at=b[1].find(k)
			if at<0 or at>2 or rank(i,b[1][at+1])>0:continue
			deed("reveal")
			toast("%s: כוח נסתר התגלה!"%DB.SIS[i],"skill/%d_%d.webp"%[i,b[1][at+1]])
## Everything practiced to the end: for the training grounds in tests/.
func seasoned(i:int):for k in DB.CROWN+1:S.party[i].use[str(k)]=99
## Those who rested watched the others, and tried it themselves behind a tree.
func rehearse(i:int):
	var known=S.party[i].sk.keys()
	known.sort_custom(func(a,b):return drilled(i,int(a))<drilled(i,int(b)))
	if known.size()>0:practice(i,int(known[0]))
## Why a power cannot be learned yet ("" when it can).
func learn_block(i:int,k:int)->String:
	var h=S.party[i]
	var now=rank(i,k)
	if k==DB.CROWN and now<DB.MAX_RANK:
		if not DB.BRANCH[i].any(func(b):return rank(i,b[1][3])>0):return "קודם צריך לסיים ענף שלם"
		if int(h.lv)<DB.CROWN_LV:return "נפתח בדרגה %d"%DB.CROWN_LV
	if now>=DB.MAX_RANK:return "הכוח בדרגה הגבוהה ביותר"
	if now>0 and drilled(i,k)<DB.PRACTICE[now+1]:return "עוד קצת תרגול: %d מתוך %d"%[drilled(i,k),DB.PRACTICE[now+1]]
	for b in DB.BRANCH[i]:
		var at=b[1].find(k)
		if at<0:continue
		if at>0 and rank(i,b[1][at-1])==0:return "קודם צריך ללמוד: "+DB.SKILL[i][b[1][at-1]][0]
		if at>0 and now==0 and drilled(i,b[1][at-1])<DB.REVEAL:return "מתגלה אחרי תרגול של %s: %d מתוך %d"%[DB.SKILL[i][b[1][at-1]][0],drilled(i,b[1][at-1]),DB.REVEAL]
		if int(h.lv)<DB.NEED_LV[at]:return "נפתח בדרגה %d"%DB.NEED_LV[at]
	if int(h.pts)<1:return "אין נקודות כוח פנויות"
	return ""
func learn(i:int,k:int):
	if learn_block(i,k)!="":return
	S.party[i].pts-=1
	S.party[i].sk[str(k)]=rank(i,k)+1
	if k==DB.CROWN:deed("crown")
	sound("sfx_magic")
	toast("%s %s: %s, דרגה %d"%[DB.SIS[i],DB.word(i,"למדה","למד"),DB.SKILL[i][k][0],rank(i,k)],"skill/%d_%d.webp"%[i,k])
## What a power of the highest rank specialises in: "pow", "sav", "ech" or "".
func mastery(i:int,k:int)->String:return str(S.party[i].get("mas",{}).get(str(k),""))
func mana(i:int,k:int)->int:return ceili(DB.SKILL[i][k][3]*(.6 if mastery(i,k)=="sav" else 1.0))
func mastery_price(i:int,k:int)->int:return 2 if mastery(i,k)=="" else 1
func master(i:int,k:int,way:String)->bool:
	if rank(i,k)<DB.MAX_RANK or mastery(i,k)==way or not DB.MASTERY.has(way) or int(S.party[i].pts)<mastery_price(i,k):return false
	S.party[i].pts=int(S.party[i].pts)-mastery_price(i,k)
	if not S.party[i].has("mas"):S.party[i]["mas"]={}
	S.party[i].mas[str(k)]=way
	deed("master")
	sound("sfx_magic")
	toast("%s: %s"%[DB.SKILL[i][k][0],DB.MASTERY[way][0]],"skill/%d_%d.webp"%[i,k])
	return true
## Things done along the way that an errand may be counting.
func deed(what:String,n:=1):
	for q in S.quests:
		if int(S.quests[q])>=0 and DB.QUEST[q][3]==what:S.quests[q]=mini(DB.QUEST[q][5],int(S.quests[q])+n)
func can_pay(cost:Dictionary)->bool:
	return int(S.coins)>=cost.coins and int(S.bag.get("b11",0))>=cost.ore and int(S.bag.get("b25",0))>=cost.iron and int(S.bag.get("b28",0))>=cost.feathers
## Revalidate on the button press, including the quoted level. Two quick presses
## before the next redraw cannot charge twice for the same improvement.
func upgrade(i:int,slot:int,set_id:int,level:int)->bool:
	if i<0 or i>=S.party.size() or slot<0 or slot>=6 or level<0 or level>=DB.MAX_UP:return false
	var e=S.party[i].eq[slot]
	if set_id<0 or int(e[0])!=set_id or int(e[1])!=level:return false
	var cost=DB.upgrade_cost(set_id,level)
	if not can_pay(cost):return false
	S.coins-=cost.coins
	spend("b11",cost.ore)
	spend("b25",cost.iron)
	if cost.feathers:spend("b28",cost.feathers)
	e[1]=level+1
	if slot==5 and mode=="field" and int(S.lead)==i:world.lead().polish=level+1
	sound("sfx_forge")
	return true
func wear(i:int,gear_at:int):
	if gear_at<0 or gear_at>=S.gear.size() or int(S.gear[gear_at][0])!=i:return
	var q=S.gear[gear_at]
	var slot=int(q[2])
	var old=S.party[i].eq[slot]
	S.party[i].eq[slot]=[int(q[1]),int(q[3])]
	if int(old[0])<0:S.gear.remove_at(gear_at)
	else:S.gear[gear_at]=[i,int(old[0]),slot,int(old[1])]
	fill_caps()
	sound("sfx_equip")
	if mode=="field":world.refresh()
func wear_acc(i:int,idn:String):
	if not DB.fits(idn,i):
		toast("האבן הזאת שייכת ל%s."%DB.SIS[int(DB.ITEM[idn][4].who)],DB.item_icon(idn))
		return
	var k=DB.ITEM[idn][2]
	var old=S.party[i].acc[k]
	spend(idn)
	S.party[i].acc[k]=idn
	if old!="":add(old)
	fill_caps()
	sound("sfx_equip")
	var t=DB.ITEM[idn][4].get("twin","")
	if t!="" and paired(i,t):
		deed("twin")
		toast("שני החצאים נפגשו: %s ו%s"%[DB.ITEM[idn][0],DB.ITEM[t][0]],DB.item_icon(t))
func unwear_acc(i:int,k:String):
	if S.party[i].acc[k]=="":return
	add(S.party[i].acc[k])
	S.party[i].acc[k]=""
	fill_caps()
	sound("sfx_equip")
## Using something outside a fight. Returns false when it would be wasted.
func use_item(idn:String,i:int)->bool:
	var e=DB.ITEM[idn][4]
	if e.has("point"):
		for j in joined():S.party[j].pts=int(S.party[j].pts)+1
		spend(idn)
		sound("sfx_magic")
		toast("כל אחות קיבלה נקודת כוח!",DB.item_icon(idn))
		return true
	if e.has("train"):
		for j in joined():for k in S.party[j].sk.keys():practice(j,int(k),int(e.train))
		spend(idn)
		sound("sfx_magic")
		toast("דודידו תרגל עם כולם. הוא צרוד.",DB.item_icon(idn))
		return true
	if e.has("pals"):
		if team().size()<2:
			toast("לפיקניק צריך לפחות שניים.",DB.item_icon(idn))
			return false
		spend(idn)
		sound("sfx_heal")
		toast("היה פיקניק. כולם שבעים, וקרובים יותר.",DB.item_icon(idn))
		Together.grow(self,team(),int(e.pals))
		return true
	if e.has("home"):
		if S.map=="village":
			toast("אתן כבר בכפר.")
			return false
		spend(idn)
		scr.close()
		travel("village","")
		return true
	if e.has("reveal"):
		spend(idn)
		world.reveal=1
		scr.open("map")
		toast("כל התיבות באזור מסומנות במפה הקטנה.",DB.item_icon(idn))
		return true
	var done=false
	for j in (joined() if e.has("party") else [i]):
		var h=S.party[j]
		var s=stats(j)
		if int(h.hp)<=0:
			if e.has("revive"):
				h.hp=int(s.hp*e.revive)
				done=true
			elif e.has("party"):pass
			continue
		if e.has("heal") and int(h.hp)<int(s.hp):
			h.hp=mini(int(s.hp),int(h.hp+maxf(e.get("flat",0),s.hp*e.heal)))
			done=true
		if e.has("mana") and int(h.mp)<int(s.mp):
			h.mp=mini(int(s.mp),int(h.mp+maxf(e.get("flat",0),s.mp*e.mana)))
			done=true
	if done:
		spend(idn)
		sound("sfx_heal")
	else:toast("זה לא יעזור עכשיו.")
	return done
# ------------------------------------------------------------------ fights
func encounter(f,first:int):
	if busy or Tales.meets(self,f):return
	var kinds=[f.id]
	var t=DB.place_tier(S.map)
	var near_=DB.REGION[t]
	var crowd=team().size()
	var pool=[]
	for q in world.m.foes:if int(q[0])!=f.id:pool.append(int(q[0]))
	var n=pack_size(t,crowd,int(f.get_meta("count")))
	for i in mini(n,4)-1:kinds.append(f.id if randf()<.6 or pool.is_empty() else pool.pick_random())
	var spec={"foes":kinds,"tier":t+(.35 if S.map.begins_with("lair_") else 0.0),"first":first,"arena":DB.arena(S.map),"from":f,"near":near_}
	if kinds.max()>57:spec.tier=9.6+randf()*.6            # what is sewn together does not belong to the region it is found in
	if difficulty()>0 and int(S.seals)>0 and crowd>1 and not f.has_meta("trail") and randf()<[0.0,.17,.24,.32][difficulty()]:spec["captain"]=randi()%4
	begin(spec)
func begin(spec:Dictionary):
	release_stick()
	world.halt()
	busy=true
	if S.map.begins_with("lair_") or S.map in ["mines"]:spec.arena=S.map
	spec.arena=DB.arena(spec.arena)
	if not Shelf.stage(spec.arena,Scenery.VIEWS).is_empty():
		await gate(spec.arena,Shelf.stage.bind(Scenery.VIEWS))
		veil_to=0
	var pic=Scenery.backdrop(spec.arena)
	sound("sfx_battle")
	world.shake=0 if conf.reduce else 5
	scr.flash=0 if conf.reduce else .46
	music("boss2" if spec.has("boss") or spec.has("elite") else fight_tune())
	await get_tree().create_timer(.28).timeout
	veil_to=1
	await get_tree().create_timer(.42).timeout
	mode="fight"
	fight.visible=true
	world.visible=false
	sky.visible=false
	fight.begin(spec,pic)
	await steady()
	veil_to=0
	busy=false
func fight_over(win:bool,spec:Dictionary,fled:=false):
	busy=true
	veil_to=1
	await get_tree().create_timer(.45).timeout
	if not win and not fled and S.rest is Array:await gate(str(S.rest[0]))
	fight.clear()
	fight.visible=false
	world.visible=true
	sky.visible=true
	mode="field"
	for h in S.party:h.hp=maxi(int(h.hp),1)
	music("boss" if S.map.begins_with("lair_") else world.m.tune)
	if win:
		S.fights=int(S.fights)+1
		if spec.has("from") and is_instance_valid(spec.from):world.calm(spec.from)
	elif not fled:
		heal_all()
		var back=S.rest if S.rest is Array else ["village",1700,1480]
		S.map=str(back[0])
		S.at=[float(back[1]),float(back[2])]
		world.open(S.map,"",Vector2(S.at[0],S.at[1]))
		sky.set_biome(world.m.biome)
		air(world.m.biome)
		music(world.m.tune)
		banner=[world.m.name,3.2]
		world.lead().act("rise",.8)
	veil_to=0
	busy=false
	S.at=[world.here().x,world.here().y] if win else S.at
	if win and spec.has("tower"):
		store()
		Tower.won(self,spec.tower)
		return
	if win and spec.has("boss") and not spec.has("tale"):
		boss_calmed(spec.boss)
		return
	if win and spec.has("tale"):
		store()
		Tales.won(self,spec.tale)
		return
	if win and spec.has("elite"):
		Trail.leader_calmed(self,spec.elite)
		return
	store()
	if not win and not fled:say([["dudido","ששש. זה היה רק חלום רע. גררתי אותך עד לכאן, ואת כבדה מהמראה שלך."],["2","ננסה שוב. לאט."]] if joined().size()==1 else [["lily","ששש. זה היה רק חלום רע. החזרתי אתכן למקום בטוח לנוח."],["1","הפעם אני הולכת ראשונה."]])
func boss_meet(b):
	if locked():return
	world.path=[]
	for d in world.dolls:d.dir=4
	var t=DB.place_tier(S.map)
	var lines=DB.STORY["pre%d"%b.id].duplicate()
	if difficulty()>0:for k in DB.BOSS_TRAIT[b.id]:lines.append(["lily","%s. %s"%DB.TRAIT[k]])
	if t>=2:
		lines.append(["lily","הנשק מהחותם יגיע ל%s. הנפח יוכל להכין את האחרים."%DB.SIS[int(S.lead)]])
		if difficulty()>0:
			var weakness=DB.EL_NAME[DB.BOSS[b.id][1]]+(" בתזמון טוב" if difficulty()>=2 and t>=4 else "")
			lines.append(["1","כשהשומר טוען מתקפה, נשתמש בכוח %s או נפגע פעמיים בתזמון מושלם. אם לא נספיק, אחת מאיתנו תוכל להגן על כולן."%weakness])
			if difficulty()>=2 and t>=6:
				lines.append(["2","מהטעינה השנייה ואילך כוח ההתקפה שלו עולה ב־15% בכל טעינה, עד 45%. נשמור את כוח האחיות לרגע הנכון."])
	say(lines,func():begin({"foes":[b.id],"boss":b.id,"tier":t+.25,"first":0,"arena":S.map}))
func keeper_weapons(t:int)->Array:
	var gear=[]
	var set_=DB.TIER[t+1]
	for i in joined():
		if t>=2 and i!=int(S.lead):continue
		if not has_gear(i,set_,5):gear.append([i,set_,5])
	return gear
# A feather is guaranteed within four wins against griffins or ember dragons.
# Natural drops reset the counter, which persists through saves and travel.
func track_feather(foes:Array,loot:Dictionary):
	if not (4 in foes or 6 in foes):return
	var misses=int(S.flags.get("feather_misses",0))+1
	if misses>=4 and not loot.has("b28"):loot["b28"]=1
	S.flags["feather_misses"]=0 if loot.has("b28") else misses
func boss_calmed(b:int):
	if world.flag("boss"):return
	world.set_flag("boss")
	S.seals=int(S.seals)+1
	for i in joined():S.party[i].pts=int(S.party[i].pts)+1
	var t=DB.place_tier(S.map)
	# Save the unlock and the items together, even when the dialogue is interrupted.
	var rows=grant({"b6":150+90*t,"b5":1},keeper_weapons(t))
	store()
	world.open(S.map,"",Vector2(S.at[0],S.at[1]))
	sound("victory")
	say(DB.STORY["post%d"%b].duplicate()+(preload("res://src/realm/tales_book.gd").FAREWELL.filter(func(q):return People.met(self,int(q[0]))) if b==8 else []),func():show_found("חותם כוכב %d מתוך 9"%int(S.seals),rows,func():
		if b==8:travel("bedroom","")))
func note_foe(k:int):
	S.kind[str(k)]=int(S.kind.get(str(k),0))+1
	for q in S.quests:
		if int(S.quests[q])>=0 and DB.QUEST[q][3]=="foe" and DB.QUEST[q][4]==k:
			S.quests[q]=mini(DB.QUEST[q][5],int(S.quests[q])+1)
# ------------------------------------------------------------------ memory
func store(destination:="")->bool:
	if mode!="field":return false
	if world.id==S.map and not world.dolls.is_empty():
		S.at=[world.here().x,world.here().y]
	var before=S.saved
	S.saved=Time.get_unix_time_from_system()
	checkpoint=0.0
	if not Journey.write(save_path if destination=="" else destination,S):
		S.saved=before
		if not save_failed:toast("השמירה נכשלה. בדקו את המקום הפנוי במכשיר.")
		save_failed=true
		return false
	save_failed=false
	if OS.has_feature("web"):JavaScriptBridge.force_fs_sync()
	return true
func restore()->bool:
	var d=Journey.read(save_path)
	if d.is_empty():
		d=Journey.read(save_path+".previous")
		if d.is_empty():return false
		toast("השמירה האחרונה נפגמה. המסע שוחזר מהגיבוי הקודם.")
	for k in d:S[k]=d[k]
	for k in ["coins","seals","lead","fights"]:S[k]=int(S[k])
	S.joined=joined()
	S.team=team()
	for i in S.calm.keys():if S.calm[i]<S.time:S.calm.erase(i)
	return true
func load_conf():
	var c=ConfigFile.new()
	if c.load("user://hermanas-v3.cfg")==OK:for k in conf:conf[k]=c.get_value("a",k,conf[k])
	else:conf.lang=first_language()
	L.choose(conf.lang)
	conf.slot=clampi(int(conf.slot),0,2)
	if save_path.begins_with("user://hermanas-v3"):save_path=slot_path(int(conf.slot))
	if conf.full and not OS.has_feature("web") and DisplayServer.get_name()!="headless":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
func store_conf():
	if not save_path.begins_with("user://hermanas-v3"):return
	var c=ConfigFile.new()
	for k in conf:c.set_value("a",k,conf[k])
	c.save("user://hermanas-v3.cfg")
	if OS.has_feature("web"):JavaScriptBridge.force_fs_sync()
## birds in the meadows, the sea on the coast, wind on the peaks, crickets at night, fire, caves
func air(biome:String):
	var n={"meadow":"birds","jungle":"birds","beach":"sea","desert":"wind","snow":"wind","night":"night","ember":"fire","cave":"cave","temple":"cave","room":""}.get(biome,"cave" if biome.ends_with("lair") else "")
	if n==air_name:return
	air_name=n
	if air_player:
		var old=air_player
		create_tween().tween_property(old,"volume_db",-60.0,1.2).finished.connect(old.queue_free)
		air_player=null
	if n=="":return
	var s=load("res://music/amb_%s.wav"%n)
	if not s is AudioStreamWAV:return
	s.loop_mode=AudioStreamWAV.LOOP_FORWARD
	s.loop_end=int(s.get_length()*s.mix_rate)
	air_player=AudioStreamPlayer.new()
	air_player.stream=s
	air_player.volume_db=-50
	add_child(air_player)
	air_player.play()
## The tunes were written for a small group of real instruments: tools/music. They come in slowly, and a tune of a
## place goes on after a fight from where it stopped, so nobody hears the same first bars again and again.
var tune_age=0.0
var tune_rise=1.0
var left_at={}
func music(n:String):
	if tune==n:return
	var path=SOFT+n+".ogg"
	if not ResourceLoader.exists(path):return
	if tune_player:
		if tune not in ["victory","theme"]:left_at[tune]=tune_player.get_playback_position()
		old_tunes.append(tune_player)
	tune=n
	var stream=load(path)
	stream.loop=n!="victory"
	tune_age=0.0
	tune_rise=4.5 if n=="theme" else .15 if n=="victory" else .9 if n in ["battle","battle2","boss2"] else 2.2
	tune_player=AudioStreamPlayer.new()
	tune_player.stream=stream
	tune_player.volume_linear=0
	add_child(tune_player)
	var from=float(left_at.get(n,0.0)) if n not in ["battle","battle2","boss2"] else 0.0
	tune_player.play(from if from<stream.get_length()-8 else 0.0)
## Two tunes take turns in the ordinary fights.
func fight_tune()->String:
	return "battle2" if int(S.fights)%2==1 and ResourceLoader.exists(SOFT+"battle2.ogg") else "battle"
## A browser keeps a page silent until it is touched. The tune waits for that moment instead of coming in halfway.
var ears=null
var asked_ears=false
func heard()->bool:
	if not asked_ears:
		asked_ears=true
		ears=transfer.bridge()
	return ears==null or ears.sounding==null or bool(ears.sounding)

func sound(n:String,db:=0.0):
	# A button and the menu it opens can both request a click. Coalesce
	# them and leave some space between rapid dialog / multi-hit cues.
	cue_count+=1
	var menu=n in MENU_CUES
	var volume=float(conf.sound)*(float(conf.clicks) if menu else 1.0)
	if volume<=.001:return
	var key="paper" if n in ["sfx_page","sfx_open"] else n
	var delay=.095 if menu else .063 if n in ["sfx_hit","sfx_magic","sfx_coin","sfx_slash"] else .034
	if mix_time-last_cue.get(key,-1.0)<delay:return
	if not players.has(n):
		var path=SOFT+n+".wav"
		if not ResourceLoader.exists(path):path="res://music/%s.wav"%n
		if not ResourceLoader.exists(path):return
		var p=AudioStreamPlayer.new()
		p.stream=load(path)
		p.max_polyphony=1 if menu else 2
		add_child(p)
		players[n]=p
	var player=players[n]
	last_cue[key]=mix_time
	player.volume_db=linear_to_db(volume)-4+db
	player.pitch_scale=dynamics.randf_range(.955,1.045) if n in ["sfx_step","sfx_open","sfx_hit","sfx_slash","sfx_page"] else 1.0
	player.play()
