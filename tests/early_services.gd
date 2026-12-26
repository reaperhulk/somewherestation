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
		var guide = ui.chapter.board.guide
		var original: Array = c.pack().duplicate(true)
		assert(guide.today)
		case_key(KEY_T)
		assert(not guide.today and not guide.route)
		case_key(KEY_H)
		assert(not guide.rehearsal(s).missing(guide.target).max())
		case_key(KEY_T)
		assert(guide.today and not guide.route)
		if town!=1:
			case_key(KEY_6)
			assert(not guide.route)
		for side in 2:
			case_key(KEY_H)
			var result = guide.rehearsal(s)
			assert(guide.lamps(s)==7 and not result.missing(guide.target).max())
			print("Morning ",town," to ",guide.target," ",guide.route," ",result.stock)
			assert(c.pack()==original and not s.done)
			press("First project")
		case_key(KEY_X)
		for line in [[3,4],[5,1,0],[4,1]][town]: case_key(KEY_1+line)
		var expected = guide.rehearsal(s)
		await capture("morning-%d"%town)
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
		var plan: Array = guide.route.duplicate()
		press("Confirm permanent home")
		game.refresh()
		assert(c.home==town and ui.chapter.council_button.text=="Home trains")
		ui.chapter.council_button.pressed.emit()
		assert(c.morning==plan and reload_game(s).council.morning==plan)
		var detour = reload_game(s)
		detour.council.arrive(detour,c.LINES[0],[],true)
		assert(not detour.council.morning and detour.council.stock[0]>=2)
		var changed = reload_game(s)
		changed.council.prioritize(3-town-guide.target)
		assert(not changed.council.morning)
		for bad in [[-1],[0,"1"],[6],[0,0,0,0,0,0,0],[5] if town!=1 else [1.5]]:
			changed.council.morning = bad
			assert(not reload_game(changed).council.morning)
		assert(root.gui_get_focus_owner().name=="HomeDeparture")
		case_key(KEY_P)
		assert(ui.page=="home_preview" and guide.route==plan)
		case_key(KEY_Z)
		case_key(KEY_ESCAPE)
		assert(ui.page=="council" and c.morning==plan)
		await capture("early-trains-%d"%town)
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
		assert(early.blocked(s,5).is_empty()==(town==1))
		if town!=1:
			case_key(KEY_6)
			assert(not game.driver and ui.page=="council" and not s.done)
		if town==0:
			ui.close()
			assert(ui.chapter.keys[1]==-1)
			await capture("morning-next")
			case_key(KEY_1)
			assert(game.driver)
			finish(3)
			assert(c.charge==1 and c.stock==[1,1,0])
			assert(c.morning==[4] and reload_game(s).council.morning==[4])
			case_key(KEY_2)
			assert(ui.page=="home_preview" and guide.rehearsal(s).stock==expected.stock)
			await capture("morning-edit")
			press("Save plan")
			assert(ui.page=="")
			case_key(KEY_1)
			finish(4)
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
		assert(s.lamp_mask()==7 and not c.morning and expected.stock==c.stock)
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
		if town==2:
			trip(2)
			assert(s.stamps[2]==3)
			c.plans.partner = 2
			ui.open("town_plans")
			press("Silver Bend")
			assert(ui.page=="exchange")
			press("Drive Silver Bend")
			assert(game.driver)
			finish(2)
			assert(c.plans.loaded)
			ui.open("exchange")
			await capture("early-clock")
			var blocked := false
			for b in ui.sheet.find_children("*","Button",true,false):
				if b.text.contains("Orchard Flyer"): blocked = b.disabled
			assert(blocked)
			press("Drive Canyon Mail")
			assert(game.driver)
			finish(4)
			assert(c.plans.visits==[1,0,0] and not c.plans.loaded)
		ui.close()
		if render:
			while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Early services tests passed")
	quit()
