extends "res://src/campaign.gd"
## The look and feel of Hermanas: painted screens, star transitions, gear, roaming shadows and battles.
const Gear=preload("res://src/gear.gd")
const Battle=preload("res://src/battle.gd")
const CREAM="#fff1cf"
const NAVY="#0b1636f2"
const EDGE="#e3b25a"
const BULK=[.94,.76,1.0,.76,.76,.76,.76]
const NEAR=[.92,1.06,1.0,1.06,1.06,1.06,1.06]
const NIGHT=[Vector3(.80,.76,.96),Vector3(.86,.86,1.0),Vector3.ONE,Vector3(.50,.60,.94),Vector3(.60,.56,.94),Vector3(.46,.60,.84),Vector3(.74,.70,.98)]
const LAIRS=[[62,64],[36,58],[78,56]]
const SKILL_PIC=[["i_goldstar","i_shield","fx_spark"],["w10","i_moon","fx_slash"],["w20","i_heart2","i_moon"]]
const MASK={"box":[8,Vector2(62,62)],"box_on":[22,Vector2(90,90)],"box_dim":[8,Vector2(62,62)],"pill":[8,Vector2(74,54)],"pill_on":[22,Vector2(100,82)],"bar":[8,Vector2(84,58)]}
const CLOTH="shader_type canvas_item;
uniform int who=0; uniform vec3 up:source_color=vec3(1.0); uniform vec3 low:source_color=vec3(1.0); uniform bool painted=false; uniform sampler2D cut:hint_default_black;
vec3 hsv(vec3 c){vec4 K=vec4(0.0,-1.0/3.0,2.0/3.0,-1.0);vec4 p=mix(vec4(c.bg,K.wz),vec4(c.gb,K.xy),step(c.b,c.g));vec4 q=mix(vec4(p.xyw,c.r),vec4(c.r,p.yzx),step(p.x,c.r));float d=q.x-min(q.w,q.y);return vec3(abs(q.z+(q.w-q.y)/(6.0*d+0.0001)),d/(q.x+0.0001),q.x);}
void fragment(){vec4 c=COLOR;vec3 h=hsv(c.rgb);float y=fract(UV.y*8.0)*300.0;float l=dot(c.rgb,vec3(0.3,0.5,0.2));float a=0.0,b=0.0,base=0.9,floor_l=0.9;
if(painted){vec4 m=texture(cut,UV);a=m.r;b=m.g;if(who==0){base=0.82;floor_l=0.74;float skin=smoothstep(0.30,0.42,h.y)*step(h.x,0.085);a*=1.0-skin*0.9;}else if(who==1){base=0.62;floor_l=0.56;float pink=clamp(smoothstep(0.78,0.84,h.x)+step(h.x,0.03)+step(h.x,0.14)*smoothstep(0.80,0.92,h.z),0.0,1.0)*smoothstep(0.07,0.14,h.y);a*=pink;b*=pink;}else{base=0.32;floor_l=0.26;a*=clamp((step(0.90,h.x)+step(h.x,0.045))*smoothstep(0.42,0.55,h.y)+step(h.x,0.095)*smoothstep(0.70,0.80,h.y),0.0,1.0);}}
else if(who==0){float white=(1.0-smoothstep(0.20,0.30,h.y))*smoothstep(0.30,0.48,h.z);a=white*step(116.0,y)*(1.0-smoothstep(163.0,169.0,y));b=white*smoothstep(163.0,169.0,y)*(1.0-step(252.0,y));base=0.9;floor_l=0.82;}
else if(who==1){float pink=smoothstep(0.76,0.80,h.x)*(1.0-smoothstep(0.955,0.97,h.x))*smoothstep(0.07,0.14,h.y);float deep=smoothstep(0.34,0.42,h.y);a=pink*(1.0-deep)*step(130.0,y);b=pink*deep*step(130.0,y);base=0.86;floor_l=0.6;}
else{a=clamp(smoothstep(0.90,0.93,h.x)+step(h.x,0.012),0.0,1.0)*smoothstep(0.45,0.6,h.y)*step(150.0,y);b=(1.0-smoothstep(0.16,0.26,h.y))*smoothstep(0.45,0.6,h.z)*step(226.0,y)*(1.0-step(264.0,y));base=0.4;floor_l=0.9;}
vec3 u=up*clamp(l/base,0.12,1.35);vec3 w=low*clamp(l/floor_l,0.12,1.35);COLOR.rgb=mix(mix(c.rgb,u,a),w,b);}"
const GRADE="shader_type canvas_item;
uniform vec3 tint=vec3(0.7,0.7,1.0);
void fragment(){vec3 c=COLOR.rgb;float warm=smoothstep(0.42,0.70,c.r-c.b)*smoothstep(0.80,0.97,c.r)*smoothstep(1.18,1.34,c.r/(c.g+0.01));COLOR.rgb=mix(c*tint,c*vec3(1.0,0.92,0.82),warm);}"
const VEIL="shader_type canvas_item;
uniform float k=0.0; uniform bool star=true; uniform vec2 eye=vec2(0.5);
void fragment(){vec3 night=vec3(0.025,0.02,0.09);if(!star){COLOR=vec4(night,smoothstep(0.0,1.0,k));}else{vec2 p=(UV-eye)*vec2(1.7778,1.0);float a=atan(p.x,-p.y);float s=mix(1.0,1.55,pow(abs(sin(a*2.5)),1.1));float r=length(p)*s;float R=mix(2.6,-0.16,pow(k,0.72));float e=smoothstep(R-0.01,R+0.03,r);float g=smoothstep(0.14,0.0,abs(r-R))*step(0.004,k);COLOR=vec4(mix(night,vec3(1.0,0.82,0.45),g*(1.0-smoothstep(0.0,0.1,r-R))),max(e,g*0.75));}}"
var ink=[]
var layers={}
var pool=[]
var used=0
var cloths={}
var battle
var instant=false
var veil
var veil_k=1.0
var veil_go=-1
var veil_fn=null
var veil_rate=.6
var gate_open=false
var title_at=0.0
var menu_at=0.0
var line_at=0.0
var pickd=0
var goods_tab=0
var slot_open=""
var prowl=[]
var arms=[]
var rings=[]
var tunes={}
var players=[]
var now_playing=""
var bank=[]
var bank_id=0
var hush=0.0

func _ready():
	for f in DirAccess.get_files_at("res://art/ui"):
		var id=f.trim_suffix(".import").trim_suffix(".remap")
		if id==f and not (f.ends_with(".png") or f.ends_with(".webp")):continue
		if not assets.has(id.get_basename()):assets[id.get_basename()]=load("res://art/ui/"+id)
	chiptune=false
	super._ready()
	if music!=null:
		music.stop()
		music.queue_free()
		music=null
	layers={"back":overlay}
	var dolls=Node2D.new()
	$Interface.add_child(dolls)
	layers["dolls"]=dolls
	for id in ["lights","front"]:
		var o=Overlay.new()
		$Interface.add_child(o)
		o.attach(self)
		layers[id]=o
	var add=CanvasItemMaterial.new()
	add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	layers.lights.material=add
	for i in 3:
		var arm=Sprite2D.new()
		sisters[i].add_child(arm)
		sisters[i].move_child(arm,1)
		arms.append(arm)
	for n in 2:
		var flat=Node2D.new()
		flat.scale=Vector2(1,.38)
		var r=place_sprite(flat,"fx_ring",Vector2.ZERO,Vector2(140,140))
		r.material=add
		r.modulate=Color(1,.78,.32) if n==0 else Color(.55,.8,1)
		$Garden.add_child(flat)
		$Garden.move_child(flat,$Garden/Ground.get_index()+1)
		rings.append(flat)
	var top=CanvasLayer.new()
	top.layer=20
	add_child(top)
	veil=ColorRect.new()
	veil.size=SCREEN
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.material=Painted.shader(VEIL)
	veil.material.set_shader_parameter("star",false)
	top.add_child(veil)
	if quick():veil_k=0
	else:load_music()
	wear_all()
	settle()
	sync_ui()
func quick():return test_mode or instant or DisplayServer.get_name()=="headless"

# ---- state: weapons, clothes and numbers ---------------------------------------------------------------
func blank():
	var s=super.blank()
	s.merge({"arms":[0,0,0],"outfit":[0,0,0],"arsenal":[[0],[0],[0]],"wardrobe":[[0],[0],[0]],"bond":0})
	s.hp=[102,92,82]
	s.mp=[44,34,38]
	return s
