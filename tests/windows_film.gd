extends SceneTree

func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	assert(not game.persist)
	var s = game.service
	s.day = 48
	# Same register as the gallery's completed pass.
	s.register.punches = {"east":5,"canyon":40,"local":41,"bend":42,"west":43,"limited":44,"flyer":45,"halt":46,"flats":47}
	game.refresh()
	game.pass_view()
	game.desk.controls.hide()
	game.porch_music.level = 2
	var counter = game.scenery.counter
	counter.play_pass(game)
	for frame in 480:
		var phase := frame*TAU/480.
		game.pitch = 1.20-.08*cos(phase)
		game.yaw = -PI/2+.19*sin(phase)
		game.distance = .52+.064*cos(phase)
		game._process(1./24.)
		if frame%48==12:
			assert(counter.song and counter.song.active==counter.song.order[frame/48])
			print("Punch ",counter.song.active," at ",game.porch_music.get_playback_position())
		await RenderingServer.frame_post_draw
	print("Windows film finished")
	quit()
