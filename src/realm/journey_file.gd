extends RefCounted
## v3 documents are shared by native files, browser slots and account backups.
const DB=preload("res://src/realm/db.gd")
const Together=preload("res://src/realm/together.gd")
const MAX_BYTES=262144
const ROOMS=["village","home","bakery","smithy","observatory","inn","potions","market","hall","bedroom"]

static func number(v,limit:=1.0e12)->bool:
	return (v is float or v is int) and is_finite(v) and v>=0 and v<=limit
static func whole(v,limit:=1000000000)->bool:
	return number(v,limit) and floor(v)==v
static func location(id)->bool:
	return id is String and (id in ROOMS or id in DB.REGION or DB.DEN.has(id) or (id.begins_with("lair_") and id.substr(5) in DB.REGION))
static func position_ok(id,p)->bool:
	if not location(id) or not p is Array or p.size()!=2:return false
	var path="res://data/maps/%s.json"%id
	if not FileAccess.file_exists(path):return false
	var m=JSON.parse_string(FileAccess.get_file_as_string(path))
	return m is Dictionary and number(p[0],m.w) and number(p[1],m.h)
static func counted(d,allow_completed:=false)->bool:
	if not d is Dictionary:return false
	for k in d:
		if not (k is String or k is StringName) or k.length()>100:return false
		if allow_completed and d[k]==-1:continue
		if not number(d[k]):return false
	return true
static func sister(h)->bool:
	if not h is Dictionary or not whole(h.get("lv"),DB.MAX_LV) or h.lv<1:return false
	for key in ["xp","hp","mp","pts"]:
		if not whole(h.get(key)):return false
	if not h.get("eq") is Array or h.eq.size()!=6:return false
	for slot in 6:
		var e=h.eq[slot]
		if not e is Array or e.size()!=2 or not whole(e[1],DB.MAX_UP):return false
		if slot<5 and e[0]==-1 and e[1]==0:continue
		if not whole(e[0],9):return false
	if not h.get("sk") is Dictionary or not h.get("acc") is Dictionary:return false
	for key in h.sk:
		if not key is String or not key.is_valid_int() or str(int(key))!=key or not whole(int(key),DB.CROWN) or not whole(h.sk[key],DB.MAX_RANK):return false
	if h.has("mas"):                     # what powers specialise in came with the third book
		if not h.mas is Dictionary:return false
		for key in h.mas:if not key is String or not key.is_valid_int() or not whole(int(key),DB.CROWN) or not DB.MASTERY.has(h.mas[key]):return false
	if h.has("use"):                     # how often each power was practiced came with the fourth book
		if not h.use is Dictionary:return false
		for key in h.use:if not key is String or not key.is_valid_int() or not whole(int(key),DB.CROWN) or not whole(h.use[key],99):return false
	for a in DB.ACC:
		var item=h.acc.get(a,"")          # the place for a weapon stone came later
		if not item is String or (item!="" and (not DB.ITEM.has(item) or DB.ITEM[item][2]!=a)):return false
	return true
## Who has joined, and which one to four of them walk together, the leader among them.
static func company(d)->bool:
	for k in ["joined","team"]:
		if not d.get(k) is Array or d[k].is_empty():return false
		for i in d[k].size():
			if not whole(d[k][i],DB.PEOPLE-1) or d[k].count(d[k][i])!=1:return false
	return d.team.size()<=4 and d.team.has(d.lead) and d.team.all(func(i):return d.joined.has(i))
## Only the sisters travel. In journeys saved when friends still walked along, those friends have been helped already:
## they are home now, their keepsakes stay, and whatever they wore goes back into the bag.
static func grow(d:Dictionary)->Dictionary:
	if not d.has("joined"):
		d["joined"]=[0,1,2]
		d["team"]=[0,1,2]
	for i in d.joined:if int(i)>2:d.flags["friend:%d"%int(i)]=1
	for h in d.party.slice(DB.HEROES):
		for a in DB.ACC:
			var item=h.acc.get(a,"")
			if item!="":d.bag[item]=int(d.bag.get(item,0))+1
	d.party=d.party.slice(0,DB.HEROES)
	d.gear=d.gear.filter(func(e):return int(e[0])<DB.HEROES)
	d.joined=d.joined.filter(func(i):return int(i)<DB.HEROES)
	if d.team.any(func(i):return int(i)>=DB.HEROES):d.team=d.joined.duplicate()
	if not d.team.any(func(i):return int(i)==int(d.lead)):d.lead=int(d.team[0])
	for q in d.get("duo",{}).keys():if not Together.COMBO.has(q):d.duo.erase(q)
	for q in d.get("pals",{}).keys():if not q in ["0-1","0-2","1-2"]:d.pals.erase(q)
	for h in d.party:
		for a in DB.ACC:if not h.acc.has(a):h.acc[a]=""
		if not h.sk.has("0"):h.sk["0"]=1
		if not h.has("use"):             # whoever learned before there was practice has had plenty of it
			h["use"]={}
			for k in h.sk:if int(h.lv)>1:h.use[k]=DB.PRACTICE[3]
	Together.remember(d)
	return d
