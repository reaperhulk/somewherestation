extends SceneTree

# Compare the packing house from both doors and across the valley.
func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.service.stamps[1] = 3
	game.service.orchard.dates = [4,5,6,6,7,8]
	game.service.day = 9
	game.refresh()
	assert(game.flats)
	game.desk.controls.hide()
	paused = true
	Engine.time_scale = 0.
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		for shot in ["yard","west","crates","dock","east","night","wide"]:
			game.reset_view()
			game.evening = 1. if shot=="night" else 0.
			game.lighting()
			game.flats_view()
			if shot in ["west","east"]:
				game.focus = Vector3(41.46 if shot=="west" else 45.94,1.56,1.55)
				game.distance = 6.23
				game.pitch = .088
				game.yaw = -1.37 if shot=="west" else 1.81
			elif shot in ["dock","night"]:
				game.packing_view(true)
			elif shot=="crates":
				game.packing_view(false)
			elif shot=="wide":
				game.distance = 61.
			game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/house-"+shot+str(tier)+".png")==OK)
	game.quality = 1
	game.configure()
	game.evening = 0.
	game.lighting()
	game.desk.controls.show()
	for stage in 4:
		game.flats.furnish(stage)
		for dock in 2:
			game.packing_view(dock==1)
			for frame in 4: await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png("build/works-%d-%d.png"%[stage,dock])==OK)
	game.service.packing.dates = [10,11,12]
	game.service.day = 13
	game.desk.open("packing")
	for frame in 4: await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("build/works-menu.png")==OK)
	quit()
