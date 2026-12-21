extends SceneTree

# Compare the same table with and without the book and inspect the leaf.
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
	game.flats.furnish(3)
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		for shot in ["plain","table","red","silver","school","plate","turn","dusk","wide"]:
			if tier!=1 and shot in ["silver","school","dusk"]: continue
			game.evening = 1. if shot=="dusk" else 0.
			game.lighting()
			var count := ["plain","red","silver","school"].find(shot)
			game.flats.set_lunch(3,3 if count<0 else count)
			var table = game.flats.lunch
			if shot=="plate": game.plate_view()
			elif shot in ["plain","table","wide"]:
				game.lunch_view()
				if shot=="wide":
					game.distance = 25.
					game.update_view()
			else:
				game.recipes_view()
				if shot=="turn": table.bend(.64)
				else: table.bend(0.)
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/recipe-"+shot+str(tier)+".png")==OK)
	quit()
