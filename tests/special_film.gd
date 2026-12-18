extends SceneTree

func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	for trip in 9:
		var passenger := (trip+1)%3
		assert(s.book_pair(passenger,(passenger+1)%3) and s.serve(2))
		assert(s.dispatch()>0)
		s.improve()
	assert(s.charter.connections()==9 and s.level==4)
	game.build_shop(4)
	game.refresh()
	game.desk.open("finale")
	game.night_train()
	game.sounds.stream = preload("res://audio/whistle.wav")
	game.sounds.play()
	for frame in 384:
		var beat: int = game.mechanism.last_beat
		if frame:
			game._process(1./24.)
		if frame<359 and game.mechanism.last_beat!=beat:
			game.mechanism.puff(game.mechanism.last_beat)
		await RenderingServer.frame_post_draw
	game._process(0.05)
	assert(game.desk.page=="finale" and s.day==10)
	print("Special film finished")
	quit()
