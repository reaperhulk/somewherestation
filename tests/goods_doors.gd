extends SceneTree

# Inspect the freight doors in shade and after dark on all three presets.
func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.desk.controls.hide()
	paused = true
	Engine.time_scale = 0.
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["day","dusk","detail","locks","night","street"]:
			g.goods_view()
			if shot in ["detail","locks","night"]:
				g.focus = Vector3(-1,1.048,2.92)
				g.yaw = PI-.09
				g.pitch = .068
				g.distance = .97 if shot=="locks" else 3.16
			if shot=="street": g.reset_view()
			g.evening = 1. if shot in ["night","dusk"] else 0.
			g.lighting()
			g.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var label := "%s%d"%[shot,tier]
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(label," ",row)
			assert(root.get_texture().get_image().save_png("build/goods-"+label+".png")==OK)
	quit()
