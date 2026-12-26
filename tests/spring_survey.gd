extends "res://tests/music_opening.gd"

func compare():
	var model = preload("res://spring_survey.gd").new()
	model.c = preload("res://valley_council.gd").new()
	var changed := 0
	var checks := 0
	for sponsor in 3:
		model.sponsor = sponsor
		for home in 3:
			model.c.home = home
			for id in Survey.opening(sponsor):
				var samples := []
				for pattern in 3:
					model.pattern = pattern
					model.layout()
					var row := []
					for host in 3:
						var result: Array = model.timetable(id,host)
						var o = model.c.outings
						var p = model.c.plans
						assert(result[0]>=6 and result[1]>=6)
						assert(o.road_stops.count(-1)==id/3)
						for town in 3:
							if o.road_stops[town]>=0: assert(p.linked(town,o.road_stops[town]))
						row.append(result.slice(0,2))
						checks += 1
					samples.append(row)
				if samples.count(samples[0])<3: changed += 1
	print("Spring samples ",checks,", roads with different targets across growth plans ",changed," / 54")
	assert(changed>0)
	model.free()

func run():
	if not render: compare()
	game = preload("res://station.tscn").instantiate()
	game.service = choice(0)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	var s = ui.s
	case_key(KEY_1,true)
	case_key(KEY_M)
	await shot("forecast-map")
	case_key(KEY_P)
	var panel = ui.sheet.get_node("SpringSurvey")
	assert(panel.routes==[1,2,4,5,7,8])
	var before = panel.times.duplicate(true)
	for i in before.size():
		assert((before[i][2]>0)==(panel.routes[i/3] in [1,2,4,7]))
	await shot("forecast-balanced")
	case_key(KEY_G)
	assert(before!=panel.times)
	panel.cells[15].pressed.emit()
	assert(panel.detail.text==panel.notes[15])
	await shot("forecast-growth")
	case_key(KEY_F)
	assert(panel.c.home==1 and panel.c.built.count(2)==6)
	await shot("forecast-home")
	assert(panel.selected==15 and panel.detail.text==panel.notes[15])
	for code in [KEY_F,KEY_F,KEY_G,KEY_G]: case_key(code)
	assert(panel.times==before and panel.forecasts.size()==5)
	case_key(KEY_ESCAPE)
	assert(ui.page=="road_survey" and s.council.plans.road_pin<0)
	case_key(KEY_P)
	case_key(KEY_5)
	assert(ui.page=="spare_bay" and s.council.plans.road_pin==7)
	assert(s.council.home<0 and not s.council.built and not s.council.plans.driver_badges and s.council.outings.host<0)
	assert(reload_game(s).council.plans.road_pin==7)
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Spring survey tests passed")
	quit()
