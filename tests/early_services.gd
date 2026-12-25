extends "res://tests/town_plans.gd"

func start():
	var s = Service.new()
	for town in [0,1,2,0,1,2]:
		assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
		if s.level<2 and s.ready_to_build(): assert(s.improve())
	assert(s.level==2 and s.stamps==[2,2,2])
	return s

func finish(line: int):
	var s = ui.s
	if game.driver: case_key(KEY_ESCAPE)
	for i in 1500:
		if not game.moving and not game.driver: break
		game._process(.06)
	assert(not game.moving and not game.driver)
	var c = s.council
	assert(s.register.entries[0].train==c.LINES[line])
	var copy = reload_game(s)
	assert(copy.council.pack()==c.pack() and copy.lamp_mask()==s.lamp_mask())
	assert(copy.stamps==s.stamps and copy.register.entries[0].train==c.LINES[line])

func trip(line: int):
	var c = ui.s.council
	ui.open("council")
	var gain: Array = c.yield_for(line,true)
	var stock: Array = c.stock.duplicate()
	case_key(KEY_1+line)
	assert(game.driver)
	finish(line)
	for i in 3: assert(c.stock[i]==stock[i]+gain[i])

func run():
	var early = preload("res://early_services.gd")
	for town in 3:
		var local = Service.new()
		for day in 2:
			assert(local.book_pair(town,town) and local.serve(2) and local.dispatch()>0)
		assert(local.council.found(local,town))
		assert(early.active(local) and early.blocked(local,0)==early.CLOSED[0])
		assert(early.blocked(local,1).is_empty()==(town==1))
		assert(early.blocked(local,2).is_empty()==(town==2))
		local.level = 4
		assert(not early.active(local))
		game = preload("res://station.tscn").instantiate()
		game.service = start()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		var s = ui.s
		var c = s.council
		game.build_shop(2)
		game.refresh()
		assert(game.bluff and game.east and game.bend_stop)
		ui.open("council")
		if town==0: await capture("early-homes")
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
		press(c.NAMES[town])
		press("Confirm permanent home")
		game.refresh()
		assert(c.home==town and ui.chapter.council_button.text=="Home trains")
		ui.chapter.council_button.pressed.emit()
		await capture("early-trains-%d"%town)
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
		assert(early.blocked(s,5).is_empty()==(town==1))
		if town!=1:
			case_key(KEY_6)
			assert(not game.driver and ui.page=="council" and not s.done)
		if town==0:
			trip(3)
			assert(c.charge==1 and c.stock==[1,1,0])
			trip(4)
			assert(not c.charge and c.stock==[5,1,4])
		elif town==1:
			case_key(KEY_6)
			var cab = game.driver
			assert(cab and cab.early_flyer and cab.selected==3)
			assert("flyer" in ui.branch_jobs.stops(s,false))
			await capture("early-fork")
			case_key(KEY_2)
			assert(cab.selected==1)
			case_key(KEY_4)
			assert(cab.selected==3)
			for tick in 20:
				game._process(.05)
				if not cab.junction: break
			assert(cab.line==game.flyer and cab.selected==2 and cab.second_town=="Cottonwood")
			finish(5)
			assert(s.lamp_mask()==6 and s.seeds.dates.is_empty() and c.stock==[0,1,1])
			trip(1)
			trip(0)
			assert(c.stock==[6,3,1])
		else:
			trip(4)
			assert(c.charge==5 and c.stock==[1,0,1])
			trip(1)
			assert(not c.charge and c.stock==[5,6,5])
		assert(s.lamp_mask()==7)
		ui.open("council")
		await capture("early-stores-%d"%town)
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
		if town==1:
			# A split booking from the ordinary desk waits for the player.
			ui.chapter.depart(5)
			for tick in 10: game._process(.05)
			assert(game.driver and game.driver.early_flyer and game.driver.selected<0)
			case_key(KEY_1)
			finish(2)
			assert(c.stock==[6,3,3] and s.seeds.dates.is_empty())
		ui.close()
		if render:
			while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Early services tests passed")
	quit()
