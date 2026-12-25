extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for town in [1,1,2]:
		assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
	game.refresh()
	ui.update()
	for trip in 2:
		ui.reserve(0,1 if not trip else 2)
		ui.reserve(1,2 if not trip else 1)
		case_key(KEY_4)
		var cab = game.driver
		if cab.junction:
			case_key(KEY_3)
			game._process(.1)
		game._process(1.)
		var at: float = cab.metres
		var speed: float = cab.speed
		var before: Array = s.stamps.duplicate()
		await capture("look-road-%d"%trip)
		case_key(KEY_V)
		assert(cab.inspecting() and not cab.at_stage())
		if not trip:
			assert("orchard" in cab.report.text)
			await capture("look-saplings")
			case_key(KEY_RIGHT)
			assert(cab.at_stage() and "fountain" in cab.report.text)
			game._process(2.)
			assert(cab.flags.phase>0 and cab.metres==at and cab.speed==speed)
			assert(s.stamps==before)
			await capture("look-brothers")
			if render:
				cab.hide()
				await capture("painted-wave")
				cab.show()
			case_key(KEY_ESCAPE)
			assert(not cab.inspecting() and not cab.flags.bounce.visible and cab.flags.calls.size()==2)
			cab.lookout.pressed.emit()
			cab.switch_flag.pressed.emit()
			var tap := InputEventMouseButton.new()
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.position = cab.pickup_point()
			tap.pressed = true
			game._unhandled_input(tap)
			assert(cab.flags.calls.size()==1 and cab.flags.calls.front().side==1)
		else:
			case_key(KEY_SPACE)
			assert(cab.assist)
			case_key(KEY_RIGHT)
			assert(not cab.assist and cab.lever==cab.Lever.COAST)
			case_key(KEY_V)
			case_key(KEY_SPACE)
		assert(cab.assist and not cab.inspecting() and cab.buttons.visible)
		for i in 900:
			game._process(.2 if not trip else .017)
			if cab.flags.picked: break
		assert(cab.flags.picked and not cab.lookout.visible and cab.speed==0.)
		assert(s.stamps==([0,2,2] if not trip else [0,3,3]))
		if not trip: await capture("look-fountain")
		case_key(KEY_ESCAPE)
		game._process(35.)
		if not trip: await visit_ramon()
		else: assert(ui.WireVisit.latest(s)==8)
	if render:
		await process_frame
		await RenderingServer.frame_post_draw
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
		await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Look ahead tests passed")
	quit()

func visit_ramon():
	var s = ui.s
	var day: int = s.day
	var cash: int = s.funds
	assert(ui.WireVisit.latest(s)==7 and ui.site_button.visible)
	case_key(KEY_V,true)
	assert(game.site_work.index==7 and game.site_work.question==0)
	case_key(KEY_2)
	case_key(KEY_ENTER)
	assert(game.site_work.question==1)
	var pool_tiles = game.bend_stop.town.fountain
	if render: assert(pool_tiles.get_instance_shader_parameter("pipe_mark")==0)
	await capture("pipe-fish")
	case_key(KEY_2)
	if render: assert(pool_tiles.get_instance_shader_parameter("pipe_mark")==1)
	await capture("pipe-arrow")
	case_key(KEY_ESCAPE)
	assert(not game.site_work and s.tags.choices[7]<0 and s.seats.choices[7]<0)
	if render: assert(pool_tiles.get_instance_shader_parameter("pipe_mark")==-1)
	ui.site_button.pressed.emit()
	case_key(KEY_2)
	case_key(KEY_ENTER)
	case_key(KEY_1)
	case_key(KEY_ENTER)
	assert(ui.HomeNote.ready(s,7) and game.site_work.question<0)
	if render: assert(pool_tiles.get_instance_shader_parameter("pipe_mark")==0)
	await capture("pipe-reply")
	case_key(KEY_3)
	var pool = game.site_work
	assert(pool and pool.get_script()==preload("res://fountain_visit.gd"))
	pool.set_process(false)
	case_key(KEY_H)
	case_key(KEY_ENTER)
	pool._process(2.8)
	assert(s.boat_ports==1)
	case_key(KEY_ESCAPE)
	assert(not game.site_work and game.bend_stop.boat.visible and s.day==day and s.funds==cash)
	var slot := "user://pipe-mark-%d.cfg"%OS.get_process_id()
	assert(s.save_game(slot,1)==OK)
	var copy = preload("res://service.gd").new()
	assert(copy.try_restore(slot)==1 and ui.WireVisit.latest(copy)==7)
	assert(copy.tags.choices[7]==0 and copy.seats.choices[7]==1 and copy.boat_ports==1)
	DirAccess.remove_absolute(slot)
