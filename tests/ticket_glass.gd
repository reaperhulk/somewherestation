extends SceneTree

# With the train clear of the bay, sample both sides of the west
# sashes and check each seal against the same unmarked glass.

func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var passed := true
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	game.reset_view()
	game.desk.reserve(0,0)
	game.desk.reserve(1,0)
	game.act(2)
	game.act(3)
	game._process(4.5)
	for i in 3: game.depot_view()
	game._process(.7)
	paused = true
	Engine.time_scale = 0.
	for tier in 3:
		game.quality = tier
		game.configure()
		for shot in ["day","near","dusk","side","overview"]:
			game.focus = game.OFFICE_FOCUS
			game.distance = 4.65
			game.pitch = .114
			game.yaw = -1.23
			if shot in ["near","dusk","side"]:
				game.focus = Vector3(-4.47,1.308,4.1)
				game.distance = 1.86
				game.pitch = .028
				game.yaw = -1.405
				if shot=="side":
					game.yaw = -1.99
					game.pitch = -.079
			if shot=="overview": game.reset_view()
			game.evening = 1. if shot=="dusk" else 0.
			game.lighting()
			game.update_view()
			game.scenery.glass.set_shader_parameter("postmarks",0)
			var clear: Image
			if shot=="side":
				for frame in 4: await RenderingServer.frame_post_draw
				clear = root.get_texture().get_image()
				game.scenery.glass.set_shader_parameter("postmarks",511)
			for frame in 4: await RenderingServer.frame_post_draw
			var result := []
			for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for counter in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					result.append(root.get_render_info(kind,counter))
			print(shot,"-",tier," ",result)
			var picture := root.get_texture().get_image()
			if picture.save_png("res://build/sash-%s-%d.png"%[shot,tier])!=OK: passed = false
			if clear:
				var scale := Vector2(picture.get_size())/root.get_visible_rect().size
				for i in 10:
					var seal: Vector3 = game.desk.guide.seal_center(i)
					var center := Vector2i(game.camera.unproject_position(seal)*scale)
					var delta := 0.
					if Rect2i(Vector2i.ZERO,picture.get_size()).grow(-3).has_point(center):
						for x in range(-2,3):
							for y in range(-2,3):
								var at := center+Vector2i(x,y)
								var change := picture.get_pixelv(at)-clear.get_pixelv(at)
								delta += absf(change.r)+absf(change.g)+absf(change.b)
					if delta<1.:
						printerr("Seal ",i," missing on tier ",tier," at ",center)
						passed = false
	paused = false
	Engine.time_scale = 1.
	game.queue_free()
	for frame in 5: await process_frame
	quit(0 if passed else 1)
