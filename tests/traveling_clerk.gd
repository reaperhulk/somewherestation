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
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	var m = c.mail
	var w = c.water
	game.build_shop(4)
	game.refresh()
	var costs: Array = w.mail_costs(c)
	print("Meter choices ",costs)
	ui.open("water_trains")
	await capture("meter-choices")
	case_key(KEY_A)
	assert(ui.page=="meter_forecast" and not w.served and m.job<0)
	await capture("meter-forecast")
	case_key(KEY_ESCAPE)
	assert(ui.page=="water_trains" and w.job<0)
	press("A    Compare")
	case_key(KEY_2)
	assert(w.job==1 and ui.page=="water_trains")
	ui.close()
	for town in [1,0,2]:
		if w.job<0: w.prepare(c,town)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	for office in 3: assert(costs[1][office]==m.forecast(c,office))
	var legacy = m.get_script().new()
	legacy.prepare(c,1,true)
	var resumed = m.get_script().new()
	resumed.restore(c,legacy.pack())
	assert(resumed.clerk<0 and resumed.target==legacy.target)
	var old: Array = resumed.trace([1,5])
	assert(old and not old.back()&(4<<2))
	legacy.delivered = [1]
	legacy.best[1] = legacy.target
	legacy.job = -1
	resumed.restore(c,legacy.pack())
	resumed.prepare(c,1)
	assert(resumed.gold[1] and resumed.clerk<0 and resumed.target==legacy.target)
	ui.open("autumn_mail")
	press("Cottonwood")
	assert(m.clerk==1 and m.routes[3].size()==1)
	case_key(KEY_P)
	case_key(KEY_1)
	var where: int = m.routes[1].find([2,5])
	assert(where>=0)
	case_key(KEY_1+where)
	assert(m.plan==[1,5] and m.trace(m.plan).back()&(4<<2))
	await capture("clerk-plan")
	var saved = reload_game(s).council.mail
	assert(saved.plan==m.plan and saved.clerk==1 and saved.target==m.target)
	ui.close()
	m.pending = 1
	dispatch(s,1)
	ui.open("autumn_mail")
	case_key(KEY_D)
	var cab = game.driver
	assert(cab)
	for tick in 300:
		if not cab.junction: break
		game._process(.04)
	assert(cab.clerk_trip==[1,2,1,5])
	var camera: Transform3D = game.camera.transform
	var before: float = cab.metres
	var near: float = game.camera.near
	case_key(KEY_K)
	var view = cab.spring_view
	assert(view and view.stop==2)
	await capture("clerk-window")
	case_key(KEY_1)
	assert(not view.sealed and m.covers.max()<0)
	case_key(KEY_3)
	for tick in 10: game._process(.03)
	assert(view.sealed and m.covers==[-1,2,-1] and before==cab.metres)
	await capture("clerk-strike")
	assert(reload_game(s).council.mail.covers==m.covers)
	for tick in 12: game._process(.03)
	await capture("clerk-ink")
	case_key(KEY_ESCAPE)
	assert(not cab.spring_view and game.camera.near==near and cab.metres==before)
	assert(game.camera.transform.is_equal_approx(camera))
	case_key(KEY_K)
	case_key(KEY_3)
	case_key(KEY_K)
	assert(not cab.spring_view and m.covers==[-1,2,-1])
	case_key(KEY_ESCAPE)
	for tick in 3000:
		if not game.moving: break
		game._process(.06)
	assert(not game.moving)
	ui.open("autumn_mail")
	case_key(KEY_K)
	assert(ui.page=="mail_covers")
	await capture("clerk-album")
	case_key(KEY_ESCAPE)
	assert(ui.page=="autumn_mail")
	ui.close()
	assert(m.state&(4<<2) and "clerk stamped" in str(s.register.entries[0].notes))
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	var stored = reload_game(s).council.mail
	assert(stored.networks[1]&m.CLERK and stored.covers==m.covers)
	var broken: Array = m.pack().duplicate(true)
	broken[7] = [2,1,"lost"]
	var cleaned = m.get_script().new()
	cleaned.restore(c,broken)
	assert(cleaned.covers==[-1,-1,-1] and cleaned.best==m.best)
	for relay in [0,2]:
		m.prepare(c,relay)
		m.pending = 1
		dispatch(s,1)
		ui.open("autumn_mail")
		m.send(ui,5)
		cab = game.driver
		for tick in 300:
			if not cab.junction: break
			game._process(.04)
		case_key(KEY_K)
		assert(cab.spring_view.relay==relay)
		cab.spring_view.controls.get_child(2).pressed.emit()
		for tick in 22: game._process(.03)
		assert(m.covers[relay]==2)
		case_key(KEY_K)
		case_key(KEY_ESCAPE)
		for tick in 3000:
			if not game.moving: break
			game._process(.06)
		while m.job>=0:
			m.pending = m.search(m.state)[1]
			dispatch(s,m.pending)
	assert(reload_game(s).council.mail.covers==[2,2,2])
	ui.open("autumn_mail")
	press("K    Envelopes")
	await capture("clerk-full")
	ui.close()
	m.prepare(c,1)
	assert(m.clerk==1)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Traveling clerk tests passed")
	quit()
