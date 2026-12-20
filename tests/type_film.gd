extends SceneTree

func _init(): call_deferred("run")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	s.level = 4
	s.celebrated = true
	s.day = 74
	var proof = s.register.proof
	proof.printed = true
	proof.lines = ["local","west","bend","limited","east","flyer","canyon","flats","halt"]
	proof.days = [62,67,65,59,64,61,60,63,66]
	game.refresh()
	game.quality = 1
	game.configure()
	game.timetable_view()
	game.desk.controls.hide()
	game.update_view()
	var paper = game.timetable
	paper.toggle(game)
	assert(paper.tune and paper.tune.get_length()==21.)
	assert(paper.tune.save_to_wav("build/jig.wav")==OK)
	for i in 5: await RenderingServer.frame_post_draw
	# One sample per printed eighth note. Both the paper and the exported
	# PCM follow the same clock even when software rendering falls behind.
	for i in 120:
		paper.advance(game,(i+.04)*.175)
		await RenderingServer.frame_post_draw
		if i%12==0: print(i," ",paper.active)
		assert(root.get_texture().get_image().save_png("build/jig%03d.png"%i)==OK)
	print("Type film finished")
	quit()
