extends "res://tests/town_plans.gd"

func audit():
	const Solver = preload("res://tests/excursions.gd")
	var extra := 0
	var wins := 0
	var tours := 0
	var outings := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.yard.host = c.built.front()
			c.shift.school.restore(c,7)
			var t = c.tour
			t.prepare(c)
			var r = t.reunions
			for kind in 2:
				t.select_schedule(bool(kind))
				r.paths = r.routes(t,[0,0],{})
				for mask in r.paths:
					var route: Array = r.paths[mask]
					assert(t.replay(route)==[9,9] and r.matches(t,[0,0],route)==mask)
				assert(r.best(0,false)[0].size()==t.remaining([0,0]))
				var best: Array = r.best(0,true)
				if best[0].size()>t.remaining([0,0]): extra += 1
				tours += 1
				if kind or not best[1]: continue
				var o = c.outings
				for host in 3:
					o.prepare(c,host)
					var standard: int = o.target
					o.prepare(c,host,r.BASE+best[1])
					if o.target<standard: wins += 1
					if path in [0,21,63]: assert(o.target==Solver.exhaustive(c,o,o.at,{}))
					outings += 1
	print("Most reunions cost extra trains on ",extra," of ",tours," schedules. Shorter outings ",wins," of ",outings)
	assert([tours,extra,outings,wins]==[384,96,576,492])

func shot(title: String):
	await capture(title)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	if not render: audit()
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
	c.built = [1,2,0,2,1,0,1,2,0]
	c.yard.host = 1
	c.shift.school.restore(c,7)
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	var r = t.reunions
	ui.open("council")
	await shot("reunion-offer")
	case_key(KEY_R)
	assert(ui.page=="reunion_train" and not r.spring and not r.earned)
	case_key(KEY_H)
	var wanted: int = r.chosen[1]
	assert(wanted)
	for i in 9:
		if wanted&(1<<i):
			case_key(KEY_1+i)
			assert(r.pins)
			break
	await shot("reunion-plan")
	case_key(KEY_ESCAPE)
	assert(not t.plan and not r.earned)
	case_key(KEY_R)
	case_key(KEY_H)
	case_key(KEY_ENTER)
	assert(t.replay(t.plan)==[9,9] and not r.earned)
	await shot("reunion-tickets")
	ui.close()
	dispatch(s,t.plan.front())
	assert(reload_game(s).council.tour.reunions.earned==r.earned)
	while not c.finished(): dispatch(s,t.plan.front())
	assert(r.earned==wanted and reload_game(s).council.tour.reunions.earned==wanted)
	var o = c.outings
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	data.erase_section_key("station","reunion_seats")
	assert(data.save(slot)==OK)
	var old := Service.new()
	assert(old.try_restore(slot)==1 and old.council.tour.reunions.earned==wanted)
	assert(not r.valid(512) and not r.valid(1024) and not r.valid(1023))
	o.begin(c,0,1023)
	assert(o.host<0)
	ui.open("excursions")
	await shot("reunion-book")
	case_key(KEY_R)
	assert(r.spring and ui.page=="reunion_train")
	await shot("reunion-guests")
	case_key(KEY_1)
	assert(o.charter==r.BASE+wanted and o.host==0 and o.target==r.forecasts[0][1])
	await shot("reunion-car")
	ui.close()
	var joint = ui.chapter.board.joint
	joint.begin(ui)
	assert(joint.route==o.charter and joint.offers)
	for item in joint.offers:
		assert(o.forecast(c,item.plan,item.held).left==item.left)
	ui.close()
	dispatch(s,o.suggest(c))
	var copy = reload_game(s).council
	assert(copy.outings.charter==o.charter and copy.outings.at==o.at)
	r.earned = 511
	copy = reload_game(s).council
	assert(copy.outings.charter==o.charter and copy.outings.at==o.at)
	var visited := false
	while o.host>=0:
		var line: int = o.suggest(c)
		var seat: int = r.guest(c,o,line,o.riders(c,o.at,line))
		if seat<0 or visited:
			dispatch(s,line)
			continue
		visited = true
		ui.chapter.board.choose(ui,line)
		var cab = game.driver
		for i in 500:
			if not cab.junction: break
			game._process(.03)
		case_key(KEY_P)
		assert(cab.spring_view.reunion==seat)
		case_key(KEY_1+seat)
		var guest: Array = cab.spring_view.seats[seat]
		assert(cab.label.text==r.STORIES[guest[0]][guest[1]])
		for tick in 24: game._process(.04)
		await capture("reunion-window")
		case_key(KEY_P)
		for tick in 2400:
			game._process(.06)
			if not game.driver and not game.moving: break
		assert(not game.driver and not game.moving)
		ui.close()
	assert(visited)
	assert(o.gold[0] and reload_game(s).council.outings.records[0]==r.BASE+wanted)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await process_frame
	print("Reunion train tests passed")
	quit()
