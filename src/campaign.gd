extends "res://src/valley.gd"

const D=preload("res://src/journey_data.gd")
const Painted=preload("res://src/painted_world.gd")
const STORY_SAVE="user://dreams-v2.json"
const ZONES=["החדר שלנו","עיר הפנסים","יער הכריות","ים השמיכות","עיר השעונים","גן הצעצועים האבודים","שמי הכוכבים"]
const SKY=["לילה בהיר","רוח כריות","גשם ניצוצות","ערפל בד","שלג צעצועים","ליקוי קטן"]
const POWERS=[
	["חוט קצר","גשר קטן","חבל טיפוס","מנוף","שלושה חיבורים"],
	["רוח הקורקינט","קפיצה מעל פער","זרם רוח","מסלול מהיר","קפיצת רוח גבוהה"],
	["צליל של סוד","הערת פרח","מנהרה קטנה","שיחה עם חלום","הערת יצור"]]
const CLOTHES=["ללא אביזר","מעיל ניצוצות","צעיף הרוח","כתר של לב","פיג׳מת כוכבים","נוצת דודידו"]
const BADGES=["","spark","cloud","crown","star","feather"]
const RESIDENT=["","alma","sheep","fish","clockman","bear","keeper"]
const PRESENT=["","","cushion","bubble","watch","doll","cloud"]
const SIDE=["","","כרית רכה לנונה","בועה לבועית","שעון לתיקון","בובה לדובי","ענן לשומר"]
const FACES={"אביה":"face2","ארבל":"face1","אביגיל":"face0","השכנה":"alma","לילי":"star","נונה":"sheep","בועית":"fish","מר שעון־ירח":"clockman","דובי":"bear","שומר הלילה":"keeper","דודידו":"dudu","צל־רך":"shadepet","התופרת":"tailor","קפיצי":"jack"}
const CREATURES={"pillow":["כרית קופצת",0],"wave":["גל־בד",2],"clockling":["שעונית",1],"shadepet":["צל־רך",0],"storm":["ענן כבוי",1],"fox":["שועל הלילה",2],"jack":["קפיצי",0],"fish":["בועית פרא",2],"watch":["מחוגון",1],"cloud":["פוך־פוך",0]}
const RARE=["","","cloud","fish","watch","jack","fox"]
const MELODIES=[[0,2,4,7,5,4,2,4],[2,3,5,7,6,4,2,1],[0,4,5,7,4,2,4,1],[2,5,4,7,5,3,2,0],[0,4,1,5,2,6,4,7],[5,4,2,4,7,6,4,2],[0,2,4,6,7,4,5,7],[1,1,4,6,1,4,3,5]]
const RANK_AT={21:1,22:1,23:1,30:2,32:2,33:2,44:3,46:3,48:3,54:4,57:4,61:4,64:5,66:5,67:5}
var state={}
var area=-1
var land={}
var decor=[]
var footsteps=[]
var extent=Vector2.ZERO
var began=false
var saved=false
var q=[]
var things={}
var after=""
var back_to=""
var tab=0
var weather=0
var weather_tick=0.0
var glow=0.0
var relay=0.0
var tip=""
var move_time=0.0
var beat=0.0
var highlighted=""
var gate=0.0
var foe=""
var stamina=0
var fear=0
var turns=0
var bird_used=false
var combo=false
var fight_text=""
var rare=false
var dive_count=0
var dive_start=0.0
var verse=0
const FINALE=[[0,2,1],[1,0,2,0],[2,0,1,2,1]]
var skill_track=[]
var skill_n=0
var skill_start=0.0
var skill_notice=""
var skill_faults=0
var route_title=0.0
var route_badge=""
var music:AudioStreamPlayer
var screenshot_pending=false
var file_name=STORY_SAVE
var hints=true
var large=false
var scale_buttons=false
var guest_pos=Vector2.ZERO
var chiptune=true
var truce=0.0

func _ready():
	test_mode="--verify" in OS.get_cmdline_user_args() or "--capture" in OS.get_cmdline_user_args()
	if not test_mode and DisplayServer.get_name()!="headless":get_tree().auto_accept_quit=false
	for id in D.ART:assets[id]=load("res://art/"+D.ART[id])
	for k in Painted.NAMES:
		if Painted.exists(k):assets["dream"+str(k)]=load(Painted.DIR+Painted.NAMES[k]+"_map.webp")
	for i in 3:
		var s=SISTER.instantiate()
		$Garden/Scenery.add_child(s)
		s.initialize(i,assets)
		sisters.append(s)
		var sh=place_sprite(s,"shade",Vector2(0,1),Vector2(83,23))
		sh.show_behind_parent=true
		s.move_child(sh,0)
	setup_sound()
	if not test_mode and AudioServer.get_driver_name()!="Dummy":
		music=AudioStreamPlayer.new()
		music.stream=load("res://Lullaby.ogg")
		music.volume_db=-5.0
		add_child(music)
		music.finished.connect(loop_music)
	overlay=Overlay.new()
	$Interface.add_child(overlay)
	overlay.attach(self)
	state=blank()
	if not test_mode:restore()
	build()
	page="title"
	sync_ui()

func loop_music():
	if not began and play_music and music!=null:music.play()

func take_picture():
	if screenshot_pending or DisplayServer.get_name()=="headless":return
	screenshot_pending=true
	await RenderingServer.frame_post_draw
	var frame=get_viewport().get_texture().get_image()
	var path="user://Sisters-"+Time.get_datetime_string_from_system().replace(":","-")+".png"
	if frame and frame.save_png(path)==OK:
		notify("התמונה נשמרה בתיקיית נתוני המשחק")
		print(ProjectSettings.globalize_path(path))
	screenshot_pending=false

func blank():
	return {"stage":0,"active":0,"stars":0,"xp":[0,0,0],"skills":[0,0,0],"hp":[12,12,12],"mp":[5,5,5],"spark":0,"thread":0,"heart":0,"button":0,"stone":0,"bread":0,"dew":3,"feather":0,"bird":false,"owned":[0],"wear":[0,0,0],"items":[],"friends":[],"pages":[],"done":[],"held":[],"place":[],"trail":0,"return":2,"options":[true,true,true,false,false]}

func persist():
	if not began:return
	state.stage=stage
	state.active=active
	state.trail=trail
	state.place=[]
	for s in sisters:state.place.append([s.position.x,s.position.y])
	state.options=[sound_on,play_music,hints,large,scale_buttons]
	if test_mode and file_name==STORY_SAVE:return
	var save=FileAccess.open(file_name+".tmp",FileAccess.WRITE)
	if save==null:
		notify("לא הצלחנו לשמור את המסע")
		return
	save.store_string(JSON.stringify(state))
	save.close()
	var d=DirAccess.open("user://")
	saved=d.rename(file_name.get_file()+".tmp",file_name.get_file())==OK
	if not saved:notify("לא הצלחנו להחליף את השמירה")

func restore():
	if not FileAccess.file_exists(file_name):return
	var data=JSON.parse_string(FileAccess.get_file_as_string(file_name))
	if not data is Dictionary or not data.has("stage") or data.stage<0 or data.stage>D.Q.size():return
	state.merge(data,true)
	for key in state:
		if state[key] is float:state[key]=int(state[key])
	for key in ["hp","mp","xp","skills","owned","wear","held"]:
		for i in state[key].size():state[key][i]=int(state[key][i])
	saved=true
	stage=state.stage
	active=state.active
	trail=state.trail
	sound_on=state.options[0]
	play_music=state.options[1]
	hints=state.options[2]
	large=state.options[3]
	scale_buttons=state.options[4]

func start(new_game:bool):
	if new_game:
		state=blank()
		stage=0
		active=0
		trail=0
	began=true
	racing=false
	tip=""
	note_until=0
	page=""
	area=-1
	back_to=""
	build()
	if state.place.size()==3:
		for i in 3:
			var spot_at=Vector2(state.place[i][0],state.place[i][1])
			# Saves made on an older map may land inside new scenery.
			if nav.is_point_solid(Vector2i((spot_at/CELL).floor()).clamp(Vector2i.ZERO,Vector2i(199,149))):spot_at=nav.get_point_position(cell(spot_at))
			sisters[i].position=spot_at
		$Follow.position=focus()
	if not state.held.is_empty():build()
	if stage==44:gate=32
	persist()
	if stage==0:notify("תנועה בחצים או בלחיצה  •  רווח לפעולה",6)
	if ended():page="again"

