extends "res://tests/tour_loans.gd"

func sweep_depots():
	var book = preload("res://town_stories.gd").new()
	var count := 0
	var faster := 0
	var shorter := 0
	var routes := 0
	var example := false
	var yard = preload("res://winter_freight.gd").new()
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			if o.stage(c)<0: continue
			c.winter = yard
			if not yard.goal: yard.prepare(c)
			for buyer in 3:
				var a := (buyer+1)%3
				var b := (buyer+2)%3
				var orders = c.orders
				orders.sent = [[],[],[]]
				orders.sent[a] = [buyer,buyer]
				orders.sent[b] = [buyer]
				c.tour.linked[b] = 1
				assert(not orders.shared_depot(c,buyer))
				yard.supplied = []
				yard.job = buyer
				yard.tracks = yard.initial(c,buyer)
				yard.fit_engine(c)
				var guide := Guide.new()
				guide.find(c)
				var before := guide.trains
				orders.sent[b].append(buyer)
				assert(orders.shared_depot(c,buyer))
				assert(not orders.shared_depot(c,a) and not orders.shared_depot(c,b))
				yard.fit_engine(c)
				assert(yard.engine_stops(c.built)==7)
				guide.find(c)
				assert(guide.trains<=before)
				if guide.trains<before:
					faster += 1
					if not example:
						print("Depot example ",home," ",c.built," buyer ",buyer," ",before," -> ",guide.trains)
						example = true
				count += 1
				yard.job = -1
				yard.supplied = [buyer]
				assert(o.relief_links(c,buyer)==(7^(1<<buyer)))
				var trips: Array = book.trips(c)
				assert(trips.size()==2)
				for trip in trips:
					o.prepare(c,trip.host,o.relief_route(c))
					for line in trip.path: o.arrive(c,line,[])
					assert([yard.swing_line,yard.breakfast.seed_train,yard.fiddle_line][buyer]==trip.line)
					yard.swing_line = -1
					yard.breakfast.seed_train = -1
					yard.fiddle_line = -1
					routes += 1
				for host in 3:
					o.prepare(c,host,o.RELIEF)
					var old: int = o.target
					o.prepare(c,host,o.relief_route(c))
					assert(o.target<=old)
					if o.target<old: shorter += 1
				c.tour.linked[b] = 0
	print("Depots ",count," faster winter ",faster," homecomings ",routes," shorter spring ",shorter)
	assert(count==180 and faster>0 and shorter>0)

func run():
	if not render: sweep_depots()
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
	c.built = [2,2,0,2,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var book = ui.chapter.board.planner.stories
	var w = c.winter
	var o = c.outings
	dispatch(s,1)
	assert(c.orders.settle(s,1,0,0)!="")
	assert(c.orders.opens_depot(c,2,0) and not c.orders.opens_depot(c,2,1))
	ui.open("work_orders")
	await shot("link-orders")
	case_key(KEY_F)
	assert(ui.page=="freight_links")
	await shot("link-board")
	case_key(KEY_P)
	assert(ui.page=="evening_preview" and ui.chapter.board.evenings.routes.size()==3)
	await shot("evening-depots")
	case_key(KEY_3)
	var preview = ui.chapter.board.evenings
	for i in 18: case_key(KEY_D)
	assert(preview.trip==14 and preview.routes[2].shared>0 and preview.routes[2].path.size()==preview.trip+2)
	await shot("evening-last")
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(ui.page=="freight_links")
	case_key(KEY_ESCAPE)
	assert(ui.page=="work_orders")
	case_key(KEY_F)
	case_key(KEY_1)
	assert(ui.page=="order_offer" and ui.chapter.board.order_town==2)
	assert(ui.sheet.get_node("Buyer0").has_focus() and not game.driver)
	var forecast = ui.sheet.get_node("TradeForecast")
	while not forecast.ready_to_read: await process_frame
	assert("Red Bluff depot" in forecast.buttons[0].text)
	await shot("depot-deal")
	ui.close()
	var branch = reload_game(s)
	var old = branch.council
	assert(old.winter.begin(old,0))
	var guide := Guide.new()
	guide.find(old)
	assert(guide.trains==4)
	var tracks: Array = old.winter.tracks.duplicate()
	dispatch(branch,2)
	assert(old.orders.settle(branch,2,0,0)!="")
	assert(old.winter.tracks==tracks and old.winter.engine_stops(old.built)==7)
	dispatch(s,2)
	assert(c.orders.settle(s,2,0,0)!="")
	assert(not c.orders.opens_depot(c,2,0))
	assert(c.orders.engine_sidings(c,0)==7 and c.orders.engine_sidings(c,1)==1)
	ui.open("work_orders")
	case_key(KEY_F)
	await shot("link-open")
	ui.sheet.get_node("Link0").pressed.emit()
	assert(book.choices==[0,1,2])
	await shot("depot-stories")
	case_key(KEY_1)
	assert(w.job==0 and w.engine_stops(c.built)==7 and w.tracks==tracks)
	var restored = reload_game(s).council
	assert(restored.winter.engine_stops(restored.built)==7)
	while not w.engine_used:
		case_key(KEY_W)
		case_key(KEY_H)
		var board = ui.sheet.get_node("SwitchEngine")
		assert(board.guide.trains+w.runs==3)
		var move: int = board.guide.route.front()
		if move>=Guide.PULL: await shot("depot-yard")
		case_key(KEY_ENTER)
		if move<Guide.PULL:
			dispatch(s,move)
			ui.open("winter")
	assert(reload_game(s).council.winter.engine_used)
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	ui.open("winter")
	case_key(KEY_T)
	assert(book.choices.size()==2)
	await shot("depot-choices")
	case_key(KEY_1)
	assert(o.charter==o.HOMEWARD+6 and o.plan.steps.back()==3)
	var steps: Array = o.plan.steps.duplicate()
	assert(reload_game(s).council.outings.plan.steps==steps)
	for line in steps.slice(0,-1): dispatch(s,line)
	ui.open("spring_plan")
	case_key(KEY_D)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	var view = cab.spring_view
	assert(view and view.depot_loads==[[1,0],[2,0]])
	await shot("depot-windows")
	for i in 3:
		case_key(KEY_1+i)
		assert(cab.label.text==view.DEPOT_TALK[0][i])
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
	print("Shared depot tests passed")
	quit()
