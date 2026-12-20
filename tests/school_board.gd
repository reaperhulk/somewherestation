extends SceneTree

# Check the board beside the full recital party and sunflower bench.
func _init(): call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var s = g.service
	s.day = 78
	s.stamps = [3,3,3]
	s.seeds.reel.dates = [32,38,44]
	s.seeds.dates = [24,25,26,27]
	var atlas = s.yard.openings.atlas
	atlas.number = 3
	g.refresh()
	paused = true
	Engine.time_scale = 0.
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for i in 6:
			g.desk.controls.visible = i==1
			g.cottonwood.board.visible = i!=5
			if i<3:
				atlas.read(g.desk,i)
				atlas.hang(g.desk,i)
				assert(g.at_board() and g.cottonwood.board.leaf==i)
			elif i in [3,5]: g.school_view()
			else:
				g.reset_view()
				g.focus = Vector3(21.8,.55,1.89)
				g.pitch = 1.25
				g.distance = 5.
				g.yaw = -.3
			g.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print("school",tier,i," ",row)
			assert(root.get_texture().get_image().save_png("build/school%d%d.png"%[tier,i])==OK)
	quit()
