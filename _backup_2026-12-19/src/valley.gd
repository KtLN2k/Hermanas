extends Node2D
## Springvale. All map coordinates refer to feet, independent of sprite height.
const SISTER = preload("res://scenes/Sister.tscn")
const Overlay = preload("res://src/overlay.gd")
const SCREEN := Vector2(1440,810)
const SIZE := Vector2(4200,3150)
const CELL := 21
const SAVE := "user://valley-v1.json"
const NAMES := ["אביגיל","ארבל","אביה"]
const HINTS := [
 "עלמה מחכה משמאל למזרקה. התקרבי ולחצי על פעולה.",
 "בחרי באביגיל וחפשי את דודידו ליד הספרייה שמצפון לכיכר.",
 "בחרי בארבל. רוצי אחרי שלושת הפרחים לאורך השביל והגשר הדרומי.",
 "בחרי באביה. עלי במדרגות שמדרום לגבעה והקשיבי לארנבת.",
 "חזרי לכיכר הכוכב והניחי את הפרחים במזרקה.",
 "הצלחתן! אפשר להמשיך לטייל ולמצוא שש תיבות סודיות."
]
const BLOOMS := ["blue","yellow","pink"]
const TRAIL := [Vector2(2016,2270),Vector2(2620,2310),Vector2(3171,2328)]
var assets := {}
const Catalog = preload("res://src/catalog.gd")
var fixed_shapes: Array = []
var nav := AStarGrid2D.new()
var targets := {}
var scenery := []
var sisters := []
var active := 0
var stage := 0
var trail := 0
var collected := []
var path := PackedVector2Array()
var destination := ""
var clock := 0.0
var zoom_factor := 1.0
var drag := Vector2.ZERO
var finger := -1
var overlay
var page := ""
var note := ""
var note_until := 0.0
var speaker := ""
var line := ""
var sound_on := true
var sequence := []
var pulse_start := 0.0
var last_pulse := -1
var answer := 0
var test_mode := false
var test_vector := Vector2.ZERO
var changed := false
var step_tick := 0
var song_tick := 0
var sounds := []
var voices := []
var voice_id := 0
var play_music := true



func _ready():
	if not test_mode and DisplayServer.get_name()!="headless":get_tree().auto_accept_quit=false
	test_mode = "--verify" in OS.get_cmdline_user_args() or "--capture" in OS.get_cmdline_user_args()
	var manifest = Catalog.ART
	for id in manifest:
		assets[id] = load("res://art/" + manifest[id])
	set_up_world()
	set_up_nav()
	for i in 3:
		var s = SISTER.instantiate()
		$Garden/Scenery.add_child(s)
		s.initialize(i, assets)
		sisters.append(s)
		var shadow = place_sprite(s, "shade", Vector2(0,1), Vector2(83,23))
		shadow.show_behind_parent = true
		s.move_child(shadow,0)
	fresh()
	if not test_mode:
		restore()
	setup_sound()
	overlay = Overlay.new()
	$Interface.add_child(overlay)
	overlay.attach(self)
	$Follow.position = focus()
	$Follow.zoom = Vector2.ONE * zoom_factor
	$Follow.reset_smoothing()
	sync_collectibles()
	sync_ui()
	if not test_mode and stage == 0:
		notify("תנועה בחצים או בלחיצה על השביל   •   לחצי על המשימה לרמז",6.0)
	queue_redraw()

func fresh():
	stage = 0
	trail = 0
	active = 0
	collected.clear()
	for i in 3:
		sisters[i].position = [Vector2(1305,1740),Vector2(1150,1788),Vector2(1455,1788)][i]
		sisters[i].heading = 0
	page = ""
	stop_walk()
	if overlay != null:
		$Follow.position = focus()
		sync_collectibles()
		persist()

func place_sprite(parent,id:String,at:Vector2,dims:Vector2):
	var sp := Sprite2D.new()
	parent.add_child(sp)
	sp.texture = assets[id]
	sp.set_meta("art",id)
	sp.position = at
	sp.scale = dims / sp.texture.get_size()
	return sp