func ended():return stage>=D.Q.size()
func at(x,y):return extent*Vector2(x,y)/100.0
func focus()->Vector2:
	var border=SCREEN/(zoom_factor*2)
	return (hero().position+Vector2(0,-129 if area==0 else -87)).clamp(border,extent-border)
func level(i):return mini(20,1+int(state.xp[i]/6.0))
func hpmax(i):return 11+level(i)
func heal():
	for i in 3:
		state.hp[i]=hpmax(i)
		state.mp[i]=5
func grant(i,xp):
	var before=level(i)
	state.xp[i]+=xp
	state.hp[i]+=level(i)-before
func has(id):return str(area)+":"+id in state.done
func mark(id):
	if not has(id):state.done.append(str(area)+":"+id)
func required()->int:return q[2]
func current()->String:return "main"
func obj():return q[1]
func spot(tag):return things[tag].position
func art_of(tag):return things[tag].get_meta("art")
func spawn(tag,id,x,y,h):
	var n=Node2D.new()
	$Garden/Scenery.add_child(n)
	var moved=land.get("move",{}).get(tag+(str(checkpoint) if tag=="flag" else ""))
	n.position=at(x,y) if moved==null else at(moved[0],moved[1])
	n.set_meta("art",id)
	n.set_meta("height",h)
	place_sprite(n,"shade",Vector2.ZERO,Vector2(h*.92,h*.22))
	place_sprite(n,id,Vector2(0,-h*.47),Vector2(h*assets[id].get_width()/assets[id].get_height(),h))
	things[tag]=n

func build():
	stop_walk()
	highlighted=""
	q=D.Q[stage] if not ended() else [state["return"],"again",-1,"star",50,45,"גלי את סודות החלום","",""]
	if area!=q[0]:
		area=q[0]
		weather_tick=0
		move_time=0
		extent=Vector2(1696,1060) if area==0 else Vector2(2496,1560)
		zoom_factor=.88
		for node in $Garden/Ground.get_children()+$Obstacles.get_children():node.free()
		for n in decor:n.free()
		decor.clear()
		land=Painted.load_data(area) if Painted.exists(area) else {}
		if not land.is_empty():
			extent=Vector2(land.size[0],land.size[1])
			zoom_factor=1.0
			decor=Painted.raise(land,area,$Garden/Ground,$Garden/Scenery)
		else:place_sprite($Garden/Ground,"dream"+str(area),extent*.5,extent)
		var w=extent.x
		var h=extent.y
		fixed_shapes=[[0,0,4200,h*(.32 if area==0 else .235)],[0,h*.885,4200,3150-h*.885],[0,0,w*.104,3150],[w*.902,0,4200-w*.902,3150]]
		if area>0:fixed_shapes.append_array([[w*.104,h*.235,w*.05,h*.14],[w*.845,h*.235,w*.058,h*.18],[w*.104,h*.78,w*.08,h*.105],[w*.82,h*.79,w*.082,h*.095]])
		if not land.is_empty():fixed_shapes=land.walls
		nav=AStarGrid2D.new()
		set_up_nav()
		for i in 3:
			var home=land.get("move",{}).get("start",[50,52 if area==0 else 62])
			sisters[i].position=at(home[0]+(i-1)*(9 if area==0 else 4),home[1]+abs(i-1)*3)
			sisters[i].heading=0
			sisters[i].hop=0
		close_pockets(cell(sisters[1].position))
		footsteps.clear()
		$Follow.zoom=Vector2.ONE*zoom_factor
		$Follow.position=focus()
		gate=0
		glow=0
	var place=land.get("steps",{}).get(str(stage))
	if place!=null:
		q=q.duplicate()
		q[4]=place[0]
		q[5]=place[1]
	for n in things.values():n.free()
	things.clear()
	if not ended():
		var p=[[q[4],q[5]],[70,43],land.get("move",{}).get("trail2",[40,74])][trail]
		var h=137 if q[3] in ["alma","sheep","clockman","keeper","tailor","lamp","sailor","child"] else (108 if q[3] in CREATURES or q[3] in ["star","bear","raft","scooter"] else 78)
		spawn("main",q[3],p[0],p[1],h)
	if area==0 and stage<4:
		for k in range(maxi(stage+1,1),4):
			var item=D.Q[k]
			spawn("prop"+str(k),item[3],item[4],item[5],83)
	if area>0:
		spawn("guest","child" if area!=3 else "sailor",40,48,108)
		guest_pos=spot("guest")
		if obj()!="shop":spawn("store","tailor",16,59,125)
		spawn("save","lamp",85,73,134)
		if area==1 and stage==9:spawn("ginger","cat",75,38,77)
	if area>=2:
		var positions=[[19,40],[64,29],[85,55],[56,80],[26,74]]
		for i in 5:
			var tag="pen"+str(i)
			if not has(tag) and not (i==0 and area in [2,3]):spawn(tag,"feather",positions[i][0],positions[i][1],48)
		for k in 4:
			if not has("sun"+str(k)):spawn("sun"+str(k),"spark",[28,74,31,69][k],[60,78,31,58][k],38)
		if not has("chest"):spawn("chest","chest",42,28,83)
		if not has("gift"):spawn("gift",PRESENT[area],78,48,62)
		if not has("sent") and q[3]!=RESIDENT[area]:spawn("friend",RESIDENT[area],25,49,109)
		if not has("rare"):spawn("rare",RARE[area],56,36,86)
		if not has("memory"):spawn("memory","book",35,82,55)
		if ended() and area==6 and not has("castle"):spawn("castle","pavilion",49,39,172)
		if not has("race"):spawn("race","scooter",72,68,89)
	for i in state.held:
		var coord=sisters[i].position/extent*100
		spawn("lock"+str(i),["spool","lever","cloud"][i],coord.x,coord.y+1,44)
	if state.bird and area>=2 and q[3]!="dudu":spawn("bird","dudu",52,52,74)
	weather_change()

## Cells that cannot be walked to count as solid, so every tap leads somewhere reachable.
func close_pockets(from:Vector2i):
	var seen={from:true}
	var line=[from]
	while not line.is_empty():
		var c=line.pop_back()
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n=c+d
			if nav.is_in_boundsv(n) and not seen.has(n) and not nav.is_point_solid(n):
				seen[n]=true
				line.append(n)
	for x in 200:
		for y in 150:
			var n=Vector2i(x,y)
			if not seen.has(n):nav.set_point_solid(n)

func weather_change():
	weather=0 if area<2 else [0,2,1,3,4 if area==5 else (5 if area==6 else 2)][int(weather_tick/26.0)%5]
	if stage==35:weather=1
	if stage==37:weather=3
	if stage==45 and glow<=0:weather=5
	if stage in [68,69] and glow<=0:weather=5
	if things.has("rare"):things.rare.visible=weather==[0,0,2,3,1,4,5][area]

func choose(i:int):
	if page!="":return
	stop_walk()
	active=i
	footsteps.clear()
	play(i+2)
	if active in state.held:notify("אני מחזיקה כאן. בחרי אחות אחרת כדי להמשיך")
func guide():
	if racing:
		page=""
		race_guide()
		return
	page=""
	if ended():
		page="again"
		return
	if required()>=0 and required()!=active:choose(required())
	if active in state.held:
		for j in 3:
			if j not in state.held:
				choose(j)
				break
	navigate("main")
func navigate(tag):
	if racing:tag="flag"
	if not things.has(tag):return
	if active in state.held:
		notify("בחרי אחות פנויה")
		return
	go(spot(tag)+Vector2(-64 if spot(tag).x>hero().position.x else 64,24),tag)
