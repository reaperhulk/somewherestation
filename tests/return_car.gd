extends "res://tests/freight_offer.gd"

func run():
	for partner in 3:
		var s = Service.new()
		s.council.plans.focus = partner
		for trip in 3:
			assert(s.book_pair(partner,partner) and s.serve(2) and s.dispatch()>0)
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		if partner==0 and not render:
			# Pass one town, then try the other. The skipped car must
			# stay empty and disappear at the depot before the new train.
			case_key(KEY_5,true)
			case_key(KEY_2)
			case_key(KEY_ENTER)
			var missed = game.driver
			var initial: float = missed.thrust
			case_key(KEY_2)
			assert(not missed.flags.calls and not game.return_car.count)
			assert(missed.thrust==initial and not s.council.plans.loaded)
			case_key(KEY_ESCAPE)
			game._process(35.)
			assert(not game.tail_car() and s.charter.held[2])
		case_key(KEY_5,true)
		assert(ui.chapter.offer.options.size()==(1 if partner==0 and not render else 2))
		case_key(KEY_1)
		case_key(KEY_ENTER)
		var cab = game.driver
		var empty = game.return_car
		assert(empty and empty.count==0 and game.tail_car()==empty)
		assert(not game.transfer_car and not game.spare_car)
		var pull: float = cab.thrust
		var brake: float = cab.resistance
		case_key(KEY_W)
		assert(cab.watching_wagon)
		if partner==0: await capture("return-empty")
		case_key(KEY_V)
		assert(not cab.watching_wagon and cab.inspecting())
		case_key(KEY_SPACE)
		for tick in 800:
			game._process(.05)
			if cab.flags.picked: break
		var car = game.return_car
		assert(car and car.count==2 and car.manifest[partner]==2)
		assert(car.trade%3==partner and car.get_child_count()<=4)
		assert(cab.thrust<pull and cab.resistance<brake)
		assert(is_equal_approx(cab.thrust*car.weight(),pull*1.06))
		assert(is_equal_approx(cab.resistance*car.weight(),brake*1.06))
		assert(s.council.stock==[0,0,0] and s.council.plans.loaded)
		case_key(KEY_W)
		case_key(KEY_UP)
		for tick in 160:
			game._process(.033)
			if cab.metres-game.return_start>5.: break
		assert(cab.watching_wagon and car.waving==(partner==2))
		assert(game.camera.position.distance_to(car.position)<6.)
		await capture("return-flat-%d"%partner)
		case_key(KEY_W)
		assert(not cab.watching_wagon)
		case_key(KEY_ESCAPE)
		game._process(35.)
		assert(not game.return_car and not game.tail_car())
		assert(reload_game(s).council.plans.loaded)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	await create_timer(.35).timeout
	print("Return car tests passed")
	quit()