func set_up_world():
	fixed_shapes = Catalog.WALLS.duplicate(true)
	for base in $Garden/Scenery.get_children():
		var sp = base.get_node_or_null("Art")
		if sp==null:continue
		var key = base.get_meta("key","")
		var id = base.get_meta("art","")
		var height = sp.texture.get_height()*sp.scale.y
		var ref = {"base":base,"sprite":sp,"h":height,"id":id,"key":key,"seed":base.position.x*.031}
		scenery.append(ref)
		if key!="":targets[key]=ref
		if id=="spring":targets["spring"]=ref
		if base.has_meta("foot"):
			var foot = base.get_meta("foot")
			fixed_shapes.append([base.position.x-foot.x*.5,base.position.y-foot.y,foot.x,foot.y])

func set_up_nav():
	nav.region = Rect2i(0,0,200,150)
	nav.cell_size = Vector2(CELL,CELL)
	nav.offset = Vector2(CELL,CELL)*.5
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	var body := StaticBody2D.new()
	$Obstacles.add_child(body)
	for r in fixed_shapes:
		var block = Rect2(r[0],r[1],r[2],r[3])
		var shape = CollisionShape2D.new()
		var rect = RectangleShape2D.new()
		shape.shape = rect
		rect.size = block.size
		shape.position = block.get_center()
		body.add_child(shape)
		var fat = block.grow(24)
		for x in range(maxi(0,int(fat.position.x/CELL)),mini(200,int(fat.end.x/CELL)+1)):
			for y in range(maxi(0,int(fat.position.y/CELL)),mini(150,int(fat.end.y/CELL)+1)):
				if fat.has_point(nav.get_point_position(Vector2i(x,y))):
					nav.set_point_solid(Vector2i(x,y))

func cell(pos:Vector2) -> Vector2i:
	var start = Vector2i((pos/CELL).floor()).clamp(Vector2i.ZERO,Vector2i(199,149))
	if not nav.is_point_solid(start):return start
	var best = start
	var distance = INF
	for x in range(maxi(0,start.x-16),mini(200,start.x+17)):
		for y in range(maxi(0,start.y-16),mini(150,start.y+17)):
			var a = Vector2i(x,y)
			if nav.is_point_solid(a):continue
			var d = nav.get_point_position(a).distance_squared_to(pos)
			if d < distance:
				best = a
				distance = d
	return best

func go(pos:Vector2,tag:=""):
	var origin = cell(hero().position)
	path = nav.get_point_path(origin,cell(pos))
	destination = tag
	if path.is_empty():
		notify("נסי לבחור מקום פנוי ליד השביל")
		destination = ""

func stop_walk():
	path.clear()
	destination = ""
	finger = -1
	drag = Vector2.ZERO

func hero():
	return sisters[active]

func focus() -> Vector2:
	var border = SCREEN/(2*zoom_factor)
	return (hero().position+Vector2(0,-88)).clamp(border,SIZE-border)

func choose(i:int):
	if page!="":return
	stop_walk()
	active = i
	play(i+2)
	changed = true

func current() -> String:
	return ["host","dudu","yellow","bun","spring","spring"][stage]

func objective_point(tag:String) -> Vector2:
	var p:Vector2 = targets[tag].base.position
	if tag=="spring":return p+Vector2(0,75)
	if tag=="host":return p+Vector2(75,35)
	if tag=="bun":return p+Vector2(0,60)
	if tag=="dudu":return p+Vector2(0,70)
	if tag=="yellow":return TRAIL[trail]
	return p + Vector2(0,40)

func required() -> int:
	return stage-1 if stage>0 and stage<4 else -1

func guide():
	page = ""
	if required()>=0 and required()!=active:
		notify("החליפי ל"+NAMES[required()]+" כדי להשלים את המשימה",3)
		return
	if stage<5:go(objective_point(current()),current())
	else:notify(HINTS[5])

