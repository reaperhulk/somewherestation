extends "res://tests/night_stage.gd"

func run():
	open_shift()
	var c = ui.s.council
	var m = c.markets.mixed
	case_key(KEY_T)
	case_key(KEY_S)
	case_key(KEY_S)
	m.history = [0,2,1,2,5]
	m.plan = [1,3,2]
	ui.open("mixed_shift")
	case_key(KEY_D)
	for tick in 500:
		if not game.driver.junction: break
		game._process(.03)
	var cab = game.driver
	assert(cab.night_trip==[1,1,6] and m.history.size()==6)
	await capture("night-transfer")
	var camera: Transform3D = game.camera.transform
	var env = game.camera.environment
	var sunlight: Color = game.sun.light_color
	var metres: float = cab.metres
	var charges: Dictionary = ui.s.register.entries[0].charges.duplicate()
	for city in [1,0,2]:
		cab.night_trip = [1,city,6]
		case_key(KEY_G)
		var visit = cab.spring_view
		assert(visit and visit.road.town==city and visit.road.supplier==1)
		var road = visit.road
		for tick in 50: game._process(.06)
		if city==1:
			if render:
				var saved_tier: int = game.quality
				for tier in [0,2,1]:
					game.quality = tier
					game.configure()
					for tick in 4: await RenderingServer.frame_post_draw
					print("Stage tier ",tier," camera ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," shadows ",root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
					await capture("night-tier-%d"%tier)
				game.quality = saved_tier
				game.configure()
			await capture("night-carriage")
			for i in 3:
				case_key(KEY_1+i)
				assert(visit.chosen==i)
				for tick in 8: game._process(.06)
				await capture("night-rider-%d"%i)
			visit.controls.get_child(3).pressed.emit()
			assert(visit.chosen<0)
		for tick in 84: game._process(.06)
		assert(road.elapsed==8. and "Arrived" in cab.report.text)
		await capture("night-landing-%d"%city)
		case_key(KEY_ESCAPE if city==0 else KEY_G)
		assert(not cab.spring_view and not visit.road and game.camera.transform.is_equal_approx(camera))
		assert(game.camera.environment==env and game.sun.light_color==sunlight)
		assert(cab.metres==metres and charges==ui.s.register.entries[0].charges)
		await process_frame
	case_key(KEY_G)
	cab.delegate()
	assert(game.camera.environment==env and game.sun.light_color==sunlight)
	game._process(45.)
	assert(m.history.size()==6 and reload_game(ui.s).council.markets.mixed.pack()==m.pack())
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Night ride tests passed")
	quit()