func nearby()->String:
	var near=""
	var d=146.0
	for tag in things:
		if tag.begins_with("prop") or not things[tag].visible or tag in ["bird","ginger"] or tag.begins_with("lock"):continue
		var dist=spot(tag).distance_to(hero().position)
		if tag=="main" and dist<=168:return tag
		if dist<d:
			near=tag
			d=dist
	return near

func say(who,words,next=""):
	after=next
	dialog(who,words)

func complete(bonus=""):
	var old=q
	var prev=area
	if obj()=="hold":
		state.held.append(active)
		if stage==43:gate=32
	elif not state.held.is_empty():
		state.held.clear()
		state.stone+=1
		gate=0
		bonus+="  קיבלתן אבן צוות!"
	if RANK_AT.has(stage):
		state.skills[active]=RANK_AT[stage]
		bonus+="  כוח חדש • "+POWERS[active][RANK_AT[stage]-1]
		relay=4.5
	match obj():
		"book","doll","scoot":state.items.append(q[3])
		"first","fetch":add_feather()
		"bird":state.bird=true
		"cat","gift","listen","rest":
			state.heart+=1
			state.bread+=1
		"light":glow=55
		"memory":state.pages.append("המגלשה")
		"star":
			state.stars+=1
			state.button+=1
			if state.stars==5:state.owned.append(4)
		"jump":hero().hop=.001
	grant(active,3)
	for j in 3:
		if j!=active:grant(j,1)
	state.spark+=2
	stage+=1
	trail=0
	play(7)
	build()
	if area!=prev:
		heal()
		route_title=2.2
		route_badge=["book","lamp","cloud","raft","watch","jack","spark"][area]
	persist()
	say(old[7],old[8]+bonus,"again" if ended() else "")
func add_feather():
	state.feather+=1
	if state.feather==25:state.owned.append(5)

func use(tag:=""):
	if racing:
		if active==checkpoint and spot("flag").distance_to(hero().position)<180:
			checkpoint+=1
			play(6)
			next_flag()
		else:race_guide()
		return
	if page!="":return
	if active in state.held:
		notify("בחרי אחות פנויה")
		return
	if tag=="":tag=nearby()
	if tag=="":
		guide()
		return
	if not things.has(tag) or not things[tag].visible:return
	if hero().position.distance_to(spot(tag))>176:
		navigate(tag)
		return
	stop_walk()
	if tag.begins_with("prop"):
		notify("נגיע לזה עוד מעט. בינתיים "+q[6])
		return
	if tag!="main":
		side(tag)
		return
	if required()>=0 and required()!=active:
		notify("כאן צריך את "+NAMES[required()]+" • לחצי על הדיוקן שלה")
		return
	match obj():
		"bag":inventory()
		"gather":
			state.spark+=2 if area==2 else 0
			state.thread+=1 if area==3 else 0
			trail+=1
			if trail<3:
				play(5)
				build()
				persist()
			else:complete()
		"song":
			verse=0
			if area==6:active=0
			begin_song(FINALE[0].duplicate())
		"battle","peace":encounter(q[3],false)
		"clock":
			sequence=[1,2,0] if stage==42 else [2,0,1]
			answer=0
			page="clock"
		"listen":
			tip=""
			page="listen"
		"shop":page="shop"
		"dive":
			dive_start=clock
			dive_count=0
			page="dive"
		"fetch","light":
			if state.bird:page="help"
			else:complete()
		"jump","power":begin_skill()
		_:complete()

func side(tag):
	if tag=="castle":
		if state.stone<5 or state.pages.size()<6:
			notify("לארמון הזיכרונות נדרשות חמש אבני צוות ושישה דפי זיכרון",5)
			return
		mark("castle")
		state.pages.append("הארמון של שלושתנו")
		state.heart+=3
		build()
		persist()
		say("לילי","חמש אבנים ושישה זיכרונות הפכו לבית משלכן. בלילה הבא, כשתפתחו את הספר, תוכלו להזמין לכאן את כל מי שעזרתן לו.")
		return
	if tag=="guest":
		say("ספן השמיכות" if area==3 else "ילדת חלום",["","ג׳ינג׳י תמיד מתכרבל מתחת לריח של לחם טרי.","חפשו ליד שולי היער כשמתחיל גשם ניצוצות. פוך־פוך אוהב מאוד טיפות.","כשיש ערפל, בועית פרא מתקרבת לפני המים.","ביום של רוח המחוגון שלי בורח מהשעון.","כשיֵרד שלג, קפיצי יצא לשחק.","השועל מתעורר בליקוי קטן. תנו לעיניים להתרגל לחושך."][area])
		return
	if tag=="store":
		tip=""
		page="store"
		return
	if tag=="save":
		heal()
		persist()
		notify("נחתן ליד הפנס והמסע נשמר")
		return
	if tag=="rare":
		if not state.held.is_empty():
			notify("סיימו את המשימה המשותפת לפני המפגש")
			return
		encounter(RARE[area],true)
		return
	if tag=="race":
		begin_race()
		return
	if tag=="chest" and state.stone<1:
		notify("התיבה נפתחת בעזרת אבן צוות. פתרו משימה יחד")
		return
	if tag=="friend":
		if not has("gift"):
			notify("מתנה לחבר • "+SIDE[area])
			highlighted="gift"
			return
		state.heart+=1
		state.button+=1
		mark("sent")
		say(["","","נונה","בועית","מר שעון־ירח","דובי","שומר הלילה"][area],"בדיוק מה שהיה חסר לי! מצאתי בשבילכן כפתור כוכב. קיבלתן גם לב אחריות.")
	else:
		if tag.begins_with("pen"):
			add_feather()
			notify("נוצת דודידו • "+str(state.feather)+" מתוך 25"+("  •  דודידו התחזק!" if state.feather%5==0 else ""))
		elif tag.begins_with("sun"):
			state.spark+=4 if weather==2 and state.wear[active]==1 else (3 if weather==2 else 2)
		elif tag=="memory":
			state.pages.append(ZONES[area])
			notify("נשמר זיכרון חדש באלבום")
		elif tag=="gift":notify(SIDE[area]+" • הביאי את המתנה לחבר")
		elif tag=="chest":
			state.spark+=12
			state.bread+=2
			state.dew+=1
			notify("תיבת צוות • ניצוצות, לחם וטל")
		mark(tag)
	play(6)
	grant(active,3)
	build()
	persist()

# The three tracks reset together on timeout. A planted sister can't enter a race.
var racing=false
var checkpoint=0
var remaining=0.0
func begin_race():
	if not state.held.is_empty():
		notify("סיימו את המשימה המשותפת וחזרו למרוץ")
		return
	racing=true
	checkpoint=0
	remaining=54
	next_flag()
func next_flag():
	if things.has("flag"):
		things.flag.free()
		things.erase("flag")
	if checkpoint==3:
		mark("race")
		state.spark+=15
		state.stone+=1
		racing=false
		build()
		persist()
		say("ילדת חלום","כולכן הגעתן בזמן! מצאתן אבן צוות ו־15 ניצוצות.")
	else:
		spawn("flag","spark",[24,75,54][checkpoint],[66,35,47][checkpoint],104)
		highlighted="flag"
		notify("מרוץ שליחות • "+NAMES[checkpoint]+" אל הניצוץ הגדול")
func race_guide():
	choose(checkpoint)
	navigate("flag")
func cast():
	if racing:return
	if page=="cast":
		if active==1:skill_hit(0)
		return
	if page!="":return
	if nearby()=="main" and obj() in ["power","jump","hold","light","fetch"]:
		use("main")
		return
	var tier=state.skills[active]
	if tier<=0:
		notify("הכוח הראשון יתגלה ביער הכריות")
		return
	if state.mp[active]<=0:
		notify("טיפת טל מהתיק מחזירה כוח")
		return
	state.mp[active]-=1
	relay=4+tier
	play(6)
	if active==0:
		var nearest=""
		var reach=220+tier*72
		for tag in things:
			if not tag.begins_with("sun") and not tag.begins_with("pen"):continue
			if spot(tag).distance_to(hero().position)<reach:
				nearest=tag
				reach=spot(tag).distance_to(hero().position)
		if nearest!="":side(nearest)
		else:notify("החוט אוסף נוצות וניצוצות קרובים")
	if active==1:
		hop()
		notify("רוח הקורקינט • תוספת מהירות")
	if active==2:
		highlighted=""
		for tag in things:
			if tag.begins_with("pen") or tag=="memory":highlighted=tag
		notify("עקבי אחרי הצליל של הסוד" if highlighted!="" else "כל הסודות בסביבה כבר התגלו")