func sync_collectibles():
	targets.yellow.base.position = TRAIL[trail]
	for id in targets:
		var node = targets[id].base
		node.visible = not id in collected
		if id in BLOOMS:node.visible = stage==BLOOMS.find(id)+1
		if id == "lily":node.visible = stage>=4
		if id == "dudu":node.visible = stage>0
		if id == "bun":node.visible = true

func notify(s:String,seconds:=2.7):
	note=s
	note_until=clock+seconds

func dialog(icon:String,text:String):
	stop_walk()
	speaker=icon
	line=text
	page="dialog"
	play(4)

func advance():
	stage+=1
	trail=0
	sync_collectibles()
	persist()
	play(7)

func nearby() -> String:
	var p:Vector2=hero().position
	if stage<5 and p.distance_to(targets[current()].base.position)<143:return current()
	for tag in targets:
		if tag.begins_with("box") and not tag in collected and p.distance_to(targets[tag].base.position)<117:return tag
	return ""

func use(tag:=""):
	if tag=="":tag=nearby()
	if tag=="":
		if stage==5:notify(HINTS[5])
		else:notify(HINTS[stage])
		return
	if hero().position.distance_to(targets[tag].base.position)>157:
		go(objective_point(tag),tag)
		return
	if tag.begins_with("box"):
		if not tag in collected:
			collected.append(tag)
			sync_collectibles()
			notify("מצאת לב פריחה!   "+str(collected.size())+"/6")
			play(6)
			persist()
		return
	if tag!=current() or stage==5:return
	if required()>=0 and required()!=active:
		notify("כאן צריך את "+NAMES[required()]+". בחרי אותה למעלה.")
		return
	match stage:
		0:
			advance()
			dialog("alma","בכל אביב המעיין פורח בשלושה צבעים. השנה הוא שתק. אביגיל, דודידו מצא רמז ליד הספרייה. תוכלי לעזור לו?")
		1:
			begin_song([0,1,2])
		2:
			if trail<2:
				trail+=1
				play(trail+2)
				sync_collectibles()
				persist()
				notify("אספת אבקת שמש   "+str(trail)+"/3",1.45)
			else:
				advance()
				dialog("yellow","הריצה של ארבל העירה את פרח השמש. עכשיו אביה צריכה למצוא את הארנבת בגבעה שמעבר לנחל.")
		3:
			begin_song([2,0,1,2])
		4:
			advance()
			dialog("star","כל אחת הביאה צבע אחר, וביחד החזרתן את האביב לעמק! נשארו בכפר תיבות עם לבבות פריחה. כמה תצליחו למצוא?")

func begin_song(notes:Array):
	stop_walk()
	sequence=notes
	pulse_start=clock+0.8
	last_pulse=-1
	answer=0
	page="song"

func song_slot()->int:
	return floori((clock-pulse_start)/.84)

func strike(i:int):
	if song_slot()<sequence.size():return
	if sequence[answer]!=i:
		begin_song(sequence.duplicate())
		play(0)
		return
	play(2+2*i)
	answer+=1
	if answer==sequence.size():
		if stage==1:
			advance()
			dialog("blue","אביגיל חיברה את שלושת הצלילים בחוט אחד. ארבל, רוצי בשביל שיוצא מהכיכר ימינה ולמטה. עקבי אחרי פרחי השמש!")
		else:
			advance()
			dialog("bun","אביה, איך ידעת שזה השיר שלי? הפרח הוורוד שלכן. קחו את שלושת הפרחים למזרקה בכיכר.")

func persist():
	if test_mode:return
	var coords=[]
	for s in sisters:coords.append([s.position.x,s.position.y])
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"pos":coords,"active":active,"stage":stage,"trail":trail,"items":collected,"sound":sound_on}))
	changed=false

