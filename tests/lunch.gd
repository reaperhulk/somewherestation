extends SceneTree

# Inspect Sunday lunch at each stage and check the adjoining views.
func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.service.stamps[1] = 3
	game.service.orchard.dates = [4,5,6,6,7,8]
	game.service.day = 9
	game.refresh()
	assert(game.flats)
	game.desk.controls.hide()
	paused = true
	Engine.time_scale = 0.
	game.flats.furnish(3)
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		var shots := ["empty","one","two","three","counter","dock","wide","dusk"]
		if "--chairs" in OS.get_cmdline_user_args():
			shots = ["book","ladder","spindles","marigold","cornflower"]
		for shot in shots:
			if tier!=1 and shot in ["empty","one","two","counter","dock"]: continue
			game.evening = 1. if shot=="dusk" else 0.
			game.lighting()
			var n := ["empty","one","two","three"].find(shot)
			if n>0: game.flats.set_lunch(n)
			var styles := {"book":[],"ladder":[1,3,4],"spindles":[7,5,4],"marigold":[7,3,4],"cornflower":[1,5,4]}
			if styles.has(shot): game.flats.set_lunch(3,3,styles[shot])
			game.lunch_view()
			if shot in ["marigold","cornflower"]:
				game.little_chair_view()
				game.flats.lunch.visitor.pose(.69 if shot=="marigold" else .93)
			if shot=="empty":
				game.focus = game.flats.Lunch.VIEWS[2]
				game.update_view()
			if shot=="counter": game.counter_view_flats()
			if shot=="dock": game.packing_view(true)
			if shot=="wide":
				game.distance = 25.
				game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/lunch-"+shot+str(tier)+".png")==OK)
	if "--chairs" in OS.get_cmdline_user_args():
		quit()
		return
	game.quality = 1
	game.configure()
	game.evening = 0.
	game.lighting()
	game.service.packing.dates = [9,10,11]
	game.service.packing.casks.dates = [12,13,14]
	game.service.day = 15
	game.desk.play_cups()
	for frame in 4: await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("build/lunch-cups.png")==OK)
	quit()
