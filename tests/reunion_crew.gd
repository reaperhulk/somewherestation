extends "res://tests/yard_timetable.gd"

func audit_crews():
	var checked := 0
	var wins := [0,0,0]
	var reach := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var t = c.tour
			t.prepare(c)
			var r = t.reunions
			var source: int = t.standard.front()[1]
			var slots: int = r.crew_slots(c)
			if c.built.count(source)==3:
				assert(not slots)
				continue
			assert(r.crew_town(c)==source and r.count(slots)==c.built.count(source)-2)
			for charter in [false,true]:
				t.select_schedule(charter)
				r.paths = r.routes(t,[0,0],{})
				var possible := false
				for mask in r.paths:
					if mask&slots:
						possible = true
						break
				assert(possible)
				reach += 1
			if path not in [0,1,3,60,62,63]: continue
			t.cursor = [9,9]
			t.charter_record = r.best(0,false)[0]
			for stage in 3:
				c.winter = c.winter.get_script().new()
				var w = c.winter
				w.supplied = [0,1,2].slice(0,stage)
				r.earned = 0
				assert(w.begin(c,stage) and not w.reunion)
				var old: int = w.workshop_route(c.built[0]).moves
				r.earned = slots
				w.fit_reunion(c)
				assert(w.reunion==[source,home])
				var tags: Array = w.crew_order(0,w.REUNION,range(9))
				assert(w.crew_order(0,w.REUNION,tags)==range(9))
				assert(tags.slice(w.offsets[home],w.offsets[home]+3)==[
					w.goal.rfind(source)-[2,0,1][source],
					w.goal.rfind(source)-[1,1,0][source],
					w.goal.rfind(source)-[0,2,2][source]])
				var route: Dictionary = w.workshop_route(c.built[0])
				if route.moves<old: wins[source] += 1
				var guide := Guide.new()
				guide.find(c,true)
				assert(guide.trains==departures(c,false))
				checked += 1
	print("Reunion crews available on ",reach," schedules. Independent winter checks ",checked,", shorter routes ",wins)
	assert(reach==264 and checked==54 and wins.min()>0)

func run():
	if not render: audit_crews()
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
	c.built = [1,1,0,2,2,0,1,1,0]
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	ui.open("council")
	await shot("crew-before")
	case_key(KEY_R)
	case_key(KEY_8)
	assert(t.reunions.pins==128)
	await shot("crew-invitation")
	case_key(KEY_ENTER)
	ui.close()
	while not c.finished(): dispatch(s,t.plan.front())
	assert(t.reunions.earned&128)
	var w = c.winter
	assert(w.begin(c,1) and not w.reunion)
	ui.open("council")
	press(t.title(c))
	ui.close()
	while not c.finished(): dispatch(s,t.recommended())
	assert(w.reunion==[1,0] and reload_game(s).council.winter.reunion==w.reunion)
	game.refresh()
	ui.open("council")
	await shot("crew-charter")
	var day: int = s.day
	w.tracks = w.crew_order(1,w.REUNION,w.goal)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_J)
	var panel = ui.sheet.get_node("Workshop")
	assert(panel.at==w.goal and panel.selected==w.REUNION)
	await shot("crew-exchange")
	case_key(KEY_ESCAPE)
	var board = await timetable()
	assert(board.steps==["Reunion"] and board.offers[0].trains==0)
	await shot("crew-dispatch")
	case_key(KEY_ENTER)
	assert(s.day==day and w.job<0 and w.supplied==[1])
	ui.close()
	w.tin.prepare(w.PAIRING[1])
	for i in 3: w.tin.play(0)
	var progress = reload_game(s).council.winter.tin
	assert(progress.moves==[0,0,0] and progress.board==w.tin.board)
	while w.tin.board!=w.tin.GOAL: w.tin.play(w.tin.hints[w.tin.board])
	assert(reload_game(s).council.winter.tin.mark(0)==1)
	w.tin.moves = []
	w.tin.board = w.tin.starts[0]
	while w.tin.board!=w.tin.GOAL: w.tin.play(w.tin.hints[w.tin.board])
	var souvenir = reload_game(s).council.winter.tin
	assert(souvenir.mark(0)==2 and souvenir.board==w.tin.GOAL)
	assert(w.begin(c,0))
	var target: Array = w.step(w.goal,4)
	w.tracks = w.crew_order(1,w.REUNION,target)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_J)
	case_key(KEY_ENTER)
	assert(w.tracks==target and w.workshop_used and not w.call_workshop(c,w.REUNION))
	var restored = reload_game(s).council.winter
	assert(restored.ids==w.ids and restored.pack()==w.pack())
	if not render:
		w.workshop_used = false
		w.store_slots = [0,4,2]
		w.pact_partner = 1
		w.builders = [2,0]
		w.teamsters = 2
		w.bay = [1,0,2]
		w.paired_bay = true
		c.plans.express_from = 0
		c.plans.express_to = 2
		c.plans.driver_badges = 4
		w.fit_stage(c)
		ui.open("winter_workshop")
		case_key(KEY_J)
		await shot("crew-packed")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Reunion crew tests passed")
	quit()
