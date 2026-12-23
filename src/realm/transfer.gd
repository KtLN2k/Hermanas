extends RefCounted
## Only explicit requests move a journey off this device.
const Files=preload("res://src/realm/journey_file.gd")
var g
var incoming={}
var message=""
var pending=false
var callback
var request_id=0
var picker:FileDialog
var outgoing={}

func _init(game):
	g=game
func reset():
	incoming={}
	outgoing={}
	message=""
	pending=false
	request_id+=1
func bridge():
	if not OS.has_feature("web"):return null
	return JavaScriptBridge.get_interface("Hermanas")
func available()->bool:
	var api=bridge()
	return api!=null and api.cloud
func send(action:String):
	if pending or g.busy or g.mode!="field" or g.scr.name!="transfer":return
	if not g.store():
		message="השמירה נכשלה. בדקו שיש מקום פנוי במכשיר."
		return
	outgoing=g.S.duplicate(true)
	var raw=JSON.stringify(outgoing)
	if action=="upload":
		remote("check",raw)
	elif OS.has_feature("web"):
		JavaScriptBridge.download_buffer(raw.to_utf8_buffer(),filename(),"application/json")
		message="קובץ הגיבוי נשלח להורדה. בדקו בתיקיית ההורדות."
	else:dialog(true)
func filename()->String:
	return "Hermanas-%d-%s.json"%[int(g.conf.slot)+1,Time.get_datetime_string_from_system().replace(":","-")]
func receive(action:String):
	if pending or g.busy or g.mode!="title" or g.scr.name!="transfer":return
	if action=="cloud":remote("load","")
	elif OS.has_feature("web"):remote("file","")
	else:dialog(false)
func dialog(saving:bool):
	if is_instance_valid(picker):return
	picker=FileDialog.new()
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.file_mode=FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	picker.filters=PackedStringArray(["*.json ; Hermanas"])
	picker.title=preload("res://src/realm/lang.gd").t("שמירת גיבוי" if saving else "פתיחת גיבוי")
	picker.use_native_dialog=DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)
	g.add_child(picker)
	picker.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if saving:picker.current_file=filename()
	picker.file_selected.connect(func(path):
		picker.queue_free()
		if g.scr.name!="transfer":return
		if saving:
			if not path.to_lower().ends_with(".json"):path+=".json"
			message="קובץ הגיבוי נשמר." if Files.write(path,outgoing,false) else "לא הצלחנו לכתוב לקובץ."
		else:preview(Files.read(path)))
	picker.canceled.connect(picker.queue_free)
	picker.popup_centered_ratio(.75)
func remote(action:String,raw:String,rev:=-1):
	var api=bridge()
	if api==null:
		message="החיבור לחשבון אינו זמין כאן."
		return
	if callback==null:callback=JavaScriptBridge.create_callback(_reply)
	request_id+=1
	pending=true
	message="ממתינים לקובץ…" if action=="file" else "מתחברים לחשבון…"
	api.transfer(request_id,action,raw,rev,callback)
func _reply(args:Array):
	if args.size()!=4 or int(args[0])!=request_id or g.scr.name!="transfer":return
	pending=false
	var result=str(args[1])
	var raw=str(args[2])
	var rev=int(args[3])
	match result:
		"ready":
			if g.mode!="field" or outgoing.is_empty():return
			if rev==0:
				remote("save",JSON.stringify(outgoing),0)
				return
			var prior=Files.parse(raw)
			if prior.is_empty():
				message="אי אפשר לבדוק את הגיבוי הקודם. הוא נשאר בחשבון."
				return
			var data=JSON.stringify(outgoing)
			g.scr.ask("להחליף את הגיבוי בחשבון?\nבחשבון • %s\nבמכשיר • %s"%[summary(prior),summary(outgoing)],[["להחליף",func():
				g.scr.open("transfer")
				remote("save",data,rev)],["ביטול",Callable()]],1)
		"saved":message="המסע גובה בחשבון. אפשר לטעון אותו ממסך הפתיחה במכשיר השני."
		"load":preview(Files.parse(raw))
		"empty":message="עדיין אין גיבוי בחשבון. פתחו את המסע במכשיר הראשון וגבו אותו."
		"conflict":message="הגיבוי השתנה במכשיר אחר. בדקו אותו לפני ניסיון נוסף."
		"cancel":message=""
		"invalid":message="הקובץ גדול מדי או אינו גיבוי תקין של המסע."
		_:message="החיבור נכשל. השמירות במכשיר נשארו במקומן."
func summary(d:Dictionary)->String:
	var info=g.describe(d)
	var when=""
	if info.saved>0:
		var dt=Time.get_datetime_dict_from_unix_time(int(info.saved+Time.get_time_zone_from_system().bias*60))
		when=" · %02d/%02d %02d:%02d"%[dt.day,dt.month,dt.hour,dt.minute]
	return "%s · דרגה %d · %d חותמות%s"%[info.map,info.lv,info.seals,when]
func preview(d:Dictionary):
	if g.mode!="title" or g.scr.name!="transfer":return
	if d.is_empty():
		message="הקובץ אינו שמירה תקינה של המשחק. המסעות במכשיר לא השתנו."
		return
	incoming=d
	g.scr.open("slots","import")
func pick(i:int):
	if g.mode!="title" or g.scr.name!="slots" or g.scr.arg!="import" or i<0 or i>=3 or incoming.is_empty():return
	var data=incoming
	var full=FileAccess.file_exists(g.path_for(i)) or not g.slot_info(i).is_empty()
	var note="להחליף את מסע %d במכשיר הזה?" if full else "לייבא למקום %d במכשיר הזה?"
	g.scr.ask((note%i)+"\n"+summary(data),[["להחליף" if full else "לייבא",func():
		if Files.write(g.path_for(i),data):
			g.use_slot(i)
			g.scr.load_slots()
			g.toast("מסע %d מוכן. לחצו על המשך המסע."%(i+1))
		else:
			g.scr.open("transfer")
			message="הייבוא נכשל. בדקו את המקום הפנוי במכשיר."],["ביטול",Callable()]],1)