func restore():
	if not FileAccess.file_exists(SAVE):return
	var obj=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not obj is Dictionary or obj.get("pos",[]).size()!=3:return
	active=clampi(int(obj.active),0,2)
	stage=clampi(int(obj.stage),0,5)
	trail=clampi(int(obj.trail),0,2)
	collected=obj.items
	sound_on=obj.get("sound",true)
	for i in 3:sisters[i].position=Vector2(obj.pos[i][0],obj.pos[i][1])

func setup_sound():
	if test_mode or AudioServer.get_driver_name() == "Dummy":return
	for i in 8:
		var data=PackedByteArray()
		var hz=261.626*pow(2.0,[0,2,4,5,7,9,11,12][i]/12.0)
		for n in 15500:
			var t=n/22050.0
			var val=sin(TAU*hz*t)+.22*sin(2*TAU*hz*t)+.06*sin(3*TAU*hz*t)
			data.append(int(91*val*minf(1,t*58)*exp(-8*t))&255)
		var stream=AudioStreamWAV.new()
		stream.mix_rate=22050
		stream.format=AudioStreamWAV.FORMAT_8_BITS
		stream.data=data
		sounds.append(stream)
	for i in 6:
		var player=AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)

func play(i:int,volume:=-7.0,pitch:=1.0):
	if voices.is_empty() or not sound_on:return
	var player=voices[voice_id]
	player.stream=sounds[i]
	player.volume_db=volume
	player.pitch_scale=pitch
	player.play()
	voice_id=(voice_id+1)%voices.size()

func move_party(delta:float):
	var input=Vector2.ZERO
	var fast=true
	if page=="":
		input=drag
		if test_mode:input=test_vector
		else:
			input+=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
			input+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
			fast=not Input.is_key_pressed(KEY_SHIFT) and input.length()>.69
		if input.length()>.09:
			path.clear()
			destination=""
		elif not path.is_empty():
			while path.size()>0 and hero().position.distance_to(path[0])<7.5:path.remove_at(0)
			if path.size()>0:
				input=hero().position.direction_to(path[0])
				fast=path.size()>4
			elif destination!="":
				var tag=destination
				destination=""
				use(tag)
		if input!=Vector2.ZERO:changed=true
	for i in 3:
		var s=sisters[i]
		var p:Vector2=s.position/3.5
		var hill=clampf((553-p.y)/83.0,0,1) if p.x>873 and p.x<1135 and p.y>371 else 0.0
		s.height_level=hill
		s.step(input if i==active else Vector2.ZERO,fast,delta)
	if page=="" and stage==2 and active==1 and hero().position.distance_to(TRAIL[trail])<76:
		stop_walk()
		use("yellow")

func _physics_process(delta:float):
	clock+=delta
	move_party(delta)
	$Follow.zoom=Vector2.ONE*zoom_factor
	$Follow.position=$Follow.position.lerp(focus(),1-exp(-delta*7.4))
	if changed and int(clock/2.5)>step_tick:
		persist()
		step_tick=int(clock/2.5)
	if page=="song":
		var slot=song_slot()
		if slot>=0 and slot<sequence.size() and last_pulse!=slot:
			last_pulse=slot
			play(2+2*sequence[slot])
	elif play_music and int(clock/.57)>song_tick:
		song_tick=int(clock/.57)
		var tones=[0,4,7,4,2,5,7,5,3,5,7,5,1,4,6,4]
		play(tones[song_tick%tones.size()],-24,0.5 if song_tick%4==0 else 1.0)
	for ref in scenery:
		if not ref.base.visible:continue
		var rel:Vector2=ref.base.position-$Follow.position
		if absf(rel.x)>1260 or absf(rel.y)>1120:continue
		var fade=false
		if ref.h>140:
			var dh:Vector2=hero().position-ref.base.position
			fade=dh.y<-6 and dh.y>-ref.h*.91 and absf(dh.x)<ref.sprite.texture.get_width()*ref.sprite.scale.x*.45
			ref.sprite.modulate.a=lerpf(ref.sprite.modulate.a,.36 if fade else 1.0,delta*9.0)
		if ref.key in ["dudu","lily","blue","yellow","pink"]:
			ref.sprite.position.y=-ref.h*.5-18+sin(clock*3.6+ref.seed)*7
	sync_ui()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_APPLICATION_PAUSED:
		if sisters.size()==3:persist()
		if what==NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit:
			sound_on=false
			for player in voices:player.stop()
			await get_tree().create_timer(0.12).timeout
			get_tree().quit()

