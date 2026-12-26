extends "res://tests/town_plans.gd"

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
	c.winter.supplied = [2,0,1]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	var m = c.mail
	var w = c.water
	game.build_shop(4)
	game.refresh()
	var costs: Array = w.mail_costs(c)
	print("Meter choices ",costs)
	ui.open("water_trains")
	await capture("meter-choices")
	case_key(KEY_A)
	assert(ui.page=="meter_forecast" and not w.served and m.job<0)
	await capture("meter-forecast")
	case_key(KEY_ESCAPE)
	assert(ui.page=="water_trains" and w.job<0)
	press("A    Compare")
	case_key(KEY_2)
	assert(w.job==1 and ui.page=="water_trains")
	ui.close()
	for town in [1,0,2]:
		if w.job<0: w.prepare(c,town)
		while w.job>=0:
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	for office in 3: assert(costs[1][office]==m.forecast(c,office))
	var legacy = m.get_script().new()
	legacy.prepare(c,1,true)
	var resumed = m.get_script().new()
	resumed.restore(c,legacy.pack())
	assert(resumed.clerk<0 and resumed.target==legacy.target)
	var old: Array = resumed.trace([1,5])
	assert(old and not old.back()&(4<<2))
	legacy.delivered = [1]
	legacy.best[1] = legacy.target
	legacy.job = -1
	resumed.restore(c,legacy.pack())
	resumed.prepare(c,1)
	assert(resumed.gold[1] and resumed.clerk<0 and resumed.target==legacy.target)
	ui.open("autumn_mail")
	press("Cottonwood")
	assert(m.clerk==1 and m.routes[3].size()==1)
	case_key(KEY_P)
	case_key(KEY_1)
	var where: int = m.routes[1].find([2,5])
	assert(where>=0)
	case_key(KEY_1+where)
	assert(m.plan==[1,5] and m.trace(m.plan).back()&(4<<2))
	await capture("clerk-plan")
	var saved = reload_game(s).council.mail
	assert(saved.plan==m.plan and saved.clerk==1 and saved.target==m.target)
	ui.close()
	for line in [1,5]:
		m.pending = line
		dispatch(s,line)
	assert(m.state&(4<<2) and "clerk stamped" in str(s.register.entries[0].notes))
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	assert(reload_game(s).council.mail.networks[1]&m.CLERK)
	m.prepare(c,1)
	assert(m.clerk==1)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Traveling clerk tests passed")
	quit()
