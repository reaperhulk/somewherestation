extends SceneTree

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
	g.service.stamps = [1,1,1]
	g.service.level = 2
	g.build_shop(2)
	g.service.bluff_street.dates = [1,2,3,4,5]
	g.service.parcels.ledger.resize(10)
	g.service.parcels.ledger.fill([0,1,2,1])
	g.refresh()
	g.desk.controls.hide()
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["first","halt","sign","dusk","valley"]:
			g.service.juniper.dates = [0,0,0,0] if shot=="first" else [1,2,3,4]
			g.refresh()
			g.desk.controls.hide()
			g.halt_view()
			if shot=="sign":
				g.focus = g.bluff.halt_model.to_global(Vector3(0,2.29,1.))
				g.distance = 4.89
				g.yaw = PI*.5+.13
				g.pitch = .09
			if shot=="valley": g.whole_line()
			g.evening = float(shot=="dusk")
			g.lighting()
			g.update_view()
			for i in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier,row)
			assert(root.get_texture().get_image().save_png("build/jh-"+shot+str(tier)+".png")==OK)
	quit()
