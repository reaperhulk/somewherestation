extends SceneTree

# Fixed lighting for comparisons across quality tiers. The seal shot uses
# a diagnostic camera to inspect the enamel inside the rolled rim.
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
		for shot in ["lamp","seal","pilot","cab","valley"]:
			g.reset_view()
			match shot:
				"lamp","seal": g.headlamp_view()
				"pilot": g.number_seven()
				"cab": g.beside_cab(true)
			g.update_view()
			if shot=="seal":
				var engine: Transform3D = g.cars[0].global_transform
				g.camera.position = engine*Vector3(-2.29,1.24,.08)
				g.camera.look_at(engine*Vector3(-1.649,1.19,0))
				g.camera.v_offset = 0.
			for frame in 4: await RenderingServer.frame_post_draw
			var label := "%s%d"%[shot,tier]
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(label," ",row)
			assert(root.get_texture().get_image().save_png("build/engine-"+label+".png")==OK)
	quit()