func bird_help(action):
	page=""
	if racing:
		race_guide()
		return
	if action==0:
		if obj() in ["fetch","light"] and nearby()=="main" and (required()==-1 or required()==active):
			complete()
		else:
			glow=22+state.feather
			notify("דודידו מאיר את השביל")
	elif action==1:guide()
	elif action==2:
		for i in 3:
			if i!=active and i not in state.held:
				var p=hero().position+Vector2(115 if i>active else -115,55)
				if active==0 and i==2:p.x+=100
				if active==2 and i==0:p.x-=100
				sisters[i].position=nav.get_point_position(cell(p))
		notify("דודידו קרא לאחיות הפנויות")
	elif action==3:
		for tag in things:
			if tag.begins_with("pen"):
				side(tag)
				return
		notify("אין כאן עוד נוצות גלויות")
func strike(i:int):
	if page=="song" and song_slot()<sequence.size():return
	if sequence[answer]!=i:
		if page=="song":repeat_song()
		else:answer=0
		play(0)
		return
	play(2+2*i)
	answer+=1
	if answer==sequence.size():
		if page=="song" and area==6 and verse<2:
			verse+=1
			active=verse
			begin_song(FINALE[verse].duplicate())
		else:complete()

func dive_point(i):
	return Vector2(420+300*i+cos(clock*2+i)*63,402+sin(clock*2.6+i*2.5)*94)
func bubble_pick(i):
	if i!=dive_count:return
	play(3+i)
	dive_count+=1
	if dive_count==3:complete()
func listen(i):
	if i==1:complete()
	else:tip="אני קצת עייף מקפיצות. אפשר פשוט להיות כאן יחד?"

func encounter(id,is_rare):
	rare=is_rare
	foe=id
	stamina=6+area+(3 if rare else 0)
	fear=5+int(area/2.0)
	turns=0
	combo=false
	bird_used=false
	fight_text="הורידי את הפחד ל־2 ואז בחרי בחלום רגוע עם אביה."
	if foe=="shadepet":fight_text="צל־רך צריך מישהי שתישאר לידו. רק לחישה וחלום רגוע יעזרו."
	page="fight"
func outcome(calm):
	if calm:
		state.heart+=1
		if foe not in state.friends:state.friends.append(foe)
	state.spark+=6 if calm else 4
	grant(active,4)
	state.dew+=1
	heal()
	if rare:
		mark("rare")
		persist()
		build()
		say("לילי","פגשתן יצור נדיר! "+("הוא הצטרף לאלבום וגם קיבלתן לב אחריות." if calm else "הוא נח עכשיו. קיבלתן ארבעה ניצוצות."))
	else:complete("  קיבלתן לב אחריות!" if calm else "  קיבלתן ארבעה ניצוצות!")
func fight(k):
	if page!="fight":return
	var strong=CREATURES[foe][1]==active
	var guard=false
	var extra=false
	var power=1+int(level(active)/6.0)
	var quiet=foe=="shadepet"
	fight_text=""
	if k in [1,2] and state.mp[active]<1:
		fight_text="חסר כוח. מהלך ראשון יחזיר נקודת כוח."
		return
	if k==0:
		state.mp[active]=mini(5,state.mp[active]+1)
		match active:
			0:
				fear-=2
				guard=turns%2==0
				if not quiet:stamina-=power+int(strong)
			1:
				fear-=1
				if not quiet:stamina-=2*power+int(strong)
			2:fear-=3+int(strong)
	elif k==1:
		state.mp[active]-=1
		if active==2:
			for i in 3:state.hp[i]=mini(hpmax(i),state.hp[i]+4)
		else:
			guard=true
			fear-=1
	elif k==2:
		if active==2:
			if fear>2:
				fight_text="קודם נסי לחישה. צריך להוריד את הפחד ל־2."
				return
			outcome(true)
			return
		state.mp[active]-=1
		combo=true
		fear-=2
		if not quiet and active==1:stamina-=2
		fight_text="החליפי אחות עכשיו כדי לקבל תור חופשי."
	elif k==3:
		if state.bread<1:
			fight_text="הלחם נגמר. אביה יכולה לרפא בשיר."
			return
		consume("bread")
	elif k==4:
		if not state.bird or bird_used:
			fight_text="אפשר לקרוא לדודידו פעם אחת בקרב אחרי תיקון הקן."
			return
		bird_used=true
		fear-=2+int(state.feather/5.0)
		fight_text="דודידו גילה שזו משימה ל"+NAMES[CREATURES[foe][1]]+"."
		guard=true
	else:
		if active==k-5 or state.hp[k-5]<=0:return
		active=k-5
		extra=combo
		combo=false
		if extra:fear-=1
	fear=maxi(fear,0)
	if stamina<=0:
		outcome(false)
		return
	turns+=1
	play(3 if guard else 1)
	var damage=0 if guard or extra else (2+int(turns%3==0)+int(weather==5))
	state.hp[active]=maxi(0,state.hp[active]-damage)
	if fight_text=="":fight_text=("נשארת מוגנת בתור הזה." if not damage else "היצור נבהל. "+NAMES[active]+" איבדה "+str(damage)+" נקודות חיים.")
	if state.hp.max()==0:
		heal()
		for i in 3:sisters[i].position=at(74+i*5,71)
		say("לילי","ננוח ליד הפנס. כשנרגיש מוכנות נוכל לנסות שוב.")
	elif state.hp[active]<=0:active=state.hp.find(state.hp.max())

func inventory():
	if page!="" and page!="title":return
	tab=0
	open_ui("bag")
func consume(id):
	if state[id]<=0:return
	state[id]-=1
	play(5)
	if id=="bread":state.hp[active]=mini(hpmax(active),state.hp[active]+8)
	else:state.mp[active]=5
	if page!="fight":persist()
func purchase(k):
	var cost=[3,5,10,12,2][k]
	var key="button" if k==4 else "spark"
	if state[key]<cost or (k==4 and state.heart<3):
		tip="לכתר צריך שלושה לבבות ושני כפתורי כוכב" if k==4 else "חסרים ניצוצות"
		return
	if k<2:state["bread" if k==0 else "dew"]+=1
	elif k-1 not in state.owned:
		state.owned.append(k-1)
		state.wear[1 if k==3 else active]=k-1
	else:
		tip="כבר בארון"
		return
	state[key]-=cost
	tip="נשמר בתיק!" if k<2 else "נוסף לארון ונלבש!"
	play(7)
	persist()
func dress(i):
	if i in state.owned and (i!=2 or active==1):
		state.wear[active]=i
		play(4)
		if saved and not began:
			began=true
			persist()
			began=false
		else:persist()
func select_wearer(i):active=i
func set_tab(i):tab=i
func close():
	tip=""
	match page:
		"dialog":page=after
		"bag":
			page=""
			if stage==0:
				active=0
				complete()
		"shop":complete()
		"again":page=""
		"confirm":page="title"
		"settings","album","closet":page=back_to
		"title":return
		_:page=""
	stop_walk()
func show_menu(id):
	back_to=page
	open_ui(id)
func main_title():
	persist()
	tip=""
	began=false
	racing=false
	page="title"
func return_to(n):
	state["return"]=n
	area=-1
	page=""
	racing=false
	build()
	persist()
func secret_map():
	if stage==0:
		close()
		return
	page=""
	for tag in things:
		if tag.begins_with("pen"):
			highlighted=tag
			notify("הנוצה מסומנת בחץ")
			return
	notify("אין עוד נוצות גלויות")
