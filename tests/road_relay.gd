extends "res://tests/clock_reload.gd"

func survey():
	const Solver = preload("res://tests/excursions.gd")
	var faster := 0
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
				for links in [1,2,4,5,6]:
					c.plans.links = links
					o.prepare(c,town,o.RELAY)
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
	print("Faster ",faster," of 2880, varied ",varied," of 576, exhaustive states ",states)
	assert(faster and varied)

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	if not render and "--quick" not in OS.get_cmdline_user_args(): survey()
	game = preload("res://station.tscn").instantiate()
	game.service = charter(0,0)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,1,0,2,1,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var j = ui.chapter.board.joint
	j.begin(ui)
	press("Road relay")
	assert(j.route==o.RELAY and j.offers.size()==9)
	for item in j.offers:
		var sample = o.get_script().new()
		sample.prepare(c,item.host,o.RELAY)
		var result: Dictionary = sample.forecast(c,item.plan,item.held)
		assert(result.left==item.left and result.extra==0)
	ui.close()
	ui.open("excursions")
	case_key(KEY_C)
	await shot("relay-coaches")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	buttons[3*o.coach_options(c).find(o.RELAY)].pressed.emit()
	assert(o.host==0 and o.charter==o.RELAY and o.riders(c,o.at,0)==[0,1,2])
	await shot("relay-queue")
	case_key(KEY_P)
	await shot("relay-plan")
	case_key(KEY_ESCAPE)
	case_key(KEY_1)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.stage_ticket==0 and o.stage_origin==0 and o.roster[0][2]==1)
	case_key(KEY_S)
	assert(cab.spring_view.road.town==1 and s.TOWNS[0] in cab.label.text)
	await capture("relay-road")
	case_key(KEY_S)
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var copy = reload_game(s).council.outings
		assert(copy.at==o.at and copy.pack()==o.pack() and copy.charter==o.RELAY)
		dispatch(s,o.suggest(c))
	var saved = reload_game(s).council.outings
	assert(saved.records[0]==o.RELAY and saved.best==o.best)
	ui.open("excursions")
	c.clocks.jewels = 7
	case_key(KEY_C)
	await shot("relay-full")
	DirAccess.remove_absolute(slot)
	print("Road relay tests passed")
	quit()
