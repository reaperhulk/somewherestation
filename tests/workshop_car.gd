extends "res://tests/transfer_car.gd"

func packing():
	for iron in 11:
		for fruit in 16:
			for hands in 14:
				var loads := [iron,fruit,hands]
				var slots := preload("res://transfer_car.gd").bays(loads)
				assert(slots.size()==mini(6,iron+fruit+hands))
				for i in 3:
					assert((i in slots)==(loads[i]>0) and slots.count(i)<=loads[i])

func measure() -> Array:
	for frame in 2: await RenderingServer.frame_post_draw
	var result := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			result.append(root.get_render_info(pass_type,metric))
	return result

func profile(car):
	paused = true
	Engine.time_scale = 0.
	var distance: float = game.distance
	var follow: bool = game.follow
	for tier in [0,1,2]:
		game.quality = tier
		game.configure()
		game.driver.watching_wagon = false
		game.follow = false
		game.focus = car.transform*Vector3(0,1.,0)
		game.distance = 50.
		game.update_view()
		assert(car.small_load)
		car.select_detail(27.,1000.)
		var before := await measure()
		game.fit_drivers()
		var after := await measure()
		print("Mixed car tier ",tier," ",before," -> ",after)
		assert(car.small_load and before[0]>0 and after[0]<=before[0] and after[1]<before[1] and after[3]<=before[3])
		game.follow = follow
		game.driver.watching_wagon = true
		game.distance = distance
		game.update_view()
		assert(not car.small_load)
	paused = false
	Engine.time_scale = 1.

func run():
	packing()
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
	for owner in [0,1,2]:
		c.home = [1,0,0][owner]
		c.built = [[0,0,1],[1,1,0,1,1,0,1,1],[2,2,0,2,1,0,2,1]][owner]
		c.first = c.first.get_script().new()
		var target := 2 if owner==0 else 0
		assert(c.first.assign(c,target))
		if owner==1: c.first.reserve = 9
		if owner==2:
			c.first.last = 2
			c.yard.host = 0
			c.yard.origin = 1
		game.build_shop(4)
		game.refresh()
		var line := 4 if owner==0 else 0
		var before: Array = c.stock.duplicate()
		var gain: Array = c.yield_for(line)
		var cab = launch(line)
		var car = game.transfer_car
		assert(car and car.manifest==[[0,0,3],[0,9,0],[4,3,1]][owner])
		assert(car.source==["Forge siding","Fruit reserve","Yard"][owner])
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
		await capture("workshop-cab-%d"%owner)
		case_key(KEY_W)
		assert(cab.watching_wagon)
		for tick in 260:
			if cab.metres>6.: break
			game._process(.033)
		assert(cab.metres>6.)
		await capture("workshop-load-%d"%owner)
		if owner==2 and render: await profile(car)
		var source: String = car.source
		var origin: int = car.origin
		for tick in 3800:
			if not game.driver: break
			if cab.booking.paused: case_key(KEY_ESCAPE)
			elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
			game._process(1./30.)
		home()
		assert(not game.transfer_car)
		assert(c.stock[origin]==before[origin]+gain[origin]+1)
		assert(s.register.entries[0].notes.any(func(note): return note.begins_with(source+" delivery")))
		if owner==1: assert(not c.first.reserve)
		if owner==2: assert(c.yard.origin<0 and c.first.last==0)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Workshop car tests passed")
	quit()
