extends SceneTree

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
	var car = game.cars[3]
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		for shot in ["open","load","lift","shut","valley"]:
			game.reset_view()
			car.slide(1. if shot in ["open","load"] else 0.)
			car.slide_outer(1. if shot=="lift" else 0.)
			if shot!="valley":
				game.platform_view(1)
				game.focus = car.transform*Vector3(-.92,1.18,.49 if shot=="lift" else -.49)
				game.yaw = car.rotation.y+(.26 if shot=="lift" else PI+.36)
				game.pitch = .26
				game.distance = 2.85 if shot!="load" else 1.56
			game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/bay-"+shot+str(tier)+".png")==OK)
	quit()
