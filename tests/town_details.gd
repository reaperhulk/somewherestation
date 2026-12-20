extends SceneTree

# Capture the same completed displays from the moving train, two
# storefronts and the three dedicated close-ups on all presets.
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
	var s = g.service
	s.level = 4
	s.stamps = [3,3,3]
	s.scales.rear = [5,14,22,5,5,19,6,10,26]
	s.makers.catalog = (1<<18)-1
	s.yard.best = [3,4,5,7,8,10,11,13,15]
	s.yard.cleared = 6
	s.yard.perfect = 1
	s.yard.relays = 6
	s.yard.loads = 6
	s.yard.repairs.dates = [1,2,3,4,5,6]
	s.yard.openings.guests = [1,2,0]
	s.yard.openings.dates = [7,8,9,10,11,12]
	s.yard.lending.returned = [0,1,2]
	s.fair.built[0] = true
	g.build_shop(4)
	g.refresh()
	for prop in [g.street.toy,g.street.pottery,g.street.loans,g.street.brands,g.street.press]:
		assert(g.Model.PRINT_BOUNDS.encloses(prop.global_transform*prop.get_aabb()))
		print(prop.get_script().resource_path," ",prop.global_transform*prop.get_aabb()," triangles ",prop.mesh.get_faces().size()/3)
	paused = true
	Engine.time_scale = 0.
	for tier in [1,0,2]:
		g.quality = tier
		g.configure()
		for shot in ["ride","freight","store","toy","shelf","pots","valley","gable","chimneys","hotel"]:
			g.reset_view()
			match shot:
				"gable","chimneys","hotel":
					g.street_view()
					if shot=="gable":
						g.focus = Vector3(-5.15,1.98,-1.94)
						g.yaw = -1.92
						g.distance = 5.3
						g.pitch = .22
					elif shot=="chimneys":
						g.focus = Vector3(-1.07,2.75,-2.18)
						g.yaw = -2.57
						g.distance = 13.
						g.pitch = .69
					else:
						g.focus = Vector3(3.01,3.06,-1.31)
						g.yaw = 1.18
						g.distance = 6.
						g.pitch = .45
				"ride": g.beside_cab(true)
				"freight": g.cycle_street()
				"store":
					g.cycle_street()
					g.cycle_street()
				"toy": g.toy_view()
				"shelf": g.loan_view()
				"pots": g.pottery_view()
			g.update_view()
			if shot=="toy": assert(not g.street.toy.reduced)
			if shot=="shelf": assert(not g.street.loans.reduced)
			if shot=="pots": assert(not g.street.pottery.reduced)
			for frame in 4: await RenderingServer.frame_post_draw
			var label := "%s%d"%[shot,tier]
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			var spans := []
			for prop in [g.street.toy,g.street.pottery,g.street.loans]:
				spans.append(roundi(g.pixels_at_unit_depth/prop.position.distance_to(g.camera.position)))
			print(label," ",row," pixels ",spans)
			assert(root.get_texture().get_image().save_png("build/town-"+label+".png")==OK)
	quit()
