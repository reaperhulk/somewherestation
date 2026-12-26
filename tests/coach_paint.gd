extends "res://tests/midnight_wire.gd"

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
	setup_year(s)
	var c = s.council
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	var w = c.coach
	var car = game.cars[2]
	assert(car.lender<0 and car.coach_paint.size()>=7)
	var count: int = car.boxes.instance_count
	s.picnic.visits[1] = 1
	s.introductions.dates[4] = 1
	game.refresh()
	var panel = game.coach_panels
	var normal = panel.material_override.albedo_texture
	var regular: int = panel.mesh.get_faces().size()
	c.winter.trials.medals = 3
	for town in 3:
		c.winter.supplied = [town,(town+1)%3,(town+2)%3]
		w.fleet = 1
		w.separate_records()
		w.begin(c,0)
		w.pending = 19
		dispatch(s,(town+1)%3)
		assert(w.lender==-1 and w.state[4]==town)
		w.pending = 19
		dispatch(s,town)
		assert(w.lender==town and not w.aboard and w.state[4]==3)
		w.current = 4
		ui.open("last_coach")
		case_key(KEY_1+w.departures(c).keys().find(17))
		var cab = game.driver
		assert(cab)
		while cab.junction: game._process(.05)
		assert(w.aboard.size()==w.relief_seats(c) and car.lender==town)
		assert(game.coach_panels==panel and panel.lender==town)
		assert(panel.mesh.get_surface_count()==1 and panel.mesh.get_faces().size()==48)
		for v in panel.mesh.get_faces():
			if v.y<1.2:
				assert(v.x>(-.80 if v.z>0 else -.12) and v.x<1.57)
			else: assert(v.y>1.855 and absf(v.z)>.625)
		assert(panel.visibility_range_end==18 and panel.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		assert(panel.material_override.albedo_texture!=normal and car.boxes.instance_count==count)
		if render:
			for i in car.coach_paint:
				var color: Color = car.linear_paint(car.COACH_PAINTS[town][car.coach_paint[i]])
				assert(car.boxes.get_instance_color(i).is_equal_approx(color))
		if town==0:
			car.slide_outer(1.)
			car.slide_outer(0.)
			car.slide(1.)
			car.slide(0.)
		var near: float = game.camera.near
		case_key(KEY_P)
		assert(cab.spring_view.loan_button)
		var at: float = cab.metres
		var close: float = game.camera.near
		case_key(KEY_L)
		assert(cab.spring_view.chosen==-2 and game.camera.near==near)
		game._process(.2)
		assert(cab.metres==at)
		await capture("loan-"+["forge","orchard","river"][town])
		if render and town==2:
			var saved: Transform3D = game.camera.transform
			for depth in [0.,22.]:
				game.camera.position = saved.origin+saved.basis.z*depth
				var shown := await measure(panel,true)
				var bare := await measure(panel,false)
				print("Loan panel extra visible draws and shadow draws at ",depth," setback ",shown-bare)
				panel.show()
			game.camera.transform = saved
		case_key(KEY_L)
		assert(cab.spring_view.chosen==-1 and game.camera.near==close)
		case_key(KEY_1)
		if town==1: await capture("loan-seat")
		case_key(KEY_L)
		case_key(KEY_P)
		assert(not cab.spring_view and game.camera.near==near)
		case_key(KEY_ESCAPE)
		for tick in 2400:
			if not game.moving: break
			game._process(.05)
		assert(not game.moving and car.lender==-1 and panel.lender==-1)
		assert(panel.mesh.get_faces().size()==regular and panel.material_override.albedo_texture==normal)
		if render:
			for i in car.coach_paint:
				assert(car.boxes.get_instance_color(i).is_equal_approx(car.linear_paint(car.COACH_PAINTS[3][car.coach_paint[i]])))
	print("Loan cars ",car.coach_paint.size()," recoloured parts, one 16-triangle surface, no panel shadows, culled at 18")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Coach paint tests passed")
	quit()

func measure(panel,shown: bool) -> Vector2i:
	panel.visible = shown
	for frame in 3: await RenderingServer.frame_post_draw
	return Vector2i(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
