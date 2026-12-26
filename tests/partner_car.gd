extends "res://tests/workshop_car.gd"

func run():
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
	game.build_shop(4)
	for i in 4:
		var town := [2,1,0,2][i] as int
		var line := 5-town
		c.plans.loan_from = town
		c.plans.partner = (town+1)%3
		c.plans.links = 1<<c.plans.partner
		c.built = [town,town] if i==3 else []
		c.contract = i==3
		c.contract_source = town if c.contract else -1
		game.refresh()
		if i==0:
			ui.chapter.board.choose(ui,line)
			game.driver.choose(1)
			case_key(KEY_ESCAPE)
			home()
			assert(not game.transfer_car and s.register.entries[0].train=="west")
		var before: Array = c.stock.duplicate()
		var gain: Array = c.yield_for(line)
		var cab = launch(line)
		var car = game.transfer_car
		assert(car and car.loan==town and car.bay_owner==c.plans.partner and car.origin==town)
		assert(car.count==(4 if c.contract else 2) and car.manifest[town]==car.count)
		assert(car.get_child_count()<=4 and is_equal_approx(cab.thrust,1.65/car.weight()))
		for j in 3: assert(c.stock[j]==before[j]+gain[j])
		assert(s.TOWNS[town]+" ×2" in cab.wagon_button.tooltip_text)
		if c.contract: assert("contract ×2" in cab.wagon_button.tooltip_text)
		case_key(KEY_W)
		for tick in 260:
			if cab.metres>6.: break
			game._process(.033)
		assert(cab.watching_wagon and cab.metres>6. and car.waving==(town==2))
		car.select_detail(5.,1000.)
		var close := triangles(car)
		car.select_detail(45.,1000.)
		print("Bay ",i," triangles ",close," -> ",triangles(car))
		assert(triangles(car)<close)
		car.select_detail(5.,1000.)
		await capture("partner-car-%d"%i)
		if render:
			assert(root.get_visible_rect().encloses(cab.get_global_rect()))
			if i==3: await profile(car)
		for tick in 3800:
			if not game.driver: break
			if cab.booking.paused: case_key(KEY_ESCAPE)
			elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
			game._process(1./30.)
		home()
		assert(not game.transfer_car)
		assert(c.stock[town]==before[town]+gain[town]+1)
		assert(reload_game(s).council.stock==c.stock)
	c.built = [1,2,0,1,2,0,1,2,0]
	assert(c.plans.loan_source(c,3)<0)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Partner car tests passed")
	quit()
