extends "res://tests/desk.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	case_key(KEY_V)
	press("Coach windows")
	assert(game.coach_shot==0 and game.follow and ui.page=="")
	case_key(KEY_F,true)
	var saved: Array = game.view_book.snapshot(game)
	assert(saved[0]==25 and game.view_book.valid(saved))
	game.view_book.restore([saved,[],[]])
	game.reset_view()
	assert(game.coach_shot<0)
	case_key(KEY_7)
	assert(game.coach_shot==1 and game.follow)
	game.reset_view()
	for trip in 9:
		var town: int = trip if trip<3 else [0,0,0,2,1,1][trip-3]
		ui.reserve(0,town)
		ui.reserve(1,town)
		assert(not ui.actions[3].disabled and "Drive" in ui.actions[3].text)
		var fare: int = s.quote()
		var cash: int = s.funds
		if trip==0: await capture("drive-ready")
		if trip==1:
			ui.choose(2)
			assert(ui.drive_button.visible)
			case_key(KEY_3)
		else: case_key(KEY_4)
		var cab = game.driver
		assert(cab and not ui.controls.visible)
		if trip in [3,4,5]:
			assert(cab.junction and not game.moving)
			game._process(1.55)
			var at: Vector3 = game.cars[0].position
			assert(game.travelled>.5 and game.travelled<game.bluff.departure-game.PARKED-1.9)
			if trip==3: await capture("drive-switch")
			game._process(6.)
			assert(s.day==trip+1 and s.funds==cash)
			var hold: Vector3 = game.cars[0].position
			assert(at.distance_to(hold)>.1)
			if trip==3:
				var tap := InputEventMouseButton.new()
				tap.pressed = true
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.position = game.camera.unproject_position(game.bluff.stand.position+Vector3.UP*.55)
				game._unhandled_input(tap)
			else: case_key(KEY_2)
			game._process(.21)
			assert(cab.junction)
			if trip==4: case_key(KEY_1)
			game._process(.5)
			assert(game.cars[0].position.distance_to(hold)<.01)
			assert(game.westbound()==(trip!=4))
		assert(game.moving and s.day==trip+2 and s.funds==cash+fare)
		if trip==0:
			case_key(KEY_F,true)
			assert(game.coach_shot==0)
			await capture("coach-party")
			case_key(KEY_F,true)
			assert(game.coach_shot==1)
			await capture("coach-reader")
			case_key(KEY_RIGHT)
			assert(cab.lever==cab.Lever.COAST)
			case_key(KEY_UP)
			case_key(KEY_1)
			assert(ui.page=="seat" and not cab.visible)
			case_key(KEY_ESCAPE)
			assert(cab.visible and ui.page=="")
			game._process(1.)
			assert(game.focus.is_equal_approx(game.cars[2].transform*Vector3(-.855,1.47,.54)))
			case_key(KEY_F,true)
			assert(game.coach_shot==2)
			await capture("coach-glass")
			case_key(KEY_F)
			assert(game.follow and game.coach_shot<0)
			case_key(KEY_SPACE)
			game._process(2.)
			assert(cab.speed==0. and cab.metres>0.)
			case_key(KEY_UP)
		if trip==1:
			case_key(KEY_ESCAPE)
			assert(not game.driver)
		elif trip==2:
			case_key(KEY_F,true)
			case_key(KEY_F,true)
			await capture("coach-cornet")
			game.engine_view()
			game._process(22.)
			assert(not game.driver)
		else:
			if trip==6: assert(cab.line==game.bend_stop)
			if trip==8: assert(cab.line==game.east)
			var step: float = 1./[12.,30.,60.][trip%3]
			var stop := false
			for i in 2200:
				if not game.driver: break
				if not stop and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.2:
					if trip==3: await capture("drive-brake")
					if trip==0: await capture("drive-local")
					case_key(KEY_SPACE)
					stop = true
				game._process(step)
			assert(stop and not game.driver,"Driver still active on trip %d at %f of %f"%[trip,cab.metres,cab.target])
			assert(s.register.entries[0].charges["Smooth stop"]==4)
		game._process(40.)
		assert(not game.moving and ui.controls.visible)
		assert(s.funds==cash+fare+(0 if trip in [1,2] else 4))
		assert(s.register.total(0)==s.funds-cash)
		if trip==2:
			assert(ui.BandTrain.offer(s)<0 and not game.porch_music.playing)
		if s.ready_to_build(): ui.construct()
		if trip==3: assert(s.bluff_street.dates[0]==4)
		var slot := "user://driving-test.cfg"
		assert(s.save_game(slot,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(slot)==1 and restored.register.total(0)==s.register.total(0) and restored.funds==s.funds)
		DirAccess.remove_absolute(slot)
	if render:
		await process_frame
	game.queue_free()
	await process_frame
	print("Driving tests passed")
	quit()
