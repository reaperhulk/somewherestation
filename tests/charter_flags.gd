extends "res://tests/home_guide.gd"

func counters() -> Array:
	for i in 4: await RenderingServer.frame_post_draw
	var result := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			result.append(root.get_render_info(pass_type,metric))
	return result

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	ui.chapter.enabled = true
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	for guild in [false,true]:
		if guild: c.home = 1
		c.built = [0,0,1,2,0,1,0,0,1] if guild else [1,2,0,2,1,0,1,1,0]
		c.tour = preload("res://closing_tour.gd").new()
		var t = c.tour
		t.prepare(c)
		while not c.finished(): dispatch(s,t.recommended())
		game.refresh()
		assert(not game.colours)
		t.restart(true)
		while not c.finished(): dispatch(s,t.recommended())
		game.refresh()
		var cloth = game.colours
		assert(cloth.get_parent()==game.cars[0] and cloth.matches==t.premium())
		# Even at full sag the bottom hem clears the highest pump cap.
		assert(cloth.HEIGHT-cloth.WIDTH*.5-cloth.SAG>preload("res://metalwork.gd").PUMP.y+.545)
		var mesh: Mesh = cloth.mesh
		assert(mesh.get_surface_count()==1 and mesh.get_faces().size()==764*3)
		game.refresh()
		assert(game.colours.mesh==mesh)
		cloth.roll(.1)
		assert(cloth.travelled>0.)
		for side in (1 if guild else 2):
			ui.open("council")
			await capture("pennant-award" if guild else "pennant-pair")
			fits()
			press(c.NAMES[c.built[side]]+" pennant")
			assert(ui.page=="")
			ui.controls.hide()
			await capture("pennant-guild" if guild else "pennant-%d"%side)
			ui.controls.show()
		if render and not guild:
			ui.controls.hide()
			game.number_seven()
			for tier in 3:
				game.quality = tier
				game.configure()
				cloth.hide()
				var before := await counters()
				cloth.show()
				var after := await counters()
				print("Pilot ",tier," ",before," -> ",after)
				await capture("pennant-pilot-%d"%tier)
			ui.controls.show()
		game.reset_view()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Charter flags tests passed")
	quit()
