extends "res://tests/desk.gd"

# Compare both cranks and the guides through a complete stroke.

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	check_rods()
	game.desk.controls.hide()
	paused = true
	Engine.time_scale = 0.
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		for shot in ["down","up","pin","rod","side","wide","slide","crank"]:
			game.reset_view()
			var m = game.mechanism
			m.phase = {"down":PI,"up":0.,"pin":.55,"rod":1.54}.get(shot,.3)
			m.pose()
			if shot=="side":
				game.rods_view(1)
				game.yaw = PI-.23
				game.distance = 2.97
			elif shot!="wide":
				var at := Vector3(-.39,.604,.675)
				if shot=="pin": at = Vector3(.87,.799,.67)
				game.focus = game.cars[0].transform*at
				game.yaw = game.cars[0].rotation.y+(-.17)
				game.pitch = .16
				game.distance = 1.16
			if shot in ["slide","crank"]: game.rods_view(1 if shot=="slide" else 2)
			game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/gear-"+shot+str(tier)+".png")==OK)
	quit()
