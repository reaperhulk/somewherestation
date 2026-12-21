extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		printerr("Run with -- --integration to keep your railway untouched.")
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for key in [5,6,1,5,6,1,5,6,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		s.improve()
	assert(s.day==10 and s.level==3 and s.funds==185 and s.stamps==[3,3,3] and not s.improve() and s.lamp_mask()==0)
	game.build_shop(3)
	game.refresh()
	ui.choose(4)
	await capture("lamp-town")
	press("Collect town lamps")
	assert(ui.page=="first_rides")
	await capture("lamp-offers")
	ui.close()
	var slot := "user://lamps-%d.cfg"%OS.get_process_id()
	assert(s.save_game(slot,1)==OK)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	data.erase_section_key("station","town_lamps")
	assert(data.save(slot)==OK)
	var classic = preload("res://service.gd").new()
	assert(classic.try_restore(slot)==1 and classic.improve() and classic.level==4)
	for town in [1,2]:
		ui.reserve(0,town)
		ui.reserve(1,0)
		case_key(KEY_4)
		var cab = game.driver
		assert(cab and cab.junction)
		game._process(1.55)
		await capture("lamp-limited" if town==1 else "lamp-canyon")
		case_key(KEY_3)
		game._process(.55)
		assert(game.moving and cab.line==(game.through if town==1 else game.canyon))
		for leg in 2:
			var applied := false
			for i in 1200:
				if not game.driver or cab.waiting>0.: break
				if not applied and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.2:
					case_key(KEY_SPACE)
					applied = true
				game._process(1./30.)
				if game.driver: assert(absf(game.travelled-cab.metres)<.01)
			if leg==0:
				assert(cab.waiting>0 and game.driver)
				game._process(1.)
				if town==1: await capture("lamp-unload")
				game._process(2.1)
				assert(cab.second_leg)
			else: assert(not game.driver)
		assert(s.register.entries[0].charges["Smooth stop"]==8)
		game._process(45.)
		assert(not game.moving and s.lamp_mask()==(3 if town==1 else 7))
		assert(s.save_game(slot,1)==OK)
		var resumed = preload("res://service.gd").new()
		assert(resumed.try_restore(slot)==1 and resumed.lamp_mask()==s.lamp_mask())
		assert(resumed.ready_to_build()==(town==2) and resumed.register.total(0)==s.register.total(0))
	game.street_view()
	ui.controls.hide()
	await capture("lamp-street")
	ui.controls.show()
	game.reset_view()
	game.update_view()
	# A missed brake costs just one tip, even if we miss the first stop.
	ui.reserve(0,1)
	ui.reserve(1,0)
	case_key(KEY_4)
	case_key(KEY_3)
	game._process(.55)
	var retry = game.driver
	for frame in 1200:
		if retry.second_leg: break
		game._process(1./30.)
	assert(retry.second_leg and not s.register.entries[0].charges.has("Smooth stop"))
	for frame in 1200:
		if not game.driver: break
		if retry.target-retry.metres-retry.speed*retry.speed/(2.*retry.resistance)<=.2:
			case_key(KEY_SPACE)
		game._process(1./30.)
	assert(not game.driver and s.register.entries[0].charges["Smooth stop"]==4)
	game._process(45.)
	DirAccess.remove_absolute(slot)
	ui.choose(4)
	await capture("lamp-home")
	press("Build Main Street")
	assert(ui.page=="finale")
	if render:
		await process_frame
		game.queue_free()
		await process_frame
	print("Lamplight tests passed")
	quit()
