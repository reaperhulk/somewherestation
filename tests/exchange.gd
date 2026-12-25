extends "res://tests/town_plans.gd"

func audit():
	var span := []
	for home in 3:
		for path in 64:
			for partner in 3:
				for destination in 3:
					if partner==destination: continue
					var c = preload("res://valley_council.gd").new()
					c.home = home
					for i in 6:
						c.built.append((home+1+((path>>i)&1))%3)
						if i%2: c.built.append(home)
					var p = c.plans
					p.partner = partner
					var pickup: int = p.LOAD[partner].front()
					var drop: int = destination+4 if partner==2 else destination
					for line in [pickup,drop,pickup,p.UNLOAD[partner][1-p.UNLOAD[partner].find(drop)],pickup,drop]:
						p.arrive(c,line,[])
					assert(p.host==destination)
					var t = c.tour
					# Existing orders win even where the clock redirects a local.
					c.orders.sent[home].append((home+1)%3)
					t.linked[home] = 1
					t.prepare(c)
					for call in t.queues[0]:
						if call[1]==home and call[2]==0:
							assert(call[0]==c.orders.corridor(c,home,(home+1)%3))
						elif call[1] in [partner,destination] and call[2]%2==0:
							assert(call[0]==c.orders.corridor(c,partner,destination))
					var moves: int = t.remaining([0,0])
					for step in moves: assert(t.arrive(c,t.recommended()))
					assert(c.finished() and t.replay(t.runs)==[9,9])
					span.append(moves)
	print("Clock itineraries ",span.size()," optimal trips ",span.min()," to ",span.max())
	assert(span.size()==1152)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	audit()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	var c = s.council
	ui.chapter.enabled = true
	for town in 3:
		var source := (town+1)%3
		c.home = source
		c.built.clear()
		var plan = preload("res://town_plans.gd").new()
		c.plans = plan
		plan.partner = source
		var pickup: int = plan.LOAD[source][0]
		var drop := town+4 if source==2 else town
		dispatch(s,pickup)
		dispatch(s,drop)
		assert(plan.visits[town]==1 and plan.host<0)
		dispatch(s,pickup)
		game.build_shop(4)
		game.refresh()
		ui.open("work_orders")
		press("Run for the clock")
		assert(ui.page=="exchange")
		if town==0: await capture("clock-race")
		if town==0:
			press("Drive "+c.NAMES[drop])
			assert(game.driver)
			for tick in 1800:
				game._process(.06)
				if not game.driver and not game.moving: break
			assert(not game.driver and not game.moving and game.exchange_clock)
		else:
			ui.close()
			dispatch(s,drop)
		assert(plan.host==town and reload_game(s).council.plans.host==town)
		for j in 3: c.built.append_array([town,town,source])
		game.build_shop(4)
		game.refresh()
		c.tour = preload("res://closing_tour.gd").new()
		c.tour.prepare(c)
		var line: int = c.orders.corridor(c,source,town)
		assert(c.tour.queues[0][0][0]==line)
		dispatch(s,line)
		var copy = reload_game(s)
		assert(copy.council.tour.runs==[line] and copy.council.plans.host==town)
		ui.open("town_plans")
		press(c.NAMES[source])
		if town==0: await capture("clock-letter")
		press("See the clock")
		assert(game.shadow_range==game.ShadowRange.PLATFORM)
		game.follow = true
		game.frame_shadows()
		assert(game.shadow_range==game.ShadowRange.VALLEY)
		game.follow = false
		game.frame_shadows()
		ui.hide()
		await capture("exchange-%d"%town)
		ui.show()
		game.exchange_clock.free()
		game.exchange_clock = null
		c.tour = preload("res://closing_tour.gd").new()
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Exchange tests passed")
	quit()
