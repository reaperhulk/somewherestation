extends "res://tests/engine_route.gd"


func survey():
	var cache := {}
	var shorter := 0
	var checks := 0
	var stories := {}
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.first.seals = 7^(1<<c.built[0])
			var t = c.tour
			t.prepare(c)
			var pos := [0,0]
			var tip: Array = t.link_hint(pos,0,{},true)
			var budget: int = tip[0] if tip else 0
			while tip:
				assert(tip[0]==budget and budget>0)
				var stop: int = t.relay_stop(pos,tip[1])
				pos = t.advance(pos,tip[1])
				budget -= 1
				if stop>=0:
					assert(1<<stop==tip[2] and t.remaining(pos)==budget)
					break
				tip = t.link_hint(pos,0,{},true)
				assert(tip)
			while not c.finished():
				assert(t.arrive(c,t.recommended()))
				if t.relay_aboard()>=0: stories[[c.built[0],t.relay_aboard()]] = true
			if not t.relay_stops: continue
			var key := [c.built.count(0),c.built.count(1)]
			if cache.has(key): c.winter = cache[key]
			else:
				c.winter.prepare(c)
				cache[key] = c.winter
			var w = c.winter
			for town in 3:
				w.job = town
				w.tracks = w.initial(c,town)
				w.reach = 0
				var before = Guide.new()
				before.find(c)
				w.fit_engine(c)
				var after = Guide.new()
				after.find(c)
				assert(after.trains<=before.trains)
				if after.trains<before.trains:
					shorter += 1
				checks += 1
	print("Relay engine ",checks," shorter ",shorter," stories ",stories.size())
	assert(stories.size()==6 and shorter>0)

func check_loaders():
	var c = preload("res://valley_council.gd").new()
	c.home = 0
	c.built = [2,2,0,1,1,0,1,1,0]
	c.tour.cursor = [9,9]
	var w = c.winter
	assert(w.begin(c,0))
	var saved := 0
	for n in 12:
		w.tracks = w.starts[n*7%w.starts.size()]
		w.reach = 6 if n%2 else 0
		w.loading_stops = 0
		c.plans.host = 1 if n%3==1 else -1
		w.credit = n%3==2
		var ordinary = Guide.new()
		ordinary.find(c)
		w.loading_stops = 1+n%7
		var crew = Guide.new()
		crew.find(c)
		assert(crew.trains==minimum(c) and crew.trains<=ordinary.trains)
		saved += ordinary.trains-crew.trains
	print("Loading crews saved ",saved," departures across 12 winter yards")
	assert(saved>0)

func run():
	if not render:
		check_loaders()
		survey()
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
	c.built = [1,1,0,1,2,0,1,1,0]
	c.first.seals = 5
	var t = c.tour
	t.prepare(c)
	while t.relay_stop(t.cursor,t.recommended())!=0:
		assert(not c.finished())
		dispatch(s,t.recommended())
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	var line: int = t.recommended()
	assert(not t.relay_stops and t.relay_stop(t.cursor,t.next(t.cursor,1))<0)
	case_key(KEY_W)
	var tour_board = ui.sheet.get_node("TourBoard")
	assert(tour_board.advice.text.begins_with("1 Coach") and not t.plan)
	await capture("relay-loan")
	assert(ui.sheet.get_parent().size.x<=1280)
	case_key(KEY_1)
	assert(tour_board.loans==1 and not t.relay_stops)
	case_key(KEY_Z)
	assert(not tour_board.loans)
	ui.chapter.board.choose(ui,line)
	var cab = game.driver
	for tick in 500:
		if not cab.junction: break
		game._process(.03)
	assert(t.relay_stops==1)
	case_key(KEY_P)
	assert(cab.spring_view.relay_stop==0)
	for i in 2:
		case_key(KEY_3)
		for tick in 17: game._process(.04)
		assert(cab.label.text==preload("res://tour_stories.gd").RELAY[1][0][i])
		await capture("relay-loan-%d"%i)
	case_key(KEY_P)
	for tick in 2100:
		if not game.driver and not game.moving: break
		if game.driver: game.driver.delegate()
		game._process(.06)
	assert(reload_game(s).council.tour.relay_stops==1)
	while not c.finished(): dispatch(s,t.recommended())
	var copy = reload_game(s).council
	copy.tour.relay_stops = 0
	copy.tour.recover_relays(null)
	assert(copy.tour.relay_stops==t.relay_stops)
	var w = c.winter
	assert(w.begin(c,0) and w.engine_home(c.built)==1)
	assert(w.courtesy(c,0) and w.courtesy(c,1))
	game.refresh()
	ui.open("winter")
	await capture("relay-sidings")
	case_key(KEY_W)
	case_key(KEY_H)
	var board = ui.sheet.get_node("SwitchEngine")
	assert(board.town==0 and board.guide.trains==3)
	await capture("relay-switch")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	var before: int = s.day
	case_key(KEY_ENTER)
	assert(w.engine_used and not w.courtesy(c,1) and s.day==before)
	var saved = reload_game(s).council
	assert(saved.winter.engine_used and saved.winter.ids==w.ids and not saved.winter.courtesy(saved,0))
	ui.close()
	for train in [2,3,4]:
		w.plan = [train]
		dispatch(s,train)
	assert(w.supplied==[0] and s.day==before+3)
	assert(w.begin(c,1) and w.courtesy(c,0))
	c.plans.host = 0
	for credit in [true,false]:
		w.credit = credit
		var route = Guide.new()
		route.find(c)
		assert(route.trains==minimum(c))
	for slot_index in range(1,w.sizes[0]):
		if w.pull(c,0,slot_index): break
	assert(w.clock_used and not w.engine_used and w.courtesy(c,1))
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Relay engine tests passed")
	quit()
