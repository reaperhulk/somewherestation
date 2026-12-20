extends SceneTree

func _init(): call_deferred("run")

func run():
	var args := OS.get_cmdline_user_args()
	if "--integration" not in args or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.service.stamps = [2,2,2]
	g.service.level = 3
	g.service.day = 5
	g.service.ferry.restore(g.service,[2 if "--silver" in args else 1,1,2,3,4])
	g.build_shop(3)
	g.refresh()
	g.desk.work_switch()
	var panel = g.desk.switch_panel
	panel.toggle_wire()
	var bell = g.landing
	if "--film" in args:
		g.record_train = true
		panel.ring()
		for i in 119:
			g._process(1./24.)
			if i==6: assert(bell.hits==1)
			await RenderingServer.frame_post_draw
			if i in [5,18,30]: assert(root.get_texture().get_image().save_png("build/strike%d.png"%i)==OK)
		g.record_train = false
		for k in 10: await RenderingServer.frame_post_draw
		print("Landing film finished")
		quit()
		return
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		panel.ring()
		g._process(.26)
		for shot in ["bell","pier","board"]:
			if shot=="pier":
				g.distance = 5.2
				g.pitch = .54
				g.yaw = .26
			if shot=="board": g.reset_view()
			g.update_view()
			for enabled in [false,true]:
				bell.visible = enabled
				for k in 4: await RenderingServer.frame_post_draw
				var row := []
				for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
					for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
						row.append(root.get_render_info(pass_type,metric))
				print(shot,tier," ",enabled," ",row)
				if enabled: assert(root.get_texture().get_image().save_png("build/landing-"+shot+str(tier)+".png")==OK)
		panel.finish_ring()
	quit()
