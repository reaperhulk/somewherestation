extends "res://tests/six_starts.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = start()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	game.build_shop(2)
	game.refresh()
	var guide = ui.chapter.board.guide
	var board = guide.contest
	var before = s.council.pack().duplicate(true)
	ui.open("council")
	await capture("four-invite")
	case_key(KEY_F)
	assert(ui.page=="four_trains")
	for puzzle in 3:
		var wins := 0
		var solution := []
		for a in 4:
			for b in 4:
				if b==a: continue
				for c in 4:
					if c in [a,b]: continue
					var tickets := [a,b,c,6-a-b-c]
					board.order = tickets.map(func(t): return 3+puzzle if t==3 else t)
					board.evaluate(s)
					if board.ready()==3:
						wins += 1
						solution = tickets
		print("Puzzle ",puzzle," won ",wins," of 24")
		assert(wins==[4,6,4][puzzle])
		case_key(KEY_X)
		for ticket in solution:
			case_key(KEY_1+ticket)
			if board.order.size()==3 and puzzle==0: await capture("four-working")
		assert(board.ready()==3)
		await capture("four-win-%d"%puzzle)
		fits()
		var plan: Array = board.order.duplicate()
		for town in 3:
			case_key(board.KEYS[town])
			assert(ui.page=="home_preview" and guide.town==town and guide.route==plan)
			var trial = guide.rehearsal(s)
			var expected: Array = board.results[town].stock.duplicate()
			expected[board.BONUS[puzzle]] += 1
			assert(trial.stock==expected)
			if not town and not puzzle: await capture("four-review")
			case_key(KEY_Z)
			assert(board.prize(guide)==-1)
			case_key(KEY_ESCAPE)
			assert(ui.page=="four_trains" and board.order==plan and s.council.pack()==before)
		if puzzle<2: case_key(KEY_T)
	case_key(KEY_B)
	press("Confirm permanent home")
	assert(s.council.home==1 and s.council.stock==[1,0,0] and s.council.opening==board.order)
	var copy = reload_game(s)
	assert(copy.council.stock==[1,0,0] and copy.council.opening==board.order)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Four trains tests passed")
	quit()
