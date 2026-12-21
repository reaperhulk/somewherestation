extends "res://tests/desk.gd"

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for key in [5,6,1,0,7,5,8,3,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
		s.improve()
	assert(s.level==4)
	s.celebrated = true
	game.build_shop(4)
	game.refresh()
	var slot := "user://fair-drive-%d.cfg"%OS.get_process_id()
	for trip in 6:
		var key: int = [5,7,5,7,5,7][trip]
		var old: Array = s.fair.pack().duplicate(true)
		var cash: int = s.funds+s.pair_quote(key/3,key%3)
		case_key(KEY_1)
		var form = ui.sheet.get_child(-1)
		if trip<4:
			form.picks[key%3].grab_focus()
			form.pick_map(key/3)
			assert("Swap destinations" in form.advice.text)
		form.picks[key/3].grab_focus()
		form.pick_map(key%3)
		assert(form.pair==[key/3,key%3] and form.inset.pin==key%3)
		assert(s.fair.pack()==old and s.manifest==[-1,-1])
		assert("Orchard Flyer" in form.ride.text)
		if trip<4: assert(s.seeds.JOBS[trip] in form.advice.text)
		if trip==0: await capture("fair-tickets")
		if trip==2:
			assert("Build Bandstand" in form.project.text)
			await capture("fair-build")
		case_key(KEY_4)
		var cab = game.driver
		assert(cab.junction and cab.orchard)
		game._process(4.8)
		assert(not game.moving and s.fair.pack()==old)
		if trip==0: await capture("fair-choice")
		case_key(KEY_3 if trip<4 else KEY_1 if trip==4 else KEY_2)
		game._process(.05)
		assert(game.moving and s.funds==cash)
		if trip<4:
			assert(cab.line==game.flyer and s.seeds.dates.size()==trip+1)
			for leg in 2:
				for frame in 1600:
					if not game.driver or cab.waiting>0.: break
					if cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<.23:
						case_key(KEY_SPACE)
					game._process(1./30.)
					if game.driver: assert(absf(game.travelled-cab.metres)<.02)
				if leg==0:
					assert(cab.waiting>0.)
					game._process(1.)
					if trip==0: await capture("fair-lift")
					game._process(2.1)
					assert(cab.second_leg and cab.destination=="Cottonwood")
			assert(not game.driver and s.funds==cash+8)
		else:
			assert(cab.line==(game.bend_stop if trip==4 else game.east))
			case_key(KEY_ESCAPE)
		game._process(60.)
		assert(not game.moving)
		if trip in [2,3]: assert(s.build_venue(key%3))
		assert(s.save_game(slot,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(slot)==1 and restored.seeds.dates==s.seeds.dates)
		assert(restored.register.total(0)==s.register.total(0) and restored.fair.pack()==s.fair.pack())
	assert(s.fair.loads==[0,2,2] and s.fair.guests==[0,1,2])
	# The last guest group for Cottonwood rides with Red Bluff freight.
	ui.choose(0)
	var west = ui.sheet.get_child(-1)
	west.picks[1].grab_focus()
	west.pick_map(0)
	assert("both loads" in west.advice.text and "Guests 2 / 2" in west.outcome.text)
	await capture("fair-express")
	case_key(KEY_4)
	case_key(KEY_2)
	game._process(.55)
	var direct = game.driver
	assert(direct.direct==0 and s.fair.loads[0]==1)
	for frame in 1600:
		if not game.driver: break
		if direct.target-direct.metres-direct.speed*direct.speed/(2.*direct.resistance)<.23:
			case_key(KEY_SPACE)
		game._process(1./30.)
	assert(not game.driver and s.fair.loads[0]==2 and s.fair.guests[1]==2)
	assert(s.fair.direct_load(s,0)=="")
	game._process(60.)
	assert(s.save_game(slot,1)==OK)
	var stored = preload("res://service.gd").new()
	assert(stored.try_restore(slot)==1 and stored.fair.loads==[2,2,2])
	ui.build_venue(0)
	for i in 2:
		ui.choose(1)
		var fare = ui.sheet.get_child(-1)
		fare.pick_map(0)
		if i==1: assert("Open the Valley Fair" in fare.project.text)
		fare.book.pressed.emit()
		game.act(3)
		game._process(40.)
	assert(s.fair.ready())
	s.fair.opened = true
	ui.choose(0)
	var cider = ui.sheet.get_child(-1)
	assert("Chile cider" in cider.outcome.text and s.fair.recipes==0)
	await capture("fair-recipe-map")
	ui.close()
	DirAccess.remove_absolute(slot)
	if render:
		await process_frame
		game.queue_free()
		await process_frame
	print("Fair driving tests passed")
	quit()
