extends "res://tests/school_stage.gd"

func check_pairs():
	var cases := 0
	var impossible := 0
	var longest := 0
	var alternatives := 0
	var extra := 0
	for home in 3:
		for split in 7:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+int(i>=split))%3)
				if i%2: c.built.append(home)
			var m = c.markets
			m.prepare(c)
			m.school_routes = 511
			for warehouse in 3:
				m.supplier = warehouse
				for day in 6:
					m.begin(day)
					var paths: Dictionary = m.pals.paths(m,day,warehouse,m.opening)
					impossible += 2-paths.size()
					if paths.size()<2:
						for other in 3:
							if other==m.requests[day] or paths.has(other): continue
							var suggestion: String = m.pals.alternative(m,other)
							assert(not suggestion.begins_with("Restart"))
							if suggestion.begins_with("Try"): alternatives += 1
					for source in paths:
						var path: Array = paths[source]
						var at: Array = m.forecast(path)
						assert(m.pals.partner(m,day,at,path.back())==source)
						assert(m.pals.partner(m,day,at,5-m.requests[day])<0)
						assert(m.pals.partner(m,day,[7],path.back())<0)
						longest = maxi(longest,path.size())
						if path.size()>m.par(day): extra += 1
						cases += 1
	print("Pen pals ",cases," impossible ",impossible," alternatives ",alternatives," longest ",longest," beyond gold ",extra)
	assert(longest<=18 and extra>0 and cases+impossible==756)

func run():
	if not render: check_pairs()
	await setup_stage()
	var s = ui.s
	var m = s.council.markets
	var pals = m.pals
	assert(not pals.earned)
	pals.restore(m,511)
	assert(not pals.earned)
	case_key(KEY_P)
	await shot("pen-market")
	case_key(KEY_R)
	assert(ui.page=="school_pairs" and pals.offers.size()==1)
	await shot("pen-pals")
	case_key(KEY_ESCAPE)
	assert(m.hint<0 and m.plan==[])
	for i in 18:
		case_key(KEY_R)
		assert(pals.offers.size()==1)
		case_key(KEY_1)
		assert(ui.page=="market_days" and m.hint>=0)
		case_key(KEY_1+m.hint)
		if m.solved(): break
	assert(m.solved() and m.plan.back()==5 and pals.partner(m,m.job,m.forecast(m.plan),5)==1)
	await shot("pen-plan")
	case_key(KEY_R)
	assert(not pals.offers)
	await shot("pen-ready")
	case_key(KEY_R)
	assert(reload_game(s).council.markets.plan==m.plan)
	ui.close()
	while m.plan:
		m.pending = m.plan.front()
		dispatch(s,m.pending)
	assert(m.books==8 and pals.earned==128 and "Pen pals" in str(s.register.entries[0].notes))
	var receipt := {}
	var fare: int = s.pair_quote(2,1,receipt)
	assert(receipt["Pen pals"]==2 and not pals.fee(1,2))
	var saved = reload_game(s)
	assert(saved.council.markets.pals.earned==128)
	pals.earned = 0
	assert(s.pair_quote(2,1)==fare-2)
	pals.restore(m,511)
	assert(pals.earned==128)
	ui.open("market_days")
	await shot("pen-list")
	case_key(KEY_4)
	case_key(KEY_R)
	await shot("pen-letter")
	assert(pals.LETTERS[2][1] in str(s.register.entries[0].notes))
	# Exercise the busiest panel and a full, unfinished sheet.
	m.school_routes |= 64
	pals.earned |= 64
	ui.open("school_pairs")
	await shot("pen-both")
	assert(pals.offers.size()==2)
	m.editing = true
	for i in m.LIMIT: m.plan.append(i%3)
	ui.open("school_pairs")
	assert(not pals.offers)
	await shot("pen-full")
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Pen pal tests passed")
	quit()
