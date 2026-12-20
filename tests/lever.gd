extends SceneTree

# Compare whistle travel, the dome camera and the distant locomotive across presets.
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
		for shot in ["rest","pull","top","dome","valley"]:
			game.reset_view()
			if shot!="valley":
				game.dome_view()
				if shot!="dome":
					game.pitch = .14 if shot!="top" else .78
					game.focus = game.cars[0].transform*Vector3(.194,2.13,.093)
					game.follow = false
					game.yaw = game.cars[0].rotation.y-.49
					game.distance = .82
			game.cars[0].metalwork.set_instance_shader_parameter("valve_pose",Vector2.from_angle(.33 if shot=="pull" else 0.))
			game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/lever-"+shot+str(tier)+".png")==OK)
	quit()