# Screen-space overlays use the camera's actual logical position at any zoom.
var icons := []
var world_hits := []
func screen(pos:Vector2)->Vector2:
	return (pos-$Follow.position)*zoom_factor+SCREEN*.5

func icon(id:String,p:Vector2,h:float,a:=1.0,rot:=0.0,w:=0.0):
	if not assets.has(id):return
	var dims:Vector2=assets[id].get_size()
	overlay.commands.append([id,p.x,p.y,w if w>0 else h*dims.x/dims.y,h,a,rot])

func label(s:String,x:float,y:float,size:int=24,w:int=900,col:="#45242e"):
	overlay.commands.append(["$",s,x,y,size,w,col])

func button(id,p,h,fn:Callable):
	icon(id,p,h)
	var w=assets[id].get_width()*h/assets[id].get_height()
	icons.append([Rect2(p-Vector2(w,h)*.5,Vector2(w,h)),fn])

func open_ui(id:String):
	stop_walk()
	page=id
	if id!="":play(3)

func sync_ui():
	icons.clear()
	world_hits.clear()
	overlay.commands.clear()
	var hp=screen(hero().position)
	if path.size()>0:
		for idx in range(1,path.size(),3):
			var spot=screen(path[idx])
			if spot.x>0 and spot.x<1440 and spot.y>0 and spot.y<810:icon("shine",spot,21,0.90,clock)
		icon("ring",screen(path[-1]),27)
	if stage==5:
		for i in 18:icon("shine",screen(targets.spring.base.position+Vector2(sin(clock+i*5)*129,cos(clock*1.2+i)*49-115)),19+8*sin(i+clock*3.5))
	for i in 27:
		var x=fposmod(i*367+clock*(16+i%6*5)-$Follow.position.x*.72,1600)-80
		var y=fposmod(i*141+clock*(24+i%5*7)-$Follow.position.y*.72,920)-55
		icon("petal",Vector2(x+sin(i*6+clock)*29,y),7+i%9,.8,clock*1.75+i)
	for i in 22:
		var y=fposmod(i*229+clock*13,3100)
		var x=2600+sin(y*.0067+3)*84+sin(i)*52
		var r=screen(Vector2(x,y))
		if not (r.x>0 and r.x<1440 and r.y>0 and r.y<810):continue
		if absf(y-840)>95 and absf(y-2310)>95:
			icon("shine",r,16,0.52+sin(clock*2+i)*.43)
	var tag=current()
	if stage<5:
		var target=targets[tag]
		var t=screen(target.base.position)
		var marker=t-Vector2(0,(target.h+52+sin(clock*3)*6)*zoom_factor)
		var point=marker.clamp(Vector2(56,164),Vector2(1384,655))
		if point.distance_to(marker)>45:
			icon("arrow",point,52,1,(marker-point).angle()-PI*.5)
			world_hits.append([Rect2(point-Vector2(43,43),Vector2(86,86)),guide])
		else:
			icon("marker",marker,73)
			world_hits.append([Rect2(marker-Vector2(77,39),Vector2(154,t.y-marker.y+70)),guide])
	for k in targets:
		if k.begins_with("box") and k not in collected:
			var bp=screen(targets[k].base.position)
			icon("shine",bp+Vector2(19,-85)*zoom_factor,23,.64+sin(clock*3)*.33)
			world_hits.append([Rect2(bp-Vector2(54,101),Vector2(108,130)),use.bind(k)])
	var top=hp-Vector2(0,(162 if active==0 else (152 if active==1 else 136))*zoom_factor+5*sin(clock*4.2)+sin(hero().hop*PI)*55)
	icon("arrow",top,34)
	if page=="":
		button("quest"+str(stage),Vector2(247,71),111,func():notify(HINTS[stage],5))
		icon("progress"+str(clampi(stage-1,0,3)),Vector2(125,154),65)
		for i in 3:
			button("hero"+str(i)+str(int(i==active)),Vector2(1365-109*i,81),135 if i==active else 111,choose.bind(i))
		button("map",Vector2(1361,730),109,open_ui.bind("map"))
		button("bag",Vector2(1246,730),108,open_ui.bind("bag"))
		if nearby()!="":
			button("use",Vector2(720,743),75,use)
		if DisplayServer.is_touchscreen_available() or finger!=-1:
			icon("stick",Vector2(141,660),199,.88)
			icon("thumb",Vector2(141,660)+drag*54,83)
			button("jump",Vector2(1310,602),63,hop)
		if note_until>clock:
			icon("banner",Vector2(720,near_y()),82,1,0,790)
			label(note,720,near_y(),24,750)
	elif page=="dialog":
		icon("dialog",Vector2(720,661),222)
		icon(speaker,Vector2(1146,654),146)
		paragraph(line,631,635,780,28)
		label("לחצי להמשך",391,724,21,260,"#237060")
	else:
		panel()

