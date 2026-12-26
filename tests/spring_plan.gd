extends "res://tests/excursions.gd"

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func settle():
	for tick in 2200:
		if game.driver: game.driver.delegate()
		if not game.driver and not game.moving: return
		game._process(.06)
	assert(false)

func longest(c,pos: Array,cache: Dictionary) -> Array:
	if cache.has(pos): return cache[pos]
	var o = c.outings
	var best := []
	for line in 6:
		var seats: Array = o.riders(c,pos,line)
		if seats:
			var more := longest(c,o.step(pos,seats),cache)
			if more.size()+1>best.size(): best = [line]+more
	cache[pos] = best
	return best

func survey():
	var tickets := 0
	var trains := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			c.clocks.jewels = 7
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			for host in 3:
				var options: Array = o.coach_options(c)
				var route: int = options[(path+host)%options.size()]
				o.prepare(c,host,route)
				var p = o.plan
				var pos: Array = o.at
				while pos!=o.END:
					var line: int = o.suggest_from(c,pos)
					assert(line>=0)
					p.steps.append(line)
					pos = o.step(pos,o.riders(c,pos,line))
				var trace: Array = p.trace(c,p.steps)
				assert(trace.back()==o.END and p.steps.size()==o.target)
				var mask: int = o.tickets.earned
				var projected = p.tickets(c,trace)
				assert(mask==o.tickets.earned)
				if projected.earned!=mask: tickets += 1
				for index in range(1,trace.size()):
					o.arrive(c,p.steps.front(),[])
					assert(o.at==trace[index] and p.steps.size()==trace.size()-index-1)
					trains += 1
				assert(o.host<0 and o.gold[host] and o.tickets.earned==projected.earned)
	print("Spring drafts 576 outings, ",trains," trains, ",tickets," with new brakes")
	assert(tickets>0)

func run():
	if not render: survey()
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
	c.built = [1,2,0,2,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var p = o.plan
	var crew = c.dispatcher
	o.begin(c,0,o.Pass.ID)
	ui.open("excursions")
	await shot("spring-draft-entry")
	case_key(KEY_P)
	assert(ui.page=="spring_plan")
	var before: int = s.day
	case_key(KEY_1)
	assert(not p.steps)
	case_key(KEY_6)
	case_key(KEY_6)
	var t = p.tickets(c,p.trace(c,p.steps))
	assert(t.earned==0 and o.tickets.earned==0)
	case_key(KEY_X)
	var detour := longest(c,o.at,{})
	assert(detour.size()>=14)
	p.restore(c,detour.slice(0,-1))
	ui.open("spring_plan")
	await shot("spring-detour")
	case_key(KEY_X)
	var path := []
	for line in range(3,6):
		var choice: Array = o.tickets.plan(c,o,line)
		if choice and (not path or choice[1].size()<path.size()): path = choice[1]
	assert(path)
	for i in path.size()-1: case_key(KEY_1+path[i])
	await shot("spring-return")
	case_key(KEY_1+path.back())
	t = p.tickets(c,p.trace(c,p.steps))
	assert(t.earned and not o.tickets.earned and o.tickets.pending<0)
	await shot("spring-brakes")
	case_key(KEY_Z)
	assert(p.steps==path.slice(0,-1))
	press("1   ")
	assert(not p.steps)
	case_key(KEY_C)
	assert(not crew.banner)
	for i in o.target:
		case_key(KEY_H)
		var b = root.gui_get_focus_owner()
		assert(b.name=="SpringFocus")
		b.pressed.emit()
		assert(p.steps.size()==i+1)
		if i==3: await shot("spring-middle")
	var route: Array = p.steps.duplicate()
	assert(p.trace(c,route).back()==o.END and not o.history and before==s.day)
	case_key(KEY_4)
	assert(p.steps==route)
	await shot("spring-ready")
	var restored = reload_game(s).council
	assert(restored.outings.plan.steps==route and not restored.dispatcher.banner)
	for bad in [[6],[-1],[false],["1"],[0],route+[1],range(19),{}]:
		restored.outings.plan.restore(restored,bad)
		assert(not restored.outings.plan.steps)
	case_key(KEY_C)
	assert(crew.banner and crew.next_button)
	case_key(KEY_D)
	assert(crew.take_over)
	case_key(KEY_D)
	assert(not crew.take_over)
	case_key(KEY_D)
	for i in 1400:
		game._process(.06)
		if not crew.banner: break
	assert(not crew.banner and game.driver)
	await capture("spring-takeover")
	settle()
	assert(o.history==route.slice(0,2) and p.steps==route.slice(2))
	case_key(KEY_1)
	assert(ui.page=="spring_plan")
	case_key(KEY_C)
	for tick in 500:
		game._process(.05)
		if game.moving and not game.driver and game.journey>.2: break
	assert(crew.banner and o.history.size()==3)
	await capture("spring-crew")
	case_key(KEY_ESCAPE)
	settle()
	assert(not crew.banner and p.steps==route.slice(3))
	restored = reload_game(s).council
	assert(restored.outings.plan.steps==p.steps and not restored.dispatcher.banner)
	case_key(KEY_1)
	case_key(KEY_D)
	assert(game.driver)
	settle()
	assert(p.steps==route.slice(4))
	case_key(KEY_1)
	press("C    Crew")
	settle()
	assert(not crew.banner and not p.steps and o.host<0 and o.gold[0] and ui.page=="excursions")
	assert(reload_game(s).council.outings.gold[0])
	o.begin(c,2)
	ui.open("excursions")
	case_key(KEY_P)
	var first: int = o.suggest(c)
	case_key(KEY_1+first)
	case_key(KEY_C)
	settle()
	assert(not crew.banner and ui.page=="excursions" and o.history==[first] and not p.steps)
	case_key(KEY_P)
	var next: int = o.suggest(c)
	case_key(KEY_1+next)
	assert(c.winter.begin(c,1))
	c.winter.plan = [next]
	c.winter.held = 1
	ui.open("spring_plan")
	case_key(KEY_D)
	case_key(KEY_C)
	assert(not crew.banner and not game.driver)
	await shot("spring-held")
	ui.close()
	dispatch(s,next)
	assert(p.steps==[next] and o.history==[first])
	for other in 6:
		if other!=next and o.riders(c,o.at,other):
			dispatch(s,other)
			break
	assert(not p.steps and o.history.size()==2)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Spring plan tests passed")
	quit()