func restore():
	super.restore()
	if not saved:return
	for k in ["arms","outfit","arsenal","wardrobe","bond"]:state[k]=whole(state[k])
	var old=JSON.parse_string(FileAccess.get_file_as_string(file_name))
	if not old.has("arms"):heal()
func whole(v):
	if v is float:return int(v)
	if v is Array:return v.map(whole)
	return v
func charm(i):return state.wear[i]
func level(i):return mini(30,1+int(state.xp[i]/6.0))
func stat(i,what):
	var L=level(i)
	var a=Gear.ARMS[i][state.arms[i]]
	var o=Gear.OUTFITS[i][state.outfit[i]]
	match what:
		"atk":return [13,14,13][i]+L*3+a[1]+(8 if charm(i)==1 else 0)
		"def":return 3+int(L*1.2)+o[1]
		"spd":return [10,14,12][i]+a[3]+o[4]+(3 if charm(i)==2 else 0)
		"crit":return [.06,.2,.1][i]+(.12 if charm(i)==5 else 0.0)
func hpmax(i):return [90,80,70][i]+level(i)*12+Gear.OUTFITS[i][state.outfit[i]][2]+(45 if charm(i)==3 else 0)
func mpmax(i):return [40,30,34][i]+level(i)*4+Gear.ARMS[i][state.arms[i]][2]+Gear.OUTFITS[i][state.outfit[i]][3]+(18 if charm(i)==4 else 0)
func heal():
	for i in 3:
		state.hp[i]=hpmax(i)
		state.mp[i]=mpmax(i)
func trim_bars():
	for i in 3:
		state.hp[i]=mini(state.hp[i],hpmax(i))
		state.mp[i]=mini(state.mp[i],mpmax(i))
func grant(i,xp):
	var was=hpmax(i)
	state.xp[i]+=xp
	state.hp[i]+=hpmax(i)-was
func consume(id):
	if state[id]<=0:
		tip="לא נשאר בתיק"
		return
	if (id=="bread" and state.hp[active]>=hpmax(active)) or (id=="dew" and state.mp[active]>=mpmax(active)):
		tip=NAMES[active]+" מלאה באנרגיה"
		return
	state[id]-=1
	if id=="bread":state.hp[active]=mini(hpmax(active),state.hp[active]+60+int(hpmax(active)*.25))
	else:state.mp[active]=mini(mpmax(active),state.mp[active]+35)
	tip="טעים! "+NAMES[active]+" מרגישה טוב יותר" if id=="bread" else "הכוח של "+NAMES[active]+" חזר"
	sound("heal")
	persist()
func skill_open(i,k):return k==0 or state.skills[i]>=[0,1,3][k]
func equip(kind:String,i:int,n:int):
	if kind=="arms" and n in state.arsenal[i]:state.arms[i]=n
	elif kind=="outfit" and n in state.wardrobe[i]:state.outfit[i]=n
	elif kind=="wear" and n in state.owned and (n!=2 or i==1):state.wear[i]=n
	else:return
	trim_bars()
	wear_all()
	sound("guard" if kind=="arms" else "open")
	persist()
func buy(kind:String,i:int,n:int):
	var row=(Gear.ARMS if kind=="arms" else Gear.OUTFITS)[i][n]
	var price=row[4 if kind=="arms" else 5]
	var chest=state.arsenal if kind=="arms" else state.wardrobe
	if n in chest[i]:
		equip(kind,i,n)
		return
	if stage<Gear.TIER_FROM[n]:
		tip="התופרת תכין את זה כשתתקדמו במסע"
		return
	if state.spark<price:
		tip="חסרים עוד "+str(price-state.spark)+" ניצוצות"
		return
	state.spark-=price
	chest[i].append(n)
	equip(kind,i,n)
	tip="נוסף ל"+NAMES[i]+" ונבחר!"
	sound("victory",-8)
func purchase(k):
	super.purchase(k)
	wear_all()
func cloth(i,n,painted:=false):
	var key=str(i)+str(n)+str(painted)
	if not cloths.has(key):
		var m=null
		if Gear.OUTFITS[i][n][6]!="":
			m=Painted.shader(CLOTH)
			m.set_shader_parameter("who",i)
			m.set_shader_parameter("up",Color(Gear.OUTFITS[i][n][6]))
			m.set_shader_parameter("low",Color(Gear.OUTFITS[i][n][7]))
			m.set_shader_parameter("painted",painted)
			if painted:m.set_shader_parameter("cut",assets["hero"+str(i)+"_mask"])
		cloths[key]=m
	return cloths[key]
func wear_all():
	if arms.is_empty():return
	for i in 3:
		sisters[i].get_node("Pose").material=cloth(i,state.outfit[i])
		arms[i].texture=assets["w%d%d"%[i,state.arms[i]]]
		for c in arms[i].get_children():c.free()
		if i==1:
			var two=Sprite2D.new()
			two.texture=arms[i].texture
			two.rotation=-2.3
			arms[i].add_child(two)
func carry():
	# weapons ride on the sisters' backs
	rings[0].position=hero().position
	rings[0].visible=began
	rings[1].visible=began and things.has("main") and things.main.visible and not racing
	if rings[1].visible:rings[1].position=spot("main")
	for n in 2:
		var k=BULK[area]*(1+.05*sin(clock*3+n))
		rings[n].scale=Vector2(k,k*.38)
		rings[n].get_child(0).rotation=clock*(.5 if n==0 else -.6)
	for i in 3:
		var s=sisters[i]
		var arm=arms[i]
		var up=s.heading in [3,4,5]
		var lean=s.heading in [1,2,3]
		if s.get_node("Pose").get_index()<arm.get_index()!=up:s.move_child(arm,s.get_child_count()-1 if up else 1)
		var long=[104,44,84][i]*s.bulk
		if i==0 and state.arms[0]==2:long=44*s.bulk
		arm.scale=Vector2.ONE*long/arm.texture.get_height()
		arm.rotation=[.5,1.15,.42][i]*(-1 if lean else 1)
		var side=0.0 if s.heading in [0,4] else (-9.0 if lean else 9.0)
		arm.position=Vector2(side*s.bulk,[-74,-52,-46][i]*s.bulk-s.lift*sin(s.hop*PI)+absf(sin(s.elapsed*9))*(-2.0 if s.clip!="idle" else 0.0))

# ---- the world -----------------------------------------------------------------------------------------
func start(new_game:bool):
	if quick():begin(new_game)
	else:
		sound("start")
		swap(begin.bind(new_game))
func begin(new_game:bool):
	super.start(new_game)
	if new_game:heal()
	wear_all()
	route_title=3.4
	truce=4
func build():
	var was=area
	super.build()
	if arms.is_empty():return
	if was!=area:
		settle()
		if began and not quick() and veil_go<=0 and was>=0:
			veil.material.set_shader_parameter("star",true)
			veil_k=1.0
			veil_go=-1
			veil_rate=.9
			route_title=3.4
	else:settle_prowlers()
func settle():
	var painted=not land.is_empty()
	for s in sisters:s.bulk=BULK[area]
	if not painted:
		zoom_factor=NEAR[area]
		var m=Painted.shader(GRADE)
		m.set_shader_parameter("tint",NIGHT[area])
		for g in $Garden/Ground.get_children():g.material=m
	$Follow.zoom=Vector2.ONE*zoom_factor
	$Follow.position=focus()
	settle_prowlers(true)
func spawn(tag,id,x,y,h):super.spawn(tag,id,x,y,h*BULK[area])
func settle_prowlers(fresh_start:=false):
	if fresh_start:
		for p in prowl:p.node.free()
		prowl.clear()
		if area<2 or stage<18 or quick():return
		for k in 3:
			var n=Node2D.new()
			$Garden/Scenery.add_child(n)
			var id=["wisp","bat","thorn"][(k+area)%3]
			var at_spot=land.get("move",{}).get("lair"+str(k),LAIRS[k])
			n.position=at(at_spot[0],at_spot[1])
			place_sprite(n,"shade",Vector2.ZERO,Vector2(84,20)*BULK[area])
			var tex=assets["foe_"+id].get_size()
			place_sprite(n,"foe_"+id,Vector2(0,-62),Vector2(104*tex.x/tex.y,104)*BULK[area])
			prowl.append({"node":n,"home":n.position,"seed":k*2.1,"rest":0.0})
