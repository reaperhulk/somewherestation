extends "res://tests/town_plans.gd"

func audit():
	var checked := 0
	var gold := 0
	var detours := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			var lines: Array = o.routes(c)
			var line: int = 3+path%3
			var host: int = [0,0,1][line-3]
			o.prepare(c,host,lines[path%lines.size()])
			var path_to_ticket: Array = o.tickets.plan(c,o,line)
			if not path_to_ticket: continue
			checked += 1
			if path_to_ticket[0]==o.target: gold += 1
			else: detours += 1
			for leg in path_to_ticket[1]:
				o.arrive(c,leg,[])
			assert(o.tickets.earned&(1<<(line-3)))
			if o.host>=0: assert(o.history.size()+o.distance(c,o.at)==path_to_ticket[0])
	assert(checked>100 and gold>0 and detours>0)
	print("192 histories, ",checked," connections, ",gold," gold and ",detours," detours")

func run():
	if not render: audit()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	o.begin(c,2)
	ui.open("excursions")
	case_key(KEY_R)
	assert(ui.page=="return_tickets")
	await capture("returns")
	var route: Array = o.tickets.routes[1][1].duplicate()
	case_key(KEY_2)
	assert(ui.page=="excursions" and o.hint==route.front())
	while route.size()>1: dispatch(s,route.pop_front())
	assert(o.tickets.pending==4)
	var saved = reload_game(s).council.outings
	assert(saved.tickets.pending==4 and saved.tickets.group==o.tickets.group and saved.tickets.earned==o.tickets.earned and not (saved.tickets.earned&2))
	# A different occupied departure breaks the connection. A different
	# ticket may already have been earned on the way to this one.
	var broken := false
	for other in 6:
		if other==4 or not saved.riders(c,saved.at,other): continue
		saved.arrive(c,other,[])
		saved.arrive(c,4,[])
		assert(not (saved.tickets.earned&2))
		broken = true
		break
	assert(broken)
	ui.open("excursions")
	await capture("returns-change")
	case_key(KEY_R)
	case_key(KEY_ESCAPE)
	assert(ui.page=="excursions")
	dispatch(s,4)
	assert(o.tickets.earned&2 and reload_game(s).council.outings.tickets.earned&2)
	while o.host>=0: dispatch(s,o.suggest(c))
	o.begin(c,0)
	game.refresh()
	ui.open("excursions")
	case_key(KEY_R)
	await capture("returns-fitted")
	case_key(KEY_ESCAPE)
	assert(o.riders(c,o.at,4))
	case_key(KEY_5)
	var base: float = game.driver.resistance
	assert(game.driver.junction)
	for tick in 500:
		if not game.driver.junction: break
		game._process(.03)
	assert(game.driver.return_brakes and is_equal_approx(game.driver.resistance,base*1.1))
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Return ticket tests passed")
	quit()
