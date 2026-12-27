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
	game.refresh()
	for scenario in range(4 if render else 5):
		var owner := mini(scenario,3)
		var yard := scenario==4
		if yard:
			c.yard.host = 0
			c.yard.origin = 1
		var supplier: int = owner%3 if owner<3 else 1
		c.home = [1,0,0,2][owner]
		c.built = [[],[1,1],[2,2,0,2,2],[0,1,2,1,0]][owner]
		c.Contract.restore(c,[c.home,supplier,0])
		if owner==3: assert(c.first.assign(c,2))
		game.build_shop(4)
		game.refresh()
		var line: int = c.Contract.line_for(supplier)
		for other in 6: assert(c.contracted_supplier(other)==(supplier if line==other else -1))
		var before: Array = c.stock.duplicate()
		var gain: Array = c.yield_for(line)
		var cab = launch(line)
		var car = game.transfer_car
		assert(car and car.manifest==[[1,0,0],[0,2,0],[0,0,3],[0,2,3],[0,4,3]][scenario])
		assert(car.supplier==supplier and car.units==c.Contract.rate(c,supplier))
		assert(car.origin==(supplier if owner<3 or yard else 2))
		if yard: assert(car.source=="Yard" and car.slots.size()==6)
		assert(is_equal_approx(cab.thrust,1.65/car.weight()))
		assert(car.get_child_count()<=4)
		for i in 3: assert(c.stock[i]==before[i]+gain[i])
		for p in car.places: assert(absf(p.x+.214)+.2<1.28)
		car.select_detail(5.,1000.)
		var full := triangles(car)
		car.select_detail(45.,1000.)
		print(car.title(),"   ",full," to ",triangles(car))
		assert(triangles(car)<full)
		car.select_detail(5.,1000.)
		print("Contract car ",owner," mass ",car.weight())
		case_key(KEY_W)
		assert(cab.watching_wagon)
		assert(c.NAMES[supplier] in cab.wagon_button.tooltip_text and car.title() in cab.wagon_button.tooltip_text)
		for tick in 260:
			if cab.metres>6.: break
			game._process(.033)
		assert(cab.metres>6.)
		await capture("supply-load-%d"%owner)
		if owner==3 and render: await profile(car)
		var source: String = car.source
		var origin: int = car.origin
		for tick in 3800:
			if not game.driver: break
			if cab.booking.paused: case_key(KEY_ESCAPE)
			elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
			game._process(1./30.)
		home()
		if yard: assert(game.transfer_car and game.transfer_car.origin==2 and game.transfer_car.supplier<0)
		else: assert(not game.transfer_car)
		gain[origin] += 1
		if supplier==0:
			# This shipment rides the Orchard Flyer before the first work.
			gain[1] += 1
			gain[2] += 1
		for i in 3: assert(c.stock[i]==before[i]+gain[i])
		assert(s.register.entries[0].notes.any(func(note): return note.begins_with(source+" delivery")))
		assert(reload_game(s).council.stock==c.stock)
	c.built = [0,1,2,1,0,2,1,1,2]
	assert(c.contracted_supplier(4)==-1)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Supplier car tests passed")
	quit()
