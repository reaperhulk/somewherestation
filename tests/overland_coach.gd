extends "res://tests/express_stage.gd"

func survey_coach():
	var full := "--survey" in OS.get_cmdline_user_args()
	var faster := [0,0,0]
	var changed := 0
	var count := 0
	var positions := 0
	for home in 3:
		var c := preload("res://valley_council.gd").new()
		c.home = home
		var p = c.plans
		var o = c.outings
		for path in (range(64) if full else [0,21,63]):
			c.built = []
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for host in 3:
				o.prepare(c,host)
				var ordinary: int = o.target
				var times := []
				for kind in 3:
					var town := (home+1)%3
					p.express_from = home if kind==0 else -1
					p.express_to = town if kind==0 else -1
					p.double_stage = 1<<(3-home-town) if kind==1 else 0
					p.stage_hub = town if kind==2 else -1
					p.links = 7 if kind==2 else 1<<(3-home-town)
					p.driver_badges = 0
					assert(not o.licensed(c))
					if kind==1:
						p.driver_badges = 1<<home
						assert(not o.licensed(c))
					p.driver_badges |= 1<<(5-town if kind==2 else town)
					assert(o.OVERLAND in o.coach_options(c))
					o.prepare(c,host,o.OVERLAND)
					assert(o.road_stops.count(-1)==2-kind)
					times.append(o.target)
					if o.target<ordinary: faster[kind] += 1
					if path==21:
						var seen := {}
						assert(preload("res://tests/excursions.gd").exhaustive(c,o,o.at,seen)==o.target)
						positions += seen.size()
					var pos: Array = o.at
					for i in o.target:
						var line: int = o.suggest_from(c,pos)
						var seats: Array = o.riders(c,pos,line)
						var change: int = o.transfer(pos,line,seats)
						if change>=0:
							assert(change==5-line and p.linked(change,o.road_stops[change]))
							var riders := 0
							for row in seats:
								if o.stops[6*row+pos[row]]==change: riders += 1
							assert(riders>0 and riders<seats.size())
						pos = o.step(pos,seats)
					assert(pos==o.END)
				count += 1
				if times.min()!=times.max(): changed += 1
	print("Overland faster than ordinary ",faster," / ",count,", different road targets ",changed,", checked positions ",positions)
	assert(changed and faster.min()>0)

func capacity():
	var c := preload("res://valley_council.gd").new()
	c.built = [1,1,0,2,2,0,1,1,0]
	c.plans.express_from = 0
	c.plans.express_to = 1
	c.plans.links = 4
	var o = c.outings
	o.prepare(c,0,o.OVERLAND)
	o.stops[0] = 0
	o.stops[6] = 0
	o.stops[12] = 1
	assert(o.riders(c,o.at,4)==[0,1,2])
	assert(o.riders(c,o.at,0)==[0,1])
	c.built[8] = 2
	assert(o.riders(c,o.at,4)==[0,2])
	c.built[8] = 0
	o.stops[12] = 2
	assert(o.riders(c,o.at,4)==[0,2])
	o.stops.fill(1)
	assert(o.riders(c,o.at,4)==[])

func run():
	capacity()
	if not render: survey_coach()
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
	# Earning the licence cannot change a previous booking.
	o.prepare(c,0,o.EXPRESS)
	o.arrive(c,4,[])
	c.plans.driver_badges = 2
	var old = reload_game(s).council.outings
	assert(old.charter==o.EXPRESS and old.at==o.at and old.target==o.target)
	o.host = -1
	o.history = []
	o.charter = -1
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Overland")
	assert(j.route==o.OVERLAND and j.offers.size()==9)
	for item in j.offers:
		var check = o.get_script().new()
		check.prepare(c,item.host,o.OVERLAND)
		assert(check.forecast(c,item.plan,item.held).left==item.left)
	await shot("overland-joint")
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot("overland-coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(o.OVERLAND)].pressed.emit()
	assert(o.host==0 and o.charter==o.OVERLAND and o.riders(c,o.at,4)==[0,1,2])
	assert(o.road_bit(c,o.at,4,[0,1,2])==8)
	assert(o.riders(c,o.at,1)==[0,2])
	var target: int = o.target
	await shot("overland-queue")
	case_key(KEY_P)
	await shot("overland-plan")
	case_key(KEY_ESCAPE)
	case_key(KEY_5)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.stage_groups.size()==2 and o.stage_origin==0 and c.markets.school_routes==8)
	case_key(KEY_S)
	assert(cab.spring_view.road.town==1 and "Overland" in cab.report.text)
	for i in 99: game._process(.06)
	await capture("overland-spring")
	case_key(KEY_S)
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var saved = reload_game(s).council.outings
		assert(saved.at==o.at and saved.charter==o.OVERLAND and saved.target==target)
		dispatch(s,o.suggest(c))
	var restored = reload_game(s).council.outings
	assert(restored.records[0]==o.OVERLAND and restored.best[0]==o.best[0] and restored.gold[0]==o.gold[0])
	c.clocks.jewels = 7
	c.winter.supplied = [1]
	c.shift.shop.owner = 0
	ui.open("spring_coaches")
	await shot("overland-full")
	ui.close()
	j.begin(ui)
	press("Overland")
	await shot("overland-full-joint")
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Overland coach tests passed")
	quit()
