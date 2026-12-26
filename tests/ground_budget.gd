extends SceneTree

# Freeze the same scene for both draws, including moving water and smoke.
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
	var presets := [1] if "--balanced-only" in OS.get_cmdline_user_args() else [1,0,2]
	for tier in presets:
		g.quality = tier
		g.configure()
		for shot in ["lamp","bridge","counter","cab","depot","rods","office","joint","valley"]:
			g.reset_view()
			match shot:
				"lamp": g.headlamp_view()
				"bridge": g.bridge_view()
				"counter": g.counter_view()
				"depot": g.depot_view()
				"rods": g.rods_view(1)
				"office":
					for step in 3: g.depot_view()
				"joint": g.joint_view()
				"cab": g.beside_cab(true)
			g.update_view()
			var land = g.scenery.valley
			var split: bool = land.sections.visible
			var original: Image
			var calls := 0
			var primitives := 0
			for enabled in [false,true]:
				land.hillside.visible = not (enabled and split)
				land.sections.visible = enabled and split
				for frame in 4: await RenderingServer.frame_post_draw
				var draws := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
				var total := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
				var picture := root.get_texture().get_image()
				if not enabled:
					original = picture
					calls = draws
					primitives = total
					continue
				var label := "%s%d"%[shot,tier]
				print(label," ",split," ",calls," -> ",draws,"   ",primitives," -> ",total,"   identical ",original.get_data()==picture.get_data())
				assert(picture.save_png("build/ground-"+label+".png")==OK)
				assert(draws<=calls+1 and total<=primitives)
				if shot in ["cab","counter"] and root.size==Vector2i(1280,720):
					assert(split and total<primitives*.85)
	print("Terrain comparisons passed")
	quit()
