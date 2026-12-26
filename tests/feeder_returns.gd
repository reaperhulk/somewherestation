extends "res://tests/music_opening.gd"

func compare():
	var different := 0
	var faster := 0
	var cases := 0
	var split := 0
	for path in 64:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		for i in 6:
			c.built.append(1+((path>>i)&1))
			if i%2: c.built.append(0)
		if mini(c.built.count(1),c.built.count(2))<2: continue
		var o = c.outings
		c.feeders = [-1,0,0]
		var a: Array = o.Returns.forecast(c,2,0)
		var b: Array = o.Returns.forecast(c,2,1)
		assert(c.feeders==[-1,0,0] and o.host<0)
		for town in 3:
			cases += 1
			o.prepare(c,town)
			if mini(a[town],b[town])<o.target: faster += 1
			if a[town]!=b[town]: different += 1
			if a[town]>b[town]: split += 1
		if c.built.count(1)==4:
			o.prepare(c,0,o.Returns.route(c))
			o.stops[0] = 1
			o.stops[6] = 1
			o.stops[12] = 0
			assert(o.riders(c,o.at,0)==[0,1,2])
			o.stops[12] = 2
			assert(not o.riders(c,o.at,0))
	print("Spring cases ",cases," divergent ",different," faster ",faster," split wins ",split)
	assert([cases,different,faster,split]==[150,92,150,29])

func run():
	if not render: compare()
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,1,0,2,2,0,2,1,0]
	s.cab_grades = 7
	c.feeders = [-1,0,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var route: int = o.Returns.route(c)
	assert(o.Returns.valid(s,route))
	ui.open("feeders")
	await shot("return-forecast")
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(route)].grab_focus()
	await shot("feeder-rides")
	case_key(KEY_1)
	assert(o.host==0 and o.charter==route and o.riders(c,o.at,0)==[0,1,2])
	var target: int = o.target
	await shot("feeder-stops")
	case_key(KEY_1)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.return_base==0 and cab.spring_view.destinations==[1,0,2])
	for i in 99: game._process(.06)
	await capture("return-coach")
	for i in 3:
		case_key(KEY_1+i)
		assert(cab.label.text==o.Returns.TALK[0][[1,0,2][i]])
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var saved = reload_game(s).council.outings
		assert(saved.at==o.at and saved.charter==route and saved.target==target)
		dispatch(s,o.suggest(c))
	c.feeders = [-1,2,1]
	var restored = reload_game(s).council.outings
	assert(restored.records[0]==route and restored.best[0]==o.best[0] and restored.gold[0])
	c.clocks.jewels = 7
	c.winter.supplied = [1]
	c.shift.shop.owner = 0
	c.plans.driver_badges = 2
	ui.open("spring_coaches")
	await shot("returns-full")
	ui.close()
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Feeders")
	await shot("returns-full-joint")
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	print("Feeder returns tests passed")
	quit()
