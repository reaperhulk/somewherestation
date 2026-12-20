extends SceneTree

# Compare the cap, the whole cab and the locomotive in service.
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
		for shot in ["domes","brass","crew","pilot","valley"]:
			game.reset_view()
			if shot in ["domes","brass"]:
				game.focus = game.cars[0].transform*Vector3(-.1525,1.812,0.)
				game.yaw = game.cars[0].rotation.y-.19
				game.pitch = .16 if shot=="domes" else .49
				game.distance = 1.28 if shot=="domes" else 2.35
			if shot=="crew":
				game.beside_cab()
				game.pitch = .59
				game.yaw = -.83
				game.distance = 3.95
			if shot=="pilot": game.number_seven()
			game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/dome-"+shot+str(tier)+".png")==OK)
	quit()
