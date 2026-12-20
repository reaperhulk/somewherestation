extends "res://tests/west_budget.gd"

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	Engine.time_scale = 0.
	paused = true
	var stones = game.scenery.scatter
	var passed := true
	for tier in 3:
		game.quality = tier
		game.configure()
		for view in ["platform_view","tunnel_view","engine_view"]:
			game.call(view)
			game.update_view()
			stones.frame(game.camera)
			var trimmed := await sample()
			stones.multimesh = stones.home
			stones.home.visible_instance_count = stones.active.size()
			var full := await sample()
			var same: bool = trimmed[2].get_data()==full[2].get_data() and not trimmed[2].is_empty()
			print("STONE ",tier," ",view," calls ",full[0]," -> ",trimmed[0]," primitives ",full[1]," -> ",trimmed[1]," identical ",same)
			passed = passed and same and trimmed[0]<=full[0] and trimmed[1]>0 and trimmed[1]<full[1]
	game.free()
	await process_frame
	quit(0 if passed else 1)
