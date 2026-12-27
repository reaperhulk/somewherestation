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

func check_links():
	var c = preload("res://valley_council.gd").new()
	var links = preload("res://freight_links.gd")
	var cases := 0
	var closed := 0
	for sites in [[1,1,0,1,1,0,1,1,0],[1,2,0,1,2,0,1,2,0]]:
		c.built = sites
		for source in 3:
			for n in c.built.count(source):
				for path in 1<<n:
					c.orders.sent[source] = []
					for i in n: c.orders.sent[source].append((source+1+((path>>i)&1))%3)
					for cut in n+1:
						c.tour.linked[source] = cut
						var before: Array = links.routes(c)
						for other in 3:
							if other==source: continue
							var lost: int = links.closes(c,source,other)
							c.orders.sent[source].append(other)
							var after: Array = links.routes(c)
							for i in after.size():
								var row: Dictionary = after[i]
								var done: bool = row.blocked<0 and row.next<0
								var actual: bool = c.orders.shared_depot(c,row.buyer) or c.orders.return_orders(c,1,row.buyer).size()==2
								assert(done==actual)
								assert((before[i].blocked<0 and row.blocked>=0)==(lost==row.buyer))
							c.orders.sent[source].pop_back()
							cases += 1
							if lost>=0: closed += 1
			c.orders.sent[source] = []
			c.tour.linked[source] = 0
	print("Checked ",cases," order choices with ",closed," route closures")
	assert(closed>0)

func run():
	if not render:
		check_links()
		compare_buyers()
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
	ui.open("work_orders")
	case_key(KEY_F)
	assert(ui.page=="freight_links")
	await shot("link-return")
	case_key(KEY_1)
	assert(ui.page=="order_offer" and ui.sheet.get_node("Buyer0").has_focus())
	var forecast = ui.sheet.get_node("TradeForecast")
	while not forecast.ready_to_read: await process_frame
	await shot("return-deal")
	ui.close()
	# Three earlier deliveries went on the printed tour. The last
	# available order now decides which town gets the return coach.
	c.tour.linked[1] = 3
	c.orders.sent[1] = [0,2,0,0,2]
	ui.open("work_orders")
	case_key(KEY_F)
	await shot("link-fork")
	case_key(KEY_2)
	assert(ui.sheet.get_node("Buyer2").has_focus())
	assert("Closes Red Bluff return coach" in ui.sheet.get_node("Buyer2").text)
	forecast = ui.sheet.get_node("TradeForecast")
	while not forecast.ready_to_read: await process_frame
	await shot("link-warning")
	var before: Array = c.coach.pack().duplicate(true)
	case_key(KEY_P)
	var preview = ui.chapter.board.evenings
	assert(ui.page=="evening_preview" and preview.source==1)
	assert("Closes Night supper" in preview.condition(c,preview.routes[1]))
	await shot("evening-fork")
	case_key(KEY_1)
	for i in 5: case_key(KEY_D)
	assert(preview.trip==5 and preview.routes[0].shared>=1)
	await shot("evening-sample")
	case_key(KEY_A)
	assert(preview.trip==4)
	case_key(KEY_ESCAPE)
	assert(ui.sheet.get_node("Sample0").has_focus())
	case_key(KEY_ESCAPE)
	assert(ui.page=="order_offer" and ui.sheet.get_node("Buyer2").has_focus())
	assert(before==c.coach.pack() and c.orders.sent[1]==[0,2,0,0,2])
	case_key(KEY_ESCAPE)
	assert(ui.page=="freight_links" and ui.sheet.get_node("Link2").has_focus())
	ui.close()
	c.orders.sent[1].append(2)
	ui.open("freight_links")
	assert(ui.sheet.get_node("Link0").disabled)
	case_key(KEY_1)
	assert(ui.page=="freight_links" and not game.driver)
	ui.close()
	c.orders.sent[1] = [0]
	c.tour.linked[1] = 0
	dispatch(s,1)
	assert(c.orders.settle(s,1,0,1)!="")
	assert(c.orders.return_orders(c,1,0)==[0,1])
	assert("Night supper" in str(s.register.entries[0].notes))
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
