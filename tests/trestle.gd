extends "res://tests/desk.gd"

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	check_hints()
	var slot := "user://trestle-%d.cfg"%OS.get_process_id()
	for paint in [1,2]:
		game = preload("res://station.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		var s = ui.s
		assert(not game.Works.available(s))
		for i in [0,1,2,0]:
			ui.reserve(0,i)
			ui.reserve(1,i)
			ui.choose(2)
			ui.choose(3)
			game._process(14.1)
		ui.read_tag(0)
		ui.mark_tag(paint-1)
		ui.leave_tag()
		assert(game.survey.has_node("FreightTag"))
		if paint==2: game.act(4)
		assert(game.Works.available(s))
		var before: int = s.funds
		var cost: int = game.Works.cost(s)
		case_key(KEY_5)
		await capture("trestle-town")
		press("Raise the trestle")
		var panel = game.works
		assert(panel and ui.page=="creek_works")
		case_key(KEY_1)
		case_key(KEY_DOWN)
		assert(panel.levels==[-3,2,-1])
		case_key(KEY_DOWN)
		assert(panel.levels==[-3,2,-1])
		case_key(KEY_ESCAPE)
		assert(not game.works and not game.bluff and s.funds==before and s.level==paint-1)
		case_key(KEY_5)
		press("Raise the trestle")
		panel = game.works
		if paint==1 and render:
			var old: int = game.quality
			for tier in 3:
				game.quality = tier
				game.configure()
				game.update_view()
				await capture(["trestle-hoist-eco","trestle-hoist","trestle-hoist-ultra"][tier])
			game.quality = old
			game.configure()
			game.update_view()
		for turn in 12:
			if panel.solved: break
			case_key(KEY_H)
			case_key(KEY_UP if "raising" in panel.caption.text else KEY_DOWN)
		assert(panel.solved and s.funds==before)
		game._process(1.)
		if paint==1: await capture("trestle-level")
		case_key(KEY_1+paint-1)
		assert(not game.works and game.bluff and s.funds==before-cost and s.trestle_paint==paint)
		assert(not game.survey and game.bluff.stand.has_node("FreightTag"))
		assert(s.save_game(slot,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(slot)==1 and restored.trestle_paint==paint)
		await capture("trestle-built-%d"%paint)
		assert(game.Works.first_crossing(restored) and not ui.actions[3].disabled)
		for i in range(8,25,2):
			var t = game.Works.frame(game.bluff.section,i)
			for side in [-1,1]:
				if side==1 and i<20: continue
				var p: Vector3 = t*Vector3(.975*side,0,0)
				assert(p.distance_to(game.path.get_closest_point(p))>1.)
		if paint==1:
			ui.reserve(0,1)
			assert(not game.Works.first_crossing(s))
			ui.reserve(1,0)
		case_key(KEY_4)
		assert(game.driver.junction)
		if render:
			game.reset_view()
			game.focus = game.bluff.stand.get_node("FreightTag").global_position-Vector3.UP*.31
			game.yaw = game.bluff.stand.rotation.y-.29
			game.pitch = .19
			game.distance = 2.77
			game.update_view()
			await capture("turnout-token-%d"%paint)
		case_key(KEY_2)
		for i in 1200:
			game._process(.04)
			if not game.moving and not game.driver: break
			if game.driver and "Brake now" in game.driver.label.text: case_key(KEY_SPACE)
		assert(s.register.entries[0].train=="west" and not game.moving)
		assert(not game.Works.first_crossing(s))
		game.free()
		await process_frame
	print("Trestle tests passed")
	quit()

func check_hints():
	const Works = preload("res://creek_works.gd")
	for a in range(-3,4):
		for b in range(-3,4):
			for c in range(-3,4):
				if (a+b+c)%2: continue
				var state := [a,b,c]
				for i in 12:
					if state==[0,0,0]: break
					var turn := Works.next_move(state)
					assert(turn.y!=0)
					for j in Works.PAIRS[turn.x]:
						state[j] += turn.y
						assert(absi(state[j])<=3)
				assert(state==[0,0,0])
