extends "res://tests/wagon_budget.gd"

# Fixed camera and sun. Compare with the former wide view (truck detail
# removed and all round fruit, hands and heads culled beyond 24 units).
func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.hide()
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	game.build_shop(4)
	game.refresh()
	Engine.time_scale = 0.
	paused = true
	var passed := true
	for town in 3:
		var hub := 2 if town==1 else 1
		c.built = [hub,hub,0,hub,hub,0,hub,hub]
		c.yard.host = hub
		c.yard.origin = town
		game.refresh()
		var car = game.transfer_car
		game.reset_view()
		game.focus = car.transform*Vector3(0,1.,0)
		game.yaw = car.rotation.y+.32
		game.pitch = .52
		game.distance = 46.
		for tier in [1,0,2]:
			if tier!=1 and "--balanced-only" in OS.get_cmdline_user_args(): continue
			game.quality = tier
			game.configure()
			game.update_view()
			assert(car.small_load)
			var label := "build/transfer-%d-%d"%[town,tier]
			car.select_detail(27.,1000.)
			for child in car.get_children():
				if child.multimesh==car.batches.get(2): child.hide()
			var before := await measure()
			if render: assert(root.get_texture().get_image().save_png(label+"-old.png")==OK)
			for child in car.get_children():
				if child.multimesh==car.batches.get(2): child.show()
			game.fit_drivers()
			assert(car.small_load)
			var after := await measure()
			if render: assert(root.get_texture().get_image().save_png(label+"-small.png")==OK)
			print(label," ",before," -> ",after)
			passed = passed and before[0]>0 and after[0]<=before[0]+1 and after[1]<before[1] and after[3]<=before[3]
		game.distance = 4.73
		game.update_view()
		assert(not car.small_load and not car.reduced and car.body.multimesh==car.fine_boxes)
		if render:
			await measure()
			assert(root.get_texture().get_image().save_png("build/transfer-%d-close.png"%town)==OK)
	paused = false
	Engine.time_scale = 1.
	game.free()
	print("Transfer budget passed ",passed)
	quit(0 if passed else 1)
