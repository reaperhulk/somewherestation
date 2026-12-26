extends "res://tests/music_opening.gd"

func complete(s,id: int,trained: int):
	s.council.plans.trained_road = trained
	var legs: Array = Survey.opening(Flags.sponsor(s),Flags.music(s))[id]
	for ticket in legs:
		s = reload_game(s)
		assert(s.council.plans.trained_road==trained)
		var flags := Flags.new()
		flags.calls = Flags.offers(s,[ticket/3,ticket%3])
		flags.second_bay = Flags.double_call(s,flags.calls)
		assert(s.book_pair(ticket/3,ticket%3) and s.serve(2) and s.dispatch()>0)
		assert(flags.collect(s))
		if flags.second_bay:
			var cash: int = s.funds
			assert(flags.collect(s))
			var paid: bool = ticket==legs.back() and s.council.plans.school_town()>=0
			assert(s.funds==cash+6*int(paid))
			assert(("Freight school" in str(s.register.entries[0].notes))==paid)
	return reload_game(s)

func survey_school():
	var model = preload("res://freight_school.gd").new()
	model.c = preload("res://valley_council.gd").new()
	model.c.built = [0,1,2,0,1,2,0,1,2]
	model.yard = model.c.winter
	model.yard.prepare(model.c)
	for a in 3:
		model.sponsor = a
		for id in Survey.opening(a):
			var pos = model.lesson(id)
			assert(pos and model.yard.distances[pos]>3)
			var solution = model.solve(pos,2,true)
			assert(solution.size()==3 and solution.count(6)==1)
			for code in solution: pos = model.move(pos,code)
			assert(pos==model.yard.goal)
			var s = complete(alternate(a) if a==2 else choice(a),id,id)
			assert(s.council.plans.school_town()==id%3)
			var changed = complete(alternate(a) if a==2 else choice(a),id,(id+3)%9)
			assert(changed.council.plans.school_town()<0)
	model.free()
	var s = complete(choice(0),8,8)
	s = finish_opening(s,0,-1)
	var c = s.council
	c.built = [1,1,0,1,2,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	assert(c.winter.begin(c,2) and c.winter.credit)
	var loaded = reload_game(s)
	assert(loaded.council.winter.credit and loaded.council.plans.school_town()==2)
	c.winter.credit = false
	assert(not reload_game(s).council.winter.credit)

func run():
	if not render: survey_school()
	game = preload("res://station.tscn").instantiate()
	game.service = choice(0)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	var s = ui.s
	var cash: int = s.funds
	case_key(KEY_1,true)
	case_key(KEY_M)
	await shot("school-map")
	case_key(KEY_T)
	var panel = ui.sheet.get_node("FreightSchool")
	assert(panel.routes.size()==6)
	await shot("school-sidings")
	for i in 6:
		var path: Array = panel.solve(panel.at,2,true)
		assert(path.size()==3 and path.has(6))
		case_key(KEY_H)
		assert(panel.status.text.begins_with("Try") and panel.preview==path[0] and panel.history.is_empty())
		if i==2: await shot("school-preview")
		case_key(panel.KEYS[path[0]])
		case_key(KEY_Z)
		assert(panel.at==panel.yard.tracks)
		for code in path: case_key(panel.KEYS[code])
		assert(panel.at==panel.yard.goal and not panel.confirm.disabled)
		if i==2: await shot("school-solved")
		if i<5: case_key(KEY_RIGHT)
	case_key(KEY_ESCAPE)
	assert(ui.page=="road_survey" and s.council.plans.trained_road<0)
	case_key(KEY_T)
	case_key(KEY_LEFT)
	panel = ui.sheet.get_node("FreightSchool")
	for code in panel.solve(panel.at,2,true): case_key(panel.KEYS[code])
	case_key(KEY_ENTER)
	assert(ui.page=="spare_bay" and s.council.plans.road_pin==8 and s.day==2 and s.funds==cash)
	assert(reload_game(s).council.plans.trained_road==8)
	assert(not s.council.winter.tracks and not s.council.plans.driver_badges)
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Freight school tests passed")
	quit()
