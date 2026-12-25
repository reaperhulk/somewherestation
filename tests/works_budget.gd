extends "res://tests/dock_budget.gd"

# Match the portraits available from the works ledger and post clock letter.
func run():
	if DisplayServer.get_name()=="headless" or "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	s.level = 4
	s.stamps = [3,3,3]
	s.day = 65
	s.celebrated = true
	var c = s.council
	var ui = game.desk
	ui.chapter.enabled = true
	var passed := true
	Engine.time_scale = 0.
	paused = true
	DirAccess.make_dir_recursive_absolute("res://build")
	for town in 3:
		c.home = (town+1)%3
		c.built.clear()
		for act in 3: c.built.append_array([town,town,c.home])
		c.plans.partner = c.home
		c.plans.host = town
		c.clocks.active = town
		c.clocks.left = [4,5,6]
		game.build_shop(4)
		game.refresh()
		for shot in ["works","clock"]:
			if shot=="clock": c.plans.visit(ui)
			else: ui.chapter.board.visit(ui,town)
			ui.hide()
			passed = passed and game.shadow_range==(game.ShadowRange.WORKS if shot=="works" else game.ShadowRange.PLATFORM)
			for tier in [1,0,2]:
				if tier!=1 and "--balanced-only" in OS.get_cmdline_user_args(): continue
				game.quality = tier
				game.configure()
				var label := "build/%s-%d-%d"%[shot,town,tier]
				# Silver Bend's clock already stood inside the plaza range.
				# Other close-ups originally used the full 75-unit valley.
				if shot!="clock" or town!=2:
					game.sun.directional_shadow_mode = tier
					game.sun.directional_shadow_max_distance = 75.
					game.sun.directional_shadow_split_1 = .1
				var before := await measure()
				passed = root.get_texture().get_image().save_png(label+"-wide.png")==OK and passed
				game.shadow_range = -1
				game.frame_shadows()
				var after := await measure()
				passed = root.get_texture().get_image().save_png(label+"-near.png")==OK and passed
				print(label," ",before," -> ",after)
				passed = passed and before[0]>0 and before.slice(0,2)==after.slice(0,2) and after[2]<=before[2] and after[3]<=before[3]
				if tier==1 and (shot=="works" or town!=2): passed = passed and after[2]<before[2]
		game.exchange_clock.free()
		game.exchange_clock = null
		ui.show()
	paused = false
	Engine.time_scale = 1.
	print("Works budget passed ",passed)
	quit(0 if passed else 1)
