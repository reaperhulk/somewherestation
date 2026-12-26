extends SceneTree

# Render the same engine through both sides of the new detail transition.
func _init(): call_deferred("run")

func run():
	assert("--integration" in OS.get_cmdline_user_args())
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.desk.controls.hide()
	paused = true
	Engine.time_scale = 0.
	var metal = g.cars[0].metalwork
	for part in [metal.casting,metal.service,metal.distant]:
		print("Engine triangles ",part.surface_get_array_index_len(0)/3)
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["crossing","bank","pilot","valley"]:
			g.reset_view()
			if shot=="pilot": g.number_seven()
			if shot in ["crossing","bank"]:
				g.focus = g.cars[0].transform*Vector3(-.14,1.18,0)
				g.yaw = g.cars[0].rotation.y+(-.71 if shot=="crossing" else -.08)
				g.pitch = .22
				g.distance = 3.9+g.pixels_at_unit_depth/82.
			g.update_view()
			var selected: Mesh = metal.mesh
			var level := [metal.casting,metal.service,metal.distant].find(selected)
			print(shot,tier," level ",level)
			if shot=="pilot": assert(level==0)
			if shot in ["crossing","bank"]: assert(level==1)
			for mode in (["original","current"] if level==1 else ["current"]):
				metal.mesh = metal.casting if mode=="original" else selected
				for j in 3: await RenderingServer.frame_post_draw
				var row := []
				for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
					for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
						row.append(root.get_render_info(pass_type,metric))
				var tag := "%s%d-%s"%[shot,tier,mode]
				print(tag," ",row)
				assert(root.get_texture().get_image().save_png("build/metal-"+tag+".png")==OK)
	print("Engine distance tests passed")
	quit()
