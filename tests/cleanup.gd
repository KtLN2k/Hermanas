extends RefCounted
## Fixed-fps tests advance faster than the dummy audio mixer. Let the audio
## thread release its last playback references before shutting down the tree.
static func release_game(game:Node):
	var tree=game.get_tree()
	game.queue_free()
	await tree.process_frame
	if DisplayServer.get_name()=="headless":
		for i in 6:
			OS.delay_msec(20)
			await tree.process_frame