func manual():
	persist()
	close()
	if saved:notify("המסע נשמר")
func setting(i):
	match i:
		0:sound_on=not sound_on
		1:play_music=not play_music
		2:hints=not hints
		3:large=not large
		4:scale_buttons=not scale_buttons
	persist()
func zoom(by):zoom_factor=clampf(zoom_factor+by,.86 if area==0 else .59,1.28)
func move_party(delta:float):
	var input=Vector2.ZERO
	var fast=true
	if page=="" and active not in state.held:
		input=drag
		if test_mode:input=test_vector
		else:
			input+=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
			input+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
			fast=not Input.is_key_pressed(KEY_SHIFT) and input.length()>.69
		if input.length()>.09:
			path.clear()
			destination=""
			if weather==1 and state.wear[active]!=2:input.x+=.14
		elif not path.is_empty():
			while path.size()>0 and hero().position.distance_to(path[0])<9.5:path.remove_at(0)
			if path.size()>0:
				input=hero().position.direction_to(path[0])
				fast=path.size()>4
			elif destination!="":
				var tag=destination
				destination=""
				use(tag)
	for i in 3:
		var s=sisters[i]
		s.lift=58+state.skills[1]*13 if i==1 else 58
		s.boost=1.45 if i==active and relay>0 and i==1 else 1.0
		if i==active:s.step(input,fast,delta)
		else:follow(i,fast,delta)
	if page=="" and truce<=0 and not racing and obj() in ["battle","peace"] and hero().position.distance_to(spot("main"))<78:use("main")
## The other sisters walk in the leader's footsteps, unless one is holding something in place.
func follow(i:int,fast:bool,delta:float):
	var lead:Vector2=hero().position
	if footsteps.is_empty() or footsteps[-1].distance_to(lead)>8:
		if not footsteps.is_empty() and footsteps[-1].distance_to(lead)>90:footsteps.clear()
		footsteps.append(lead)
		if footsteps.size()>40:footsteps.pop_front()
	var place=1
	for j in range(i):
		if j!=active and j not in state.held:place+=1
	var want=footsteps[maxi(0,footsteps.size()-1-place*9)]
	var gap:Vector2=want-sisters[i].position
	var near=sisters[i].position.distance_to(lead)<place*74
	if i in state.held or racing or page!="" or near or gap.length()<12 or gap.length()>900:sisters[i].step(Vector2.ZERO,fast,delta)
	else:sisters[i].step(gap.normalized(),fast or gap.length()>120,delta)
func see_through(delta:float):
	var p=hero().position-Vector2(0,60)
	for n in decor:
		var box:Rect2=n.get_meta("cover")
		if box.size.x==0:continue
		var hidden=n.position.y>hero().position.y and box.has_point(p-n.position)
		n.modulate.a=move_toward(n.modulate.a,.42 if hidden else 1.0,delta*3.2)
func _physics_process(delta:float):
	clock+=delta
	if page=="":
		route_title=maxf(0,route_title-delta)
		weather_tick+=delta
		glow=maxf(0,glow-delta)
		relay=maxf(0,relay-delta)
		weather_change()
		if gate>0:
			gate-=delta
			if gate<=0 and stage==44:
				stage=43
				state.held.clear()
				build()
				notify("השער נסגר. ארבל יכולה לפתוח אותו שוב")
		if racing:
			remaining-=delta
			if remaining<=0:
				racing=false
				build()
				notify("כמעט! חזרי לקורקינט לניסיון נוסף")
	move_party(delta)
	see_through(delta)
	if things.has("main") and obj() in ["battle","peace"]:
		things.main.position=at(q[4],q[5])+Vector2(25*cos(1.82*clock),14*sin(clock*2.5))
	if things.has("guest"):things.guest.position=guest_pos+Vector2(sin(clock*.55)*149,cos(clock*.92)*60)
	if things.has("bird"):things.bird.position=things.bird.position.lerp(hero().position+Vector2(-93,-78+sin(clock*4)*12),1-exp(-delta*5))
	if things.has("ginger"):things.ginger.position=things.ginger.position.lerp(sisters[2].position+Vector2(98,42),1-exp(-delta*3))
	for tag in things:
		var n=things[tag]
		var h=n.get_meta("height")
		n.get_child(1).position.y=-.47*h+sin(clock*3.1+n.position.x)*(.06*h if tag in ["rare","main","bird"] else 1.9)
	$Follow.zoom=Vector2.ONE*zoom_factor
	$Follow.position=$Follow.position.lerp(focus(),1-exp(-delta*7.4)).clamp(SCREEN/(2*zoom_factor),extent-SCREEN/(2*zoom_factor))
	if music!=null:
		if began or not play_music:
			if music.playing:music.stop()
		elif not music.playing:music.play()
	if page=="cast" and active==2 and skill_time()>.08 and last_pulse!=skill_n:
		play(2+2*skill_track[skill_n])
		last_pulse=skill_n
	if page=="song":
		var slot=song_slot()
		if slot>=0 and slot<sequence.size() and last_pulse!=slot:
			last_pulse=slot
			play(2+2*sequence[slot])
	elif chiptune and play_music and began:
		beat-=delta
		if beat<=0:
			beat=.31 if page=="fight" else (.53 if area!=4 else .42)
			song_tick+=1
			var part=7 if page=="fight" else area
			var effects=sound_on
			sound_on=true
			play(MELODIES[part][song_tick%8],-21,.5 if song_tick%4==0 else (1.12 if weather==1 else 1.0))
			sound_on=effects
	if page=="dive" and clock-dive_start>14:
		dive_start=clock
		dive_count=0
		play(0)
	sync_ui()

# Hebrew HUD. Each visible action contributes one hit rectangle for both mouse and touch.
const MILK="#fff7df"
const HONEY="#ffda87"
const BROWN="#412745"
func hit(x,y,w,h,fn):
	icons.append([Rect2(x-w*.5,y-h*.5,w,h),fn])
func plate(id,x,y,w,h,a=1.0):
	icon(id,Vector2(x,y),h,a,0,w)
func words(t,x,y,size=24,w=480,col=MILK):
	label(str(t),x,y,size,w,col)
func btn(t,x,y,w,fn,id="ink",h=62,size=23):
	plate(id,x,y,w,h)
	words(t,x,y-1,size,w-17,BROWN if id=="gold" else MILK)
	hit(x,y,w,h,fn)
func round_btn(id,x,y,h,fn):
	icon(id,Vector2(x,y),h)
	hit(x,y,h,h,fn)
func heading(t):
	plate("night",720,405,1440,810,.68)
	plate("paper",720,405,1036,646)
	words(t,720,155,40,890,BROWN)
	btn("חזרה",720,661,195,close,"teal")
func title_ui():
	plate("intro",720,405,1440,810)
	for i in 28:
		var pos=Vector2(26+fmod(i*291.7,1346),fposmod(173*i-clock*(5+i%9),810))
		icon("spark",pos,6+i%8,.38+.32*sin(clock*2+i))
	words("הרמנס",324,147,103,580,"#36174b")
	words("הרמנס",324,140,103,580,MILK)
	icon("spark",Vector2(507,108),35,1,sin(clock)*.22)
	words("אחיות  •  מסע בעולם החלומות",324,229,27,560,HONEY)
	btn("המשך המסע" if saved else "משחק חדש",324,336,348,start.bind(not saved),"gold",78,31)
	if saved:btn("משחק חדש",324,416,341,open_ui.bind("confirm"))
	else:btn("סוד המעיין",324,416,341,valley)
	btn("אלבום",410,490,169,show_menu.bind("album"))
	btn("ארון בגדים",236,490,169,show_menu.bind("closet"))
	btn("הגדרות",410,564,169,show_menu.bind("settings"))
	btn("יציאה",236,564,169,quit_game)
	if saved:btn("סוד המעיין",324,640,341,valley,"teal")
func valley():
	persist()
	get_tree().change_scene_to_file("res://scenes/Valley.tscn")
func quit_game():
	persist()
	get_tree().quit()
