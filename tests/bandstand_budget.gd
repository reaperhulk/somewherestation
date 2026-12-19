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
	game.bend_stop.conduct(game)
	Engine.time_scale = 0.
	paused = true
	game.conductor.cue(23.)
	for dusk in 2:
		if game.sunset != bool(dusk): game.conductor.change_light()
		game.advance_light(3.)
		for i in 3:
			game.quality = i
			game.configure()
			for frame in 5: await RenderingServer.frame_post_draw
			print("concert dusk=",dusk," tier=",i," calls ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," primitives ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			root.get_texture().get_image().save_png("build/bandstand-"+str(dusk)+str(i)+".png")
	game.conductor.leave()
	paused = false
	Engine.time_scale = 1.
	await create_timer(.4).timeout
	quit()
