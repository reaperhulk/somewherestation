extends "res://tests/tour_loans.gd"

func run():
	if not render: sweep()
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
	game.build_shop(4)
	game.refresh()
	var p = ui.chapter.board.planner
	var book = p.stories
	ui.open("council")
	press("Red Bluff")
	press("Nine works")
	case_key(KEY_R)
	await shot("stories-plan")
	case_key(KEY_T)
	assert(ui.page=="town_stories" and 2 in book.choices)
	await shot("stories-forecast")
	case_key(KEY_1+book.choices.find(2))
	assert(ui.page=="works_plan" and p.winter_order.front()==2)
	p.close(ui,true)
	assert(not c.winter.preferred and not c.tour.queues[0])
	ui.chapter.board.guide.confirm(ui)
	assert(c.home==0 and c.winter.preferred.front()==2)
	c.built = c.sites.duplicate()
	c.sites.clear()
	c.first.seals = 3
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	assert(c.tour.relay_stops&1)
	game.refresh()
	var w = c.winter
	var o = c.outings
	ui.open("winter")
	await shot("stories-winter")
	case_key(KEY_T)
	assert(ui.page=="town_stories" and 2 in book.choices)
	await shot("stories-delivery")
	case_key(KEY_1+book.choices.find(2))
	assert(w.job==2)
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	ui.open("winter")
	case_key(KEY_T)
	assert(ui.page=="town_stories" and book.choices and o.host<0)
	await shot("stories-train")
	case_key(KEY_ESCAPE)
	assert(ui.page=="winter" and o.host<0)
	case_key(KEY_T)
	case_key(KEY_1)
	assert(ui.page=="spring_plan" and o.plan.steps)
	assert("Spring fiddle" in o.plan.story(c,o.plan.trace(c,o.plan.steps)))
	await shot("stories-draft")
	var trip: Dictionary = book.choices.front()
	assert(o.plan.steps==trip.path and reload_game(s).council.outings.plan.steps==trip.path)
	ui.open("winter")
	case_key(KEY_T)
	assert(not book.choices and o.plan.steps==trip.path)
	ui.close()
	for line in trip.path:
		assert(w.fiddle_line<0)
		dispatch(s,line)
	assert(w.fiddle_line==trip.line and not o.plan.steps)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Stories tests passed")
	quit()

func sweep():
	var book := preload("res://town_stories.gd").new()
	var count := 0
	var lengths := {}
	for home in 3:
		for mask in [0,7,21,42,56,63]:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((mask>>i)&1))%3)
				if i%2: c.built.append(home)
			c.tour.relay_stops = 7^(1<<c.built[0])
			var o = c.outings
			for base in 3:
				c.winter.supplied = [base]
				o.sponsor = (home+mask)%3
				var trips := book.trips(c)
				assert(trips.size()==(2 if base==c.built[0] else 1))
				for trip in trips:
					count += 1
					lengths[trip.path.size()] = true
					o.prepare(c,trip.host,o.relief_route(c))
					var pos: Array = o.at
					for n in trip.path.size():
						var line: int = trip.path[n]
						var seats: Array = o.riders(c,pos,line)
						assert(seats)
						var stops := []
						for row in seats: stops.append(o.stops[row*6+pos[row]])
						assert((stops.size()==3 and stops.count(base)==2)==(n==trip.path.size()-1))
						pos = o.step(pos,seats)
					assert(trip.path.back()==trip.line and trip.path.size()+o.distance(c,pos)==trip.score[2])
	print(count," story drafts checked. Trip counts ",lengths.keys())
	assert(count==72 and lengths.size()>1)
