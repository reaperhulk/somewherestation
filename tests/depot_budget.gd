extends SceneTree

# Recreate the two depot portraits with the same sky, train and camera
# for each pass. Freeze the keeper and stove smoke during the comparison.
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
	print("Columns: visible calls, visible primitives, shadow calls, shadow primitives")
	for shot in ["office","window"]:
		game.reset_view()
		game.evening = 0.
		game.lighting()
		if shot=="window":
			game.desk.reserve(0,0)
			game.desk.reserve(1,0)
			game.act(2)
			game.act(3)
			game._process(3.5)
		game.depot_view()
		game.depot_view()
		if shot=="office": game.depot_view()
		else: game._process(.7)
		game.update_view()
		Engine.time_scale = 0.
		paused = true
		for tier in 3:
			game.quality = tier
			game.configure()
			for phase in ["day","dusk"]:
				game.evening = 0. if phase=="day" else 1.
				game.lighting()
				var label := "%s-%d-%s"%[shot,tier,phase]
				for mode in ["wide","near"]:
					if mode=="wide":
						game.sun.directional_shadow_mode = tier
						game.sun.directional_shadow_max_distance = 75.
						game.sun.directional_shadow_split_1 = .1
					else:
						game.shadow_range = -1
						game.frame_shadows()
					for frame in 4: await RenderingServer.frame_post_draw
					var row := []
					for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
						for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
							row.append(root.get_render_info(pass_type,metric))
					print(label," ",mode," ",row)
					root.get_texture().get_image().save_png("build/depot-"+label+"-"+mode+".png")
		paused = false
		Engine.time_scale = 1.
	quit()
