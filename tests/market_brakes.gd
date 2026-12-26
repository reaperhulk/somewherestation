extends "res://tests/market_car.gd"

func test_local(owner: int,other: int,win: bool):
	var m = ui.s.council.markets
	var seals: int = m.brakes
	ui.open("market_days")
	case_key(KEY_G)
	assert(m.testing)
	if owner==0 and other==0 and win:
		await capture("brake-offer")
		assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_4)
	assert(not game.driver)
	case_key(KEY_1+other)
	var cab = game.driver
	assert(cab)
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	var trial = cab.pilot
	assert(trial and trial.market and trial.workshop==owner and trial.route==other)
	print("Brakes ",owner," to ",other," span ",trial.span," win ",win)
	var shot := false
	for tick in 4800:
		if not game.driver: break
		if cab.booking.paused: case_key(KEY_ESCAPE)
		elif cab.waiting<=0. and not cab.second_leg and trial.active() and win:
			if not shot and trial.progress>.29 and other==(owner+1)%3:
				shot = true
				await capture("brake-drive-%d"%owner)
				assert(cab.size.x<=1280)
			match owner:
				0:
					if trial.progress>.55 or (trial.progress>.14 and trial.progress<.47):
						if cab.lever!=1: case_key(KEY_RIGHT)
					elif cab.lever!=0: case_key(KEY_UP)
				1:
					if cab.speed>=5. and cab.lever==0: case_key(KEY_RIGHT)
					elif cab.speed<4.2 and cab.lever==1: case_key(KEY_UP)
				2:
					if trial.inside(): case_key(KEY_X)
		elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
			case_key(KEY_SPACE)
		game._process(1./30.)

	for tick in 2200:
		if not game.moving and not game.driver: break
		game._process(.06)
	assert(not game.driver and not game.moving)
	assert(m.brakes==(seals|(1<<other) if win else seals))
	assert(game.market_car.certificates==m.brakes and game.market_car.brake_percent==m.boost(game.market_car.slots))
	assert(reload_game(ui.s).council.markets.pack()==m.pack())
	if win: assert("Brake test passed" in str(ui.s.register.entries[0].notes))

func plates(owner: int):
	ui.open("market_days")
	if owner==2: await capture("plates-board")
	case_key(KEY_B)
	assert(ui.page=="" and game.market_car.certificates==7)
	await capture("plates-full" if owner<0 else "plates-%d"%owner)
	game.reset_view()
	game.update_view()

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
	var m = c.markets
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		assert(not m.available(c))
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)
	assert(m.available(c))
	game.build_shop(4)
	game.refresh()
	for owner in 3:
		m = m.get_script().new()
		c.markets = m
		ui.open("market_days")
		if not owner: await capture("brake-warehouse")
		case_key(KEY_1+owner)
		case_key(KEY_1)
		if not render: await test_local(owner,0,false)
		for other in 3: await test_local(owner,other,true)
		assert(m.brakes==7 and m.boost([0,0,1,2])==30)
		var old = m.get_script().new()
		old.restore(c,m.pack().slice(0,9))
		assert(old.brakes==0 and old.state==m.state)
		m.begin(0)
		await ride_market(1)
		await ride_market(0)
		await ride_market(2)
		if owner==0: await plates(-1)
		await ride_market(3)
		await plates(owner)
		assert(game.market_car.brake_percent==(30 if owner==1 else 20))
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Market brake tests passed")
	quit()
