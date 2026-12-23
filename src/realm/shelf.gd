extends RefCounted
## In a browser the game arrives in packs: the title opens as soon as the first small one is here, and the others come in while
## the girls are already walking. data/packs.json says which places each pack holds. The page puts a finished pack in FOLDER.
## Everywhere else the whole game is here from the start and nothing waits.
const K=preload("res://src/realm/kit.gd")
static var folder="/packs"
static var missing:Array=[]           # packs that are still on their way, in the order in which they come
static var table={}
static func setup(api):
	missing=[]
	for a in OS.get_cmdline_user_args():             # to try it without a browser: -- --packs=/some/folder:start,village,…
		if a.begins_with("--packs="):
			folder=a.trim_prefix("--packs=").get_slice(":",0)
			missing=Array(a.get_slice(":",1).split(","))
	if api and api.packs!=null and str(api.packs)!="":missing=Array(str(api.packs).split(","))
	K.waiting=not missing.is_empty()
	if K.waiting:table=JSON.parse_string(FileAccess.get_file_as_string("res://data/packs.json"))
## Takes in whatever has arrived. True when there is something new.
static func look()->bool:
	var fresh=false
	for n in missing.duplicate():
		var path="%s/%s.pck"%[folder,n]
		if FileAccess.file_exists(path) and ProjectSettings.load_resource_pack(path,false):
			missing.erase(n)
			fresh=true
	if fresh:K.waiting=not missing.is_empty()
	return fresh
## What a place needs before anybody can walk in it, or fight in front of it.
static func needs(place:String)->Array:
	if missing.is_empty():return []
	var list=["start"]
	if not place in table.start_places:
		list.append("village")
		for n in table.places:if place in table.places[n]:list.append(n)
	return list.filter(func(n):return n in missing)
## A battle needs only the picture behind it. The first one stands before a sheet that came with the meadow.
static func stage(arena:String,views:Dictionary)->Array:
	if missing.is_empty() or not views.has(arena):return needs(arena)
	return (["start"] if views[arena][0] in ["twilight","spring"] else ["start","village"]).filter(func(n):return n in missing)
