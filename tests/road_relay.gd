extends "res://tests/clock_reload.gd"

var twice := "--double" in OS.get_cmdline_user_args()

func survey():
	const Solver = preload("res://tests/excursions.gd")
	var faster := 0
	var trade := [0,0,0]
	var varied := 0
	var states := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			assert(o.RELAY not in o.coach_options(c))
			for town in 3:
				o.prepare(c,town)
				var ordinary: int = o.target
				var targets := []
				for links in ([1,2,4] if twice else [1,2,4,5,6]):
					c.plans.links = links
					if twice:
						c.plans.double_stage = links
						o.prepare(c,town,o.RELAY)
						ordinary = o.target
					o.prepare(c,town,o.road_service(c))
					if twice:
						for network in [5,6]:
							if not network&links: continue
							var broad = o.get_script().new()
							c.plans.links = network
							c.plans.double_stage = 0
							broad.prepare(c,town,o.RELAY)
							trade[1+signi(o.target-broad.target)] += 1
							c.plans.links = links
							c.plans.double_stage = links
					targets.append(o.target)
					if o.target<ordinary: faster += 1
					if path==0 or "--exhaustive" in OS.get_cmdline_user_args():
						var seen := {}
						assert(Solver.exhaustive(c,o,o.at,seen)==o.target)
						states += seen.size()
					while o.host>=0:
						var line: int = o.suggest(c)
						var seats: Array = o.riders(c,o.at,line)
						var road: int = o.transfer(o.at,line,seats)
						if road>=0: assert(c.plans.linked(line,road) and seats.size()>=2)
						o.arrive(c,line,[])
					assert(o.gold[town])
					o.sponsor = -1
					o.gold[town] = false
					o.best[town] = []
				if targets.min()!=targets.max(): varied += 1
	print("Faster ",faster," of ",1728 if twice else 2880,", varied ",varied," of 576, exhaustive states ",states)
	assert(faster and varied)
	if twice:
		print("Double faster / tie / second road faster ",trade)
		assert(trade.min()>0)

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func repeat_road():
	var s = opening_trip(0)
	joint(s,0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	case_key(KEY_1,true)
	assert(ui.page=="spare_bay")
	await shot("double-choice")
	s.council.plans.focus = 0
	case_key(KEY_1)
	var cab = game.driver
	await stop_at(cab,0)
	assert(not reload_game(s).council.plans.double_stage)
	await stop_at(cab,1)
	assert(cab.flags.earned_stage and "Double stage" in cab.label.text)
	await capture("double-earned")
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(not game.driver and not game.moving)
	game.free()
	await process_frame
	s = reload_game(s)
	assert(s.council.plans.links==4 and s.council.plans.double_stage==4)
	return finish_opening(s,0,0)

func run():
	if not render and "--quick" not in OS.get_cmdline_user_args(): survey()
	var opening_state = await repeat_road() if twice else charter(0,0)
	game = preload("res://station.tscn").instantiate()
	game.service = opening_state
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,1,0,2,2,0,1,1,0] if twice else [1,1,0,2,1,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var assignment: int = o.DOUBLE if twice else o.RELAY
	var prefix := "double-" if twice else "relay-"
	if twice:
		var check = o.get_script().new()
		check.prepare(c,0,o.DOUBLE)
		for town in 3:
			check.stops.fill(town)
			assert(check.riders(c,[0,0,0],town).size()==[3,3,1][town])
			assert(check.riders(c,[0,0,0],(town+1)%3)==[])
		# Old saves could already have a repeated pair and a single relay ticket.
		o.prepare(c,0,o.RELAY)
		o.arrive(c,0,[])
		var old = reload_game(s).council.outings
		assert(old.charter==o.RELAY and old.at==[1,1,0] and old.target==o.target)
		o.host = -1
		o.charter = -1
		o.history = []
	var j = ui.chapter.board.joint
	j.begin(ui)
	press(o.road_name(assignment))
	assert(j.route==assignment and j.offers.size()==9)
	for item in j.offers:
		var sample = o.get_script().new()
		sample.prepare(c,item.host,assignment)
		var result: Dictionary = sample.forecast(c,item.plan,item.held)
		assert(result.left==item.left and result.extra==0)
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot(prefix+"coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(assignment)].pressed.emit()
	assert(o.host==0 and o.charter==assignment and o.riders(c,o.at,0)==[0,1,2])
	await shot(prefix+"queue")
	case_key(KEY_P)
	await shot(prefix+"plan")
	case_key(KEY_ESCAPE)
	case_key(KEY_1)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.stage_ticket==0 and o.stage_origin==0 and o.roster[0][2]==1)
	assert(c.markets.school_routes==8 and c.markets.options(1)=="fruit or tin")
	assert(not c.markets.accepts(0,1))
	case_key(KEY_S)
	assert(cab.spring_view.road.town==1 and s.TOWNS[0] in cab.label.text)
	if twice: assert(cab.spring_view.stage_groups.size()==2 and " + " in cab.label.text)
	await capture(prefix+"road")
	case_key(KEY_S)
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var copy = reload_game(s).council.outings
		assert(copy.at==o.at and copy.pack()==o.pack() and copy.charter==assignment)
		dispatch(s,o.suggest(c))
	var saved = reload_game(s).council.outings
	assert(saved.records[0]==assignment and saved.best==o.best)
	assert(reload_game(s).council.markets.school_routes==c.markets.school_routes)
	ui.open("excursions")
	c.clocks.jewels = 7
	case_key(KEY_C)
	await shot(prefix+"full")
	DirAccess.remove_absolute(slot)
	print("Road relay tests passed")
	quit()
