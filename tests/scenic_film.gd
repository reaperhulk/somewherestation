extends SceneTree

# Record the player's camera cuts at normal speed without a scripted camera.
func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	assert(not game.persist)
	var ui = game.desk
	ui.reserve(0,0)
	ui.reserve(1,0)
	ui.choose(2)
	game.record_train = true
	game.ambience.mix_at(0,true)
	ui.choose(3)
	ui.ride_map.toggle_tour()
	ui.controls.hide()
	var seen := []
	for i in 336:
		var shot: int = ui.ride_map.shot
		if seen.is_empty() or seen.back()!=shot:
			print("Shot ",shot," at ",i)
			seen.append(shot)
		await RenderingServer.frame_post_draw
		game._process(1./24.)
	assert(seen==[-1,0,1,2,-1,3])
	if game.moving: game._process(.01)
	assert(not game.moving and not ui.ride_map.touring)
	game.silence_train()
	game.ambience.mix_at(0,false)
	game.queue_free()
	for frame in 4: await process_frame
	print("Scenic film finished")
	quit()
