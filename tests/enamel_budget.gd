extends "res://tests/town_special.gd"

func counts() -> Array:
	var row := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			row.append(root.get_render_info(pass_type,metric))
	return row

func run():
	assert(DisplayServer.get_name()!="headless" and root.size==Vector2i(1280,720))
	DirAccess.make_dir_recursive_absolute("res://build")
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
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.outings.panels = 7
	game.build_shop(4)
	game.refresh()
	var full: float = game.camera.far
	game.enamel_view()
	paused = true
	Engine.time_scale = 0.
	for tier in 3:
		game.quality = tier
		game.configure()
		for slot in [-1,1]:
			game.enamel.visit(game,slot)
			var shot := "wall" if slot<0 else "note"
			var near_limit: float = game.camera.far
			assert(near_limit<1. and game.valley_far==full)
			var baseline := []
			for mode in ["wide","near"]:
				game.camera.far = full if mode=="wide" else near_limit
				for frame in 4: await RenderingServer.frame_post_draw
				var label := "%s-%d-%s"%[shot,tier,mode]
				var row := counts()
				print("Panel ",label," ",row)
				if mode=="wide": baseline = row
				else:
					assert(row[0]<baseline[0] and row[1]<baseline[1])
					assert(row[2]<=baseline[2] and row[3]<=baseline[3])
				assert(root.get_texture().get_image().save_png("build/panel-"+label+".png")==OK)
	game.yaw += .12
	game.update_view()
	assert(game.camera.far==full and not game.valley_far)
	paused = false
	Engine.time_scale = 1.
	game.free()
	await process_frame
	print("Panel budget tests passed")
	quit()