func prowl_step(delta:float):
	for p in prowl:
		var n=p.node
		p.rest=maxf(0,p.rest-delta)
		n.visible=p.rest<=0 and state.held.is_empty() and not racing
		if not n.visible or page!="" or busy():continue
		var gap=hero().position-n.position
		var chase=gap.length()<230 and truce<=0 and gap.length()>1 and hero().position.distance_to(p.home)<420
		var want=hero().position if chase else p.home+Vector2(sin(clock*.5+p.seed)*130,cos(clock*.8+p.seed)*60)
		n.position=n.position.move_toward(want,delta*(142 if chase else 70))
		n.get_child(1).position.y=-62*BULK[area]+sin(clock*3+p.seed)*8
		n.get_child(1).scale.x=absf(n.get_child(1).scale.x)*(1 if want.x<n.position.x else -1)
		n.modulate.a=.92 if chase else .78
		if truce<=0 and gap.length()<58 and nearby()!="main":
			p.rest=85
			wild()
			return
func wild():
	stop_walk()
	sound("shadow")
	if quick():fight_begin("","wild")
	else:swap(fight_begin.bind("","wild"))
func encounter(id,is_rare):
	rare=is_rare
	foe=id
	stop_walk()
	sound("shadow")
	if quick():fight_begin(id,"rare" if is_rare else "story")
	else:swap(fight_begin.bind(id,"rare" if is_rare else "story"))
func fight_begin(id,how):
	battle=Battle.new()
	for i in 3:state.hp[i]=maxi(state.hp[i],int(hpmax(i)*.4))
	battle.begin(self,id,how)
	page="fight"
func leave(fn:Callable):
	if quick():fn.call()
	else:swap(fn)
func battle_won(how):leave(after_battle.bind(how))
func after_battle(how):
	page=""
	truce=4
	battle=null
	if how=="wild":
		persist()
		notify("הצללים התפזרו והשביל שוב בטוח")
		return
	state.heart+=1
	if foe not in state.friends:state.friends.append(foe)
	if how=="rare":
		mark("rare")
		build()
		persist()
		say("לילי",Gear.FOES[foe][0]+" השתחרר מהצל והצטרף לאלבום החברים! קיבלתן לב אחריות.")
	else:complete("  הצל עזב, וקיבלתן לב אחריות!")
func battle_lost():leave(after_rest)
func after_rest():
	battle=null
	truce=5
	heal()
	var lamp=spot("save") if things.has("save") else at(50,62)
	for i in 3:sisters[i].position=nav.get_point_position(cell(lamp+Vector2(60+i*46,40)))
	footsteps.clear()
	$Follow.position=focus()
	say("לילי","נחתן ליד הפנס והכול בסדר. אפשר לנסות שוב, או להתחזק קודם עם נשק ובגדים מהחנות.")
func retreat():
	if battle==null or battle.phase!="menu":return
	leave(func():
		page=""
		battle=null
		truce=5
		for i in 3:state.hp[i]=maxi(1,state.hp[i])
		if things.has("main"):
			var off=hero().position-spot("main")
			if off.length()<150:hero().position=nav.get_point_position(cell(spot("main")+Vector2(-190,70))))
func side(tag):
	var opened=has("chest") if tag=="chest" else true
	super.side(tag)
	if not opened and has("chest"):
		var i=[0,0,2,1,0,2,1][area]
		for n in range(1,4):
			if n not in state.arsenal[i]:
				state.arsenal[i].append(n)
				state.arms[i]=n
				wear_all()
				notify("תיבת צוות! "+NAMES[i]+" קיבלה את "+Gear.ARMS[i][n][0],5)
				sound("victory",-6)
				break
		persist()
func complete(bonus=""):
	var next_area=D.Q[stage+1][0] if stage+1<D.Q.size() else area
	if next_area!=area and not quick() and veil_go<=0 and page!="fight":swap(finish_stage.bind(bonus))
	else:finish_stage(bonus)
func finish_stage(bonus):
	if page!="dialog":page=""
	super.complete(bonus)
	wear_all()
func main_title():
	if quick():
		super.main_title()
		return
	swap(func():
		persist()
		tip=""
		began=false
		racing=false
		page="title"
		gate_open=true
		title_at=clock
		menu_at=clock)
func move_party(delta:float):
	if busy():
		for s in sisters:s.step(Vector2.ZERO,false,delta)
		return
	super.move_party(delta)
func dialog(who:String,words_said:String):
	super.dialog(who,words_said)
	line_at=clock
func close():
	match page:
		"fight":retreat()
		"sisters","closet":
			if slot_open!="":slot_open=""
			else:page=back_to if page=="closet" and back_to!="closet" else ""
		_:super.close()
func set_tab(i):
	super.set_tab(i)
	tip=""
	pickd=0
func _physics_process(delta:float):
	truce=maxf(0,truce-delta)
	if battle!=null and page=="fight" and veil_go!=1:battle.tick(delta)
	super._physics_process(delta)
	carry()
	prowl_step(delta)
	veil_step(delta)
	mix(delta)

# ---- transitions and sound -----------------------------------------------------------------------------
func busy():return veil_go==1 or veil_k>.4
func swap(fn:Callable,star:=true):
	if veil_go==1:return
	veil_fn=fn
	veil_go=1
	veil_rate=.5
	veil.material.set_shader_parameter("star",star)
func veil_step(delta:float):
	veil_k=clampf(veil_k+veil_go*delta/veil_rate,0,1)
	if veil_go==1 and veil_k>=1:
		var fn=veil_fn
		veil_fn=null
		fn.call()
		veil_go=-1
		veil_rate=.8
	veil.material.set_shader_parameter("k",veil_k)
	veil.visible=veil_k>0
func load_music():
	if AudioServer.get_driver_name()=="Dummy":return
	for id in ["theme","night","battle"]:
		var s=load("res://music/"+id+".wav")
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_begin=0
		s.loop_end=int(s.get_length()*s.mix_rate)
		tunes[id]=s
	for n in 2:
		var p=AudioStreamPlayer.new()
		p.volume_db=-60
		add_child(p)
		players.append(p)
	for n in 8:
		var p=AudioStreamPlayer.new()
		add_child(p)
		bank.append(p)
	for id in ["slash","arrow","magic","heal","hit","guard","perfect","shadow","open","start"]:tunes["sfx_"+id]=load("res://music/sfx_"+id+".wav")
	tunes["sfx_victory"]=load("res://music/victory.wav")
func sound(id:String,volume:=0.0):
	if bank.is_empty() or not sound_on:return
	var p=bank[bank_id]
	bank_id=(bank_id+1)%bank.size()
	p.stream=tunes["sfx_"+id]
	p.volume_db=volume-5
	p.pitch_scale=randf_range(.97,1.03) if id in ["slash","hit","arrow","guard"] else 1.0
	p.play()
	if id in ["victory","start"]:hush=2.6
func play(i:int,volume:=-7.0,pitch:=1.0):
	if page in ["song","clock","cast","dive"] or i==0:super.play(i,volume,pitch)
	elif i in [5,6,7]:sound(["perfect","perfect","heal"][i-5],-4)
	else:sound("open",-9)
func mix(delta:float):
	if players.is_empty():return
	hush=maxf(0,hush-delta)
	var want="" if not play_music else ("theme" if not began else ("battle" if page=="fight" and battle!=null and battle.phase not in ["won","lost"] else "night"))
	if page=="song":want=""
	if want!=now_playing:
		now_playing=want
		players.reverse()
		if want!="":
			players[0].stream=tunes[want]
			players[0].play()
	var loud={"theme":-5.0,"night":-9.0,"battle":-8.0,"":-60.0}[now_playing]-(9.0 if hush>0 else 0.0)
	players[0].volume_db=move_toward(players[0].volume_db,loud,delta*(60 if loud>players[0].volume_db else 30))
	players[1].volume_db=move_toward(players[1].volume_db,-60,delta*36)
	if players[1].volume_db<=-59 and players[1].playing:players[1].stop()
func _exit_tree():
	for p in players+bank:
		p.stop()
		p.stream=null
	super._exit_tree()

# ---- drawing helpers -----------------------------------------------------------------------------------
func use_layer(id:String):ink=layers[id].commands
func icon(id:String,p:Vector2,h:float,a:=1.0,rot:=0.0,w:=0.0):
	if not assets.has(id):return
	var dims:Vector2=assets[id].get_size()
	ink.append([id,p.x,p.y,w if w!=0 else h*dims.x/dims.y,h,a,rot])
