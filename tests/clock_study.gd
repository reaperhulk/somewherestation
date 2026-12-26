extends "res://tests/engine_route.gd"

func check_routes(book):
	var checked := 0
	var p = book.model
	p.tour.cursor = [9,9]
	var moves := 0
	for host in 3:
		p.plans.host = book.hosts[host]
		var totals := []
		for i in 6:
			var w = p.winter.get_script().new()
			p.winter = w
			var paid := 0
			for stage in 3:
				var trial: Array = book.job_at(i,stage)
				assert(w.begin(p,book.Orders[i][stage]) and w.tracks==trial[0])
				var entry: Array = trial[1][host]
				assert(entry[0]==minimum(p))
				var count := 0
				for move in entry[1]:
					var expected: Array = book.next(w,w.tracks,move)
					if move>=Guide.PULL:
						var slot: int = move-Guide.PULL
						var town: int = w.goal[slot]
						assert(w.pull(p,town,slot-w.offsets[town]))
					elif move>=Guide.SHUNT:
						w.plan = [move-Guide.SHUNT]
						assert(w.shunt(p))
					else:
						w.plan = [move]
						w.arrive(p,move,[])
						count += 1
					assert(expected==(w.tracks if w.job>=0 else w.goal))
					moves += 1
				assert(w.job<0 and entry[0]==count)
				paid += count
				checked += 1
			assert(paid==book.total(i,host))
			totals.append(paid)
		print("Clock ",p.plans.host," winter departures ",totals)
	print("Replayed ",checked," jobs with ",moves," moves")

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
	c.plans.partner = 0
	c.sites = [1,1,0,1,1,0,2,1,0]
	c.focus = 1
	game.build_shop(4)
	game.refresh()
	ui.open("exchange")
	await capture("clock-choice")
	case_key(KEY_W)
	assert(ui.page=="clock_study")
	await process_frame
	case_key(KEY_ESCAPE)
	assert(ui.page=="exchange" and c.plans.host<0)
	var start := Time.get_ticks_msec()
	case_key(KEY_W)
	var study = ui.sheet.get_node("ClockStudy")
	while not study.ready_to_view:
		assert(Time.get_ticks_msec()-start<60000)
		await process_frame
	print("Clock preview ready in ",Time.get_ticks_msec()-start," ms")
	assert(study.book.routes.size()==15 and study.book.graphs.size()==5)
	case_key(KEY_3)
	case_key(KEY_D)
	case_key(KEY_6)
	assert(study.order==3 and study.stage==2 and study.choice==2)
	case_key(KEY_RIGHT)
	assert(study.cursor==1)
	case_key(KEY_LEFT)
	assert(study.cursor==0)
	case_key(KEY_P)
	assert(c.winter.preferred==[1,2,0] and reload_game(s).council.winter.preferred==[1,2,0])
	await capture("clock-preview")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	var found := false
	for i in 6:
		case_key(KEY_A+i)
		for j in 3:
			case_key(KEY_4+j)
			for k in study.route.size():
				if "Clock pull" in study.status.text:
					found = true
					await capture("clock-move")
					break
				case_key(KEY_RIGHT)
			if found: break
		if found: break
	assert(found)
	assert(not c.winter.tracks and c.winter.job<0 and c.plans.host<0 and not c.built)
	if not render: check_routes(study.book)
	case_key(KEY_ESCAPE)
	for line in [0,2,0,2]: dispatch(s,line)
	c.built = c.sites.duplicate()
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	ui.open("winter")
	await capture("clock-pinned")
	c.sites.clear()
	case_key(KEY_W)
	study = ui.sheet.get_node("ClockStudy")
	assert(study.book.model.built==c.built and study.order==3 and study.choice==2)
	while not study.ready_to_view: await process_frame
	case_key(KEY_P)
	assert(not reload_game(s).council.winter.preferred)
	case_key(KEY_P)
	case_key(KEY_ESCAPE)
	assert(ui.page=="winter")
	press("Cottonwood")
	assert(c.winter.job==1 and reload_game(s).council.winter.preferred==[1,2,0])
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Clock study tests passed")
	quit()
