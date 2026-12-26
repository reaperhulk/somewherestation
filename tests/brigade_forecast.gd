extends "res://tests/home_guide.gd"

const Board = preload("res://brigade_forecast.gd")

func census():
	var checked := 0
	var changed := 0
	var shift := 0
	var max_diff := 0
	for home in 3:
		for size in 7:
			if size==3 and home: continue
			if "--exhaustive" not in OS.get_cmdline_user_args() and size!=2: continue
			var c := preload("res://valley_council.gd").new()
			c.built = [home,home,home]
			for i in 6: c.built.append((home+1+int(i>=size))%3)
			var routes := Board.compare(c.built,-1,Semaphore.new())
			for i in 6:
				var seq: Array = Board.ORDERS[i]
				c.winter.supplied = seq
				for town in 3:
					c.coach.fleet = 6+town
					for evening in 6:
						c.coach.begin(c,evening)
						assert(c.coach.par==routes[i][town][evening])
						checked += 1
				if seq[0]>seq[1]: continue
				var j := Board.ORDERS.find([seq[1],seq[0],seq[2]])
				for t in [seq[0],seq[1]]: assert(routes[i][t]==routes[j][t])
				var a: Array = routes[i][seq[2]]
				var b: Array = routes[j][seq[2]]
				if a!=b: changed += 1
				var diff := absi(a.reduce(func(x,y):return x+y)-b.reduce(func(x,y):return x+y))
				if diff: shift += 1
				max_diff = maxi(max_diff,diff)
	print("Volunteer forecasts ",checked," different nights ",changed," different totals ",shift," largest gap ",max_diff)
	assert(shift and max_diff)

func board():
	case_key(KEY_B)
	assert(ui.page=="brigade_forecast")
	var panel = ui.sheet.get_node("BrigadeForecast")
	while not panel.records: await process_frame
	await process_frame
	return panel

func shot(title: String):
	await capture(title)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func saved(s):
	assert(s.save_game(slot,1)==OK)
	var loaded := Service.new()
	assert(loaded.try_restore(slot)==1)
	return loaded.council.winter

func run():
	if not render:
		census()
		if "--audit" in OS.get_cmdline_user_args():
			quit()
			return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	var c = s.council
	var p = ui.chapter.board.planner
	var f = p.express
	ui.open("council")
	press("Red Bluff")
	press("Nine works")
	case_key(KEY_L)
	case_key(KEY_1)
	var before: Array = p.draft.duplicate()
	var w = c.winter
	case_key(KEY_E)
	case_key(KEY_B)
	case_key(KEY_ESCAPE)
	assert(ui.page=="express_forecast")
	await shot("winter-compare")
	var screen = await board()
	case_key(KEY_4)
	case_key(KEY_B)
	case_key(KEY_P)
	assert(p.winter_order==[1,2,0] and p.volunteer==1)
	assert(not w.preferred and w.volunteer<0)
	await shot("winter-choices")
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	p.close(ui,false)
	assert(not ui.chapter.board.guide.winter_order)
	press("Nine works")
	assert(not p.winter_order and p.volunteer<0)
	case_key(KEY_L)
	case_key(KEY_1)
	assert(p.draft==before)
	case_key(KEY_E)
	screen = await board()
	case_key(KEY_4)
	case_key(KEY_B)
	case_key(KEY_P)
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	press("Keep for practice")
	press("Confirm permanent home")
	assert(w.preferred==[1,2,0] and saved(s).volunteer==1)
	c.built = before
	c.sites = []
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.refresh()
	ui.open("winter")
	case_key(KEY_E)
	screen = await board()
	assert(screen.order==3 and screen.crew==1)
	case_key(KEY_P)
	assert(not saved(s).preferred and w.volunteer<0)
	case_key(KEY_3)
	screen.header[2].pressed.emit()
	case_key(KEY_P)
	assert(saved(s).preferred==[1,0,2] and w.volunteer==2 and w.job<0)
	await shot("winter-pinned")
	case_key(KEY_D)
	assert(w.job==1 and ui.page=="winter")
	ui.close()
	while w.job>=0:
		w.plan.append(w.suggest(w.tracks))
		dispatch(s,w.plan.front())
	ui.open("winter")
	case_key(KEY_E)
	screen = await board()
	assert(screen.order==2 and screen.crew==2)
	for i in 6:
		assert(screen.rows[i].disabled==(i not in [2,3]))
		if screen.rows[i].disabled: case_key(KEY_1+i)
	assert(screen.order==2)
	var expected: Array = screen.records[2][2]
	await shot("winter-remaining")
	case_key(KEY_D)
	assert(w.job==0 and w.supplied==[1])
	ui.close()
	for target in [0,2]:
		if w.job<0: assert(w.begin(c,target))
		while w.job>=0:
			w.plan.append(w.suggest(w.tracks))
			dispatch(s,w.plan.front())
	assert(w.supplied==w.preferred and saved(s).volunteer==2)
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	for town in 3:
		c.water.prepare(c,town)
		while c.water.job>=0:
			c.water.pending = c.water.search(c.water.tanks,c.water.goal)[c.water.goal][1]
			dispatch(s,c.water.line(c,c.water.pending))
	ui.open("water_trains")
	case_key(KEY_F)
	assert(ui.page=="fire_drills")
	await shot("winter-drill")
	case_key(KEY_3)
	assert(c.water.job==5 and c.water.brigade==1)
	ui.close()
	while c.water.job>=0:
		c.water.pending = c.water.search(c.water.tanks,c.water.goal)[c.water.goal][1]
		dispatch(s,c.water.line(c,c.water.pending))
	assert(saved(s).volunteer==2)
	for town in 3:
		c.mail.prepare(c,town)
		while c.mail.job>=0:
			c.mail.pending = c.mail.search(c.mail.state)[1]
			dispatch(s,c.mail.pending)
	for town in [0,2]:
		c.outings.begin(c,town)
		while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	c.midnight.visits = [1,0,2,2,1,0,0,2,1]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.refresh()
	ui.open("last_coach")
	case_key(KEY_B)
	await shot("winter-coaches")
	case_key(KEY_3)
	assert(c.coach.fleet==8)
	for i in 6:
		c.coach.begin(c,i)
		assert(c.coach.par==expected[i])
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Brigade forecast tests passed")
	quit()
