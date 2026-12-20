extends SceneTree

# A sixteen-second performance. Follow the tender through a full circuit.
func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	assert(not game.persist)
	s.day = 20
	s.celebrated = true
	s.register.leaves[6] = 19
	s.relay.first = 3
	for key in [3,2,7]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
	assert(s.relay.inlays()==Vector3(2,1,3))
	assert(s.book_pair(1,1) and s.serve(2))
	game.refresh()
	game.porch_music.level = 2
	s.relay.play(game.desk)
	game.desk.controls.hide()
	for frame in 384:
		var seconds := frame/24.
		if frame==36:
			game.act(3)
			assert(game.moving)
		var drift := sin(seconds*TAU/16.)
		game.pitch = .34+.12*drift
		game.yaw = .29-.33*drift
		game.distance = 3.04+.35*drift
		game._process(1./24.)
		if frame%96==24:
			var light: Vector3 = game.cars[1].bunker.glint
			print("Waltz ",frame," ",light," ",game.porch_music.get_playback_position())
			assert(light[frame/96 if frame<288 else 0]>.3)
		await RenderingServer.frame_post_draw
	assert(not game.moving and s.day==24)
	print("Mirror film finished")
	quit()
