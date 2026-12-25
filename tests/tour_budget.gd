extends "res://tests/council.gd"

func inspect_scene(title: String):
	for i in 3:
		game.quality = i
		game.configure()
		for frame in 4: await RenderingServer.frame_post_draw
		print(title," ",i," calls ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," primitives ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		root.get_texture().get_image().save_png("build/"+title+str(i)+".png")

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://build")
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	ui.chapter.enabled = true
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,2))
	c.built = [0,1,2,1,1,2,0,1,2]
	c.troupe.cast = [1,2,5]
	game.refresh()
	ui.open("council")
	await inspect_scene("plansheet")
	case_key(KEY_2)
	case_key(KEY_1)
	case_key(KEY_1)
	case_key(KEY_2)
	await inspect_scene("plansaved")
	assert(c.tour.plan.size()==4)
	ui.close()
	await inspect_scene("tourdepot")
	game.free()
	await create_timer(.35).timeout
	quit()
