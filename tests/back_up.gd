extends "res://tests/last_road.gd"

func run_past(cab,excess: float):
	case_key(KEY_UP)
	for tick in 1400:
		var prediction: float = cab.metres+cab.speed*cab.speed/(2.*cab.resistance)
		if prediction>=cab.aim_distance()+excess: break
		game._process(.025)
	case_key(KEY_SPACE)
	for tick in 180:
		game._process(.03)
		if cab.speed==0.: break
	assert(cab.speed==0. and cab.long_stop() and cab.reverse_button.is_visible_in_tree())
	assert("Back up" in cab.label.text)

func run():
	for path in (1 if render else 4):
		var s = connected(0) if path==0 else opening_trip(path%2)
		s.council.plans.road_pin = 2
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		case_key(KEY_2)
		var cab = game.driver
		assert(cab and cab.flags.second_bay)
		var day: int = s.day
		var fares: int = s.funds
		case_key(KEY_R)
		assert(not cab.backing)
		if path==1:
			run_past(cab,1.1)
			case_key(KEY_UP)
			assert(cab.flags.calls.size()==1 and not cab.reverse_button.visible)
		elif path==2:
			case_key(KEY_2)
			assert(cab.flags.calls.size()==1)
			for tick in 600:
				if cab.flags.calls.is_empty(): break
				game._process(.04)
			case_key(KEY_R)
			assert(not cab.backing and not cab.flags.calls and s.charter.waiting()==2)
		else:
			for side in 2:
				run_past(cab,5.6 if not side else 2.8)
				var stop: float = cab.aim_distance()
				var gap: float = cab.metres-stop
				var phase: float = game.mechanism.phase
				var old: float = cab.metres
				await capture("back-late-%d"%side)
				if side: cab.reverse_button.pressed.emit()
				else: case_key(KEY_R)
				assert(cab.backing>0. and not cab.reverse_button.visible)
				case_key(KEY_UP)
				case_key(KEY_2)
				case_key(KEY_R)
				assert(cab.flags.calls.size()==2-side)
				var picture := false
				for tick in 250:
					var dt := .045 if not path else .37
					game._process(dt)
					assert(cab.metres<=old and cab.metres>=stop and old-cab.metres<=2.001*dt)
					old = cab.metres
					if not cab.backing: break
					if not picture and cab.metres-stop<gap*.51:
						picture = true
						await capture("back-roll-%d"%side)
				assert(cab.metres==stop and game.spare_car.count==side+1)
				assert(absf(phase-game.mechanism.phase-gap/game.mechanism.RADIUS)<.001)
				assert(s.day==day and s.funds==fares)
				case_key(KEY_R)
				assert(not cab.backing and game.spare_car.count==side+1)
				await capture("back-stop-%d"%side)
			var saved = reload_game(s)
			assert(saved.stamps==s.stamps and saved.council.plans.links==s.council.plans.links)
			if path==0: assert(saved.council.plans.stage_hub==2 and saved.council.plans.road_pin<0)
		case_key(KEY_ESCAPE)
		game._process(35.)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Back up tests passed")
	quit()
