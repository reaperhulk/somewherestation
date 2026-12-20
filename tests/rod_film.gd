extends SceneTree

# Record the first four seconds at 24 fps. Keep the same run and wheel
# phase across both camera changes, with the sound of the departure.
func _init():
	call_deferred("run")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.record_train = true
	game.desk.reserve(0,0)
	game.desk.reserve(1,0)
	game.act(2)
	game.act(3)
	assert(game.moving)
	game.desk.controls.hide()
	for frame in 102:
		if frame==0: game.rods_view(1)
		if frame==43: game.rods_view(2)
		if frame==79:
			game.number_seven()
			game.cycle_engine()
		assert(game.running_gear)
		await RenderingServer.frame_post_draw
	game.record_train = false
	game.silence_train()
	game.porch_music.silence()
	game.ambience.mix_at(0,false)
	game.sounds.stop()
	for frame in 12: await RenderingServer.frame_post_draw
	print("Rod film finished")
	quit()
