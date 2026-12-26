extends "res://tests/express_stage.gd"

func run():
	for n in 100:
		var board := preload("res://relief.gd").new()
		board.setup(n,0)
		for j in 40:
			if board.connected: break
			board.suggest()
			board.tracks[board.cursor] = board.spin(board.tracks[board.cursor])
			board.trace()
		assert(board.connected)
		board.free()
	for step in (1 if render else 11):
		var a := step%2
		var s = choice(a)
		if step in [2,3,4]: s = take_express(s,a)
		if step in [5,6]: s = connected(a)
		if step>=9:
			s = opening_trip(a)
			joint(s,a,1-a)
			s = reload_game(s)
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		case_key(KEY_1,true)
		if step<2: case_key(KEY_1+ui.chapter.keys.find(3))
		elif step>=9: case_key(KEY_1)
		elif step>=7: case_key(KEY_2-ui.chapter.keys.find(3))
		else: case_key(KEY_2)
		var cab = game.driver
		assert(cab and s.relief)
		if step==3: await stop_at(cab,0)
		if step==4:
			case_key(KEY_2)
			await stop_at(cab,1)
		case_key(KEY_ESCAPE)
		game._process(35.)
		assert(ui.chapter.relief_button.visible)
		await capture("relief-town-%d"%step)
		var orders := Flags.unfinished(s)
		assert(orders.size()==(2 if step in [2,5,6,9,10] else 1))
		var funds: int = s.funds
		var today: int = s.day
		case_key(KEY_R,true)
		assert(ui.page=="relief")
		var b = ui.sheet.get_node("Relief")
		case_key(KEY_RIGHT)
		assert(b.cursor==5)
		case_key(KEY_SPACE)
		var tiles = b.tracks.duplicate()
		case_key(KEY_ESCAPE)
		var check = reload_game(s)
		assert(check.switches==s.switches and check.switches and Flags.unfinished(check)==orders)
		assert(check.book_pair(2,2) and check.serve(2) and check.dispatch()>0 and not check.relief)
		ui.chapter.relief_button.pressed.emit()
		b = ui.sheet.get_node("Relief")
		assert(b.tracks==tiles)
		await shot("relief-board-%d"%step)
		for i in 40:
			if b.connected: break
			case_key(KEY_H)
			case_key(KEY_SPACE)
		assert(b.connected)
		await shot("relief-joined-%d"%step)
		case_key(KEY_ENTER)
		assert(ui.page=="" and not ui.chapter.relief_button.visible)
		assert(s.funds==funds and s.day==today and not s.relief)
		var loaded = reload_game(s)
		assert(not Flags.unfinished(loaded))
		for call in orders:
			assert(loaded.charter.dates[call.index]==today-1)
		if step<2: assert(loaded.council.plans.express_offer(loaded.charter)==a)
		elif step<5: assert(loaded.council.plans.express_to==2)
		elif step<7: assert(loaded.council.plans.links==7 and loaded.council.plans.stage_hub==orders.back().town)
		elif step<9: assert(loaded.stamps==[1,1,1])
		else: assert(loaded.council.plans.double_stage and loaded.council.plans.linked(a,1-a))
		if render:
			while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Relief run tests passed")
	quit()
