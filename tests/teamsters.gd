extends "res://tests/yard_timetable.gd"

func survey_teams():
	var improved := 0
	var paid := 0
	var cases := 0
	for home in 3:
		for side in [1,2]:
			var c = preload("res://valley_council.gd").new()
			var hub: int = (home+side)%3
			var small: int = 3-home-hub
			c.home = home
			c.built = [hub,hub,home,hub,hub,home,hub,hub,home]
			c.tour.cursor = [9,9]
			for prefix in [[small],[small,home],[small,hub],[home,small],[hub,small]]:
				var w = c.winter.get_script().new()
				c.winter = w
				w.supplied = prefix.duplicate()
				w.prepare(c)
				for town in 3:
					if town in prefix: continue
					w.job = town
					w.tracks = w.initial(c,town)
					assert(w.teamsters==small)
					var crew: Array = w.crew_order(hub,w.TEAMSTERS,range(9))
					assert(w.crew_order(hub,w.TEAMSTERS,crew)==range(9))
					assert(crew[w.offsets[small]]==w.offsets[hub]+1 and crew[w.offsets[small]+1]==w.offsets[hub]+2)
					var guide := Guide.new()
					guide.find(c,true)
					var trains: int = guide.trains
					if prefix.size()==1 or "--exhaustive" in OS.get_cmdline_user_args(): assert(trains==departures(c,false))
					var best: Dictionary = w.workshop_route(hub)
					w.teamsters = -1
					assert(not w.call_workshop(c,w.TEAMSTERS))
					guide.find(c,true)
					assert(trains<=guide.trains)
					if trains<guide.trains: paid += 1
					if best.moves<w.workshop_route(hub).moves: improved += 1
					w.teamsters = small
					cases += 1
	print("Teamsters shortened ",improved," workshop routes and ",paid," all-crew routes in ",cases," starts")
	assert(improved and paid and cases==36)

func run():
	if not render: survey_teams()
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
	c.built = [1,1,0,1,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	ui.open("winter")
	await shot("teamsters-offer")
	press("Silver Bend")
	assert(w.job==2 and w.teamsters<0)
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan[0])
	assert(w.supplied==[2])
	assert(w.begin(c,0))
	assert(w.teamsters==2)
	# Put two orchard loads on the short siding with one through train left after the move.
	var target := [1,0,0,0,1,1,1,2,2]
	w.tracks = w.crew_order(1,w.TEAMSTERS,target)
	assert(w.distances.has(w.tracks))
	var before: Array = w.pack().duplicate(true)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_T)
	var panel = ui.sheet.get_node("Workshop")
	assert(panel.selected==w.TEAMSTERS and panel.at==target and w.pack()==before)
	await shot("teamsters-trade")
	case_key(KEY_ESCAPE)
	assert(w.pack()==before)
	var board = await timetable()
	assert("Team" in board.steps)
	await shot("teamsters-route")
	case_key(KEY_ESCAPE)
	case_key(KEY_R)
	case_key(KEY_T)
	case_key(KEY_ENTER)
	assert(w.workshop_used and w.tracks==target and not w.call_workshop(c,0))
	var saved = reload_game(s).council.winter
	assert(saved.teamsters==2 and saved.workshop_used and saved.ids==w.ids and saved.pack()==w.pack())
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Teamsters tests passed")
	quit()
