extends "res://tests/dock_budget.gd"

func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		printerr("Use a Vulkan display and pass -- --integration")
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	s.stamps = [3,3,3]
	s.day = 45
	s.level = 4
	s.celebrated = true
	s.players.dates = [13,22,16,25,19,28]
	game.build_shop(4)
	game.refresh()
	game.desk.controls.hide()
	Engine.time_scale = 0.
	paused = true
	var passed := true
	for shot in ["whole","porch","case"]:
		match shot:
			"whole": game.whole_line()
			"porch":
				game.street_view()
				for i in 3: game.cycle_street()
			"case": game.playbill_view(3)
		game.update_view()
		for tier in 3:
			game.quality = tier
			game.configure()
			var shown := await measure()
			game.playbill.hide()
			var hidden := await measure()
			game.playbill.show()
			print(shot," ",tier," ",shown," hidden ",hidden)
			var draws := 0 if shot=="whole" else 1
			passed = passed and shown[0]>0 and shown[0]-hidden[0]==draws
			passed = passed and shown[1]-hidden[1]==150*draws and shown.slice(2)==hidden.slice(2)
	paused = false
	Engine.time_scale = 1.
	quit(0 if passed else 1)
