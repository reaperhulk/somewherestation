extends "res://tests/music_opening.gd"

func openings():
	for train in range(3,6):
		var a := 1 if train==5 else 0
		var b := 1 if train==3 else 2
		for first in [a,b]:
			for to in 3:
				if to==first: continue
				var s = choice(first) if train==3 else alternate(first,train==5)
				var flag := Flags.new()
				flag.calls = Flags.offers(s,[b,a])
				assert(s.book_pair(b,a) and s.serve(2) and s.dispatch()>0 and flag.collect(s))
				assert(s.council.plans.pioneer<0)
				joint(s,first,to)
				var expected := train if to in [a,b] else -1
				assert(s.council.plans.pioneer==expected)
				assert(reload_game(s).council.plans.pioneer==expected)

func lending_example():
	var c := preload("res://valley_council.gd").new()
	c.home = 0
	c.built = [1,2,0,1,1,0,1,2,0]
	c.plans.links = 4
	c.plans.express_from = 1
	c.plans.express_to = 0
	c.plans.pioneer = 3
	var o = c.outings
	var times := []
	for coach in [-1,o.EXPRESS,o.OVERLAND,o.Pass.ID,o.PIONEER]:
		o.prepare(c,1,coach)
		times.append(o.target)
	assert(times==[9,8,8,8,7])
	assert(o.lending==1)
	o.stops.fill(1)
	o.stops[12] = 2
	assert(o.riders(c,o.at,5)==[0,1,2])
	c.built[6] = 2
	o.prepare(c,1,o.PIONEER)
	assert(o.lending<0)
	o.stops.fill(1)
	o.stops[12] = 2
	assert(o.riders(c,o.at,5)==[0,2])

func compare():
	var c := preload("res://valley_council.gd").new()
	var o = c.outings
	var faster := [0,0,0]
	var positions := 0
	var layouts := 0
	for home in 3:
		c.home = home
		for path in (range(64) if "--survey" in OS.get_cmdline_user_args() else [0,21,63]):
			c.built = []
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for host in 3:
				o.prepare(c,host)
				var ordinary: int = o.target
				var results := []
				for train in range(3,6):
					c.plans.pioneer = train
					o.prepare(c,host,o.PIONEER)
					results.append(o.target)
					if o.target<ordinary: faster[train-3] += 1
					if path in [0,21]:
						var seen := {}
						assert(preload("res://tests/excursions.gd").exhaustive(c,o,o.at,seen)==o.target)
						positions += seen.size()
					for stop in 3:
						o.stops.fill(stop)
						var linked: bool = c.MASK[train]&(1<<stop)
						var n: int = c.built.count(stop)
						assert(o.riders(c,o.at,train).size()==((2 if n>=2 else 1) if linked else 0))
						assert((o.riders(c,o.at,stop).size()==3)==(linked and n>=4))
				if results.min()!=results.max(): layouts += 1
	print("Pioneer savings ",faster," divergent timetables ",layouts," checked positions ",positions)
	assert(faster.min()>0 and layouts>0)

func run():
	if not render:
		openings()
		lending_example()
		compare()
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,1,0,2,2,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Pioneer")
	assert(j.route==o.PIONEER and j.offers.size()==9)
	for item in j.offers:
		var check = o.get_script().new()
		check.prepare(c,item.host,o.PIONEER)
		assert(check.forecast(c,item.plan,item.held).left==item.left)
	await shot("pioneer-joint")
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot("pioneer-choices")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(o.PIONEER)].pressed.emit()
	assert(o.host==0 and o.charter==o.PIONEER and o.riders(c,o.at,3)==[0,1,2])
	var target: int = o.target
	await shot("pioneer-queue")
	case_key(KEY_4)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.pioneer==3 and cab.spring_view.destinations==[1,0,1])
	for i in 99: game._process(.06)
	await capture("pioneer-ride")
	for i in 3:
		case_key(KEY_1+i)
		assert(cab.label.text==cab.spring_view.FIRST_RIDE[0][i])
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var saved = reload_game(s).council.outings
		assert(saved.at==o.at and saved.charter==o.PIONEER and saved.target==target)
		dispatch(s,o.suggest(c))
	var restored = reload_game(s).council.outings
	assert(restored.records[0]==o.PIONEER and restored.best[0]==o.best[0] and restored.gold[0]==o.gold[0])
	c.clocks.jewels = 7
	c.winter.supplied = [1]
	c.shift.shop.owner = 0
	c.plans.driver_badges = 2
	ui.open("spring_coaches")
	await shot("pioneer-full")
	ui.close()
	j.begin(ui)
	press("Pioneer")
	await shot("pioneer-full-joint")
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Pioneer tests passed")
	quit()