func atmosphere():
	if weather==5:plate("night",720,405,1440,810,.44)
	if weather==3:
		for i in 8:icon("cloud",Vector2(fmod(clock*37+i*387,2210)-310,47+i*112),380,.19,0,876)
	if weather in [1,2,4] or area>=2:
		for i in (34 if weather>0 or land.is_empty() else 11):
			var x=fposmod(i*279+cos(clock+i)*40+(clock*194 if weather==1 else 0),1440)
			var y=fposmod(i*197+clock*[ -11,15,119,10,61,-24 ][weather],810)
			icon("petal" if weather==1 or (weather==0 and not land.is_empty()) else ("cloud" if weather==4 else "spark"),Vector2(x,y),8+i%9,.29+.21*sin(clock+i),clock*.4+i)
	if glow>0:icon("ring",screen(hero().position),65,.5,0,217)
func field_ui():
	atmosphere()
	for i in 3:
		var p=screen(sisters[i].position)
		if state.wear[i]>0:icon(BADGES[state.wear[i]],p+Vector2(24,-112-55*sin(sisters[i].hop*PI))*zoom_factor,34*zoom_factor)
		if i in state.held:
			plate("plum",p.x,p.y-160,115,36)
			words("מחזיקה",p.x,p.y-161,17,104,HONEY)
	if state.held.size()>0 and active not in state.held:
		for j in state.held:
			var a=screen(sisters[j].position)
			var b=screen(hero().position)
			icon("starline",(a+b)*.5,4,.7,(b-a).angle(),a.distance_to(b))
	if relay>0 and active==1:icon("scooter",screen(hero().position+Vector2(32,0)),76,.95)
	icon("ring",screen(hero().position),25*zoom_factor,.92,0,104*zoom_factor)
	if not path.is_empty():icon("ring",screen(path[-1]),19,.68,0,66)
	if page!="":return
	for tag in things:
		if not things[tag].visible or tag=="bird" or tag=="ginger" or tag.begins_with("lock"):continue
		var p=screen(spot(tag))
		var h=things[tag].get_meta("height")*zoom_factor
		world_hits.append([Rect2(p.x-maxf(38,h*.5),p.y-h-23,maxf(76,h),h+48),navigate.bind(tag)])
		if (tag=="main" and not racing) or tag==highlighted:
			icon("ring",p,30,1,0,121)
			var arrow=(p-Vector2(0,h+32+sin(clock*4)*6)).clamp(Vector2(49,212 if route_title>0 else 157),Vector2(1235,636))
			icon("arrow",arrow,25,1,0 if abs(p.x-arrow.x)<99 and abs(p.y-arrow.y)<202 else (p-arrow).angle()-PI/2)
			hit(arrow.x,arrow.y,65,64,guide if tag=="main" else navigate.bind(tag))
	plate("plum",196,62,352,94,.98)
	words(ZONES[area],196,43,25,322,HONEY)
	words((SKY[weather] if area>=2 else "ערב")+"    •    "+str(state.spark)+" ניצוצות",196,79,19,304)
	plate("plum",732,62,595,94,.98)
	var mission=q[6]+("  "+str(trail)+"/3" if obj()=="gather" else "")
	var who="לכולן" if required()<0 else NAMES[required()]
	var guide_line=who+"   •   "+("לחצי כאן לניווט" if hints else "יומן המשימה")
	if gate>0:guide_line="השער ייסגר בעוד "+str(ceili(gate))+" שניות"
	if racing:
		mission="מרוץ שליחות  •  "+NAMES[checkpoint]
		guide_line="נשארו "+str(ceili(remaining))+" שניות"
	icon("book",Vector2(973,63),54)
	words(mission,702,44,27 if large else 25,487)
	words(guide_line,702,80,19,487,HONEY)
	hit(732,62,595,94,guide)
	for i in 3:
		var y=186+i*151
		plate("plum",1347,y,151,141,.95)
		icon("hero"+str(i)+("1" if active==i else "0"),Vector2(1347,y-14),112 if active==i else 99)
		words("דרגה "+str(level(i))+"  •  "+str(state.hp[i])+" חיים",1347,y+50,15,139,HONEY)
		hit(1347,y,151,141,choose.bind(i))
	round_btn("bag",1370,60,79,inventory)
	round_btn("map",1278,60,79,open_ui.bind("map"))
	btn("תפריט",1148,61,141,open_ui.bind("pause"),"ink",54,20)
	if DisplayServer.is_touchscreen_available():
		icon("stick",Vector2(141,660),191)
		icon("thumb",Vector2(141,660)+drag*63,79)
	else:
		btn("יומן",94,750,151,open_ui.bind("journal"),"plum",64)
	var h=82 if scale_buttons else 70
	btn("פעולה",1307,745,213,use,"gold",h,27)
	btn("קפיצה",1099,745,176,hop,"teal",h,24)
	btn("כוח",912,745,174,cast,"rose",h,24)
	if state.bird:
		btn("דודידו!",707,745,196,open_ui.bind("help"),"ink",h,23)
		icon("dudu",Vector2(635,729),57)
	if route_title>0 and route_badge!="":
		plate("plum",720,162,473,78,minf(1,route_title*2))
		icon(route_badge,Vector2(904,160),61)
		words(ZONES[area]+"   •   "+str(state.stars)+" מתוך 5",684,162,24,366,HONEY)
	if clock<note_until:
		plate("plum",703,636,801,60,.96)
		words(note,703,636,21,772)
func dialog_ui():
	plate("paper",720,659,1132,231)
	var portrait=FACES.get(speaker,"sailor" if speaker=="ספן השמיכות" else "child")
	icon(portrait,Vector2(1157,649),148)
	words(speaker,640,591,28,794,"#91416a")
	paragraph(line,640,663,778,27 if large else 24)
	words("לחצי להמשך",641,738,17,370,"#80513c")
	hit(720,405,1440,810,close)
func map_ui():
	plate("night",720,405,1440,810,.79)
	words(ZONES[area]+"   •   מפת המסע",720,55,33,991,HONEY)
	plate("paper",720,388,940,595)
	plate("dream"+str(area),720,388,909,564)
	var sz=Vector2(909,564)
	var origin=Vector2(265.5,106)
	for tag in things:
		if not things[tag].visible or tag in ["bird","ginger"] or tag.begins_with("lock"):continue
		var p=origin+sz*spot(tag)/extent
		if tag=="main":icon("ring",p,47,1,0,65)
		icon(art_of(tag),p,53 if tag=="main" else 31)
		hit(p.x,p.y,46,46,map_target.bind(tag))
	for i in 3:icon("face"+str(i),origin+sz*sisters[i].position/extent,45)
	btn("הובילי אותי",1026,741,252,guide,"gold")
	btn("חזרה",404,741,204,close)
	btn("יומן",709,741,217,open_ui.bind("journal"))
func map_target(tag):
	page=""
	navigate(tag)
func fight_ui():
	plate("night",720,405,1440,810,.54)
	plate("plum",720,75,689,100)
	words("תור "+str(turns+1)+"    •    "+CREATURES[foe][0],720,74,35,630,HONEY)
	icon("ring",Vector2(394,413),69,.98,0,392)
	icon("ring",Vector2(1040,413),69,.98,0,392)
	icon(foe,Vector2(394,277+sin(clock*4)*10),243)
	icon("face"+str(active),Vector2(1040,286),238)
	plate("plum",395,472,446,72)
	words("חיים "+str(stamina)+"   •   פחד "+str(fear),395,471,26,417)
	plate("plum",1042,472,487,72)
	words(NAMES[active]+"  •  חיים "+str(state.hp[active])+"  •  כוח "+str(state.mp[active]),1042,471,23,450)
	plate("paper",720,653,1328,256)
	words(fight_text,720,574,25,1200,BROWN)
	for k in 3:
		btn([["חוט מרגיע","קשר מגן","גשר אור"],["סיבוב ורוד","רוח חולפת","דחיפת רוח"],["לחישה","שיר ריפוי","חלום רגוע"]][active][k],1200-238*k,647,228,fight.bind(k),["teal","ink","rose"][k])
		btn(NAMES[k]+"  •  "+str(state.hp[k]),1137-254*k,728,239,fight.bind(k+5),"gold" if k==active else "ink")
	btn("לחם  "+str(state.bread),464,647,226,fight.bind(3),"gold")
	if state.bird and not bird_used:btn("דודידו!",227,647,210,fight.bind(4),"teal")
	btn("נסיגה",239,728,185,close,"ink",55,20)
