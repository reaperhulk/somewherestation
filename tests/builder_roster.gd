extends "res://tests/yard_timetable.gd"

func run():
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
	c.built = [1,2,0,2,1,0,1,2,0]
	c.builders = [1,-1,2]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	for bad in [[0,1,1],[0,1,3],[],null,[1.0,0,2]]:
		w.restore_roster(bad)
		assert(w.roster==[0,1,2])
	ui.open("winter")
	await shot("builders-offer")
	if not render:
		c.plans.partner = 1
		c.plans.host = 2
		ui.open("winter")
		await shot("builders-clock")
		c.plans.partner = -1
		c.plans.host = -1
		ui.open("winter")
	case_key(KEY_B)
	assert(ui.page=="builder_roster")
	case_key(KEY_ESCAPE)
	assert(ui.page=="winter" and w.job==-1 and w.roster==[0,1,2])
	var default_moves := 0
	var planned_moves := 0
	for stage in 3:
		var choice: int = [1,2,0][stage]
		var town: int = [2,0,1][stage]
		var before: Array = w.pack().duplicate(true)
		case_key(KEY_B)
		var panel = ui.sheet.get_node("BuilderRoster")
		while not panel.forecasts: await process_frame
		for i in (0 if render else panel.rounds.size()):
			case_key(panel.KEYS[i])
			for dest in panel.towns:
				case_key(KEY_1+dest)
				var test_yard = w.get_script().new()
				test_yard.supplied = w.supplied.duplicate()
				test_yard.roster = w.roster.duplicate()
				assert(test_yard.assign(c,dest,panel.rounds[i]))
				assert(panel.town==dest and panel.selected==i)
				assert(panel.yard.tracks==test_yard.tracks and panel.yard.builders==test_yard.builders)
				var best: Dictionary = test_yard.workshop_route(c.built[0])
				assert(panel.forecasts[[dest,panel.rounds[i]]][1]==best)
				if best.town==w.BUILDERS:
					var ids: Array = range(9)
					for line in best.path:
						test_yard.tracks = test_yard.step(test_yard.tracks,line)
						ids = test_yard.step(ids,line)
					assert(panel.tags[1]==test_yard.crew_order(1,w.BUILDERS,ids))
					assert(panel.at==test_yard.workshop_move(1,w.BUILDERS,test_yard.tracks))
		assert(w.pack()==before)
		case_key(panel.KEYS[panel.rounds.find(choice)])
		case_key(KEY_1+town)
		var reference = w.get_script().new()
		reference.supplied = w.supplied.duplicate()
		assert(reference.begin(c,town))
		default_moves += reference.workshop_route(1).moves
		planned_moves += panel.forecasts[[town,choice]][1].moves
		await shot("builders-roster-%d"%stage)
		var pair: Array = panel.yard.builders.duplicate()
		var spring: int = panel.forecasts[[town,choice]][2]
		var panel_forecast: Dictionary = panel.forecasts[[town,choice]][1]
		case_key(KEY_ENTER)
		assert(w.job==town and w.builders==pair and w.roster[stage]==choice)
		assert(not w.assign(c,town,choice))
		var saved = reload_game(s).council.winter
		assert(saved.builders==w.builders and saved.roster==w.roster and saved.tracks==w.tracks)
		var route: Dictionary = w.workshop_route(c.built[0])
		assert(route==panel_forecast)
		var runs := 0
		w.plan = route.path.duplicate()
		for line in route.path:
			dispatch(s,line)
			runs += 1
		if route.town>=0: assert(w.call_workshop(c,route.town))
		while w.job>=0 and runs<16:
			var line: int = w.suggest(w.tracks)
			w.plan = [line]
			dispatch(s,line)
			runs += 1
		assert(runs==route.moves and w.job<0)
		if pair:
			var coach = c.outings.get_script().new()
			coach.begin(c,town,coach.Thanks.ID)
			assert(coach.lender==pair.front() and coach.target==spring)
		else: assert(spring==-1)
		assert(not w.assign(c,1,choice))
		assert(reload_game(s).council.winter.roster==w.roster)
		ui.open("winter")
	print("Workshop routes ",default_moves," → ",planned_moves)
	assert(default_moves==15 and planned_moves==12)
	assert(not w.can_assign(c))
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Builder roster tests passed")
	quit()
