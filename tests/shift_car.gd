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
	assert(c.found(s,1))
	game.build_shop(4)
	for scenario in 3:
		c.home = [1,0,1][scenario]
		c.built = [[0,0],[1,2,0,1,2,0,1,1],[0,0,1]][scenario]
		var f = c.shift
		f.clear()
		f.ticket = 0
		dispatch(s,f.next(c))
		assert(f.step==1)
		game.build_shop(4)
		game.refresh()
		if scenario==0:
			launch(1)
			assert(not game.transfer_car and f.step==1)
			case_key(KEY_ESCAPE)
			home()
		if scenario==2:
			c.yard.host = 0
			c.yard.origin = 2
			assert(c.first.assign(c,1))
			c.Contract.restore(c,[1,2,0])
		var line: int = f.next(c)
		var before: Array = c.stock.duplicate()
		var gain: Array = c.yield_for(line)
		var cab = launch(line)
		var car = game.transfer_car
		assert(car and f.step==2 and car.founders==c.built.slice(0,2))
		print("Car ",scenario," ",car.manifest," ",car.source," mass ",car.weight())
		assert(car.manifest==[[0,0,3],[2,4,0],[0,3,6]][scenario])
		assert(car.origin==[2,1,2][scenario] and car.source==["Guild","Co-op","Yard"][scenario])
		assert(car.supplier==(2 if scenario==2 else -1))
		assert(is_equal_approx(cab.thrust,1.65/car.weight()))
		for i in 3: assert(c.stock[i]==before[i]+gain[i])
		assert(car.get_child_count()<=4 and car.slots.size()==mini(6,car.count))
		assert(car.shift_name() in cab.wagon_button.tooltip_text)
		car.select_detail(5.,1000.)
		var full := triangles(car)
		car.select_detail(45.,1000.)
		var reduced := triangles(car)
		var plain = preload("res://transfer_car.gd").new()
		plain.build(car.origin,0,car.manifest,car.source,car.supplier,car.units)
		assert(plain.get_child_count()==car.get_child_count())
		print("Sign triangles ",full-triangles(plain)," full ",full," distant ",reduced)
		plain.select_detail(45.,1000.)
		assert(triangles(plain)==reduced and reduced<full)
		plain.free()
		car.select_detail(5.,1000.)
		case_key(KEY_W)
		assert(cab.watching_wagon)
		for tick in 260:
			if cab.metres>6.: break
			game._process(.033)
		assert(cab.metres>6.)
		await capture("shift-car-%d"%scenario)
		if scenario==2 and render: await profile(car)
		var origin: int = car.origin
		for tick in 3800:
			if not game.driver: break
			if cab.booking.paused: case_key(KEY_ESCAPE)
			elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
			game._process(1./30.)
		home()
		assert(not game.transfer_car or not game.transfer_car.founders)
		gain[origin] += 1
		for i in 3: assert(c.stock[i]==before[i]+gain[i])
		assert(reload_game(s).council.stock==c.stock)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Shift car tests passed")
	quit()
