extends "res://tests/school_stage.gd"

func run():
	await setup_stage()
	var s = ui.s
	var c = s.council
	var m = c.markets
	var pals = m.pals
	var path = pals.paths(m,3,m.supplier,m.state)[1]
	ui.close()
	for line in path:
		m.pending = line
		dispatch(s,line)
	assert(pals.earned==128 and not pals.replies)
	game.refresh()
	ui.open("market_days")
	press("Toy train")
	case_key(KEY_4)
	var toys = game.headgate.toys
	assert(toys.mail[3]==[1] and game.at_toys())
	await shot("letter-wagon")
	tap_toy(toys.envelope(3,0))
	assert(ui.page=="market_story" and toys.reading)
	await shot("letter-out")
	case_key(KEY_ESCAPE)
	case_key(KEY_ENTER)
	assert(not toys.reading)
	case_key(KEY_R)
	assert(toys.reading)
	case_key(KEY_F)
	assert(not game.driver)
	if not render:
		case_key(KEY_D)
		for tick in 2400:
			if game.driver: game.driver.delegate()
			if not game.moving and not game.driver: break
			game._process(.06)
		assert(not game.driver and not game.moving and not pals.replies)
		ui.open("market_days")
		press("Toy train")
		case_key(KEY_4)
		case_key(KEY_R)
	case_key(KEY_D)
	var cab = game.driver
	assert(cab and cab.letter_run==7 and cab.selected==2)
	await letter_drive(cab,true)
	assert(pals.replies==128 and not pals.deliver(s,7))
	assert(pals.REPLIES[2][1] in str(s.register.entries[0].notes))
	var receipt := {}
	s.pair_quote(1,2,receipt)
	assert(receipt["School replies"]==2)
	var loaded = reload_game(s)
	assert(loaded.council.markets.pals.replies==128)
	pals.restore_replies(511)
	assert(pals.replies==128)
	ui.open("market_days")
	press("Toy train")
	case_key(KEY_4)
	assert(game.headgate.toys.answers==128)
	await shot("letter-stamp")
	case_key(KEY_R)
	await shot("letter-reply")
	case_key(KEY_D)
	assert(not game.driver)
	case_key(KEY_G)
	assert(game.headgate.toys.gift==7 and game.at_garden())
	await shot("peach-gift")
	case_key(KEY_ENTER)
	await shot("peach-note")
	case_key(KEY_R)
	assert(ui.page=="market_story" and game.headgate.toys.reading)
	ui.close()
	# Try each direction independently, including both destinations
	# from a single school.
	for school in 3:
		m.requests[3] = school
		pals.earned = (7^(1<<school))<<(3*school)
		pals.replies = 0
		game.refresh()
		var train = game.headgate.toys
		assert(train.mail[3].size()==2)
		for n in 2:
			var other: int = train.mail[3][n]
			train.visit(ui,3)
			tap_toy(train.envelope(3,n))
			assert(train.reading and ui.page=="market_story")
			if not render:
				case_key(KEY_F if n else KEY_D)
				assert(game.driver and game.driver.letter_run==school*3+other)
				await letter_drive(game.driver,false)
				assert(pals.received(school,other))
			else:
				ui.close()
				pals.replies |= 1<<(school*3+other)
			game.refresh()
			train = game.headgate.toys
		train.visit(ui,3)
		case_key(KEY_R)
		if school==2: await shot("letter-both")
		ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("School reply tests passed")
	quit()

func letter_drive(cab,picture: bool):
	var second := false
	for tick in 4200:
		if not game.driver and not game.moving: break
		if game.driver and not cab.junction:
			if cab.second_leg and not second:
				second = true
				if picture: await shot("letter-run")
			if cab.booking.paused: case_key(KEY_ESCAPE)
			elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
				case_key(KEY_SPACE)
		game._process(1./30.)
	assert(second and not game.driver and not game.moving)
