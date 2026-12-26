extends "res://tests/market_days.gd"

func audit_schools():
	var counts := [0,0,0,0]
	for home in 3:
		for split in 7:
			for side in 3:
				var c = preload("res://valley_council.gd").new()
				c.home = home
				for i in 6:
					c.built.append((home+1+int(i>=split))%3)
					if i%2: c.built.append(home)
				if side: c.Contract.restore(c,[home,(home+side)%3,2])
				var m = c.markets
				m.prepare(c)
				for day in 6:
					assert(m.requests[day]==(home+1+int(day>=split))%3)
					for source in 3:
						for town in 3:
							var route: Array = m.search(day,source,m.opening,town)
							var extra: int = route[0]-m.targets[source][day]
							assert(extra in range(4) and route[0]<=m.LIMIT)
							counts[extra] += 1
	print("Extra departures for school ",counts)
	assert(counts==[1275,1977,134,16])

func shot(title: String):
	await capture(title)
	await process_frame
	await process_frame
	if ui.page: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	if not render: audit_schools()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	var m = c.markets
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		assert(not m.available(c))
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)
	assert(m.available(c))
	game.build_shop(4)
	game.refresh()
	assert(ui.chapter.keys.front()==-19)
	case_key(KEY_1)
	assert(ui.page=="market_days")
	case_key(KEY_3)
	case_key(KEY_1)
	assert(m.requests==[1,1,1,1,2,1])
	for day in 6:
		if day: case_key(KEY_1+day)
		var town: int = m.requests[day]
		var goal: int = m.search(day,2,m.state,town)[0]
		if day==0: await shot("school-start")
		case_key(KEY_P)
		for i in goal:
			case_key(KEY_S)
			assert(m.hint in range(6) and root.gui_get_focus_owner().name=="MarketHint")
			if day==0 and i==goal-1: await shot("school-order")
			case_key(KEY_1+m.hint)
		assert(m.solved() and m.donated(m.forecast(m.plan),town))
		if day==0: await shot("school-plan")
		ui.close()
		while m.plan.size()>1:
			m.pending = m.plan.front()
			dispatch(s,m.pending)
		var line: int = m.plan.front()
		if day==0:
			ui.open("market_days")
			case_key(KEY_D)
			var seen := false
			for tick in 2000:
				if game.driver: game.driver.delegate()
				game._process(.05)
				if game.market_car and not game.market_car.returning and m.job<0:
					assert(game.market_car.slots==[town])
					seen = true
				if not game.moving and not game.driver: break
			assert(seen and not game.market_car)
		else:
			m.pending = line
			dispatch(s,line)
		assert(m.job<0 and m.best[day]==goal and m.books==(2<<day)-1)
		assert(reload_game(s).council.markets.pack()==m.pack())
		game.refresh()
		ui.open("market_days")
	await shot("school-six")
	var legacy = m.get_script().new()
	legacy.restore(c,m.pack().slice(0,11))
	assert(not legacy.books and legacy.best==m.best)
	assert(game.headgate.toys.books==63)
	press("Toy train")
	case_key(KEY_1)
	await shot("school-primer")
	case_key(KEY_ENTER)
	await shot("school-story")
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("School parcel tests passed")
	quit()
