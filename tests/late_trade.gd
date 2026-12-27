extends "res://tests/engine_route.gd"

func compare_trade():
	var graphs := {}
	var wins := [0,0,0]
	var trials := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var key := [c.built.count(0),c.built.count(1)]
			if graphs.has(key): c.winter = graphs[key]
			else:
				c.winter.prepare(c)
				graphs[key] = c.winter
			var w = c.winter
			for town in 3:
				if town not in c.built: continue
				w.job = town
				w.tracks = w.initial(c,town)
				var costs := []
				for partner in [(town+1)%3,(town+2)%3]:
					c.orders.sent[town] = [partner]
					w.fit_engine(c)
					var guide := Guide.new()
					guide.find(c)
					costs.append(guide.trains)
					assert(w.engine_stops(c.built)==(1<<partner | 1<<w.engine_home(c.built)))
				trials += 1
				if costs[0]!=costs[1]:
					if not wins[town]: print("Example ",home," ",c.built," job ",town," costs ",costs)
					wins[town] += 1
				c.orders.sent[town] = []
	print("Late partners change first winter train counts ",wins," across ",trials," comparisons")
	assert(wins.min()>0)

func run():
	if not render: compare_trade()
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
	c.built = [2,1,0,2,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var booked: Array = c.tour.queues.duplicate(true)
	assert(c.orders.winter_costs(c,0)=={1:5,2:4})
	assert(w.job==-1 and not w.tracks and not w.supplied)
	c.orders.offer(ui,0)
	await capture("late-choice")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	ui.close()
	dispatch(s,0)
	assert(c.orders.settle(s,0,2,0)!="")
	assert(c.tour.queues==booked and c.orders.winter_stops(c,0)==4)
	assert(c.orders.winter_stops(c,1)==0 and c.orders.winter_stops(c,2)==0)
	ui.open("winter")
	await capture("late-winter")
	press("Red Bluff")
	assert(w.job==0 and w.engine_stops(c.built)==6)
	assert(c.orders.winter_costs(c,0).is_empty())
	var restored = reload_game(s).council
	assert(restored.winter.engine_stops(restored.built)==6)
	while not w.engine_used:
		case_key(KEY_W)
		case_key(KEY_H)
		var board = ui.sheet.get_node("SwitchEngine")
		assert(board.guide.trains+w.runs==4)
		var move: int = board.guide.route.front()
		if move>=Guide.PULL:
			assert(w.goal[move-Guide.PULL]==2)
			await capture("late-engine")
		case_key(KEY_ENTER)
		if move<Guide.PULL:
			assert(w.plan==[move])
			dispatch(s,move)
			ui.open("winter")
	assert(not w.courtesy(c,1) and not w.courtesy(c,2))
	assert(reload_game(s).council.winter.engine_used)
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	assert(w.begin(c,1) and w.engine_stops(c.built)==2)
	# An order accepted after the winter job has begun updates the
	# available sidings without replacing the tracks or resetting a loan.
	var prior: Array = w.pack().duplicate(true)
	dispatch(s,1)
	assert(c.orders.settle(s,1,0,0)!="")
	assert(w.engine_stops(c.built)==3 and w.pack()==prior)
	w.engine_used = true
	dispatch(s,1)
	assert(c.orders.settle(s,1,2,1)!="")
	assert(w.engine_stops(c.built)==7 and w.engine_used and not w.courtesy(c,2))
	var again = reload_game(s).council
	assert(again.winter.engine_stops(again.built)==7 and again.winter.engine_used)
	# Pre-print shipments and duplicates do not grant additional stops.
	again.tour.linked[1] = 1
	again.orders.sent[1].append(2)
	assert(again.orders.winter_stops(again,1)==4)
	assert(c.orders.winter_offer(c,0,1)=="")
	ui.close()
	game.free()
	if render:
		for frame in 36: await RenderingServer.frame_post_draw
	await process_frame
	print("Late trade tests passed")
	quit()
