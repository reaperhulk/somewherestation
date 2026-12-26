extends "res://tests/spare_bay.gd"

func measure() -> Array:
	for frame in 2: await RenderingServer.frame_post_draw
	var result := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			result.append(root.get_render_info(pass_type,metric))
	return result

func profile(car):
	paused = true
	Engine.time_scale = 0.
	var distance: float = game.distance
	var follow: bool = game.follow
	for tier in [0,1,2]:
		game.quality = tier
		game.configure()
		game.driver.watching_wagon = false
		game.follow = false
		game.focus = car.transform*Vector3(0,1.,0)
		game.distance = 50.
		game.update_view()
		assert(car.reduced)
		car.select_detail(0.,1000.)
		assert(not car.reduced)
		var before := await measure()
		game.fit_drivers()
		var after := await measure()
		print("Spare car tier ",tier," ",before," -> ",after)
		assert(car.reduced and before[0]>0 and after[0]<=before[0] and after[1]<before[1] and after[3]<=before[3])
		game.follow = follow
		game.driver.watching_wagon = true
		game.distance = distance
		game.update_view()
		assert(not car.reduced)
	paused = false
	Engine.time_scale = 1.

func run():
	for trip in 3:
		var town := trip%2
		game = preload("res://station.tscn").instantiate()
		game.service = opening_trip(town)
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		ui.chapter.trains[1].pressed.emit()
		var cab = game.driver
		var car = game.spare_car
		assert(car and not car.count)
		var force: float = cab.resistance*car.weight()
		if trip==2:
			case_key(KEY_V)
			case_key(KEY_RIGHT)
			case_key(KEY_SPACE)
			for tick in 1000:
				game._process(.05)
				if cab.flags.picked: break
			assert(car.count==1 and not car.cargo and car.guest)
			assert(game.service.stamps==[1,2,1] and is_equal_approx(force,cab.resistance*car.weight()))
			case_key(KEY_ESCAPE)
			game._process(35.)
			game.free()
			await process_frame
			continue
		case_key(KEY_W)
		assert(cab.watching_wagon)
		await stop_at(cab,0)
		assert(not cab.watching_wagon and car.cargo.get_parent()==car and car.count==1)
		assert(is_equal_approx(force,cab.resistance*car.weight()))
		case_key(KEY_W)
		await capture("spare-goods-%d"%town)
		await stop_at(cab,1)
		assert(car.guest==cab.flags.guest and car.guest.get_parent()==car and car.count==2)
		assert(is_equal_approx(force,cab.resistance*car.weight()))
		case_key(KEY_W)
		case_key(KEY_UP)
		for i in 26: game._process(.05)
		assert(car.sleeve and cab.watching_wagon)
		await capture("spare-ride-%d"%town)
		if town and "--pictures" in OS.get_cmdline_user_args(): await profile(car)
		case_key(KEY_ESCAPE)
		await process_frame
		assert(not game.driver and car.guest.is_visible_in_tree())
		game._process(35.)
		assert(not game.moving and not game.tail_car())
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Spare car tests passed")
	quit()