func book_ui():
	heading("התיק של האחיות")
	for i in 6:btn(["פריטים","חומרים","מתנות","משימות","בגדים","יצורים"][i],1110-156*i,232,148,set_tab.bind(i),"gold" if tab==i else "ink",56,20)
	match tab:
		0:
			for k in 3:
				var x=1020-300*k
				icon(["bread","bubble","map"][k],Vector2(x,374),114)
				btn(["לחם  •  "+str(state.bread),"טל  •  "+str(state.dew),"סמני נוצה"][k],x,486,245,consume.bind("bread" if k==0 else "dew") if k<2 else secret_map,"teal")
			words("לחם מחזיר חיים  •  טל מחדש כוח  •  המפה מסמנת נוצה",720,560,21,865,BROWN)
			btn("שמירה",1033,657,221,manual,"ink")
		1:
			for i in 5:
				var x=1080-i*180
				icon(["spark","spool","button","feather","heart"][i],Vector2(x,372),88)
				words(["ניצוצות","חוטים","כפתורים","נוצות","לבבות"][i],x,466,23,170,BROWN)
				words(state[["spark","thread","button","feather","heart"][i]],x,522,32,140,BROWN)
			words("אבני צוות   "+str(state.stone),720,586,22,518,BROWN)
		2:
			for i in state.items.size():icon(state.items[i],Vector2(964-i*245,370),105)
			words(SIDE[area] if has("gift") and not has("sent") else "מתנות לחברים וחפצים מהבית",720,514,26,850,BROWN)
		3:journal_body()
		4:closet_body()
		5:album_body()
func journal_body():
	words(q[6],720,326,33,847,BROWN)
	words("כוכבים שהדלקנו  "+str(state.stars)+" מתוך 5    •    שלב "+str(mini(75,stage+1))+" מתוך 75",720,384,23,849,BROWN)
	for i in 3:
		var x=1005-i*285
		icon("face"+str(i),Vector2(x,462),80)
		words(POWERS[i][state.skills[i]-1] if state.skills[i]>0 else "מחכה לחלום",x,534,22,265,BROWN)
	btn("ניווט למשימה",1007,659,239,guide,"gold")
func closet_body():
	for k in 3:btn(NAMES[k],982-k*262,314,223,select_wearer.bind(k),"teal" if k==active else "ink",51)
	for i in 6:
		var x=1080-i*144
		icon(BADGES[i] if i>0 else "face"+str(active),Vector2(x,423),77,1 if i in state.owned else .4)
		btn(CLOTHES[i] if i in state.owned else "נעול",x,524,142,dress.bind(i),"gold" if state.wear[active]==i else "ink",54,16)
	words("צעיף הרוח מתאים לארבל  •  את האביזרים משיגים בחנות ובמסע",720,594,20,946,BROWN)
func album_body():
	words("חברים שהרגענו   •   "+str(state.friends.size()),720,310,26,860,BROWN)
	for i in state.friends.size():icon(state.friends[i],Vector2(720+(i-(state.friends.size()-1)*.5)*88,392),74)
	words("דפי זיכרון   •   "+str(state.pages.size()),720,482,26,860,BROWN)
	paragraph("   •   ".join(state.pages) if state.pages.size()>0 else "בכל חלום מסתתר ספר ובתוכו זיכרון",720,551,831,22)
func puzzle_ui():
	if page=="dive":
		heading("צלילה בבועת נשימה")
		words("תפסי את הבועות לפי הסדר מ־1 עד 3",720,224,25,800,BROWN)
		words("נותרו "+str(ceili(14-clock+dive_start))+" שניות",720,579,25,600,BROWN)
		for i in 3:
			if i<dive_count:continue
			var p=dive_point(i)
			round_btn("bubble",p.x,p.y,142,bubble_pick.bind(i))
			words(i+1,p.x,p.y,41,120,BROWN)
	elif page=="listen":
		heading("מה קפיצי צריך?")
		icon("jack",Vector2(720,305),168)
		words(tip if tip!="" else "כל היום מחכים שאקפוץ. הקפיץ שלי כבר עייף…",720,440,26,908,BROWN)
		btn("ננסה לקפוץ יחד",942,547,376,listen.bind(0))
		btn("אפשר לשבת לידך?",498,547,376,listen.bind(1),"teal")
	elif page=="cast":skill_ui()
	else:
		var song=page=="song"
		heading(("המנגינה של "+NAMES[verse]+"   •   "+str(verse+1)+" מתוך 3" if area==6 else "מנגינת הכוכבים") if song else "שעונים מבולבלים")
		var slot=song_slot()
		var listening=song and slot<sequence.size()
		words(("הקשיבי וזכרי את הסדר" if listening else "נגני את הצלילים ששמעת") if song else "לחצי מהשעה המוקדמת למאוחרת",720,237,27,947,BROWN)
		for i in 3:
			var x=438+282*i
			var lit=listening and slot>=0 and sequence[slot]==i
			round_btn(BLOOMS[i] if song else "watch",x,373,167 if lit else 118,strike.bind(i))
			var num=[9,2,5] if stage==42 else [5,9,2]
			btn(["כחול","צהוב","ורוד"][i] if song else str(num[i])+":00",x,495,195,strike.bind(i),"gold" if lit else "teal")
		words("נכון   "+str(answer)+" / "+str(sequence.size()),720,575,24,780,BROWN)
		if song:btn("שמיעה חוזרת",1012,661,233,repeat_song,"ink")
func panels():
	match page:
		"dialog":dialog_ui()
		"fight":fight_ui()
		"map":map_ui()
		"bag":book_ui()
		"journal":
			heading("יומן המסע")
			words(ZONES[area]+"   •   "+(SIDE[area] if area>=2 and not has("sent") else SKY[weather]),720,236,24,826,BROWN)
			journal_body()
		"closet":
			heading("ארון הבגדים")
			closet_body()
		"album":
			heading("אלבום זיכרונות")
			album_body()
		"confirm":
			heading("משחק חדש")
			icon("book",Vector2(720,317),140)
			words("התחלה מחדש תחליף את השמירה הקיימת.",720,455,30,900,BROWN)
			btn("התחילי מהחדר",720,555,384,start.bind(true),"rose")
		"again":
			heading("חלומות חוזרים")
			words("חמישה כוכבים מאירים בזכותכן. בחרי לאן לחזור",720,233,27,890,BROWN)
			for i in 5:
				var x=1075-177*i
				round_btn(RESIDENT[i+2],x,378,123,return_to.bind(i+2))
				btn(ZONES[i+2],x,492,175,return_to.bind(i+2),"ink",64,16)
			words("נוצות   "+str(state.feather)+" מתוך 25   •   לבבות אחריות   "+str(state.heart),720,576,24,823,BROWN)
		"settings":
			heading("הגדרות")
			for i in 5:btn(["צלילים","מוזיקה","רמזים","כתב מוגדל בשיחה","כפתורי מגע גדולים"][i]+("  •  כן" if [sound_on,play_music,hints,large,scale_buttons][i] else "  •  לא"),720,245+78*i,550,setting.bind(i),"teal")
		"help":
			heading("דודידו!")
			icon("dudu",Vector2(720,304),169)
			words(q[6],720,438,26,812,BROWN)
			btn("הארה ועזרה",1033,549,203,bird_help.bind(0),"gold")
			btn("הובל אותי",820,549,197,bird_help.bind(1))
			if stage>37:btn("הבא נוצה",613,549,196,bird_help.bind(3))
			if stage>=52:btn("קרא לאחיות",405,549,199,bird_help.bind(2))
		"shop","store":
			heading("חנות החלומות")
			words("ניצוצות  "+str(state.spark)+"    •    כפתורים  "+str(state.button)+"    •    לבבות  "+str(state.heart),720,230,24,889,BROWN)
			for i in 5:
				var x=1076-178*i
				icon(["bread","bubble","spark","cloud","crown"][i],Vector2(x,350),93)
				words(["לחם","טיפת טל","מעיל ניצוצות","צעיף רוח","כתר של לב"][i],x,442,21,164,BROWN)
				btn(["3 ניצוצות","5 ניצוצות","10 ניצוצות","12 ניצוצות","2 כפתורים"][i],x,511,166,purchase.bind(i),"teal",59,19)
			words(tip,720,585,23,897,BROWN)
		"pause":
			heading("המסע של האחיות")
			btn("יומן",925,258,328,open_ui.bind("journal"))
			btn("אלבום",515,258,328,show_menu.bind("album"))
			btn("שמירה",925,346,328,manual)
			btn("הגדרות",515,346,328,show_menu.bind("settings"))
			btn("הגדלה",925,434,328,zoom.bind(.08))
			btn("הקטנה",515,434,328,zoom.bind(-.08))
			btn("לתפריט הראשי",925,524,328,main_title,"teal")
			if ended():btn("חלומות חוזרים",515,524,328,open_ui.bind("again"),"gold")
			else:btn("ארון בגדים",515,524,328,show_menu.bind("closet"))
			words("לחיצה על המשימה מובילה ליעד  •  בחרי אחות בעזרת הדיוקן שלה",720,601,20,936,BROWN)
		_:puzzle_ui()
