extends SceneTree

# Compare the same six paused views between revisions. Record raw
# submission counts since graphics drivers can differ in how they batch.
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
	game.service.stamps = [3,3,3]
	game.service.orchard.dates = [4,5,6,6,7,8]
	game.service.orchard.order = [0,1,2,3,4,5]
	game.service.level = 2
	game.build_shop(2)
	game.refresh()
	assert(game.cottonwood.picked==6 and game.bluff and game.east)
	game.FountainVisit.open_pool(game.desk)
	var visit = game.site_work
	visit.set_process(false)
	for i in 3:
		visit.aim()
		visit.launch()
		visit._process(4.)
	assert(visit.stage==3)
	visit._process(.74)
	Engine.time_scale = 0.
	paused = true
	for shot in 2:
		if shot==1: visit.leave(false)
		game.advance_light(3.)
		for i in 3:
			game.quality = i
			game.configure()
			for frame in 5: await RenderingServer.frame_post_draw
			print("pool shot=",shot," tier=",i," calls ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," primitives ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			root.get_texture().get_image().save_png("build/diaz-"+str(shot)+str(i)+".png")
	paused = false
	Engine.time_scale = 1.
	await create_timer(.4).timeout
	quit()