func near_y()->int:
	return 631 if nearby()!="" else 730

func paragraph(s:String,x,y,w,size):
	var rows=[]
	var row=""
	for token in s.split(" "):
		if overlay.font.get_string_size(row+" "+token,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:
			rows.append(row)
			row=""
		row+=(" " if row!="" else "")+token
	rows.append(row)
	for j in rows.size():label(rows[j],x,y+(j-(rows.size()-1)*.5)*size*1.45,size,w)

func panel():
	icon("dim",SCREEN*.5,810)
	icon("panel",SCREEN*.5,740)
	button("back",Vector2(302,114),62,open_ui.bind(""))
	if page=="map":
		label("עמק הפריחה",720,103,40)
		icon("atlas",Vector2(720,396),468)
		var r=Rect2(408,162,624,468)
		icons.append([r,map_click])
		for i in 3:icon("face"+str(i),r.position+sisters[i].position/SIZE*r.size,38)
		if stage<5:
			icon("marker",r.position+objective_point(current())/SIZE*r.size-Vector2(0,17),52)
			button("task",Vector2(720,694),70.0,guide)
		label("בחרי נקודה כדי ללכת אליה",978,694,20,320)
	elif page=="bag":
		icon("card",Vector2(720,585),60,1,0,255)
		label("חזרה להרמנס",720,585,22,233)
		icons.append([Rect2(592,555,255,60),return_to_title])
		label("תיק המסע",720,125,42)
		for k in 3:
			icon(BLOOMS[k],Vector2(951-232*k,260),106,1 if k<stage-1 else .20)
			label(NAMES[k],951-232*k,348,25,175)
		icon("heart",Vector2(924,434),65)
		label("לבבות פריחה  "+str(collected.size())+"/6",668,434,28,400)
		label("חצים או לחיצה לתנועה    •    בחירת אחות במקשים 1, 2, 3",720,517,23)
		label("פעולה ליד חפץ במקש E    •    קפיצה ברווח    •    מפה במקש M",720,561,22)
		button("reset",Vector2(497,673),70,open_ui.bind("confirm"))
		button("mute",Vector2(952,673),70,toggle_sound)
		label("פעיל" if sound_on else "כבוי",952,618,18)
		label("שמירה אוטומטית",715,672,19,200,"#16544d")
	elif page=="confirm":
		label("להתחיל מסע חדש?",720,322,40)
		label("ההתקדמות השמורה תוחלף",720,401,27)
		button("ok",Vector2(720,536),80,fresh)
	elif page=="song":
		label("חוט האור של אביגיל" if stage==1 else "השיר של הארנבת",720,152,42)
		icon("dudu" if stage==1 else "bun",Vector2(720,289),143)
		var slot=song_slot()
		label("שימי לב לסדר הפרחים שנדלקים" if slot<sequence.size() else "עכשיו לחצי על הפרחים באותו סדר",720,409,30)
		for i in 3:
			var lit=slot>=0 and slot<sequence.size() and sequence[slot]==i and fposmod(clock-pulse_start,.84)<.62
			var p=Vector2(494+i*226,552)
			if lit:icon("shine",p,210,.96)
			button(BLOOMS[i],p,159 if lit else 113,strike.bind(i))
			if slot<sequence.size() and not lit:overlay.commands[-1][5]=.32
			label(str(i+1),p.x,658,25)
		label("התחלה חוזרת",720,708,21,235,"#146c62")
		icons.append([Rect2(576,681,287,52),repeat_song])
		for j in sequence.size():
			icon("heart",Vector2(720+(j-(sequence.size()-1)/2.0)*46,465),25,1.0 if j<answer else .22)

func toggle_sound():
	sound_on=not sound_on
	play(5)
	persist()
func repeat_song():begin_song(sequence.duplicate())
func hop():
	if hero().hop==0:hero().hop=.001
var click_at=Vector2.ZERO
func map_click():
	var at=(click_at-Vector2(408,162))/Vector2(624,468)*SIZE
	open_ui("")
	go(at)
func push(at:Vector2,id:int):
	click_at=at
	if page=="dialog":
		open_ui("")
		return
	for b in icons:
		if b[0].has_point(at):
			b[1].call()
			return
	if page!="":return
	if id>=0 and at.distance_to(Vector2(141,660))<111:
		finger=id
		drag=((at-Vector2(141,660))/63.0).limit_length()
		return
	for b in world_hits:
		if b[0].has_point(at):
			b[1].call()
			return
	go($Follow.position+(at-SCREEN*.5)/zoom_factor)

func return_to_title():
	persist()
	get_tree().change_scene_to_file("res://scenes/Dreams.tscn")

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and e.physical_keycode==KEY_HOME:
		persist()
		get_tree().change_scene_to_file("res://scenes/Dreams.tscn")
		return
	if e is InputEventScreenTouch:
		if e.pressed:push(e.position,e.index)
		elif finger==e.index:
			finger=-1
			drag=Vector2.ZERO
	elif e is InputEventScreenDrag and finger==e.index:
		drag=((e.position-Vector2(141,660))/63.0).limit_length()
	elif e is InputEventMouseButton and e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.button_index==MOUSE_BUTTON_LEFT:push(e.position,-1)
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_factor=clampf(zoom_factor+(0.1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -0.1),.74,1.36)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode
		if k==KEY_ESCAPE or page=="dialog":open_ui("")
		elif page=="song" and k in [KEY_1,KEY_2,KEY_3]:strike(k-KEY_1)
		elif k in [KEY_M,KEY_B]:open_ui(("map" if k==KEY_M else "bag") if page=="" else "")
		elif page=="map" and k==KEY_ENTER:guide()
		elif page=="": 
			if k in [KEY_1,KEY_2,KEY_3]:choose(k-KEY_1)
			elif k in [KEY_ENTER,KEY_E]:use()
			elif k==KEY_SPACE:hop()
			elif k==KEY_H:notify(HINTS[stage],5.0)
			elif k==KEY_G:guide()
			elif k==KEY_EQUAL:zoom_factor=minf(1.36,zoom_factor+.1)
			elif k==KEY_MINUS:zoom_factor=maxf(.74,zoom_factor-.1)

func _exit_tree():
	for player in voices:
		if is_instance_valid(player):
			player.stop()
			player.stream=null
	voices.clear()
	sounds.clear()
