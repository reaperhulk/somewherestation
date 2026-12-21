extends "res://tests/desk.gd"

func arrive():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.cover.show_cover()
	ui.cover.drive_button.pressed.emit()
	var cab = game.driver
	for stop in 2:
		for frame in 1400:
			game._process(.05)
			if cab.lesson_hold: break
		case_key(KEY_SPACE)
		if stop==0:
			for frame in 800:
				game._process(.05)
				if cab.flags.transfer>=0: break
			case_key(KEY_UP)
	for frame in 1000:
		game._process(.05)
		if not game.moving: break
	assert(ui.s.stamps==[1,0,0])

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	if render and "--profile-sheet" in OS.get_cmdline_user_args():
		await profile_sheet()
		quit()
		return
	var chart = preload("res://survey_sheet.gd").new()
	var ways := [0,0]
	for layout in 243:
		var pattern := layout
		for col in 5:
			chart.rows[col] = pattern%3
			pattern /= 3
		if chart.route()>=0: ways[chart.route()] += 1
	assert(ways==[1,1])
	chart.free()
	for route in 2:
		arrive()
		var s = ui.s
		if route==0: await capture("first-drive-road")
		case_key(KEY_V,true)
		if route: case_key(KEY_RIGHT)
		await capture("fit-muslin" if route else "fit-bell")
		case_key(KEY_ENTER)
		assert(ui.survey_road())
		ui.site_button.pressed.emit()
		case_key(KEY_ENTER)
		assert(game.site_work.pick<0)
		case_key(KEY_H)
		assert("60 feet" in game.site_work.advice.text)
		case_key(KEY_UP)
		case_key(KEY_ESCAPE)
		assert(s.seats.choices[0]<0 and ui.site_button.visible)
		case_key(KEY_V,true)
		var visit = game.site_work
		var sheet = visit.sheet
		assert(sheet.rows==[1,1,1,1,1])
		var original: PackedByteArray
		if not route:
			await capture("survey-start")
			if render and selected.is_empty():
				original = sheet.texture.get_image().get_data()
		if route==0:
			for i in 5:
				if i!=2: case_key(KEY_UP)
				case_key(KEY_RIGHT)
		else:
			for i in 4:
				var tap := InputEventMouseButton.new()
				tap.position = sheet.pin(i)
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.pressed = true
				sheet._gui_input(tap)
				var drag := InputEventMouseMotion.new()
				drag.position = sheet.point(i,2)
				drag.button_mask = MOUSE_BUTTON_MASK_LEFT
				sheet._gui_input(drag)
				tap.pressed = false
				sheet._gui_input(tap)
		assert(visit.pick==route and visit.save.visible)
		assert(sheet.view.render_target_update_mode==SubViewport.UPDATE_ONCE)
		await capture("survey-ridge" if route==0 else "survey-wash")
		await process_frame
		if original:
			assert(sheet.texture.get_image().get_data()!=original)
		assert(root.get_visible_rect().encloses(visit.get_global_rect()))
		case_key(KEY_ENTER)
		assert(ui.page=="home_note" and ui.tag_index==0 and ui.HomeNote.ready(s,0))
		case_key(KEY_ESCAPE)
		assert(not ui.site_button.visible and not ui.actions[3].disabled)
		var slot := "user://survey-%d.cfg"%OS.get_process_id()
		assert(s.save_game(slot,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(slot)==1 and restored.seats.choices[0]==route and restored.tags.choices[0]==route)
		DirAccess.remove_absolute(slot)
		game.free()
		await process_frame
		await approach(restored,route)
	print("Survey tests passed")
	quit()

func approach(s, route: int):
	assert(s.improve())
	for town in [1,2]:
		assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
	assert(s.improve())
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	game.refresh()
	ui.reserve(0,1)
	ui.reserve(1,0)
	case_key(KEY_4)
	var cab = game.driver
	assert(cab.junction)
	case_key(KEY_2)
	game._process(.8)
	assert(cab.destination=="Red Bluff")
	for frame in 1800:
		game._process(.04)
		if cab.survey_called: break
	assert(cab.survey_called and cab.scale_line.signal_kind==route)
	var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
	assert((gap>cab.TOLERANCE)==(route==0))
	await capture("survey-bell" if route==0 else "survey-flag")
	while cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)>.2: game._process(.04)
	case_key(KEY_SPACE)
	for frame in 500:
		game._process(.04)
		if not game.driver: break
	assert(s.register.entries[0].charges["Smooth stop"]==4)
	game.free()
	await process_frame

func profile_sheet():
	arrive()
	case_key(KEY_V,true)
	case_key(KEY_ENTER)
	for i in 3:
		game.quality = i
		game.configure()
		case_key(KEY_V,true)
		await capture("tag-map-%d"%i)
		var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		game.site_work.sheet.modulate.a = 0.
		await capture("tag-blank-%d"%i)
		var blank := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		assert(calls<=blank+3)
		case_key(KEY_ESCAPE)
		await process_frame
	game.free()