func sync_ui():
	overlay.commands.clear()
	icons.clear()
	world_hits.clear()
	if page=="title":title_ui()
	else:
		if not began:plate("intro",720,405,1440,810)
		else:field_ui()
		if page!="":panels()
	overlay.queue_redraw()
func push(at:Vector2,id:int):
	for b in icons:
		if b[0].has_point(at):
			b[1].call()
			return
	if page!="" or active in state.held:return
	if id>=0 and at.distance_to(Vector2(141,660))<111:
		finger=id
		drag=((at-Vector2(141,660))/63.0).limit_length()
		return
	for b in world_hits:
		if b[0].has_point(at):
			b[1].call()
			return
	var goal=$Follow.position+(at-SCREEN*.5)/zoom_factor
	go(goal.clamp(at_world(.115,.25),at_world(.89,.867)) if land.is_empty() else goal)
func at_world(x,y):return extent*Vector2(x,y)
func _unhandled_input(e):
	if e is InputEventScreenTouch:
		if e.pressed:push(e.position,e.index)
		elif finger==e.index:
			finger=-1
			drag=Vector2.ZERO
	elif e is InputEventScreenDrag and finger==e.index:drag=((e.position-Vector2(141,660))/63.0).limit_length()
	elif e is InputEventMouseButton and e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.button_index==MOUSE_BUTTON_LEFT:push(e.position,-1)
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:zoom(.08 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -.08)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode if e.physical_keycode else e.keycode
		if k==KEY_P:
			take_picture()
			return
		var accept=k in [KEY_ENTER,KEY_SPACE,KEY_E]
		var i=k-KEY_1
		if page=="title":
			if accept:start(not saved)
		elif k==KEY_ESCAPE:
			if page=="":open_ui("pause")
			else:close()
		elif page=="dialog" and accept:close()
		elif page=="cast" and i in [0,1,2]:skill_hit(i)
		elif page=="cast" and (accept or k==KEY_F):cast()
		elif page=="help" and accept:bird_help(0)
		elif page=="fight":
			if i in [0,1,2]:fight(i+5)
			elif k in [KEY_A,KEY_S,KEY_D,KEY_Q,KEY_R]:fight([KEY_A,KEY_S,KEY_D,KEY_Q,KEY_R].find(k))
		elif page in ["clock","song"] and i in [0,1,2]:strike(i)
		elif page=="dive" and i in [0,1,2]:bubble_pick(i)
		elif page=="listen" and i in [0,1]:listen(i)
		elif page=="again" and i in [0,1,2,3,4]:return_to(i+2)
		elif page=="map" and accept:guide()
		elif page in ["map","bag","journal","store","shop"] and (accept or k in [KEY_B,KEY_M,KEY_J]):close()
		elif page=="":
			if i in [0,1,2]:choose(i)
			elif k==KEY_SPACE:hop()
			elif k==KEY_F:cast()
			elif k==KEY_B:inventory()
			elif k==KEY_M:open_ui("map")
			elif k==KEY_J:open_ui("journal")
			elif k==KEY_R and state.bird:open_ui("help")
			elif k==KEY_EQUAL:zoom(.08)
			elif k==KEY_MINUS:zoom(-.08)
			elif k==KEY_G:guide()
			elif accept:use()

# Thread a numbered path, catch a gust, or follow a sound and its visual cue.
func begin_skill():
	page="cast"
	skill_n=0
	last_pulse=-1
	skill_faults=0
	skill_notice=""
	skill_start=clock
	skill_track=[]
	var order=[[0,2,1],[2,1,0],[1,0,2],[2,0,1],[1,2,0]][stage%5]
	for i in (2 if area<4 else 3):skill_track.append(order[i])
func skill_time():return clock-skill_start
func wind_cursor():return 720-316*cos(skill_time()*2.45)
func landing_x():return [562,720,878][skill_track[skill_n]]
func safe_half():return minf(344,92+skill_faults*45)
func skill_hit(which):
	if page!="cast":return
	var correct=which==skill_track[skill_n]
	if active==1:correct=absf(wind_cursor()-landing_x())<=safe_half()
	if not correct:
		play(0)
		skill_notice=["חפשי את המספר הבא","נסי כשהכוכב בתוך הפס הירוק","איזה פרח זוהר?"][active]
		skill_faults+=1
		return
	play(2+2*skill_track[skill_n])
	skill_n+=1
	skill_notice=""
	skill_start=clock
	if skill_n==skill_track.size():
		hero().hop=.001
		complete()
func skill_ui():
	var skill=POWERS[active][RANK_AT[stage]-1] if stage in RANK_AT else "ניתור מהכרית"
	heading(skill+"   •   "+NAMES[active])
	words(["חברי את הקצוות לפי סדר המספרים","לחצי כשהכוכב עובר בפס הירוק","הקשיבי לצליל ובחרי את הפרח המאיר"][active],720,236,26,909,BROWN)
	if active==0:
		var positions=[Vector2(478,421),Vector2(720,330),Vector2(960,429)]
		for i in range(1,skill_n):
			var a=positions[skill_track[i-1]]
			var b=positions[skill_track[i]]
			icon("starline",(a+b)*.5,12,1,(b-a).angle(),a.distance_to(b))
		for i in 3:
			var p=positions[i]
			var j=skill_track.find(i)
			if j<0:continue
			round_btn("spool" if j>=skill_n else "spark",p.x,p.y,96,skill_hit.bind(i))
			btn(str(j+1),p.x,p.y+82,102,skill_hit.bind(i),"gold" if j<skill_n else "teal",53)
	elif active==1:
		plate("plum",720,372,785,92)
		plate("teal",landing_x(),372,safe_half()*2,74)
		icon("spark",Vector2(wind_cursor(),371),59)
		btn("עכשיו!",720,504,302,skill_hit.bind(0),"teal",75,32)
	else:
		for i in 3:
			var lit=skill_track[skill_n]==i
			var x=460+260*i
			if lit:icon("ring",Vector2(x,436),72,1,0,202)
			round_btn(BLOOMS[i],x,375,156+sin(clock*7)*16 if lit else 100,skill_hit.bind(i))
			btn(["כחול","צהוב","ורוד"][i],x,510,188,skill_hit.bind(i),"gold" if lit else "ink")
	words(skill_notice if skill_notice!="" else "הצלחה  "+str(skill_n)+" מתוך "+str(skill_track.size()),720,586,22,782,BROWN)
