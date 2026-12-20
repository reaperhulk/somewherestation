extends SceneTree

# Compare the pilot at rail height, oblique, in service and from above.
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
	game.desk.controls.hide()
	paused = true
	Engine.time_scale = 0.
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		for shot in ["toe","side","link","pilot","valley","ride"]:
			game.reset_view()
			game.desk.controls.visible = shot=="ride"
			if shot=="ride": game.headlamp_view(true)
			if shot in ["toe","side","link"]:
				game.focus = game.cars[0].transform*Vector3(-1.956,.562,0.)
				game.yaw = game.cars[0].rotation.y+(-.74 if shot=="side" else -1.38)
				game.pitch = .12 if shot=="toe" else .31
				game.distance = 2.38
				if shot=="link":
					game.focus = game.cars[0].transform*Vector3(-1.85,.775,0.)
					game.distance = 1.1
			if shot=="pilot": game.number_seven()
			game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/pilot-"+shot+str(tier)+".png")==OK)
	quit()
