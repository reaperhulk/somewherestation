extends "res://tests/express_stage.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = take_express(choice(0),0)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	assert(not game.stage_stop)
	var s = ui.s
	var c = s.council
	c.plans.focus = 0
	joint(s,0,2)
	game.refresh()
	ui.update()
	ui.open("town_plans")
	case_key(KEY_D)
	var w = game.stage_drive
	assert(w.line==2 and w.course==[1,0,0])
	var price = s.pair_quote(2,2)
	var other = s.pair_quote(0,0)
	case_key(KEY_2)
	w.advance(4.)
	assert(w.ended and not c.plans.driver_badges)
	case_key(KEY_R)
	case_key(KEY_1)
	w.advance(2.)
	await capture("stage-reins")
	assert(game.camera.position.x>130.)
	w.advance(5.)
	assert(w.rider.position.z>.8)
	await capture("stage-pickup")
	while w.stopping_point()<7.4: w.advance(.033)
	case_key(KEY_SPACE)
	w.advance(1.)
	assert(w.step==2 and w.rider.position.z<.2)
	case_key(KEY_2)
	while w.stopping_point()<12.: w.advance(.033)
	await capture("stage-brake")
	case_key(KEY_SPACE)
	w.advance(2.)
	assert(w.step==3 and c.plans.driver_badges==4)
	assert("Overland" in w.message.text)
	await capture("stage-finish")
	assert(c.plans.stage_load(c,2)==[3,0,0])
	assert(s.pair_quote(2,2)==price+2 and s.pair_quote(0,0)==other)
	var saved = reload_game(s)
	assert(saved.council.plans.driver_badges==4 and saved.pair_quote(2,2)==price+2)
	var company = finish_opening(saved,0,0)
	var council = company.council
	var guide = council.plans.Guide.new()
	guide.town = 0
	guide.target = 2
	guide.route = [2]
	var forecast = guide.rehearsal(company)
	dispatch(company,2)
	assert(council.stock==forecast.stock and council.plans.stage_note(council,2) in company.register.entries[0].notes)
	council.built = [0,0]
	assert(council.plans.stage_load(council,2)==[5,0,0])
	council.built = [0,1,2,0,1,2,0,1,2]
	assert(council.plans.stage_load(council,2)==[0,0,0])
	var licensed = company.pair_quote(2,2)
	council.plans.driver_badges = 0
	assert(company.pair_quote(2,2)==licensed-2)
	case_key(KEY_ESCAPE)
	assert(not game.stage_drive and ui.page=="town_plans")
	ui.close()
	c.plans.express_from = -1
	c.plans.double_stage = 2
	c.plans.driver_badges = 0
	game.refresh()
	ui.open("town_plans")
	case_key(KEY_V)
	case_key(KEY_D)
	w = game.stage_drive
	assert(w.line==0 and w.course==[0,2,0])
	case_key(KEY_TAB)
	assert(w.line==2 and w.course==[1,0,0])
	case_key(KEY_TAB)
	for hz in [12,60,144]:
		var first: bool = not c.plans.driver_badges
		w.reset()
		drive(w,1./hz)
		if first: assert("Tab" in w.message.text)
		assert(c.plans.driver_badges==1)
	case_key(KEY_TAB)
	drive(w,.04)
	assert(c.plans.driver_badges==5)
	assert("Overland" in w.message.text)
	case_key(KEY_ESCAPE)
	ui.close()
	for town in 3:
		c.plans.double_stage = 0
		c.plans.driver_badges = 0
		c.plans.stage_hub = town
		game.refresh()
		ui.open("town_plans")
		case_key(KEY_D)
		drive(game.stage_drive,.05)
		assert(c.plans.driver_badges==1<<(5-town))
		case_key(KEY_ESCAPE)
		ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Stage drive tests passed")
	quit()

func drive(w,dt):
	for i in 3:
		var stop: bool = w.course[i]==0
		case_key(KEY_1 if w.course[i]==1 else KEY_2)
		for tick in 2000:
			if stop and w.stopping_point()>=w.POSTS[i]: case_key(KEY_SPACE)
			w.advance(dt)
			if w.step!=i or w.ended: break
		assert(w.step==i+1)
