extends "res://tests/tour_loans.gd"

func run():
	for line in ([3] if render else [3,4]):
		await trip(line)
	print("Swing tests passed")
	quit()

func trip(line: int):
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
	assert(c.found(s,0))
	c.built = [1,1,0,2,1,0,1,1,0] if line==3 else [2,2,0,2,1,0,1,1,0]
	c.first.seals = 7^(1<<c.built[0])
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var o = c.outings
	assert(w.begin(c,0))
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	w.restore_swing(c,[7-line,true])
	assert(w.swing_line<0)
	o.begin(c,0,o.relief_route(c))
	dispatch(s,line)
	assert(w.swing_line==line and not w.swing_ready)
	assert(reload_game(s).council.winter.swing_line==line)
	game.refresh()
	ui.open("winter")
	await shot("swing-offer")
	case_key(KEY_G)
	var dock = game.swing_dock
	assert(dock and not game.bluff.open)
	await capture("swing-porch")
	case_key(KEY_SPACE)
	case_key(KEY_SPACE)
	assert(dock.running and not dock.streak)
	for n in 3:
		for tick in 240:
			game._process(.025)
			assert(absf(dock.swing.angle)<.18)
			assert(dock.swing.seat.position.is_equal_approx(dock.swing.hangers.transform*Vector3.DOWN*dock.swing.LENGTH))
			if dock.on_gold(): break
		assert(dock.on_gold())
		if n==1: await capture("swing-push")
		var tap := InputEventMouseButton.new()
		tap.position = game.camera.unproject_position(dock.swing.seat.global_position)
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		game._unhandled_input(tap)
		assert(dock.streak==n+1 and not dock.on_gold())
	assert(w.swing_ready and reload_game(s).council.winter.swing_ready)
	for tick in 28: game._process(.025)
	await capture("swing-gold")
	case_key(KEY_ENTER)
	assert(not game.swing_dock and game.bluff.swing.angle==0.)
	ui.chapter.board.choose(ui,line)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	assert(cab.swing_brakes and not cab.can_glide())
	var tip: int = cab.tip
	var stops := 0
	var coast := 0
	var cancelled := false
	for tick in 3000:
		if not game.driver: break
		if cab.booking.paused or (cab.trade and cab.trade.paused): case_key(KEY_ESCAPE)
		if cab.waiting<=0. and cab.can_glide() and cab.lever==cab.Lever.POWER:
			assert("Coast to gold" in cab.buttons.get_child(1).text)
			if not cancelled: await capture("swing-coast")
			case_key(KEY_RIGHT)
			if not cancelled:
				case_key(KEY_UP)
				assert(cab.lever==cab.Lever.POWER)
				cancelled = true
				case_key(KEY_RIGHT)
			assert(cab.lever==cab.Lever.COAST)
			coast += 1
		var before: int = cab.lever
		game._process(.04 if line==3 else 1./12.)
		if game.driver and before==cab.Lever.COAST and cab.lever==cab.Lever.BRAKE:
			stops += 1
			assert(absf(cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance))<cab.TOLERANCE)
			if stops==1: await capture("swing-brakes")
	if game.driver: print("status ",cab.label.text," ",cab.report.text," ",cab.waiting," ",cab.target," ",cab.metres," ",cab.speed," ",cab.booking.paused," ",cab.second_leg)
	print("Swing ",line," coasts ",coast," stops ",stops)
	assert(not game.driver and stops==2 and coast==2)
	assert(s.register.entries.front().charges["Smooth stop"]==2*tip)
	if not render:
		for tick in 1500:
			if not game.moving: break
			game._process(.06)
		assert(not game.moving)
		ui.open("winter")
		ui.chapter.board.choose(ui,7-line)
		cab = game.driver
		for i in 500:
			if not cab.junction: break
			game._process(.03)
		assert(not cab.swing_brakes and not cab.can_glide())
		cab.delegate()
		for tick in 1800:
			if not game.moving: break
			game._process(.06)
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
