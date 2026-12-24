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
	if render:
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Look ahead tests passed")
	quit()
