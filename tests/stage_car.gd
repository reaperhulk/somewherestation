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
	for i in 5:
		var stage: int = [2,1,0,1,2][i]
		var line: int = [3,4,1,0,3][i]
		c.plans.links = 4 if i in [2,3] else 7
		c.plans.double_stage = 4 if i in [2,3] else 0
		c.plans.stage_hub = -1 if i in [2,3] else stage
		c.built = [stage,stage] if stage!=0 else []
		c.contract = i==4
		c.contract_source = stage if c.contract else -1
		game.refresh()
		if i==0:
			ui.chapter.board.choose(ui,3)
			assert(game.driver.junction)
			game.driver.choose(1)
			case_key(KEY_ESCAPE)
			home()
			assert(not game.transfer_car and s.register.entries[0].train=="west")
		var before: Array = c.stock.duplicate()
		var gain: Array = c.yield_for(line)
		var cab = launch(line)
		var car = game.transfer_car
		assert(car and car.stage==stage and car.origin==stage)
		assert(car.stage_units==(2 if stage==0 else 4))
		assert(car.count==car.stage_units+(2 if c.contract else 0))
		assert(car.get_child_count()<=4 and car.count==car.manifest[stage])
		assert(is_equal_approx(cab.thrust,1.65/car.weight()))
		assert(s.TOWNS[stage]+" stage" in cab.wagon_button.tooltip_text)
		for j in 3: assert(c.stock[j]==before[j]+gain[j])
		case_key(KEY_W)
		for tick in 260:
			if cab.metres>6.: break
			game._process(.033)
		assert(cab.watching_wagon and cab.metres>6.)
		assert(car.waving==(stage==2))
		if not cab.crane: assert("stage" in cab.label.text)
		if i==4: assert("contract ×2" in cab.wagon_button.tooltip_text)
		if car.batches.has(2):
			var batch: MultiMesh = car.batches[2]
			car.select_detail(45.,1000.)
			var far := triangles(car)
			assert(batch.visible_instance_count==car.wide_count)
			batch.visible_instance_count = -1
			print("Wide stage car ",i," ",triangles(car)," to ",far)
			assert(far<triangles(car))
			car.select_detail(5.,1000.)
			assert(batch.visible_instance_count==-1)
		await capture("stage-car-%d"%i)
		if i==4 and render: await profile(car)
		for tick in 3800:
			if not game.driver: break
			if cab.booking.paused: case_key(KEY_ESCAPE)
			elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
			game._process(1./30.)
		home()
		assert(not game.transfer_car)
		assert(c.stock[stage]==before[stage]+gain[stage]+1)
		assert(reload_game(s).council.stock==c.stock)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Stage car tests passed")
	quit()