func label(s:String,x:float,y:float,size:int=24,w:int=900,col:="#45242e"):
	if col in [BROWN,"#45242e"]:col=CREAM
	elif col in ["#91416a","#80513c","#237060"]:col=HONEY
	ink.append(["$",s,x,y,size,w,col])
func text_right(s:String,x:float,y:float,size:int,w:int,col:=CREAM):ink.append(["$",s,x,y,size,w,col,HORIZONTAL_ALIGNMENT_RIGHT])
func fit(s:String,size:int,w:float)->int:
	while size>12 and overlay.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:size-=1
	return size
func rows(s:String,w:float,size:int)->Array:
	var out=[]
	var row=""
	for token in s.split(" "):
		if row!="" and overlay.font.get_string_size(row+" "+token,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:
			out.append(row)
			row=""
		row+=(" " if row!="" else "")+token
	out.append(row)
	return out
func shine(id,p:Vector2,w:float,h:float,col:Color,turn:=0.0,flat:=1.0):
	layers.lights.commands.append([id,p.x,p.y,w,h,1,turn,col,flat])
func front_picture(id,p,w,h,col,turn):layers.front.commands.append([id,p.x,p.y,w,h,1,turn,col])
func card(x,y,w,h,r,fill,edge=EDGE,bw=2,shine="",blur=0):
	if shine=="":ink.append(["s",x,y,w,h,r,fill,edge,bw])
	else:ink.append(["s",x,y,w,h,r,fill,edge,bw,shine,blur])
func frame(id,x,y,w,h,a=1.0):
	var m=MASK[id]
	ink.append(["9",id,x,y,w+2*m[0],h+2*m[0],a,m[1]])
func bar(x,y,w,h,part,col,t=""):
	part=clampf(part,0,1)
	card(x,y,w+4,h+4,int(h*.5)+2,"#060b1ef0","#d9b46c",1)
	if part>0:
		var fill=maxf(h,w*part)
		card(x-w*.5+fill*.5,y,fill,h,int(h*.5),col,"#00000000",0)
		card(x-w*.5+fill*.5,y-h*.22,fill-h*.5,h*.3,int(h*.15),"#ffffff4d","#00000000",0)
	if t!="":label(t,x,y-.5,int(h*.86),int(w),"#ffffff")
func slot(x,y,w,h,on):
	var before=ink
	if page in ["sisters","closet"]:use_layer("back")
	if on:card(x,y,w,h,14,"#1d2444f5","#ffcf68",3,"#ffb63c88",14)
	else:card(x,y,w,h,14,"#0a1533eb","#c79a52",2)
	ink=before
func panel_at(x,y,w,h):
	card(x,y,w,h,28,"#0b1534f4",EDGE,3,"#05071ecc",18)
	card(x,y,w-14,h-14,22,"#00000000","#e3b25a55",1)
	for k in 4:
		var d=Vector2.from_angle(PI*.25+k*PI*.5)*sqrt(2.0)
		icon("corner",Vector2(x,y)+d*Vector2(w*.5-32,h*.5-32),60,.95,PI+k*PI*.5)
func title_plate(t,x,y,w):
	icon("plate",Vector2(x,y),w*.32,1,0,w)
	words(t,x,y-1,fit(t,int(w*.1)+4,w*.72),w*.8,CREAM)
func plate(id,x,y,w,h,a=1.0):
	match id:
		"night":card(x,y,w,h,0,"#080a2c"+("%02x"%int(a*255)),"#00000000",0)
		"paper":panel_at(x,y,w,h)
		"plum","ink":frame("box",x,y,w-6,h-6,a)
		"teal","rose","gold":frame("pill_on" if id=="gold" else "pill",x,y,w-18,h-8,a)
		"intro":scenery_title(1.0)
		_:icon(id,Vector2(x,y),h,a,0,w)
func hover(x,y,w,h)->bool:
	if DisplayServer.get_name()=="headless" or busy():return false
	return Rect2(x-w*.5,y-h*.5,w,h).has_point(get_viewport().get_mouse_position())
func btn(t,x,y,w,fn,id="ink",h=62,size=23):
	frame("pill_on" if id=="gold" or hover(x,y,w,h) else "pill",x,y,w-18,h-8)
	words(t,x,y-1,fit(str(t),size,w-44),w-20,HONEY if id=="gold" else CREAM)
	hit(x,y,w,h,fn)
func heading(t):
	card(720,405,1440,810,0,"#080a2c99","#00000000",0)
	panel_at(720,420,1060,660)
	title_plate(t,720,112,470)
	btn("חזרה",720,686,200,close)
func next_sprite()->Sprite2D:
	if used>=pool.size():
		var s=Sprite2D.new()
		layers.dolls.add_child(s)
		pool.append(s)
	var sp=pool[used]
	used+=1
	sp.visible=true
	sp.material=null
	sp.region_enabled=false
	sp.hframes=1
	sp.vframes=1
	sp.frame=0
	sp.offset=Vector2.ZERO
	sp.rotation=0
	sp.modulate=Color.WHITE
	return sp
func doll(i,clip,head,feet:Vector2,k:float,tone:=Color.WHITE,t:=0.0,down:=false,outfit:=-1):
	var sp=next_sprite()
	sp.texture=sisters[i].sheets[clip+str(i)]
	sp.hframes=8 if clip=="idle" else 12
	sp.vframes=8
	sp.frame_coords=Vector2i(int(t*(5 if clip=="idle" else 18))%sp.hframes,head)
	sp.offset=Vector2(0,-122)
	sp.position=feet
	sp.scale=Vector2(k,k)
	sp.modulate=tone
	sp.material=cloth(i,state.outfit[i] if outfit<0 else outfit)
	if down:
		sp.rotation=-1.35
		sp.position+=Vector2(70,-14)
func prop(id,p:Vector2,h:float,tone:=Color.WHITE,turn:=0.0,flip:=false):
	var sp=next_sprite()
	sp.texture=assets[id]
	sp.position=p
	sp.scale=Vector2(-1 if flip else 1,1)*h/sp.texture.get_height()
	sp.rotation=turn
	sp.modulate=tone
	return sp
func weapon(i,p:Vector2,long:float,turn:float,tone:=Color.WHITE,flip:=false,n:=-1):
	if n<0:n=state.arms[i]
	if i==0 and n==2:long*=.45
	var sp=prop("w%d%d"%[i,n],p,long,tone,turn,flip)
	sp.offset=Vector2(0,-sp.texture.get_height()*(.5-[.38 if n!=2 else .5,.1,.5][i]))

# ---- title ---------------------------------------------------------------------------------------------
func scenery_title(a:float):
	var t=clock-title_at
	var k=1.035+.035*cos(minf(PI,t/12.0*PI))
	use_layer("back")
	icon("scene_title",Vector2(720+sin(t*.11)*6,405),810*k,a,0,1440*k)
	var pin=func(x,y):return (Vector2(x,y)*.8612-Vector2(720,405))*k+Vector2(720+sin(t*.11)*6,405)
	for n in 8:
		var s=[[1040,62],[1185,45],[1121,80],[1142,130],[1008,107],[1230,20],[865,352],[430,205]][n]
		var beat_n=pow(maxf(0,sin(t*1.3+n*1.9)),3)
		shine("fx_spark",pin.call(s[0],s[1]),62+70*beat_n,62+70*beat_n,Color(1,.9,.62,.35+.6*beat_n),t*.15)
	shine("fx_glow",pin.call(1368,497),210+26*sin(t*2.1),210+26*sin(t*2.1),Color(1,.82,.36,.55))
	shine("fx_glow",pin.call(880,330),250,250,Color(1,.78,.34,.26+.10*sin(t*1.7)))
	shine("fx_glow",pin.call(1520,430),430,430,Color(1,.62,.28,.22+.06*sin(t*.7)))
	for n in 9:
		var q=fposmod(t*.16+n*.111,1.0)
		var at_y=lerpf(350,90,q)
		shine("fx_spark",pin.call(870+sin(q*9+n)*46*(1-q*.3),at_y),30,30,Color(1,.86,.5,sin(q*PI)*.9),t+n)
	var shot=fposmod(t,11.0)
	if shot<.9:
		var sp=pin.call(700+shot*520,40+shot*170)
		shine("fx_arrow",sp,240,30,Color(.8,.9,1,sin(shot/.9*PI)),.31)
	use_layer("front")
	for n in 20:
		var px=fposmod(n*213.7-t*(16+n%5*7),1500)-30
		var py=fposmod(n*131.3+t*(13+n%4*6),860)-25
		icon("petal",Vector2(px,py+sin(t+n)*14),8+n%8,.62,t*.8+n)
func title_ui():
	scenery_title(1.0)
	var t=clock-title_at
	if not gate_open and not quick():
		var a=clampf((t-2.3)/1.3,0,1)
		if a>0:
			var pulse=a*(.72+.28*sin((t-2.3)*2.3))
			use_layer("back")
			icon("shade_left",Vector2(720,722),96,a*.0)
			use_layer("front")
			icon("divider",Vector2(333,548),16,a*.9,0,360)
			label("לחצי כדי להמשיך",333,590,34,520,Color(1,.95,.8,pulse).to_html())
			icon("divider",Vector2(333,632),16,a*.9,0,360)
			shine("fx_glow",Vector2(333,590),560,120,Color(1,.75,.3,.20*pulse))
		hit(720,405,1440,810,open_gate)
		return
	var m=1.0 if quick() else clock-menu_at
	use_layer("back")
	icon("shade_left",Vector2(330,405),810,minf(1,m*1.6)*.34,0,680)
	use_layer("front")
	var list=[["המשך המסע",start.bind(false)]] if saved else []
	list.append(["משחק חדש",open_ui.bind("confirm") if saved else start.bind(true)])
	list.append(["אלבום זיכרונות",show_menu.bind("album")])
	list.append(["הגדרות",show_menu.bind("settings")])
	list.append(["יציאה",quit_game])
	for n in list.size():
		var k=clampf((m-.1-n*.09)/.5,0,1)
		k=1-pow(1-k,3)
		if k<=0:continue
		var y=319+n*76
		var x=332-(1-k)*150
		var on=n==0 or hover(x,y,330,60)
		if n==0:shine("fx_glow",Vector2(x,y),470,150,Color(1,.7,.25,.30*k+.06*sin(clock*2)))
		icon("plate_on" if on else "plate",Vector2(x,y),(104 if on else 93)*(1.0 if n>0 else 1.04),k,0,(330 if on else 300)*(1.0 if n>0 else 1.04))
		label(list[n][0],x-(12 if on else 0),y-1,27 if n>0 else 30,260,Color(1,.95,.82,k).to_html())
		if k>.7:hit(x,y,310,64,list[n][1])
	if m>.9:btn("סוד המעיין",1318,768,180,valley,"ink",46,18)
func open_gate():
	if clock-title_at<1.2:return
	gate_open=true
	menu_at=clock
	sound("start",-3)

# ---- field ---------------------------------------------------------------------------------------------
func atmosphere():
	var cam=$Follow.position
	for L in land.get("lights",[]):
		var p=screen(Vector2(L[0],L[1]))
		var r=L[2]*zoom_factor*2.1
		if p.x<-r or p.x>1440+r or p.y<-r or p.y>810+r:continue
		var f=.86+.1*sin(clock*2.3+L[0])+.05*sin(clock*7.1+L[1])
		shine("fx_glow",p,r,r,[Color(1,.66,.24,.62),Color(1,.5,.7,.5),Color(.35,.62,1,.4)][int(L[3])]*Color(1,1,1,f))
	for tag in things:
		if art_of(tag) in ["lamp","star","spark","feather","spool","book","chest"] and things[tag].visible:
			var h=things[tag].get_meta("height")*zoom_factor
			var p=screen(spot(tag))-Vector2(0,h*.55)
			var col=Color(1,.72,.3,.42) if art_of(tag)!="feather" else Color(.6,.8,1,.45)
			shine("fx_glow",p,h*2.3,h*2.3,col)
			if int(clock*2+p.x)%3==0:shine("fx_spark",p+Vector2(sin(clock*3+p.x)*h*.4,cos(clock*2)*h*.3),26,26,Color(1,.95,.7,.8))
	var flies=30 if area>0 else 9
	for i in flies:
		var wx=fposmod(i*433.0+sin(clock*.3+i)*90-cam.x*.96,1600)-80
		var wy=fposmod(i*277.0+cos(clock*.37+i*2)*70-cam.y*.96,900)-45
		var b=pow(maxf(0,sin(clock*(.8+i%4*.23)+i*1.9)),2)
		shine("fx_glow",Vector2(wx,wy),30,30,Color(1,.86,.42,b*.95) if i%3 else Color(.6,.9,1,b*.8))
	if weather==5:card(720,405,1440,810,0,"#070722a0","#00000000",0)
	if weather==3:
		for i in 8:icon("cloud",Vector2(fmod(clock*37+i*387,2210)-310,47+i*112),380,.16,0,876)
	if area>0:
		for i in (30 if weather in [1,2,4] else 12):
			var x=fposmod(i*279+cos(clock+i)*40+(clock*194 if weather==1 else clock*9),1480)-20
			var y=fposmod(i*197+clock*[14,15,119,10,61,9][weather],850)-20
			if weather==2:shine("fx_spark",Vector2(x,y),24+i%9,24+i%9,Color(1,.9,.6,.75))
			else:icon("cloud" if weather==4 else "petal",Vector2(x,y),7+i%8,.5,clock*.5+i)
	if glow>0:shine("fx_glow",screen(hero().position)-Vector2(0,60),620,620,Color(1,.85,.5,.4))
	icon("vignette",Vector2(720,405),812,.62,0,1444)
func field_ui():
	atmosphere()
	var me=screen(hero().position)
	if truce>0 and not prowl.is_empty():shine("fx_glow",me-Vector2(0,50),240,240,Color(.6,.8,1,.16))
	for j in state.held:
		var p=screen(sisters[j].position)
		frame("pill",p.x,p.y-172,104,28)
		words("מחזיקה",p.x,p.y-173,16,100,HONEY)
		if active not in state.held:
			var b=me
			shine("starline",(p+b)*.5-Vector2(0,60),p.distance_to(b),9,Color(1,.85,.45),(b-p).angle())
	if relay>0 and active==1:icon("scooter",me+Vector2(30,0),76,.95)
	if not path.is_empty():shine("fx_ring",screen(path[-1]),70,70,Color(1,.8,.4,.8),clock,.4)
	if page!="":return
	for tag in things:
		if not things[tag].visible or tag=="bird" or tag=="ginger" or tag.begins_with("lock"):continue
		var p=screen(spot(tag))
		var h=things[tag].get_meta("height")*zoom_factor
		world_hits.append([Rect2(p.x-maxf(38,h*.5),p.y-h-23,maxf(76,h),h+48),navigate.bind(tag)])
		if tag=="main" and obj() in ["battle","peace"]:
			for n in 5:
				var q=fposmod(clock*.5+n*.2,1)
				layers.back.commands.append(["fx_smoke",p.x+sin(n*2.4+clock)*h*.42,p.y-h*(.1+q),h*(.7+q*.4),h*(.7+q*.4),1,n+clock*.3,Color(.28,.12,.52,.75*sin(q*PI))])
		if (tag=="main" and not racing) or tag==highlighted:
			if tag!="main":shine("fx_ring",p,120,120,Color(.6,.85,1,.75),-clock*.6,.38)
			var high=p-Vector2(0,h+34+sin(clock*4)*6)
			var arrow=high.clamp(Vector2(60,150),Vector2(1140,620))
			icon("i_goldstar" if arrow.distance_to(high)<60 else "arrow",arrow,38,1,sin(clock*2)*.15 if arrow.distance_to(high)<60 else (p-arrow).angle()-PI/2)
			shine("fx_glow",arrow,96,96,Color(1,.8,.35,.6))
			hit(arrow.x,arrow.y,65,64,guide if tag=="main" else navigate.bind(tag))
	hud()
func hud():
	# little world in a compass ring
	var reach=560.0
	var r=86.0
	var eye=(hero().position/extent)
	var half=Vector2(reach,reach)/extent
	eye=eye.clamp(half,Vector2.ONE-half)
	ink.append(["c","dream"+str(area),1322,104,r,eye.x,eye.y,half.x,half.y])
	var dot=func(world:Vector2):
		var d=(world/extent-eye)/half*r
		return Vector2(1322,104)+d.limit_length(r-12)
	if things.has("main") and not racing:
		var m=dot.call(spot("main"))
		icon("i_goldstar",m,22+3*sin(clock*4))
		shine("fx_glow",m,46,46,Color(1,.8,.3,.8))
	for p in prowl:
		if p.node.visible:
			var m=dot.call(p.node.position)
			if m.distance_to(Vector2(1322,104))<r-13:card(m.x,m.y,9,9,4,"#9a5cff","#e8d8ff",1)
	var here=dot.call(hero().position)
	icon("arrow",here,24,1,[0,-PI*.25,-PI*.5,-PI*.75,PI,PI*.75,PI*.5,PI*.25][hero().heading])
	icon("compass_ring",Vector2(1322,104),208)
	hit(1322,104,180,180,open_ui.bind("map"))
	# the quest
	var mission=q[6]+("  "+str(trail)+"/3" if obj()=="gather" else "")
	if racing:mission=NAMES[checkpoint]+" אל הניצוץ • "+str(ceili(remaining))
	elif gate>0:mission="השער ייסגר בעוד "+str(ceili(gate))
	frame("box",1298,256,262,94,.95)
	icon("sprig",Vector2(1404,234),15,.95)
	icon("sprig",Vector2(1192,234),15,.95,0,-38)
	words(ZONES[area],1298,234,fit(ZONES[area],23,160),180,CREAM)
	icon("divider",Vector2(1298,255),8,.8,0,230)
	words(mission,1298,277,fit(mission,18 if not large else 20,236),250,HONEY if required()<0 or required()==active else "#ffb3cf")
	hit(1298,256,262,94,guide)
	for i in 3:
		var y=358+i*95
		var on=active==i
		frame("box_on" if on else "box",1308,y,232,80,.95)
		icon("chip"+str(i),Vector2(1234,y),70)
		text_right(NAMES[i],1340,y-24,20,136,CREAM)
		words(str(level(i)),1290,y-24,15,50,HONEY)
		icon("i_heart2",Vector2(1283,y+3),13)
		bar(1349,y+3,110,14,float(state.hp[i])/hpmax(i),"#5dbb63",str(state.hp[i])+"/"+str(hpmax(i)))
		icon("sparkle",Vector2(1283,y+25),14)
		bar(1349,y+25,110,14,float(state.mp[i])/mpmax(i),"#4b94dd",str(state.mp[i])+"/"+str(mpmax(i)))
		hit(1308,y,232,86,choose.bind(i) if not on else open_sisters)
	btn("החלפה",1308,634,164,next_sister,"ink",46,20)
	# the belt
	var belt=[["i_pack2","תיק",inventory],["chip"+str(active),"אחיות",open_sisters],["i_compass2","מפה",open_ui.bind("map")],["i_book2","יומן",open_ui.bind("journal")],["i_star2","כוח",cast]]
	if state.bird:belt.append(["i_parrot","דודידו",open_ui.bind("help")])
	var wide=belt.size()*94+28
	frame("bar",700,741,wide,90,.96)
	for n in belt.size():
		var x=700+(belt.size()-1)*47-n*94
		var up=hover(x,741,90,86)
		icon(belt[n][0],Vector2(x,726-(4 if up else 0)),50 if up else 46)
		if up:shine("fx_glow",Vector2(x,726),110,110,Color(1,.8,.4,.4))
		words(belt[n][1],x,767,17,92,HONEY if up else CREAM)
		if n>0:ink.append(["l",Vector2(x+47,712),Vector2(x+47,770),"#d9ab5a66",1.0])
		hit(x,741,92,90,belt[n][2])
	frame("pill",180,757,316,42,.95)
	icon("i_heart2",Vector2(44,757),22)
	bar(116,757,112,17,float(state.hp[active])/hpmax(active),"#5dbb63",str(state.hp[active])+"/"+str(hpmax(active)))
	icon("sparkle",Vector2(206,757),26)
	words(str(state.spark)+" ניצוצות",268,756,18,120,CREAM)
	round_btn("gear",48,46,62,open_ui.bind("pause"))
	var tag=nearby()
	if tag!="" and not racing:
		var verb={"main":q[6],"store":"חנות החלומות","save":"מנוחה ושמירה","chest":"פתיחת התיבה","guest":"שיחה","friend":"שיחה","gift":"לקיחת המתנה","memory":"קריאת הזיכרון","race":"מרוץ שליחות","rare":"יצור נדיר"}.get(tag,"איסוף")
		btn(verb,700,655,maxf(220,overlay.font.get_string_size(verb,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+90),use,"gold",56,22)
	if DisplayServer.is_touchscreen_available():
		icon("stick",Vector2(141,600),180,.8)
		icon("thumb",Vector2(141,600)+drag*63,76,.9)
		btn("קפיצה",1020,742,130,hop,"ink",58,20)
	if route_title>0:
		var a=clampf(minf(route_title,3.4-route_title)*1.6,0,1)
		icon("branch",Vector2(640,206),34,a,0,540)
		label(ZONES[area],640,166,46,700,Color(1,.95,.82,a).to_html())
		if area>1:label(str(state.stars)+" מתוך 5 כוכבים דולקים",640,244,20,500,Color(1,.85,.54,a).to_html())
	if clock<note_until:
		var a=minf(1,(note_until-clock)*3)
		var y=655 if tag=="" else 594
		frame("pill",700,y,minf(820,overlay.font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+80),44,a)
		label(note,700,y-1,20,800,Color(1,.95,.82,a).to_html())
func next_sister():choose((active+1)%3)
func open_sisters():
	back_to=""
	slot_open=""
	open_ui("sisters")

# ---- talking -------------------------------------------------------------------------------------------
func dialog_ui():
	var k=clampf((clock-line_at)/.28,0,1)
	k=1-pow(1-k,3)
	var y=662+(1-k)*60
	card(720,405,1440,810,0,"#08082433","#00000000",0)
	panel_at(720,y,1160,214)
	var girl=NAMES.find(speaker)
	if girl>=0:
		card(1180,y-8,214,168,18,"#1a2150ff",EDGE,3,"#ffb83c55",10)
		icon("bust"+str(girl),Vector2(1180,y-8),162,1,0,206)
	else:
		shine("fx_glow",Vector2(1180,y-20),290,290,Color(.6,.6,1,.28))
		icon(FACES.get(speaker,"sailor" if speaker=="ספן השמיכות" else "child"),Vector2(1180,y-14+sin(clock*2)*3),196)
	frame("pill_on",900,y-106,230,46)
	words(speaker,900,y-107,25,220,HONEY)
	var size=29 if large else 26
	var list=rows(line,800,size)
	var left=int((clock-line_at-.15)*46) if not quick() else 9999
	for n in list.size():
		var part=list[n].left(maxi(0,left))
		left-=list[n].length()
		text_right(part,640,y-18+(n-(list.size()-1)*.5)*size*1.42,size,820,CREAM)
	if said():
		icon("sparkle",Vector2(196,y+72+sin(clock*4)*4),30,1,clock)
		words("המשך",250,y+72,17,90,HONEY)
	hit(720,405,1440,810,tap_dialog)
func said():return quick() or (clock-line_at-.15)*46>=line.length()
func tap_dialog():
	if said():close()
	else:line_at=clock-100

# ---- the sisters' screen -------------------------------------------------------------------------------
func sisters_ui():
	var i=active
	use_layer("back")
	icon("scene_sisters",Vector2(720,405),810,1,0,1440)
	panel_at(830,408,584,624)
	var t=clock
	for n in 3:
		var y=239+n*175
		card(1263,y,192,158,18,"#1a1e4aff","#ffcf68" if n==i else "#c79a52",4 if n==i else 2,"#ffb63c99" if n==i else "#05071e88",20 if n==i else 8)
		icon("bust"+str(n),Vector2(1263,y-4),142,1,0,182)
		frame("pill",1263,y+58,116,28)
		words(NAMES[n],1263,y+57,19,110,HONEY if n==i else CREAM)
		hit(1263,y,200,166,select_sister.bind(n))
	var tall=[641,600,500][i]
	var bob=sin(t*1.4)*3
	var sp=prop("hero"+str(i),Vector2([347,318,318][i],[697,700,700][i]-tall*.5+bob*.3),tall)
	sp.material=cloth(i,state.outfit[i],true)
	shine("fx_rune",Vector2(312,678),410,410,Color(1,.78,.32,.55),t*.25,.24)
	var gx=[120,140,150][i]
	shine("fx_glow",Vector2(gx,330+bob*2),250,250,Color(Gear.GLOW[i],.55))
	weapon(i,Vector2(gx,330+bob*3+[60,52,0][i]),[210,140,190][i],.18+sin(t)*.05)
	for n in 10:
		var q=fposmod(t*.22+n*.1,1)
		shine("fx_spark",Vector2(312+sin(n*2.2+t*.4)*170,690-q*420),34,34,Color(1,.86,.5,sin(q*PI)*.9),t+n)
	use_layer("front")
	icon("sprig",Vector2(978,132),22)
	icon("sprig",Vector2(682,132),22,1,0,-55)
	words(NAMES[i],830,130,38,240,CREAM)
	card(830,170,206,30,15,"#ecd29a","#fff3cd",1)
	ink.append(["$",Gear.ROLE[i]+" • דרגה "+str(level(i)),830,169,17,200,"#3a2140"])
	var xp=fmod(state.xp[i],6)/6.0
	for n in 3:
		var y=212+n*36
		icon(["i_heart2","sparkle","i_openbook"][n],Vector2(1076,y),[24,28,22][n])
		text_right(["חיים","כוח","ניסיון"][n],1010,y,20,90)
		words([str(state.hp[i])+"/"+str(hpmax(i)),str(state.mp[i])+"/"+str(mpmax(i)),""][n],914,y,19,110)
		bar(744,y,236,15,[float(state.hp[i])/hpmax(i),float(state.mp[i])/mpmax(i),xp][n],["#f0607f","#4fa3ea","#ffcf6a"][n])
	words("התקפה "+str(stat(i,"atk"))+"   •   הגנה "+str(stat(i,"def"))+"   •   מהירות "+str(stat(i,"spd")),830,318,19,540,HONEY)
	icon("divider",Vector2(830,341),13,1,0,520)
	if slot_open=="":
		frame("pill",830,366,170,30)
		words("יכולות",830,365,20,160)
		for n in 3:
			var s=Gear.SKILLS[i][n]
			var y=414+n*56
			var ok=skill_open(i,n)
			frame("pill",830,y,486,44,1.0 if ok else .6)
			icon(SKILL_PIC[i][n],Vector2(1036,y),42,1.0 if ok else .35)
			words(s[0] if ok else "יתגלה בהמשך",930,y,19,150,HONEY)
			words(s[4] if ok else "",754,y,14,224)
			if ok:words(str(s[1]),622,y,17,50,"#9cd0ff")
	else:picker(i)
	icon("divider",Vector2(830,573),13,1,0,520)
	for n in 3:
		var kind=["arms","outfit","wear"][n]
		var x=1000-n*170
		var on=slot_open==kind
		frame("pill",x,596,112,26)
		words(["נשק","לבוש","קמע"][n],x,595,17,100)
		slot(x,656,104,86,on)
		var now=state[kind][i]
		if kind=="arms":icon("w%d%d"%[i,now],Vector2(x,656),74 if not (i==0 and now==2) else 44,1,.5)
		elif kind=="outfit":doll_slot(i,now,Vector2(x,656),80)
		else:icon(Gear.CHARMS[now][1],Vector2(x,656),60,1.0 if now>0 else .35)
		hit(x,650,130,120,open_slot.bind(kind))
	hit(50,48,70,70,close)
	hit(720,762,330,70,close)
func doll_slot(i,n,p:Vector2,h:float):
	# a head-to-knee window cut from the idle sheet, wearing the outfit
	var sp=next_sprite()
	sp.texture=sisters[i].sheets["idle"+str(i)]
	sp.region_enabled=true
	sp.region_rect=Rect2(48,[56,86,112][i],144,[178,166,150][i])
	sp.position=p
	sp.scale=Vector2.ONE*h/sp.region_rect.size.y
	sp.material=cloth(i,n)
func select_sister(i):
	active=i
	slot_open="" if slot_open=="" else slot_open
	footsteps.clear()
	sound("open",-8)
func open_slot(kind):
	slot_open="" if slot_open==kind else kind
	sound("open",-8)
func picker(i):
	var kind=slot_open
	var table=Gear.ARMS[i] if kind=="arms" else (Gear.OUTFITS[i] if kind=="outfit" else Gear.CHARMS)
	var owned=state.arsenal[i] if kind=="arms" else (state.wardrobe[i] if kind=="outfit" else state.owned)
	var count=table.size()
	var gap=132 if count==4 else 90
	var show=state[kind][i]
	for n in count:
		var x=830+(count-1)*gap*.5-n*gap
		var have=n in owned and not (kind=="wear" and n==2 and i!=1)
		var over=hover(x,430,gap-10,110)
		if over:show=n
		slot(x,430,gap-12,104,state[kind][i]==n)
		if kind=="arms":icon("w%d%d"%[i,n],Vector2(x,430),86 if not (i==0 and n==2) else 56,1.0 if have else .25,.45)
		elif kind=="outfit":
			doll_slot(i,n,Vector2(x,430),94)
			if not have:card(x,430,gap-12,104,14,"#0a1533c8","#00000000",0)
		else:icon(Gear.CHARMS[n][1],Vector2(x,430),54,1.0 if have else .25)
		if not have:words("בחנות" if kind!="wear" or n in [1,2,3] else "במסע",x,470,14,90,"#b9b2d6")
		hit(x,430,gap-8,108,equip.bind(kind,i,n))
	words(table[show][0],830,502,21,500,HONEY)
	words(gear_words(kind,i,show),830,530,16,520,CREAM)
func gear_words(kind,i,n)->String:
	if kind=="wear":return Gear.CHARMS[n][2]
	var row=(Gear.ARMS if kind=="arms" else Gear.OUTFITS)[i][n]
	var bits=[]
	var names=["התקפה","כוח","מהירות"] if kind=="arms" else ["הגנה","חיים","כוח","מהירות"]
	for k in names.size():
		if row[k+1]>0:bits.append("+"+str(row[k+1])+" "+names[k])
	return (" • ".join(bits)+"  —  " if not bits.is_empty() else "")+row[row.size()-1]

# ---- bag and shop --------------------------------------------------------------------------------------
func goods(shop:bool)->Array:
	var out=[]
	var t=clampi(tab,0,4)
	if t==0:
		out.append({"pic":"i_loaf","name":"לחם חם","info":"מחזיר 60 חיים ועוד קצת","num":state.bread,"act":purchase.bind(0) if shop else consume.bind("bread"),"verb":"קנייה • 3 ניצוצות" if shop else "לתת ל"+NAMES[active]})
		out.append({"pic":"i_potion","name":"טיפת טל","info":"מחזירה 35 כוח","num":state.dew,"act":purchase.bind(1) if shop else consume.bind("dew"),"verb":"קנייה • 5 ניצוצות" if shop else "לתת ל"+NAMES[active]})
		if shop:return out
		out.append({"pic":"i_compass2","name":"מצפן הנוצות","info":"מסמן נוצה נסתרת באזור","num":1,"act":secret_map,"verb":"סימון נוצה"})
		for row in [["i_feather","נוצות דודידו","25 נוצות מחזקות את דודידו לגמרי","feather"],["i_thread","חוטי חלום","חוטים שנשארו מהרפסודה","thread"],["i_redbutton","כפתורי כוכב","התופרת אוהבת אותם במיוחד","button"],["i_goldstar","כוכבי החלומות","הכוכבים הגדולים שהדלקתן","stars"],["i_heart2","לבבות אחריות","מתנה מכל מי שעזרתן לו","heart"],["i_key2","אבני צוות","פותחות תיבות שרק יחד אפשר לפתוח","stone"]]:
			if state[row[3]]>0:out.append({"pic":row[0],"name":row[1],"info":row[2],"num":state[row[3]]})
		for id in state.items:out.append({"pic":id,"name":{"book":"ספר הכוכבים","scooter":"הקורקינט","doll":"הבובה"}.get(id,"מזכרת"),"info":"חפץ אהוב מהבית","num":1})
	elif t in [1,2]:
		var kind="arms" if t==1 else "outfit"
		for i in 3:
			var table=(Gear.ARMS if t==1 else Gear.OUTFITS)[i]
			var owned=(state.arsenal if t==1 else state.wardrobe)[i]
			for n in table.size():
				var have=n in owned
				if shop==have and not (shop and have) or (shop and n==0):continue
				var price=table[n][4 if t==1 else 5]
				var g={"name":table[n][0],"info":gear_words(kind,i,n),"who":i,"on":state[kind][i]==n,"act":buy.bind(kind,i,n) if shop else equip.bind(kind,i,n),"verb":(("בשימוש" if state[kind][i]==n else "לבחור") if have else "קנייה • "+str(price)+" ניצוצות") if shop else ("בשימוש" if state[kind][i]==n else "לבחור"),"locked":shop and stage<Gear.TIER_FROM[n],"tag":str(price) if shop and not have else ""}
				if t==1:g["pic"]="w%d%d"%[i,n]
				else:g["doll"]=[i,n]
				out.append(g)
	elif t==3:
		for n in range(1,6):
			var have=n in state.owned
			if shop and n>3 or (not shop and not have):continue
			out.append({"pic":Gear.CHARMS[n][1],"name":Gear.CHARMS[n][0],"info":Gear.CHARMS[n][2],"on":n in state.wear,"act":purchase.bind(n+1) if shop and not have else equip.bind("wear",1 if n==2 else active,n),"verb":["","קנייה • 10 ניצוצות","קנייה • 12 ניצוצות","קנייה • 2 כפתורים"][n] if shop and not have else "לענוד על "+NAMES[1 if n==2 else active]})
	else:
		for id in state.friends:out.append({"pic":Gear.FOES[id][1] if Gear.FOES.has(id) else id,"name":Gear.FOES[id][0] if Gear.FOES.has(id) else "חבר","info":"השתחרר מהצל בזכותכן"})
	return out
func chest_ui(shop:bool):
	use_layer("back")
	icon("scene_bag",Vector2(720,405),810,1,0,1440)
	card(718,424,1128,634,30,"#0a1634","#00000000",0)
	icon("close",Vector2(163,108),58)
	if shop:
		card(720,50,420,74,30,"#0b1230f0",EDGE,2,"#05071ecc",14)
		words("חנות החלומות",720,46,42,420,CREAM)
	use_layer("front")
	hit(163,108,70,70,close)
	var names=["פריטים","נשקים","בגדים","קמעות","חברים"]
	var count=4 if shop else 5
	if tab>=count:tab=count-1
	for n in count:
		var x=1204-n*130
		frame("pill_on" if tab==n else "pill",x,146,108,40)
		words(names[n],x,145,20,110,HONEY if tab==n else CREAM)
		hit(x,146,126,52,set_tab.bind(n))
	var list=goods(shop)
	pickd=clampi(pickd,0,maxi(0,list.size()-1))
	for n in 20:
		var x=1204-(n%5)*129.5
		var y=244+(n/5)*117
		use_layer("back")
		slot(x,y,118,106,n==pickd and not list.is_empty())
		use_layer("front")
		if n>=list.size():continue
		var g=list[n]
		if g.has("doll"):doll_slot(g.doll[0],g.doll[1],Vector2(x,y),92)
		else:
			var tex=assets[g.pic].get_size()
			icon(g.pic,Vector2(x,y-2),minf(80,84*tex.y/tex.x),.4 if g.get("locked",false) else 1.0,.45 if tab==1 else 0.0)
		if g.has("who"):icon("chip"+str(g.who),Vector2(x+42,y-36),28)
		if g.get("on",false):icon("sparkle",Vector2(x-42,y-36),28,1,clock)
		if g.has("num"):words(g.num,x-38,y+34,21,50,CREAM)
		if g.get("tag","")!="":words(g.tag,x-34,y+35,18,60,HONEY)
		hit(x,y,122,112,choose_good.bind(n))
	ink.append(["l",Vector2(598,146),Vector2(598,636),"#d9ab5a88",1.5])
	icon("sparkle",Vector2(598,378),26)
	if not list.is_empty():
		var g=list[pickd]
		var p=Vector2(375,222)
		shine("fx_glow",p,330,330,Color(1,.75,.35,.42))
		for n in 6:shine("fx_spark",p+Vector2.from_angle(n*1.05+clock*.3)*(104+10*sin(clock*2+n)),24,24,Color(1,.9,.6,.5+.4*sin(clock*3+n)))
		if g.has("doll"):doll(g.doll[0],"idle",[0,0,0,1,0,7][int(clock*.6)%6],p+Vector2(0,96),.92,Color.WHITE,clock,false,g.doll[1])
		else:
			var tex=assets[g.pic].get_size()
			icon(g.pic,p+Vector2(0,sin(clock*1.6)*5),minf(176,200*tex.y/tex.x),1,.4 if tab==1 else 0.0)
		words(g.name,375,344,30,330,CREAM)
		icon("sprig",Vector2(520,344),16)
		icon("sprig",Vector2(230,344),16,1,0,-40)
		icon("divider",Vector2(375,368),9,1,0,300)
		var lines=rows(g.info,390,17)
		for n in lines.size():words(lines[n],375,392+n*23,17,410,CREAM)
		if g.has("act"):btn(g.verb if not g.get("locked",false) else "בהמשך המסע",375,462,300,g.act,"gold" if not g.get("on",false) else "ink",58,21)
	else:
		icon("i_pack2",Vector2(375,230),150,.5)
		words("כאן יחכו הדברים שתמצאו",375,344,22,400)
	if tip!="":words(tip,375,506,17,430,HONEY)
	for i in 3:
		var x=504-i*133
		if i==active:shine("fx_glow",Vector2(x,578),170,170,Color(1,.75,.3,.6))
		icon("round"+str(i),Vector2(x,578),92)
		card(x,628,104,28,14,"#ecd29a" if i==active else "#1a2450","#fff3cd",1)
		ink.append(["$",NAMES[i],x,627,17,100,"#3a2140" if i==active else CREAM])
		bar(x,653,92,8,float(state.hp[i])/hpmax(i),"#5dbb63")
		hit(x,595,124,130,select_wearer.bind(i))
	frame("bar",718,712,800,42)
	icon("sparkle",Vector2(1010,712),30)
	words(str(state.spark)+" ניצוצות",930,711,21,150)
	icon("divider",Vector2(720,712),10,1,0,240)
	icon("i_redbutton",Vector2(540,712),26)
	words(str(state.button)+" כפתורים",470,711,19,140)
func choose_good(n):
	pickd=n
	tip=""
	sound("open",-10)
func book_ui():chest_ui(false)
func fight_ui():
	if battle==null:return
	battle.draw()
	if battle.phase=="menu":btn("נסיגה",92,48,140,retreat,"ink",48,18)
func panels():
	match page:
		"shop","store":chest_ui(true)
		"sisters","closet":sisters_ui()
		_:super.panels()
func sync_ui():
	if layers.is_empty():return
	for id in ["back","lights","front"]:layers[id].commands.clear()
	icons.clear()
	world_hits.clear()
	used=0
	use_layer("front")
	if page=="title":title_ui()
	elif page=="fight":fight_ui()
	elif page in ["bag","sisters","closet","shop","store"]:panels()
	else:
		if not began:scenery_title(1.0)
		else:field_ui()
		use_layer("front")
		if page!="":panels()
	for n in range(used,pool.size()):pool[n].visible=false
	for id in ["back","lights","front"]:layers[id].queue_redraw()
func push(at_point:Vector2,id:int):
	click_at=at_point
	if busy():return
	if page=="fight" and battle!=null and battle.phase=="act":
		battle.tap()
		return
	super.push(at_point,id)
func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if busy():return
		var k=e.physical_keycode if e.physical_keycode else e.keycode
		var accept=k in [KEY_ENTER,KEY_SPACE,KEY_E]
		var i=k-KEY_1
		if page=="title" and not gate_open:
			open_gate()
			return
		if page=="dialog" and accept:
			tap_dialog()
			return
		if page=="" and k==KEY_C:
			open_sisters()
			return
		if page=="sisters" and (k==KEY_C or i in [0,1,2]):
			if k==KEY_C:close()
			else:select_sister(i)
			return
		if page=="fight" and battle!=null:
			click_at=Vector2(720,330)
			if battle.phase=="act":
				if accept:battle.tap()
			elif battle.phase in ["won","lost"]:
				if accept:battle.done()
			elif battle.phase=="menu":
				if k==KEY_ESCAPE:
					if battle.menu=="root":retreat()
					else:battle.back()
				elif battle.menu=="root" and accept:battle.pick(0)
				elif battle.menu=="root" and i>=0 and i<6:battle.pick(i)
				elif battle.menu=="skill" and i>=0 and i<3:battle.skill(i)
				elif battle.menu=="item" and i in [0,1]:battle.item(["bread","dew"][i])
				elif battle.menu=="aim":
					var list=battle.alive(1)
					if accept:battle.target(list[0])
					elif i>=0 and i<list.size():battle.target(list[i])
			return
	super._unhandled_input(e)
