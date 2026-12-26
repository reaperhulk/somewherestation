extends "res://tests/water_trains.gd"

func launch(line: int):
	ui.chapter.board.choose(ui,line)
	var cab = game.driver
	assert(cab)
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	assert(not cab.junction)
	return cab

func home():
	for tick in 2200:
		if not game.moving and not game.driver: break
		game._process(.06)
	assert(not game.moving and not game.driver)

func triangles(car) -> int:
	var total := 0
	for child in car.get_children():
		if not child.visible: continue
		var batch: MultiMesh = child.multimesh
		var n := batch.visible_instance_count
		if n<0: n = batch.instance_count
		var mesh := batch.mesh
		total += n*mesh.get_faces().size()/3
	return total

func zoom_curves():
	var wagon = preload("res://transfer_car.gd").new()
	wagon.build(2,6)
	var limited: Curve3D = game.Through.alignment(game.path,game.bluff.section,game.east.route)
	for curve: Curve3D in [game.bluff.route,game.east.route,game.bend_stop.route,limited]:
		for i in 36:
			var offset := i*curve.get_baked_length()/36.
			var van := curve.sample_baked_with_rotation(offset,true).rotated_local(Vector3.UP,-PI/2)
			wagon.place(curve,offset,0.,van)
			wagon.select_detail(44. if i%2 else 5.,1000.)
			assert(wagon.small_load==bool(i%2))
			var link: Transform3D = wagon.transform*wagon.link_pose
			assert((link*Vector3(.5,0,0)).distance_to(van*Vector3(1.61,.676,0))<.001)
			if render:
				assert(wagon.body.multimesh.get_instance_transform(wagon.drawbar).is_equal_approx(wagon.link_pose))
	wagon.free()

func wave_cost(car):
	var writes := 0
	var baseline := 0
	for frame in range(1,421):
		var metres := frame/30.
		baseline += 2*car.arms.size()
		writes += car.greet(metres,car.position)
		for i in car.arms.size():
			var t: float = metres-i*.54
			assert(bool(car.raised&(1<<i))==(t>0. and t<11.))
	assert(writes<baseline and not car.raised and not car.waving)
	print("Six hands, transform writes ",baseline," -> ",writes)
	assert(car.greet(6.,car.position)==12)
	assert(car.greet(6.,car.position+Vector3.UP*16.)==12)
	assert(car.greet(6.,car.position+Vector3.UP*16.)==0)
	assert(car.greet(6.,car.position)==12 and car.greet(0.,car.position)==12)

func run():
	var types := []
	for town in 3:
		var last := 0.
		for n in range(1,7):
			var wagon := preload("res://transfer_car.gd").new()
			wagon.build(town,n)
			assert(wagon.places.size()==n and wagon.weight()>last)
			last = wagon.weight()
			assert(wagon.get_child_count()<=4)
			for p in wagon.places: assert(absf(p.x+.214)+.20<1.28)
			var full := triangles(wagon)
			wagon.select_detail(30.,1000.)
			var far := triangles(wagon)
			assert(far<full)
			if n==6: print(wagon.title(),"    ",full," to ",far," triangles before distance culling")
			assert(wagon.reduced and wagon.drawbar<wagon.simple.x)
			wagon.select_detail(40.,1000.)
			var tiny := triangles(wagon)
			assert(tiny<far and wagon.small_load and wagon.drawbar<wagon.plain_boxes.instance_count)
			if n==6: print("Wide ",wagon.title(),"    ",tiny)
			wagon.select_detail(32.,1000.)
			assert(wagon.small_load)
			wagon.select_detail(27.,1000.)
			assert(not wagon.small_load and triangles(wagon)==far)
			wagon.select_detail(45.,1000.)
			wagon.select_detail(5.,1000.)
			assert(not wagon.reduced and triangles(wagon)==full)
			if town==2 and n==6: wave_cost(wagon)
			wagon.free()
		types.append(last)
	assert(types[0]>types[1] and types[1]>types[2])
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
	clear_curves()
	zoom_curves()
	assert(not game.tail_car())
	for town in [0,2,1]:
		var hub := 2 if town==1 else 1
		c.built = [hub,hub,0,hub,hub,0,hub,hub]
		c.yard.host = hub
		c.yard.origin = -1
		game.build_shop(4)
		dispatch(s,c.orders.corridor(c,town,hub))
		game.refresh()
		var parked = game.transfer_car
		assert(parked and parked.origin==town and parked.count==6)
		game.refresh()
		assert(game.transfer_car==parked)
		if town==0:
			ui.open("council")
			press("Cottonwood yard")
			await capture("car-offer")
			press("Inspect wagon")
			assert(not game.follow and game.focus.distance_to(parked.position)<1.2)
			await capture("car-inspect")
		if town==2:
			# Override the Valley Limited at the points with a Red Bluff local.
			ui.chapter.board.choose(ui,3)
			assert(game.driver.junction)
			game.driver.choose(1)
			case_key(KEY_ESCAPE)
			for tick in 300:
				if not game.driver: break
				game._process(.05)
			assert(not game.transfer_car and c.yard.origin==town)
			home()
			assert(game.transfer_car and game.transfer_car.origin==town)
		var line := hub if town!=2 else 3
		var expected: int = c.stock[town]+c.yield_for(line)[town]
		var cab = launch(line)
		var car = game.transfer_car
		assert(car and car.origin==town and not game.water_wagon)
		assert(is_equal_approx(cab.thrust,1.65/car.weight()))
		case_key(KEY_W)
		assert(cab.watching_wagon and cab.wagon_button.text.contains("Engine"))
		await capture("car-load-%d"%town)
		if render: await process_frame
		var rolling := false
		var waved := false
		for tick in 3800:
			if not game.driver: break
			if cab.booking.paused: case_key(KEY_ESCAPE)
			elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
			game._process(1./30.)
			if town==2 and not waved and cab.metres>6.:
				assert(car.waving)
				waved = true
				await capture("car-wave")
				if render: await process_frame
			if not rolling and cab.metres>17.:
				rolling = true
				await capture("car-rolling-%d"%town)
				if render: await process_frame
		home()
		assert(town!=2 or waved)
		assert(s.register.entries[0].notes.any(func(note): return note.begins_with("Yard delivery")))
		assert(c.stock[town]==expected+1 and reload_game(s).council.stock==c.stock)
		if town==2: assert(game.transfer_car and game.transfer_car.origin==0)
		else: assert(not game.transfer_car)
	DirAccess.remove_absolute(slot)
	# Let short single-view Vulkan runs reach the same frame count as the gallery.
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Transfer car tests passed")
	quit()
