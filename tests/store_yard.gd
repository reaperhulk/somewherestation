extends "res://tests/yard_timetable.gd"

func survey():
	var cache := {}
	var changed := 0
	var saved := [0,0]
	var cases := 0
	for home in 3:
		for path in (range(64) if "--exhaustive" in OS.get_cmdline_user_args() else [0,1,2,21,42,63]):
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var first: int = c.built[0]
			var guild: bool = first==c.built[1]
			for stage in 3:
				var key := [c.built.count(0),c.built.count(1),stage]
				if not cache.has(key):
					var yard = c.winter.get_script().new()
					yard.supplied = [0,1,2].slice(0,stage)
					yard.prepare(c)
					cache[key] = yard
				var w = cache[key]
				w.job = stage
				w.tracks = w.initial(c,stage)
				w.store_slots = []
				var base: int = w.workshop_route(first).moves
				var times := []
				for choice in 2:
					c.shift.shop.owner = choice
					w.fit_store(c)
					var a: int = w.goal.rfind((first+2-choice)%3 if guild else home)
					var b: int = w.goal.find((first+1+choice)%3 if guild else c.built[1-choice])
					var d: int = w.goal.rfind(first) if guild else w.goal.find(c.built[choice])
					var expected: Array = w.tracks.duplicate()
					expected[b] = w.tracks[a]
					expected[d] = w.tracks[b]
					expected[a] = w.tracks[d]
					var after: Array = w.workshop_move(first,w.STORE,w.tracks)
					assert(after==(expected if expected!=w.tracks else []))
					var hint: Dictionary = w.workshop_route(first)
					assert(hint.moves<=base)
					if hint.moves<base:
						assert(hint.town==w.STORE)
						saved[int(not guild)] += 1
					times.append(hint.moves)
					cases += 1
				if times[0]!=times[1]: changed += 1
	print("Winter store crew ",cases," options, faster guild/co-op ",saved,", route choice changed ",changed," of ",cases/2)
	assert(changed and saved.min()>0)

func combined():
	var cases := 0
	for sites in [[1,1,0,1,2,0,1,1,0],[2,1,0,2,1,0,2,1,0]]:
		var c := preload("res://valley_council.gd").new()
		c.home = 0
		c.built = sites
		c.tour.cursor = [9,9]
		c.plans.partner = 0
		c.plans.host = 1
		for owner in 2:
			c.shift.shop.owner = owner
			for stage in 3:
				var yard = c.winter.get_script().new()
				c.winter = yard
				yard.supplied = [0,1,2].slice(0,stage)
				yard.credit = true
				c.peddler.partners[stage] = (stage+1)%3
				assert(yard.begin(c,stage))
				for reserve in [false,true]:
					var route := Guide.new()
					route.find(c,true,reserve)
					assert(route.trains==departures(c,reserve))
					cases += 1
	print("Independent combined store timetables ",cases)

func run():
	if not render:
		survey()
		combined()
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
	c.peddler.partners[0] = 2
	c.shift.shop.owner = 0
	c.shift.shop.opened = 2
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	assert(w.begin(c,0) and w.store_slots==[3,2,4])
	w.credit = true
	# One rotation away, with a pact competing for the same crew.
	var pos: Array = w.goal.duplicate()
	var a: int = pos.rfind(0)
	var b: int = pos.find(2)
	var d: int = pos.rfind(1)
	pos[a] = 2
	pos[b] = 1
	pos[d] = 0
	w.tracks = pos
	var before := w.pack().duplicate(true) as Array
	ui.open("winter")
	await shot("winter-store")
	case_key(KEY_R)
	case_key(KEY_S)
	var panel = ui.sheet.get_node("Workshop")
	assert(panel.selected==w.STORE and panel.at==w.goal)
	await shot("winter-store-move")
	case_key(KEY_ESCAPE)
	assert(w.pack()==before)
	var board = await timetable()
	assert(board.steps==["Store"] and board.offers[0].trains==0)
	await shot("winter-store-plan")
	var day: int = s.day
	case_key(KEY_ENTER)
	assert(s.day==day and w.credit and w.job<0 and w.supplied==[0])
	ui.close()
	assert(w.begin(c,1))
	assert(w.workshop_move(1,w.STORE,w.tracks))
	ui.open("winter")
	case_key(KEY_R)
	press("S    Store")
	case_key(KEY_ENTER)
	assert(w.workshop_used and not w.call_workshop(c,0))
	var copy = reload_game(s).council.winter
	assert(copy.pack()==w.pack() and copy.store_slots==w.store_slots)
	assert(w.ids==w.crew_order(1,w.STORE,range(9)) and copy.ids==w.ids)
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Store yard tests passed")
	quit()
