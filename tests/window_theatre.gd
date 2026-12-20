extends SceneTree
# Matched close-ups with the sill empty and both sets of cutouts installed.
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
	var show = g.service.register.theatre
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["empty","owl","rabbit","dusk","angle","street"]:
			g.theatre_view()
			show.dates = [] if shot=="empty" else [3,4,5,6,7,8]
			show.choices = [0,0,1] if shot=="owl" else [1,1,0]
			show.bills.clear()
			for i in (1 if shot=="owl" else 8):
				show.bills[i] = 8+i*2
			g.refresh()
			g.desk.controls.hide()
			g.evening = float(shot in ["dusk","angle"])
			g.lighting()
			if shot=="angle":
				g.yaw = PI+.52
				g.pitch = .21
				g.distance = 1.42
			if shot=="street": g.reset_view()
			g.update_view()
			for i in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier,row)
			assert(root.get_texture().get_image().save_png("build/box-"+shot+str(tier)+".png")==OK)
	quit()
