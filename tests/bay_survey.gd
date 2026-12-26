extends "res://tests/partner_bay.gd"

const Forecast = preload("res://bay_survey.gd")

func compare_routes():
	var total := 0
	for partner in 3:
		var s = signed(partner)
		var sample := Forecast.new()
		for home in 3:
			sample.home = home
			sample.balance()
			for choice in 2:
				sample.sites[0] = (home+1+choice)%3
				for supplier in 3:
					if supplier==partner: continue
					var forecast := sample.forecast(s,supplier)
					var copy = reload_game(s)
					joint(copy,3-partner-supplier,supplier)
					var guide = copy.council.plans.Guide.new()
					guide.town = home
					guide.target = sample.sites.front()
					guide.route = forecast.lines
					assert(guide.suggest(copy)==forecast.lines)
					assert(not guide.rehearsal(copy).missing(guide.target).max())
					var c = copy.council
					c.home = home
					c.built = sample.sites.duplicate()
					c.winter.fit_bay(c)
					assert(c.winter.bay==forecast.winter and c.winter.paired_bay==(forecast.wagons==6))
					for host in 3:
						c.outings.prepare(c,host,c.outings.Bay.ID)
						assert(c.outings.target==forecast.trains[host])
					total += 1
		sample.free()
	print(total," supplier forecasts matched the completed pickups")
	assert(total==36)

func run():
	if not render:
		compare_routes()
		var early = signed(1)
		assert(early.council.found(early,1))
		game = preload("res://station.tscn").instantiate()
		game.service = early
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		case_key(KEY_1,true)
		case_key(KEY_M)
		case_key(KEY_H)
		assert(ui.sheet.get_node("BaySurvey").home==1)
		case_key(KEY_A)
		assert(reload_game(early).council.plans.bay_draft and not early.council.sites)
		game.free()
		await process_frame
	var s = signed(0)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	var day: int = s.day
	case_key(KEY_1,true)
	case_key(KEY_M)
	assert(ui.page=="bay_survey")
	var survey = ui.sheet.get_node("BaySurvey")
	assert(survey.sites==[1,2,0,1,2,0,1,2,0])
	await shot("bay-survey")
	case_key(KEY_4)
	assert(survey.forecast(s,2).trains==[8,8,9])
	assert(survey.forecast(s,1).trains==[8,9,8])
	await shot("bay-trade")
	case_key(KEY_R)
	case_key(KEY_H)
	assert(survey.home==1)
	for key in [KEY_2,KEY_4,KEY_6]: case_key(key)
	assert(survey.forecast(s,2).groups==2)
	await shot("bay-growth")
	case_key(KEY_A)
	assert(ui.page=="spare_bay" and ui.chapter.Survey.pinned(ui)==5)
	case_key(KEY_M)
	case_key(KEY_X)
	assert(not reload_game(s).council.plans.bay_draft)
	case_key(KEY_M)
	case_key(KEY_1)
	case_key(KEY_B)
	var plan := [1,2,2,0,1,2,0,1,2,0]
	var saved = reload_game(s)
	assert(saved.council.plans.bay_draft==plan and saved.council.plans.pinned_home()<0)
	for bad in [[1],null,[0]+plan.slice(1),[1,1,2,0,0,2,0,1,2,0]]:
		saved.council.plans.restore_bay(bad)
		assert(not saved.council.plans.bay_draft)
	assert(s.day==day and not game.moving and s.council.plans.loan_from<0)
	await shot("bay-ticket")
	case_key(KEY_ESCAPE)
	assert(ui.chapter.keys[1]==7)
	case_key(KEY_2)
	var cab = game.driver
	assert(cab and cab.flags.second_bay)
	await stop_at(cab,0)
	assert(reload_game(s).council.plans.pinned_home()<0)
	await stop_at(cab,1)
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(reload_game(s).council.plans.pinned_home()==0)
	var guide = ui.chapter.board.guide
	guide.open(ui,1)
	assert(not guide.sites)
	guide.open(ui,0)
	assert(guide.sites==plan.slice(1) and guide.target==2)
	guide.confirm(ui)
	assert(s.council.sites==plan.slice(1) and reload_game(s).council.sites==s.council.sites)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Bay survey tests passed")
	quit()
