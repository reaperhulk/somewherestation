extends SceneTree

func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.desk.controls.hide()
	paused = true
	Engine.time_scale = 0.
	var path: Curve3D = g.path
	var step: float = path.get_baked_length()/g.scenery.tie_indices.size()
	var at: float = path.get_closest_offset(g.APPROACH)/step
	var joint := roundf((at-.5)/12.)*12.+.5
	var frame := path.sample_baked_with_rotation(joint*step)
	print("joint ",joint," ",frame)
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["seat","splice","approach","bridge","valley"]:
			g.reset_view()
			if shot in ["seat","splice"]:
				g.focus = frame*Vector3(.38,.146,0)
				g.distance = .96
				g.pitch = .83 if shot=="seat" else .19
				g.yaw = frame.basis.get_euler().y+PI*.5-.36
			elif shot!="valley":
				g.bridge_view()
				if shot=="approach":
					g.cycle_bridge()
					g.cycle_bridge()
			g.update_view()
			for k in 3: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/iron-"+shot+str(tier)+".png")==OK)
	quit()
