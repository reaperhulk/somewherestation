extends "res://tests/transfer_car.gd"

func trip(town: int,win: bool,meeting := false):
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0 if meeting else town))
	if meeting:
		c.built = [1,2,0,2,2,0,2,1,0]
		c.orders.sent = [[],[0],[1]]
		c.orders.returns = [0,0,1]
		c.tour.linked = [0,1,1]
	else:
		for site in [1,1,0,1,2,0,1,1,0]: c.built.append((site+town)%3)
	c.first.seals = 7^(1<<c.built[0])
	var t = c.tour
	t.prepare(c)
	var line := 3
	for i in (0 if meeting else 18):
		var path: Array = t.link_hint(t.cursor,7^(1<<town),{},true)
		assert(path)
		line = path[1]
		if t.relay_stop(t.cursor,line)==town: break
		dispatch(s,line)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	var cab = launch(line)
	print("Favor ",town," on ",line," win ",win," left ",cab.target-cab.metres)
	assert(cab.favor_offer and (t.loading_crew() if meeting else t.relay_aboard())==town)
	c.winter.credit = true
	assert(cab.Favor.offer(cab)<0)
	c.winter.credit = false
	case_key(KEY_P)
	var view = cab.spring_view
	assert(view.favor_button)
	case_key(KEY_3)
	for tick in 15: game._process(.04)
	if win: await capture("favor-coach-%d"%town)
	assert(cab.size.x<=1280)
	if win: case_key(KEY_F)
	else: view.favor_button.pressed.emit()
	assert(not cab.spring_view and cab.favor.town==town and not cab.favor_offer)
	var favor = cab.favor
	var photo := false
	for tick in 4000:
		if not game.driver or cab.waiting>0.: break
		var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
		if win and town==1 and cab.speed>=4.5 and cab.lever==0: case_key(KEY_RIGHT)
		if win and town==2 and favor.signal_at(cab) and not favor.called and game.whistle_ready():
			await capture("favor-whistle")
			case_key(KEY_X)
			assert(favor.called)
		if win and town==1 and not photo and favor.coast>1.5:
			photo = true
			await capture("favor-coast")
		if cab.lever!=2 and gap<=(.22 if win else .76):
			if town==0 and win:
				assert(cab.scale_line.survey)
				await capture("favor-brake")
			case_key(KEY_SPACE)
		game._process(1./30.)
	assert(c.winter.credit==win)
	if meeting: assert(t.loading_stops(t.freight_stars)&(1<<town))
	else: assert(t.relay_stops&(1<<town))
	if game.driver:
		assert(not cab.favor and not cab.scale_line.survey)
		cab.delegate()
	home()
	var saved = reload_game(s)
	assert(saved.council.winter.credit==win)
	assert(saved.council.tour.relay_stops==t.relay_stops)
	if win:
		assert(str(s.register.entries[0].notes).contains("Free winter shunt earned"))
		var v = saved.council
		while not v.finished(): dispatch(saved,v.tour.recommended())
		assert(v.winter.begin(v,town) and v.winter.credit)
		v.winter.plan = [town]
		assert(v.winter.shunt(v) and not v.winter.credit)
		assert(not reload_game(saved).council.winter.credit)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame

func run():
	for town in 3:
		if not render: await trip(town,false)
		await trip(town,true)
	if not render: await trip(1,true,true)
	DirAccess.remove_absolute(slot)
	print("Tour favor tests passed")
	quit()
