extends "res://tests/midnight_wire.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	var w = c.coach
	var p = w.plan
	c.winter.trials.medals = 3
	ui.open("last_coach")
	case_key(KEY_R)
	case_key(KEY_6)
	assert(w.fleet==1 and w.job==5)
	press("P    Plan trips")
	var start_day: int = s.day
	for i in 9:
		case_key(KEY_1)
		case_key(KEY_3)
	assert(p.steps.size()==18 and w.state[0]==3 and not w.history and s.day==start_day)
	case_key(KEY_C)
	assert(not c.dispatcher.banner)
	case_key(KEY_Z)
	await capture("coach-detour")
	fits_sheet()
	press("3  ")
	assert(p.steps.size()==2)
	case_key(KEY_X)
	assert(not p.steps and p.editing)
	case_key(KEY_P)
	assert(not p.editing)
	case_key(KEY_P)
	case_key(KEY_R)
	assert(w.current==4)
	case_key(KEY_R)
	var target: int = w.par
	for i in target:
		case_key(KEY_H)
		var choice = root.gui_get_focus_owner()
		assert(choice.name=="CoachHint")
		choice.pressed.emit()
		assert(p.steps.size()==i+1)
		if i==4:
			await capture("coach-plan")
			fits_sheet()
	assert(p.complete(c) and p.steps.any(func(a):return a>=16))
	assert(not game.driver and not game.moving and not w.history and start_day==s.day)
	var schedule: Array = p.steps.duplicate()
	case_key(KEY_1)
	assert(p.steps==schedule and not game.driver)
	await capture("coach-solved")
	fits_sheet()
	var restored = reload_game(s).council
	assert(restored.coach.plan.steps==schedule and restored.coach.plan.complete(restored))
	for bad in [[-1],[3],[false],["0"],[32],schedule+[1],range(19)]:
		restored.coach.plan.restore(restored,bad)
		assert(not restored.coach.plan.steps)
	w.pending = schedule.front()
	dispatch(s,(w.line(c,w.origin_for(w.pending),w.pending%4)+1)%6)
	assert(p.steps==schedule and not w.history)
	case_key(KEY_D)
	assert(game.driver)
	for tick in 2200:
		if game.driver: game.driver.delegate()
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(w.history.size()==1 and p.steps==schedule.slice(1))
	assert(ui.chapter.keys==[-16,-14])
	case_key(KEY_2)
	assert(ui.page=="last_coach")
	case_key(KEY_C)
	assert(c.dispatcher.banner)
	for tick in 400:
		game._process(.04)
		if game.moving and not game.driver and game.journey>.2: break
	assert(game.moving and c.dispatcher.banner and w.history.size()==2)
	await capture("coach-dispatch")
	case_key(KEY_ESCAPE)
	for tick in 2200:
		if not game.moving: break
		game._process(.06)
	assert(not c.dispatcher.banner and p.steps==schedule.slice(2))
	var loaded = reload_game(s).council
	assert(loaded.coach.plan.steps==p.steps and not loaded.dispatcher.banner and loaded.coach.state==w.state)
	case_key(KEY_2)
	press("C    Crew")
	for tick in 9000:
		game._process(.05)
		if not c.dispatcher.banner: break
	assert(not c.dispatcher.banner and not game.driver and not game.moving)
	assert(w.job==-1 and w.best[5]==target and w.gold[5] and not p.steps)
	assert(reload_game(s).council.coach.gold==w.gold)
	ui.open("last_coach")
	case_key(KEY_R)
	case_key(KEY_R)
	case_key(KEY_1)
	case_key(KEY_P)
	case_key(KEY_2)
	assert(not w.fleet and w.job==0 and p.steps==[1])
	assert(reload_game(s).council.coach.plan.steps==[1])
	ui.close()
	case_key(KEY_1)
	assert(game.driver)
	for tick in 2200:
		if game.driver: game.driver.delegate()
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not p.steps and not p.editing and w.history==[1])
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Coach plan tests passed")
	quit()

func fits_sheet():
	if render:
		print("Coach sheet ",ui.sheet.get_parent().size)
		assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