static func valid(d)->bool:
	if not d is Dictionary or d.get("v")!=3 or not d.has("at"):return false
	# A new v3 journey starts at the bedroom spawn, before the first step.
	if not (d.get("map")=="bedroom" and d.at==null) and not position_ok(d.get("map"),d.at):return false
	if not whole(d.get("lead"),DB.PEOPLE-1) or not whole(d.get("seals"),9) or not whole(d.get("coins")) or not whole(d.get("fights")):return false
	if not number(d.get("time")) or not number(d.get("bond"),1.0) or not number(d.get("saved",0),1.0e10):return false
	if not whole(d.get("song",0),19) or not number(d.get("sky_time",0)) or not d.get("track_song",false) is bool:return false
	if not d.get("party") is Array or not d.party.size() in [3,7,DB.PEOPLE]:return false
	if d.has("joined") and d.joined is Array and d.joined.any(func(i):return whole(i) and i>=d.party.size()):return false
	for k in ["pals","duo"]:if d.has(k) and not counted(d[k]):return false
	if d.party.size()==3 and d.lead>2 or (d.party.size()!=3 or d.has("joined")) and not company(d):return false
	for h in d.party:
		if not sister(h):return false
	for k in ["flags","bag","kind","calm","quests"]:
		if not counted(d.get(k),k=="quests"):return false
	for k in d.bag:
		if not DB.ITEM.has(k) or not whole(d.bag[k]):return false
	for k in d.quests:
		if not DB.QUEST.has(k):return false
	for k in ["letters","words","portals","gear","fresh"]:
		if not d.get(k) is Array:return false
	if not d.get("seen",{}) is Dictionary or not d.get("lights",[]) is Array:return false
	for k in d.get("lights",[]):
		if not k in ["0","1","2","3","4"]:return false
	for k in d.letters:
		if not whole(k,DB.LETTERS.length()-1):return false
	for k in d.words:
		if not whole(k,DB.WORDS.size()-1):return false
	for k in d.portals:
		if not k is String or not DB.PIN.has(k):return false
	for k in d.fresh:
		if not k is String or not DB.ITEM.has(k):return false
	for e in d.gear:
		if not e is Array or e.size()!=4 or not whole(e[0],d.party.size()-1) or not whole(e[1],9) or not whole(e[2],5) or not whole(e[3],DB.MAX_UP):return false
	if d.get("rest")!=null:
		if not d.rest is Array or d.rest.size()!=3 or not position_ok(d.rest[0],[d.rest[1],d.rest[2]]):return false
	return true
static func parse(raw:String)->Dictionary:
	if raw.is_empty() or raw.to_utf8_buffer().size()>MAX_BYTES:return {}
	var doc=JSON.new()
	if doc.parse(raw)!=OK or not valid(doc.data):return {}
	return grow(doc.data)
static func read(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>MAX_BYTES:return {}
	return parse(f.get_as_text())
static func load_slot(path:String)->Dictionary:
	var d=read(path)
	return read(path+".previous") if d.is_empty() else d
static func write(path:String,d:Dictionary,backup:=true)->bool:
	var raw=JSON.stringify(d)
	# Validate serialized data so dictionary properties have JSON string keys.
	if parse(raw).is_empty():return false
	var tmp=path+".tmp" if backup else path+".%d.tmp"%Time.get_ticks_usec()
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if not f:return false
	f.store_string(raw)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok or read(tmp).is_empty():return false
	# Never rotate a corrupt primary over the last good copy.
	if backup and not read(path).is_empty():
		if DirAccess.rename_absolute(path,path+".previous")!=OK:return false
	if DirAccess.rename_absolute(tmp,path)!=OK:
		if backup and not FileAccess.file_exists(path) and FileAccess.file_exists(path+".previous"):
			DirAccess.rename_absolute(path+".previous",path)
		return false
	return true
