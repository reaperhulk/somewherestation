extends SceneTree

func _init():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	for trip in 9:
		assert(s.book_pair(trip%3,trip%3) and s.serve(2) and preload("res://tests/lamp_routes.gd").send(s)>0)
		s.improve()
	s.celebrated = true
	for trip in 8:
		var f := trip/2%3
		assert(s.book_pair((f+2)%3,f))
		if not s.done&4: assert(s.serve(2))
		assert(s.dispatch()>0)
		if trip<6 and trip%2: assert(s.build_venue(f))
	assert(s.fair.ready() and s.fair.flags.count()==6)
	s.fair.opened = true
	for i in 18:
		if s.fair.flags.dates[i]: continue
		s.fair.flags.commission = i
		assert(s.book_pair(i/6,i%3) and s.dispatch()>0)
	assert(s.fair.flags.count()==18)
	game.build_shop(4)
	game.refresh()
	game.desk.controls.hide()
	game.muted = true
	paused = true
	Engine.time_scale = 0.
	for tier in [1,0,2]:
		game.quality = tier
		game.configure()
		for shot in ["fair","press","cider","band","night","valley","printers","pickers","quartet"]:
			game.reset_view()
			game.evening = 1. if shot=="night" else 0.
			game.lighting()
			if shot!="valley": game.street_view()
			if shot=="press":
				game.focus = Vector3(-5.15,1.32,1.99)
				game.yaw = .26
				game.pitch = .11
				game.distance = 3.7
			elif shot=="cider": game.cider_view()
			elif shot=="band": game.concert()
			elif shot in ["printers","pickers","quartet"]:
				game.pennant_view(["printers","pickers","quartet"].find(shot))
			game.update_view()
			for frame in 4: await RenderingServer.frame_post_draw
			var row := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					row.append(root.get_render_info(pass_type,metric))
			print(shot,tier," ",row)
			assert(root.get_texture().get_image().save_png("build/flag-"+shot+str(tier)+".png")==OK)
	quit()
