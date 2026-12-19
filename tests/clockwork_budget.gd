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
	game.service.stamps = [3,3,3]
	game.service.level = 3
	game.service.day = 16
	game.service.little.dates = [10,-11,-12,13,14,-15]
	game.build_shop(3)
	game.refresh()
	game.desk.controls.hide()
	Engine.time_scale = 0.
	paused = true
	print("Columns: visible calls, visible primitives, shadow calls, shadow primitives")
	for tier in 3:
		var wide := []
		game.quality = tier
		game.configure()
		for shot in ["whole","hidden","front","side"]:
			if shot=="whole": game.whole_line()
			if shot=="front":
				game.wind_box()
				game.porch_music.silence()
				game.music_box.sync(game.porch_music)
			game.music_box.visible = shot!="hidden"
			game.music_box.spin(1.45 if shot=="side" else 0.)
			game.update_view()
			for frame in 5: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot," ",tier," ",row)
			if shot=="whole": wide = row
			if shot=="hidden" and row!=wide:
				printerr("Clockwork geometry leaked into the wide view on tier ",tier)
				quit(1)
				return
			root.get_texture().get_image().save_png("build/box-"+str(tier)+shot+".png")
	quit()
