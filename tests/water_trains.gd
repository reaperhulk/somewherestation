extends "res://tests/town_plans.gd"

func sweep():
	var tables := {}
	var totals := []
	var count := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for first in 3:
				for direction in [1,2]:
					var w = c.water
					w.served = []
					var total := 0
					for i in 3:
						var town: int = (first+i*direction)%3
						var key := [c.built.count(0),c.built.count(1),first if i else -1]
						if not tables.has(key): tables[key] = w.prepare(c,town)
						else:
							w.prior = w.served.duplicate()
							w.assign(c,town,tables[key])
						assert(tables[key][w.goal][0]==w.target and w.goal[town]>=w.limits[town]/2)
						total += w.target
						w.served.append(town)
					totals.append(total)
					count += 1
	print("Summer water ",count," schedules, ",totals.min()," to ",totals.max()," trains")
	assert(count==1152 and totals.min()>=16)

func run():
	if not render: sweep()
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
	var w = c.water
	assert(not w.available(c))
	c.winter.supplied = [2,0,1]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	assert(w.available(c))
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	await capture("summer-council")
	press("Summer water")
	await capture("summer-jobs")
	var metered := false
	for town in [1,2,0]:
		press(w.JOBS[town])
		assert(w.job==town)
		var goal: Array = w.goal.duplicate()
		var target: int = w.target
		if town==1:
			case_key(KEY_4)
			await capture("summer-source")
			case_key(KEY_Z)
			w.pending = 12
			dispatch(s,2)
			assert(w.tanks==w.START and w.pending<0)
			case_key(KEY_H)
			await capture("summer-hint")
			var line: int = w.line(c,w.hint)
			case_key(KEY_1+w.hint%4)
			assert(game.driver)
			case_key(KEY_ESCAPE)
			for tick in 1600:
				game._process(.06)
				if not game.driver and not game.moving: break
			assert(w.runs==1 and s.register.entries[0].train==c.LINES[line])
			assert(ui.chapter.keys.front()==-7)
			case_key(KEY_1)
			assert(ui.page=="water_trains")
		if town==2:
			case_key(KEY_4)
			await capture("summer-valve")
			case_key(KEY_M)
			assert(game.driver)
			case_key(KEY_ESCAPE)
			for tick in 1600:
				game._process(.06)
				if not game.driver and not game.moving: break
			assert(w.tanks==[0,1,0,12])
			metered = true
			ui.open("water_trains")
		ui.close()
		for k in 20:
			if w.job<0: break
			var restored = reload_game(s).council.water
			assert(restored.pack()==w.pack() and restored.goal==goal)
			var path: Array = w.search(w.tanks,goal)[goal]
			if town!=2: assert(path[0]+w.runs==target)
			w.pending = path[1]
			dispatch(s,w.line(c,w.pending))
		assert(w.job<0 and w.served.back()==town)
		assert(reload_game(s).council.water.pack()==w.pack())
		var receipt := {}
		s.pair_quote(town,town,receipt)
		assert(receipt["Water trains"]==(5 if town==1 else 2)+(2 if w.gold[town] else 0))
		game.refresh()
		ui.open("water_trains")
	assert(metered)
	await capture("summer-finish")
	assert(ui.sheet.get_parent().size.y<=720)
	var first_best: int = w.records[1]
	press("Cottonwood    /    Replay")
	assert(w.job==1 and not w.prior and w.gold[1])
	ui.close()
	for move in [13,7]:
		w.pending = move
		dispatch(s,1)
	assert(w.tanks==w.START and reload_game(s).council.water.runs==2)
	while w.job>=0:
		w.pending = w.search(w.tanks,w.goal)[w.goal][1]
		dispatch(s,w.line(c,w.pending))
	assert(w.records[1]==first_best and w.fee(1)==7 and w.served==[1,2,0])
	for bad in [[[1,1],0,w.START,0,[0,7,0]],[[0],1,[4,4,4,4],2,[7,0,0]],[[0],2,[0,0,1,12],-1,[7,0,0]],[[0],1,w.START,0,[1,0,0]]]:
		var check = w.get_script().new()
		check.restore(c,bad)
		assert(check.job<0)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Water trains tests passed")
	quit()
