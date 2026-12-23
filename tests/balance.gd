extends SceneTree
## Repeat the actual battle loop without animation delays. Same seeds for every
## loadout. The scores describe this automatic player, not human win rates.
const DB=preload("res://src/realm/db.gd")
const Game=preload("res://src/realm/game.gd")
const Fight=preload("res://src/realm/fight.gd")
const LEVELS=[4,7,9,12,15,17,20,23,25]
const RUNS=12
class Trial extends Fight:
	var tactical=false
	func think(u)->Dictionary:
		if tactical and not charge.is_empty() and not charge.broken:
			var foe=alive(1)[0]
			for key in g.S.party[u.who].sk:
				var n=int(key)
				var skill=DB.SKILL[u.who][n]
				if skill[2]=="hit" and skill[8]==foe.weak and skill[3]<=u.mp:
					return {"k":"skill","n":n,"to":foe}
			if not charge.braced:return {"k":"guard"}
		return super.think(u)
	func wait(_duration:float):pass
	func win(_me):over="win"
	func lose(_me):over="lose"
var g
func loadout(t:int,prepared:bool):
	g.S=g.fresh()
	g.S.seals=t
	g.S.bag={"b0":5,"b5":1}
	g.S.joined=[0,1,2,3,4,5,6]
	for a in OS.get_cmdline_user_args():      # team:0,1,2,6
		if a.begins_with("team:"):g.S.team=Array(a.substr(5).split(",")).map(func(v):return int(v))
	g.S.lead=g.S.team[0]
	for i in g.team():
		var h=g.S.party[i]
		h.lv=LEVELS[t]
		h.pts=h.lv+t
		g.seasoned(i)
		for b in DB.BRANCH[i]:
			for k in b[1]:
				if g.rank(i,k)==0 and g.learn_block(i,k)=="":g.learn(i,k)
		for k in [0,3,11]:if g.rank(i,k)>0:g.learn(i,k)
		var previous=DB.TIER[maxi(0,t-2)]
		for slot in 6:h.eq[slot]=[previous,0]
		if prepared:
			for slot in [1,2,3,5]:h.eq[slot]=[DB.TIER[t],0]
			h.eq[1]=[DB.TIER[mini(t+1,9)],0]
			h.eq[5][1]=1 if t>=2 else 0
	g.heal_all()
func _initialize():call_deferred("run")
func run():
	g=Game.new()
	g.conf.sound=0
	g.conf.hard="hard" in OS.get_cmdline_user_args()
	g.conf.legend="legend" in OS.get_cmdline_user_args()
	g.conf.ease="story" in OS.get_cmdline_user_args()
	var tactical="tactical" in OS.get_cmdline_user_args()
	print("Mode ",DB.DIFFICULTY[g.difficulty()],"  tactical ",tactical)
	var passed=true
	var totals=[0,0]
	for t in 9:
		var counts=[]
		var turns=[]
		for prepared in [false,true]:
			var wins=0
			var length=0
			for attempt in RUNS:
				loadout(t,prepared)
				seed(2187+100*t+attempt)
				var f=Trial.new()
				f.sim=true
				f.tactical=tactical
				f.g=g
				root.add_child(f)
				var id=DB.BOSS_OF[DB.REGION[t]]
				f.begin({"boss":id,"foes":[id],"tier":t+.25,"first":0,"arena":"grove"},preload("res://src/realm/scenery.gd").backdrop("grove"))
				if f.over=="win":wins+=1
				if not f.over in ["win","lose"]:passed=false
				length+=f.turn_count
				f.free()
				await process_frame
			totals[counts.size()]+=wins
			counts.append(wins)
			turns.append(roundi(float(length)/RUNS))
		print(DB.REGION[t]," wins / ",RUNS," (older gear, prepared) ",counts," turns ",turns)
	print("Wins ",totals," / ",9*RUNS," each")
	if g.difficulty()==1 and not tactical:
		# An experienced, equipped party should have an advantage. Autoplay
		# with outdated gear must not silently revert to clearing every boss.
		passed=passed and totals[1]>totals[0] and totals[1]>=7*RUNS
	g.free()
	quit(0 if passed else 1)
