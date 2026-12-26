extends "res://tests/school_parcels.gd"

func survey():
	var gains := [0,0,0,0]
	var gold := 0
	for home in 3:
		for split in 7:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+int(i>=split))%3)
				if i%2: c.built.append(home)
			var m = c.markets
			m.prepare(c)
			for day in 6:
				var school: int = m.requests[day]
				for warehouse in 3:
					m.school_routes = 0
					var old: int = m.search(day,warehouse,m.opening,school)[0]
					for source in 3:
						if source==school: continue
						m.school_routes = 1<<(3*school+source)
						assert(m.parcel([7,source,school],school)==school)
						assert(m.parcel([7,school],source)==-1)
						var n: int = m.search(day,warehouse,m.opening,school)[0]
						assert(n>=m.targets[warehouse][day] and n<=old)
						gains[old-n] += 1
						if n<old and n==m.targets[warehouse][day]: gold += 1
	print("Trains saved by school trades ",gains," new gold routes ",gold)
	assert(gold>0)

func setup_stage():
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
	c.built = [1,1,0,2,2,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	var o = c.outings
	var m = c.markets
	game.build_shop(4)
	game.refresh()
	o.begin(c,0,3)
	ui.open("spring_plan")
	case_key(KEY_4)
	assert(o.plan.steps==[3] and m.school_routes==0)
	await shot("school-stage-promise")
	ui.close()
	dispatch(s,3)
	assert(m.school_routes==128 and "Silver Bend school" in str(s.register.entries[0].notes))
	assert(reload_game(s).council.markets.school_routes==128)
	assert(s.save_game(slot,1)==OK)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	data.erase_section_key("station","school_routes")
	assert(data.save(slot)==OK)
	var legacy := Service.new()
	assert(legacy.try_restore(slot)==1 and legacy.council.markets.school_routes==128)
	m.restore_roads(c,511)
	assert(m.school_routes==128)
	for town in 3:
		if town: o.begin(c,town)
		while o.host>=0: dispatch(s,o.suggest(c))
	finish_seasons(s)
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)
	game.refresh()
	ui.open("market_days")
	case_key(KEY_3)
	case_key(KEY_4)
	assert(m.job==3 and m.supplier==2 and m.requests[3]==2 and m.options(2)=="cloth or fruit")

func run():
	if not render: survey()
	await setup_stage()
	var s = ui.s
	var m = s.council.markets
	await shot("school-stage-market")
	case_key(KEY_P)
	for i in 9:
		case_key(KEY_S)
		assert(m.hint>=0)
		case_key(KEY_1+m.hint)
	assert(m.solved() and m.parcel(m.forecast(m.plan),2)==1 and m.par(3)==9)
	await shot("school-stage-finish")
	var copy = reload_game(s).council.markets
	assert(copy.school_routes==128 and copy.plan==m.plan and copy.solved())
	ui.close()
	while m.plan:
		m.pending = m.plan.front()
		dispatch(s,m.pending)
	assert(m.books==8 and m.best[3]==9 and m.returning_book==2)
	assert("School accepts fruit in place of cloth" in str(s.register.entries[0].notes))
	assert(reload_game(s).council.markets.books==8)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("School stage tests passed")
	quit()
