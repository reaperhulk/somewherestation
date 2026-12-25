extends "res://tests/town_plans.gd"

func advance():
	for tick in 9000:
		game._process(.05)
		if not game.driver and not game.moving: return
	assert(false,"Crew did not come home")

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var o = c.outings
	var crew = c.dispatcher
	for town in [2,0,1]:
		ui.open("winter")
		press(c.NAMES[town])
		var board = ui.sheet.get_node("WinterBoard")
		case_key(KEY_C)
		assert(not crew.banner and not game.driver and board.crew.disabled)
		if o.host<0:
			press("Add spring")
			press(o.EVENTS[town])
			await capture("mixed-outing-%d"%town)
			press("Plan with freight")
			board = ui.sheet.get_node("WinterBoard")
		assert(o.host>=0 and board.prediction.pos==o.at)
		var host: int = o.host
		var before: Array = o.pack().duplicate(true)
		for i in 18:
			if board.at==w.goal: break
			case_key(KEY_H)
			var skip: bool = board.hint.text.ends_with("+ B")
			var line: int = board.hint.text.get_slice(" ",1).to_int()-1
			assert(line in range(6) and w.distances[w.step(board.at,line)]==w.distances[board.at]-1)
			case_key(KEY_1+line)
			if skip: case_key(KEY_B)
			if i==2:
				case_key(KEY_C)
				assert(not crew.banner and not game.driver)
				var guess: Dictionary = board.prediction
				case_key(KEY_Z)
				case_key(KEY_1+line)
				if skip: case_key(KEY_B)
				assert(guess==board.prediction)
				case_key(KEY_B)
				var saved = reload_game(s).council.winter
				assert(saved.pack()==w.pack())
				case_key(KEY_B)
				assert(guess==board.prediction)
				await capture("mixed-preview-%d"%town)
		assert(board.at==w.goal and not board.crew.disabled and before==o.pack())
		var result: Dictionary = board.prediction
		var service_day: int = s.day
		var moves: int = w.plan.size()
		print("Holding ",w.held," on ",w.plan)
		var opening_rides: int = o.forecast(c,[w.plan.front()],w.held).trains
		await capture("mixed-ready-%d"%town)
		if town==2:
			# Interrupt a run after one leg. Reload restores queues, not permission.
			case_key(KEY_C)
			assert(crew.banner and game.driver)
			for i in 300:
				game._process(.05)
				if game.moving and not game.driver and game.journey>.36: break
			assert(w.runs==1 and crew.banner and o.history.size()==opening_rides)
			await capture("mixed-crew")
			crew.banner.pressed.emit()
			assert(not crew.banner)
			advance()
			assert(w.plan.size()==moves-1)
			var copy = reload_game(s).council
			assert(copy.winter.pack()==w.pack() and copy.outings.pack()==o.pack() and not copy.dispatcher.banner)
			case_key(KEY_2)
			assert(ui.page=="winter")
		press("C    Crew")
		assert(crew.banner)
		advance()
		assert(not crew.banner and w.job<0 and w.supplied.back()==town and s.day==service_day+moves)
		assert(not w.credit)
		if result.left:
			assert(o.host==host and o.at==result.pos and o.history.size()==result.trains)
		else:
			assert(o.host==-1 and o.best[host].size()==result.trains and o.gold[host]==(result.extra==0))
		print("Mixed trains ",moves," on ",c.NAMES[town]," / ",result)
	assert(o.host<0 and o.best[2].size()==9)
	assert(w.supplied==[2,0,1] and o.gold[2])
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Shared trains tests passed")
	quit()
