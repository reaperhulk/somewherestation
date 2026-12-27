extends "res://tests/tour_loans.gd"

func compare_buyers():
	var book = preload("res://town_stories.gd").new()
	var paths := 0
	var shorter := 0
	var targets := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var source := -1
			for town in 3:
				if c.built.count(town)>=3 and town!=home: source = town
			var o = c.outings
			var orders = c.orders
			for buyer in 3:
				if buyer==source: continue
				c.winter.supplied = [buyer]
				orders.sent[source] = [buyer,3-source-buyer]
				assert(not o.relief_links(c,buyer))
				orders.sent[source] = [buyer,buyer]
				c.tour.linked[source] = 1
				assert(not o.relief_links(c,buyer))
				c.tour.linked[source] = 0
				if c.built.count(source)<4:
					assert(not o.relief_links(c,buyer))
					continue
				assert(o.relief_links(c,buyer)==1<<source)
				assert(not orders.winter_stops(c,buyer))
				var trips: Array = book.trips(c)
				assert(trips.size()==1)
				var trip: Dictionary = trips.front()
				assert(trip.line==orders.corridor(c,buyer,source))
				for host in 3:
					o.prepare(c,host,o.RELIEF)
					var baseline: int = o.target
					o.prepare(c,host,o.relief_route(c))
					targets += 1
					if o.target<baseline: shorter += 1
					assert(o.target<=baseline)
				o.prepare(c,trip.host,o.relief_route(c))
				for line in trip.path: o.arrive(c,line,[])
				var w = c.winter
				assert([w.swing_line,w.breakfast.seed_train,w.fiddle_line][buyer]==trip.line)
				c.winter = w.get_script().new()
				paths += 1
	print("Return coaches ",paths," homecomings, ",shorter," shorter targets of ",targets)
	assert(shorter>0)

func run():
	if not render: compare_buyers()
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
	c.built = [1,1,0,1,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var book = ui.chapter.board.planner.stories
	var w = c.winter
	var o = c.outings
	dispatch(s,1)
	assert(c.orders.settle(s,1,0,0)!="")
	assert(c.orders.opens_return(c,1,0))
	c.orders.offer(ui,1)
	var forecast = ui.sheet.get_node("TradeForecast")
	while not forecast.ready_to_read: await process_frame
	await shot("return-deal")
	ui.close()
	dispatch(s,1)
	assert(c.orders.settle(s,1,0,1)!="")
	assert(c.orders.return_orders(c,1,0)==[0,1])
	assert(not c.orders.opens_return(c,1,0))
	ui.open("winter")
	case_key(KEY_T)
	assert(book.choices==[0,1])
	await shot("return-stories")
	case_key(KEY_1)
	assert(w.job==0)
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	ui.open("winter")
	case_key(KEY_T)
	assert(book.choices.size()==1 and book.choices.front().line==3)
	case_key(KEY_1)
	var saved = reload_game(s)
	var v = saved.council
	print("Return path ",o.plan.steps)
	assert(v.outings.charter==o.HOMEWARD+2 and v.outings.plan.steps==o.plan.steps)
	v.orders.sent[1] = [0]
	v.outings.prepare(v,0,o.RELIEF)
	var old_target: int = v.outings.target
	v.orders.sent[1].append(0)
	var restored = reload_game(saved).council
	assert(restored.outings.relief_route(restored)==o.HOMEWARD+2)
	assert(restored.outings.charter==o.RELIEF and restored.outings.target==old_target)
	assert(o.plan.steps==[3,3])
	dispatch(s,3)
	ui.open("spring_plan")
	case_key(KEY_D)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	var view = cab.spring_view
	assert(view and view.return_goods==[0,1] and view.trade_stop==1)
	await shot("return-windows")
	for i in 3:
		case_key(KEY_1+i)
		assert(cab.label.text==view.RETURN_TALK[0][i])
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	assert(w.swing_line==3 and reload_game(s).council.winter.swing_line==3)
	game.free()
	if render:
		for frame in 36: await RenderingServer.frame_post_draw
	await process_frame
	print("Return coach tests passed")
	quit()
