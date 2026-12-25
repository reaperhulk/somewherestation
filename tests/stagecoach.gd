extends "res://tests/town_plans.gd"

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
	var c = s.council
	var o = c.outings
	assert(c.found(s,0))
	c.built = [1,2,0,2,2,0,1,1,0]
	assert(o.stage(c)==0 and o.routes(c)==[-1,5])
	c.built = [1,1,0,2,2,0,2,1,0]
	assert(o.stage(c)==2 and o.routes(c)==[-1,3])
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	press("Pair winter")
	press("Valley Limited + stage")
	var joint = ui.chapter.board.joint
	assert(joint.route==3 and joint.offers.size()==9)
	joint.inspect(ui,0,true)
	assert(ui.page=="joint_service")
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(o.host<0 and o.sponsor<0 and c.winter.job<0)
	ui.open("excursions")
	case_key(KEY_C)
	assert(ui.page=="spring_coaches")
	await capture("stage-tickets")
	assert(ui.sheet.get_parent().size.y<=720)
	var buttons = ui.sheet.find_children("*","Button",true,false)
	assert(buttons.size()==7)
	buttons[3].pressed.emit()
	assert(o.host==0 and o.charter==3 and o.hub==1)
	assert(o.riders(c,o.at,3)==[0,1,2] and o.riders(c,o.at,4).size()==2)
	assert(o.riders(c,[6,6,0],3)==[])
	assert(o.riders(c,[6,0,0],3)==[1,2])
	await capture("stage-board")
	assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_4)
	assert(game.driver and game.party.badges.size()==3)
	for tick in 500:
		if not game.driver.junction: break
		game._process(.03)
	assert(o.at==[1,1,1] and o.roster.size()==3)
	assert("Silver Bend stage" in str(s.register.entries[0].notes))
	case_key(KEY_P)
	assert(game.driver.spring_view and game.driver.spring_view.seats.size()==3)
	assert(o.roster[2][2]==2)
	case_key(KEY_3)
	assert(game.driver.report.text=="Change at Cottonwood")
	await capture("stage-guests")
	case_key(KEY_P)
	case_key(KEY_ESCAPE)
	for tick in 1800:
		if not game.driver and not game.moving: break
		game._process(.06)
	assert(not game.driver and not game.moving)
	var copy = reload_game(s).council.outings
	assert(copy.charter==3 and copy.at==o.at and copy.history==[3])
	while o.host>=0: dispatch(s,o.suggest(c))
	copy = reload_game(s).council.outings
	assert(copy.records[0]==3 and copy.gold[0])
	assert(o.best[0].size()==o.target)
	print("Stage from Cottonwood to Silver Bend in ",o.target," trains")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Stagecoach tests passed")
	quit()
