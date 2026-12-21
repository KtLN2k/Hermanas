extends SceneTree
## Poses of the jointed sisters: Godot --script res://tests/rig.gd -- <folder> <clip[:dir[:fight]]>...
const Doll=preload("res://src/realm/doll.gd")
const M=preload("res://src/realm/moves.gd")
func _initialize():run()
func run():
	var a=OS.get_cmdline_user_args()
	var out=a[0]
	var bg=ColorRect.new()
	bg.color=Color("#5d8a56")
	bg.size=Vector2(1440,810)
	root.add_child(bg)
	var stage=Node2D.new()
	root.add_child(stage)
	for spec in a.slice(1):
		var p=spec.split(":")
		var n=p[0]
		var dir=int(p[1]) if p.size()>1 else 2
		var fight=p.size()>2
		for c in stage.get_children():c.free()
		var dolls=[]
		var len=1.0 if n in ["walk","run","idle"] else M.clip(0,n if M.CLIPS.has(n) else "nod")[1]
		for w in 3:
			for k in 6:
				var d=Doll.new()
				d.fighting=fight
				d.lively=false
				d.position=Vector2(130+k*236,250+w*270)
				d.scale=Vector2.ONE*1.55
				stage.add_child(d)
				d.dress(w,[[0,4,7][k%3],[0,2,7][w],[0,2,7][w],[0,2,7][w],[0,2,7][w],[0,2,7][w]])
				d.dir=dir
				d.set_process(false)
				dolls.append(d)
		await process_frame
		for i in dolls.size():
			var d=dolls[i]
			var k=i%6
			var q=k/5.0
			if n in ["walk","run"]:
				d.play(Doll.WALK if n=="walk" else Doll.RUN)
				d.moving=true
				d.t=q*8*.875
			elif n=="idle":d.play(Doll.IDLE)
			else:
				d.act(n,1,true)
				d.time=q*len
			d._process(0.0)
			d.mix=1
			d.yaw=d.goal()
			d._process(0.0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+"/rig_%s_%d.png"%[n,dir])
		print("SHOT ",n)
	quit()
