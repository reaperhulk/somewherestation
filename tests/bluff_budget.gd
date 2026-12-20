extends "res://tests/dock_budget.gd"

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.service.stamps = [1,1,1]
	game.service.level = 2
	game.build_shop(2)
	game.refresh()
	game.desk.controls.hide()
	Engine.time_scale = 0.
	paused = true
	var depot = game.bluff
	# Count just the shed suffix of the dock batches. The old walls and
	# roof used 81 shadow casters plus 32 shadowless ribs.
	var passed: bool = depot.shelter.size()==2
	var total := 0
	for batch in depot.shelter:
		var count: int = batch.instance_count-depot.shelter[batch]
		print("Shed parts ",count," of ",batch.instance_count)
		total += count
		if batch.mesh.material==depot.deck: passed = passed and count<=22
	passed = passed and total>0 and total<=93
	DirAccess.make_dir_recursive_absolute("res://build")
	for shot in ["day","dusk","close","side","whole"]:
		game.west_view()
		game.evening = 1. if shot=="dusk" else 0.
		game.lighting()
		if shot=="close":
			game.distance = 7.
			game.pitch = .14
			game.yaw = .26
		if shot=="side":
			game.distance = 10.
			game.pitch = .24
			game.yaw = -1.03
		if shot=="whole": game.whole_line()
		game.update_view()
		for tier in 3:
			game.quality = tier
			game.configure()
			var stats := await measure()
			print(shot," ",tier," ",stats)
			var picture := root.get_texture().get_image()
			passed = passed and stats[0]>0 and picture.save_png("build/bluff-%s-%d.png"%[shot,tier])==OK
			if shot!="dusk": continue
			# Compare the same windows with only the sash emission turned down.
			depot.light_windows(0.)
			var dim := await measure()
			var unlit := root.get_texture().get_image()
			depot.light_windows(1.)
			passed = passed and stats==dim
			for side in [-1,1]:
				var point := Vector3(-24.+side*1.57,1.44,3.365)
				var scale := Vector2(picture.get_size())/root.get_visible_rect().size
				var center := Vector2i(game.camera.unproject_position(point)*scale)
				var warm := 0
				for x in range(-6,7):
					for y in range(-6,7):
						var pixel := center+Vector2i(x,y)
						var delta := picture.get_pixelv(pixel)-unlit.get_pixelv(pixel)
						if delta.r>.2 and delta.r>delta.b+.1: warm += 1
				print("Window ",side," warm pixels ",warm)
				passed = passed and warm>36
	paused = false
	Engine.time_scale = 1.
	quit(0 if passed else 1)
