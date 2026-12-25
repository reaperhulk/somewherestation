extends "res://tests/council.gd"

func audit():
	var tables := {}
	var games := 0
	var spans := []
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for host in 3:
				for direction in [1,2]:
					var done := []
					var moves := 0
					for stage in 3:
						var town: int = (host+direction*stage)%3
						var key := [c.built.count(0),c.built.count(1),stage,town if stage==2 else -1]
						if not tables.has(key):
							var board := preload("res://winter_freight.gd").new()
							board.supplied = done.duplicate()
							board.prepare(c)
							assert(board.goal.size()==9 and board.distances.size()<=1680)
							tables[key] = board
						var w = tables[key]
						var at: Array = w.initial(c,town)
						assert(w.distances[at]==5+stage*2)
						while at!=w.goal:
							var line: int = w.suggest(at)
							assert(line in range(6))
							var after: Array = w.step(at,line)
							assert(w.step(after,line,true)==at and w.distances[after]==w.distances[at]-1)
							at = after
							moves += 1
						done.append(town)
					spans.append(moves)
					games += 1
	print("Winter freight ",games," railways and delivery orders, ",spans.min()," to ",spans.max()," departures")
	assert(games==1152)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	if not render: audit()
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
	var w = c.winter
	assert(not w.begin(c,1))
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	case_key(KEY_1)
	for town in [2,0,1]:
		assert(ui.page=="winter")
		await capture("winter-offer-%d"%town)
		press(c.NAMES[town])
		assert(w.job==town and w.sizes==[3,4,2])
		var board = ui.sheet.get_node("WinterBoard")
		await capture("winter-sidings-%d"%town)
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		var line: int = w.suggest(w.tracks)
		case_key(KEY_H)
		assert(board.hint.text=="Try "+str(line+1))
		case_key(KEY_1+line)
		case_key(KEY_Z)
		assert(not w.plan)
		case_key(KEY_1+line)
		case_key(KEY_X)
		assert(not w.plan)
		for i in 18:
			if board.at==w.goal: break
			case_key(KEY_1+w.suggest(board.at))
		assert(board.at==w.goal and w.plan.size()==5+2*w.supplied.size())
		await capture("winter-planned-%d"%town)
		var saved: Array = w.pack().duplicate(true)
		dispatch(s,(line+1)%6)
		assert(saved==w.pack())
		if town==2:
			press("Drive "+c.NAMES[line])
			assert(game.driver)
			case_key(KEY_ESCAPE)
			for tick in 800:
				game._process(.06)
				if not game.moving and not game.driver: break
			assert(w.runs==1 and w.plan.size()==4 and ui.chapter.keys==[w.plan.front(),-5])
		else: ui.close()
		assert(s.save_game(slot,1)==OK)
		var copy := Service.new()
		assert(copy.try_restore(slot)==1 and copy.council.winter.pack()==w.pack())
		if town==2:
			var council = copy.council
			council.tour.restart()
			council.finale = 0
			assert(copy.save_game(slot,1)==OK)
			var returning := Service.new()
			assert(returning.try_restore(slot)==1)
			council = returning.council
			dispatch(returning,council.winter.plan.front())
			assert(council.winter.pack()==w.pack())
		var broken := preload("res://winter_freight.gd").new()
		saved[3] = [77]
		broken.restore(c,saved)
		assert(not broken.plan and broken.tracks==saved[2])
		while w.job>=0: dispatch(s,w.plan.front())
		assert(w.supplied.back()==town and not w.plan and not w.begin(c,town))
		var receipt := {}
		s.pair_quote(town,town,receipt)
		assert(receipt["Winter freight"]==2)
		game.refresh()
		ui.open("council")
		press("Winter freight")
	await capture("winter-home")
	assert(w.supplied==[2,0,1] and w.fee(0,1)==5 and w.fee(0,2)==8 and w.fee(2,0)==8)
	var express := {}
	s.pair_quote(0,2,express)
	assert(express["Winter freight"]==8)
	var bad := preload("res://winter_freight.gd").new()
	bad.restore(c,[[0,0],1,[0,1,2],[],0])
	assert(not bad.supplied and bad.job<0)
	bad.restore(c,[[0],1,[0,0,0,0,0,0,0,0,0],[],0])
	assert(bad.supplied==[0] and bad.job<0)
	assert(s.save_game(slot,1)==OK)
	var loaded := Service.new()
	assert(loaded.try_restore(slot)==1 and loaded.council.winter.pack()==w.pack())
	DirAccess.remove_absolute(slot)
	ui.close()
	game.free()
	await create_timer(.35).timeout
	print("Winter tests passed")
	quit()
