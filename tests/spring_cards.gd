extends "res://tests/midnight_wire.gd"

func survey():
	var extra := []
	var savings := []
	var missed := 0
	var individual := 0
	for home in 3:
		for pattern in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((pattern>>i)&1))%3)
				if i%2: c.built.append(home)
			c.clocks.jewels = 7
			c.winter.supplied = [home,(home+1)%3,(home+2)%3]
			c.water.served = [home,(home+1)%3,(home+2)%3]
			var o = c.outings
			for host in 3:
				var options: Array = o.coach_options(c)
				o.prepare(c,host,options[(host+pattern)%options.size()])
				var cards = o.cards
				var n: int = cards.solve(c,o,o.at,7)[0]
				if n<0:
					missed += 1
					for i in 3:
						if cards.solve(c,o,o.at,1<<i)[0]<0: individual += 1
					continue
				extra.append(n-o.target)
				o.cards.wanted = 7
				while o.host>=0:
					var answer: Array = cards.solve(c,o,o.at,cards.wanted)
					assert(answer[0]==n-o.history.size())
					o.arrive(c,answer[1],[])
				assert(cards.mailed[host]==7)
				var m = c.mail
				m.prepare(c,host,true)
				var base: int = m.target
				m.prepare(c,host)
				savings.append(base-m.target)
	print("Spring cards ",extra.size()," sets. Extra trips ",extra.min()," to ",extra.max()," detours ",extra.size()-extra.count(0)," split ",missed," impossible singles ",individual," mail savings ",savings.min()," to ",savings.max()," improved ",savings.size()-savings.count(0))
	assert(not individual and extra.min()>=0 and savings.min()>=0)

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	if not render and "--quick" not in OS.get_cmdline_user_args(): survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s,true,true)
	game.build_shop(4)
	game.refresh()
	var c = s.council
	var o = c.outings
	var cards = o.cards
	var m = c.mail
	var before := []
	var after := []
	for town in 3:
		m.prepare(c,town)
		before.append(m.target)
		m.job = -1
		var base: int = o.fee(town)
		o.begin(c,town,o.Pass.ID)
		game.refresh()
		ui.open("excursions")
		case_key(KEY_P)
		case_key(KEY_M)
		assert(ui.page=="spring_cards" and not cards.wanted)
		case_key(KEY_2)
		assert(cards.wanted==2)
		case_key(KEY_4)
		assert(cards.wanted==7)
		if town==0:
			await shot("cards-requests")
			# The packers in row A need the Valley Limited. Sending both
			# legs locally must invalidate the request until we undo.
			case_key(KEY_ESCAPE)
			for i in 2:
				var at: Array = o.plan.trace(c,o.plan.steps).back()
				case_key(KEY_1+o.stops[at[0]])
			var path: Array = o.plan.trace(c,o.plan.steps)
			assert(path.back()[0]==2 and cards.solve(c,o,path.back(),7)[0]<0)
			case_key(KEY_X)
			case_key(KEY_M)
			assert(cards.wanted==7 and not o.plan.steps)
		assert(reload_game(s).council.outings.cards.wanted==7)
		case_key(KEY_ENTER)
		var n: int = cards.solve(c,o,o.at,7)[0]
		assert(n>=o.target)
		for i in n:
			case_key(KEY_H)
			assert(o.plan.hint>=0)
			case_key(KEY_1+o.plan.hint)
			if not town and i==3: await shot("cards-planning")
		assert(o.plan.trace(c,o.plan.steps).back()==o.END and not cards.mailed[town])
		case_key(KEY_M)
		if not town: await shot("cards-packed")
		case_key(KEY_ESCAPE)
		ui.close()
		while o.host>=0:
			dispatch(s,o.plan.steps.front())
			var copy = reload_game(s).council.outings
			assert(copy.cards.mailed==cards.mailed and copy.cards.wanted==cards.wanted)
		assert(cards.mailed[town]==7 and not cards.wanted and o.fee(town)==base+3)
		m.prepare(c,town)
		after.append(m.target)
		m.job = -1
	game.refresh()
	print("Autumn targets ",before," with spring stamps ",after)
	ui.open("excursions")
	await shot("cards-earned")
	ui.open("autumn_mail")
	await shot("cards-office")
	press("R    Compare")
	var roster = m.riders.roster
	for i in 3:
		assert(roster.rows[i][i][0]==after[i])
	case_key(KEY_1)
	assert(m.job==0 and m.networks[0]>>4==7 and m.riders.first>=0)
	await shot("cards-letter")
	var lead: int = m.riders.first
	m.pending = lead
	dispatch(s,lead)
	assert(m.state&224==224)
	var resumed = reload_game(s).council.mail
	assert(resumed.state==m.state and resumed.riders.first==lead and resumed.networks==m.networks)
	ui.open("autumn_mail")
	await shot("cards-stamped")
	ui.close()
	while m.job>=0:
		m.pending = m.riders.search(m,lead,m.state,m.riders.phase)[1]
		assert(m.pending>=0)
		dispatch(s,m.pending)
	assert(m.riders.earned&1 and reload_game(s).council.mail.pack()==m.pack())
	# A letter opened before a card was earned keeps the old target,
	# including on replay and after a save.
	m.networks[1] = m.network(c)
	m.prepare(c,1,true)
	var old: int = m.target
	var restored = reload_game(s).council.mail
	assert(restored.job==1 and not restored.networks[1]>>4 and restored.target==old)
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	m.prepare(c,1)
	assert(m.target==old and not m.networks[1]>>4)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Spring card tests passed")
	quit()
