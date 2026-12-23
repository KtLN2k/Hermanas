extends RefCounted
## Cooking and making by the fire of a shrine. A recipe is [what, how many, {ingredients}, seals].
const DB=preload("res://src/realm/db.gd")
const White=preload("res://src/realm/white_book.gd")
const Sewn=preload("res://src/realm/thread_book.gd")
const Friends=preload("res://src/realm/friends_book.gd")
const Chain=preload("res://src/realm/chain_book.gd")
const People=preload("res://src/realm/people.gd")
const Together=preload("res://src/realm/together.gd")
static var NIGHT:Array=White.NIGHT+Sewn.NIGHT+Friends.NIGHT+Chain.NIGHT
const COOK=[
["b0",1,{"b16":2,"b29":1},0],["d0",1,{"b16":2,"b4":1},0],["d1",1,{"b14":1,"b15":1},0],["b1",1,{"b13":2,"b29":1},0],
["d2",1,{"b17":1,"b29":1},1],["d3",1,{"b12":2,"b29":1},1],["d4",1,{"b13":2,"b4":1},2],["d5",1,{"b16":2,"b4":1,"b15":1},3],
["d7",1,{"b14":1,"b4":2,"b0":1},4],["d6",1,{"b14":2,"b17":1,"b12":2,"b15":1},5],["d76",1,{"d60":2,"b4":1,"b29":1},9],["e34",1,{"b14":1,"b15":1,"b24":1},2],["e35",1,{"b13":2,"b29":2},3],["e36",2,{"b4":2,"b12":2},4],["e31",1,{"b14":1,"b16":2,"b13":2},1]]
const MAKE=[
["d13",1,{"b29":2,"b27":1},0],["d14",1,{"b26":1,"b27":1},1],["d11",1,{"b11":1,"b27":1},1],["d12",2,{"b10":1,"b27":1},2],["d10",2,{"b28":1,"b27":1},2],["b22",1,{"b25":2,"b11":1},2],["d15",1,{"b26":1,"b0":1,"b1":1},3],
["d24",1,{"b10":3,"b11":2,"b29":4},3],["d22",1,{"b10":3,"b11":2,"b4":3},3],["d26",1,{"b10":3,"b11":2,"b12":4},4],["d25",1,{"b10":3,"b11":3,"b26":4},4],["d23",1,{"b10":4,"b11":3,"b13":4},5],["d21",1,{"b10":4,"b11":4,"b1":3},5],["d20",1,{"b10":4,"b11":4,"b28":2},6],
["d42",1,{"b10":2,"b4":3,"b27":2},4],["d41",1,{"b25":3,"b28":1,"b10":2},5],["c20",1,{"a0":2,"b10":3},5],["d43",1,{"d50":4,"b27":2,"b26":2},9],["d75",1,{"d60":1,"b25":1,"b27":1},9],["e32",1,{"b17":1,"b11":2,"b27":1},3],["e33",1,{"b10":2,"b27":1},4],["e30",1,{"a0":1,"b27":2},2],["e8",1,{"b25":2,"b10":1},3]]
static func open(r:Array,S:Dictionary)->bool:return int(S.seals)>=int(r[3])
## How many times it can be made with what is in the bag.
static func times(r:Array,S:Dictionary)->int:
	var n=99
	for k in r[2]:n=mini(n,int(S.bag.get(k,0))/int(r[2][k]))
	return n if open(r,S) else 0
static func make(g,r:Array,n:=1)->bool:
	if n<1 or times(r,g.S)<n:return false
	for k in r[2]:g.spend(k,int(r[2][k])*n)
	g.add(r[0],int(r[1])*n)
	if r in COOK:g.deed("cook",n)
	g.S.flags["made"]=int(g.S.flags.get("made",0))+n
	return true

# ------------------------------------------------------------------ talks by the fire
static func night(g,i:int)->int:                # 0 not yet, 1 can be heard, 2 heard
	var q=NIGHT[i]
	if g.S.flags.has("night:%d"%i):return 2
	if q.has("told") and int(g.S.flags.get("tale:"+q.told,0))<2:return 0
	return 1 if int(g.S.seals)>=int(q.need) and q.who.all(func(w):return int(w) in People.known(g)) else 0
static func listen(g,i:int):
	var q=NIGHT[i]
	var first=night(g,i)==1
	if night(g,i)==0:return
	g.scr.close()
	g.say(q.rows.duplicate(),func():
		if not first:return
		g.S.flags["night:%d"%i]=1
		g.S.bond=1.0
		for w in g.joined():g.gain(g.S.party[w],(30+35*int(q.need)) if w in q.who else 15+18*int(q.need))
		Together.grow(g,q.who.filter(func(w):return int(w)<3) if q.who.filter(func(w):return int(w)<3).size()>1 else g.joined(),6 if q.who.filter(func(w):return int(w)<3).size()>1 else 2)
		g.store()
		g.gift(q.gift.duplicate(),"הקשר התחזק"))
## Whether some recipe asks for this, so that it is not swept away with the junk.
static func uses(id:String)->bool:return (COOK+MAKE).any(func(r):return r[2].has(id))
