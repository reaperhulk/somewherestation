extends SceneTree

func _init(): call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.service.stamps = [1,1,1]
	g.service.level = 2
	g.build_shop(2)
	g.refresh()
	g.desk.controls.hide()
	var line = g.bluff
	var stand = line.stand
	if "--film" in OS.get_cmdline_user_args():
		g.record_train = true
		g.desk.work_switch()
		var panel = g.desk.switch_panel
		for frame in 108:
			if frame in [12,82]: panel.choose(true)
			if frame==50: panel.choose(false)
			if frame==35: panel.toggle_view()
			stand.advance(1./24.)
			await RenderingServer.frame_post_draw
			if frame in [31,73,103]:
				assert(root.get_texture().get_image().save_png("build/throw%d.png"%frame)==OK)
		g.record_train = false
		for frame in 12: await RenderingServer.frame_post_draw
		print("Switch film finished")
		quit()
		return
	paused = true
	Engine.time_scale = 0.
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["local","west","bank","wide"]:
			g.reset_view()
			stand.west = shot!="local"
			stand.advance(1.)
			if shot!="wide":
				g.focus = stand.transform*Vector3(-.09,.12,-.31)
				g.distance = 2.49
				g.yaw = stand.rotation.y+.32
				g.pitch = 1.08
				if shot=="bank":
					g.yaw = -1.82
					g.pitch = .58
					g.distance = 5.75
					g.focus = stand.transform*Vector3(-.24,.54,-.54)
			g.update_view()
			for k in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/points-"+shot+str(tier)+".png")==OK)
	quit()
