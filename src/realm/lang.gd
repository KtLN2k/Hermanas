extends RefCounted
## Two languages. The game is written in Hebrew; every sentence is its own key in data/en.json.
## Words are translated at the moment they are drawn, so a sentence that the code put together from
## parts is matched against the patterns there: "דרגה %d" also answers "דרגה 7", and the parts
## themselves are translated in turn. In the English of a pattern {1} {2} stand for the parts.
static var on=false                # true in English: also the direction of reading
static var words={}
static var patterns=[]
static var ready={}
static var missing={}              # what was drawn and had no English, for tests/english.gd
const EDGE=" ״„”“★✦"
static func choose(lang:String):
	on=lang=="en"
	if on and words.is_empty():load_words()
static func load_words():
	words=JSON.parse_string(FileAccess.get_file_as_string("res://data/en.json"))
	var sign_=RegEx.create_from_string("%(\\.\\d+f|0?\\d*d|s)")
	for k in words:
		if not "%" in k or sign_.search(k)==null:continue
		var body=""
		var at=0
		for m in sign_.search_all(k):
			body+=escape(k.substr(at,m.get_start()-at).replace("%%","%"))
			body+="(.+?)" if m.get_string(1)=="s" else "([+\\-−]?[\\d.]+)"
			at=m.get_end()
		body+=escape(k.substr(at).replace("%%","%"))
		patterns.append([RegEx.create_from_string("^(?s:"+body+")$"),words[k].replace("%%","%"),k.length()-2*sign_.search_all(k).size()])
	patterns.sort_custom(func(a,b):return a[2]>b[2])      # the most particular sentence first
static func escape(s:String)->String:
	var o=""
	for c in s:o+=("\\"+c if c in "\\^$.|?*+()[]{}" else c)
	return o
static func hebrew(s:String)->bool:
	for i in s.length():
		var c=s.unicode_at(i)
		if c>=0x5d0 and c<=0x5ea:return true
	return false
static func t(s:String)->String:
	if not on or s=="":return s
	if words.has(s):return words[s]
	if ready.has(s):return ready[s]
	var o=s
	if hebrew(s):o=build(s)
	elif "←" in s:o=s.replace("←","→")
	if ready.size()>4000:ready.clear()
	ready[s]=o
	return o
static func build(s:String)->String:
	var core=s.lstrip(EDGE).rstrip(EDGE)              # quotation marks and spaces that the code put around a sentence
	if core!=s and core!="":
		var inner=t(core)
		if not hebrew(inner):
			var from=s.find(core)
			return s.left(from).replace("״","“").replace("„","“")+inner+s.substr(from+core.length()).replace("״","”")
	for p in patterns:
		var m=p[0].search(s)
		if m==null:continue
		var o=p[1]
		var good=true
		for i in range(m.get_group_count(),0,-1):
			var part=m.get_string(i)
			var q=t(part)
			if hebrew(q):
				good=false
				break
			o=o.replace("{%d}"%i,q)
		if good:return o.replace("←","→")
	# lists and lines that were joined together
	for by in ["\n"," · ",", ",": "]:
		if by in s:
			var parts=Array(s.split(by)).map(func(q):return t(q))
			if not parts.any(hebrew):return by.join(parts)
	missing[s]=true
	return s
