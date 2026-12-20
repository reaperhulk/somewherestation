extends "res://tests/desk.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for pair in [8,8,8,6,7,2,5]:
		assert(s.book_pair(pair/3,pair%3) and s.serve(2))
		assert(s.dispatch(false,false,false,false,false,s.stamps[2]>0))
	s.birds.order = [0,3,2,1]
	assert(s.book_pair(2,2) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
	if "--pia" in OS.get_cmdline_user_args():
		await visit()
		return
	game.refresh()
	assert(s.birds.count()==5)
	case_key(KEY_B,true)
	press("Four Little Birds")
	press("Day ")
	case_key(KEY_H)
	var rail = game.bend_stop.mobile
	assert(game.porch_music.stream.resource_path==rail.song)
	for frame in 288:
		game._process(1./24.)
		# Movie Maker mixes on a fixed clock without speaker latency.
		rail.phrase(frame/24.)
		await RenderingServer.frame_post_draw
	game.porch_music.silence()
	game.queue_free()
	for i in 4: await process_frame
	print("Bird film finished")
	quit()

func visit():
	var s = ui.s
	for pair in [[0,1],[2,0],[3,2],[1,3]]:
		game.refresh()
		case_key(KEY_B,true)
		press("Four Little Birds")
		press("Pia’s Railway")
		for hook in pair: case_key(KEY_1+hook)
		press("Book")
		press("Fill tender")
		press("Ride")
		game._process(17.5)
	assert(s.birds.pia.days.size()==4)
	case_key(KEY_B,true)
	press("Four Little Birds")
	press("Pia’s Railway")
	game.record_train = true
	press("Meet Pia")
	case_key(KEY_H)
	for frame in 120:
		game._process(1./24.)
		await RenderingServer.frame_post_draw
	assert(game.with_pia() and game.bend_stop.lift.height==game.bend_stop.lift.LOW)
	game.record_train = false
	game.silence_train()
	game.queue_free()
	for i in 4: await process_frame
	print("Pia film finished")
	quit()
