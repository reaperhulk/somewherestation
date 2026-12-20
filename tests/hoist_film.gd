extends "res://tests/booking.gd"

# Start just before the stop. Use the actual gear shortcut, then rejoin
# the scenic camera as the passengers reach the gangway.
func run():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for key in [5,7,4,0]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch())
		if s.ready_to_build(): s.improve()
	game.build_shop(2)
	game.refresh()
	assert(s.book_pair(2,1) and s.serve(2))
	game.refresh()
	game.record_train = true
	game.ambience.mix_at(0,true)
	case_key(KEY_A,true)
	ui.sheet.get_child(-2).buttons.bend.pressed.emit()
	game._process(ui.ride_map.times[0]-.65)
	case_key(KEY_H)
	for frame in 144:
		if frame==61: case_key(KEY_B,true)
		if frame==94: case_key(KEY_A,true)
		await RenderingServer.frame_post_draw
		game._process(1./24.)
	game.silence_train()
	game.ambience.mix_at(0,false)
	game.queue_free()
	for frame in 4: await process_frame
	print("Hoist film finished")
	quit()
