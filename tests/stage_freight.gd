extends "res://tests/last_road.gd"

func compare():
	var s = opening()
	s.celebrated = true
	var c = s.council
	var p = c.plans
	var g = p.Guide.new()
	var changed := 0
	var shorter := 0
	var total := 0
	for partner in range(-1,3):
		p.partner = partner
		for home in 3:
			g.town = home
			for target in 3:
				if target==home: continue
				g.target = target
				var routes := []
				for hub in range(-1,3):
					p.links = 7
					p.stage_hub = hub
					g.route = g.suggest(s)
					assert(not g.rehearsal(s).missing(target).max())
					routes.append(g.route)
				for a in 2:
					total += 1
					if routes[a+1]!=routes[3]: changed += 1
					if routes[a+1].size()!=routes[3].size(): shorter += 1
	print("Stage choices changed ",changed,"/",total," first schedules and ",shorter," lengths")
	assert(changed>0)

func network(a: int,hub: int):
	var s = opening_trip(a)
	var b := 1-a
	joint(s,a,b)
	s.council.plans.focus = a
	if hub<0:
		# Same two towns, both with one project left.
		var flags = Flags.new()
		flags.calls = Flags.offers(s,[a,b])
		flags.second_bay = Flags.double_call(s,flags.calls)
		assert(s.book_pair(a,b) and s.serve(2) and s.dispatch()>0)
		assert(flags.collect(s) and flags.collect(s))
	else:
		joint(s,a,2)
		joint(s,3-a-hub,hub)
	return finish_opening(reload_game(s),a,a)

func verify(a: int,hub: int):
	var s = network(a,hub)
	var c = s.council
	var p = c.plans
	var g = p.Guide.new()
	g.town = a
	g.target = 1-a
	assert(p.stage_hub==hub)
	for line in 6:
		var source := (1-line if line<2 else -1) if hub<0 else (hub if line==5-hub else -1)
		assert(p.stage_source(line)==source)
		if source<0: continue
		g.route = [line]
		var v = g.rehearsal(s)
		assert(v.plans.stage_source(line)==source)
		var note: String = p.stage_note(c,line)
		dispatch(s,line)
		assert(note in s.register.entries.front().notes)
		s = reload_game(s)
		c = s.council
		p = c.plans
		assert(c.stock==v.stock and p.stage_source(line)==source)
		var model = preload("res://opening_pair.gd").copy(c)
		model.built = [source,source]
		assert(model.plans.stage_load(model,line)[source]==4)
		model.built.resize(9)
		assert(model.plans.stage_load(model,line).max()==0)
	for turn in 85:
		if c.finished(): break
		for town in 3:
			if s.fair.can_build(town,s.funds): assert(s.build_venue(town))
		if s.fair.ready(): s.fair.opened = true
		if c.options():
			c.focus = hub if hub in c.options() else c.options().front()
			if not c.missing(c.goal()).max() and not c.needs_fair(s):
				var job = solve(c.goal(),c.built.count(c.goal())/2) if c.needs_job(c.goal()) else null
				assert(c.invest(s,c.goal(),job))
				continue
		dispatch(s,c.suggestions(s).front())
	assert(c.finished() and reload_game(s).council.finished())

func distance(s,home: int,path: int) -> int:
	var c = s.council
	c.home = home
	var start: int = s.day
	for turn in 95:
		for town in 3:
			if s.fair.can_build(town,s.funds): assert(s.build_venue(town))
		if s.fair.ready(): s.fair.opened = true
		if not c.options(): return s.day-start
		var n: int = c.built.size()
		c.focus = c.options().back() if path&(1<<(n-n/3)) else c.options().front()
		if not c.missing(c.goal()).max() and not c.needs_fair(s):
			var job = solve(c.goal(),c.built.count(c.goal())/2) if c.needs_job(c.goal()) else null
			assert(c.invest(s,c.goal(),job))
		else: dispatch(s,c.suggestions(s).front())
	print("STUCK ",[home,path,c.plans.stage_hub,c.built,c.goal(),c.stock,c.missing(c.goal()),c.charge,c.plans.loaded,s.fair.opened,s.fair.loads,s.fair.guests,c.suggestions(s)])
	assert(false)
	return 95

func survey_construction():
	var outcomes := [0,0,0]
	var span := 0
	for a in 2:
		var towns := [network(a,1-a),network(a,2)]
		for home in 3:
			for path in 64:
				var other := distance(reload_game(towns[0]),home,path)
				var bend := distance(reload_game(towns[1]),home,path)
				outcomes[1+signi(other-bend)] += 1
				if absi(other-bend)>span:
					span = absi(other-bend)
					print("Largest gap ",[a,home,path,other,bend])
	print("Construction neighbour faster / tied / Bend faster ",outcomes)
	assert(outcomes.min()>0)

func run():
	if not render:
		if "--exhaustive" in OS.get_cmdline_user_args(): survey_construction()
		# When just one hand is missing, fruit and iron pickups used to alternate forever.
		assert(distance(network(0,2),1,3)<80)
		compare()
		for a in 2:
			for hub in [-1,1-a,2]: verify(a,hub)
	var s = connected(0)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	case_key(KEY_1,true)
	await shot("supply-choice")
	ui.close()
	joint(s,1,2)
	game.free()
	await process_frame
	s = reload_game(s)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	var g = ui.chapter.board.guide
	g.open(ui,0)
	assert(g.trial(s).plans.stage_source(3)==2)
	case_key(KEY_T)
	case_key(KEY_4)
	assert(g.route==[3] and g.rehearsal(s).stock==[1,1,2])
	await shot("supply-home")
	ui.close()
	for turn in 10:
		if s.level==4: break
		s.improve()
		if s.level==4: break
		var stop: int = s.TOWNS.find(s.lamps_left()[0]) if s.lamps_left() else 0
		assert(s.book_pair(stop,stop) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
	assert(s.level==4)
	s.celebrated = true
	var c = s.council
	assert(c.found(s,0))
	game.build_shop(4)
	c.prioritize(2)
	for work in 2:
		for turn in 12:
			if not c.missing(2).max(): break
			dispatch(s,c.suggestions(s).front())
		if work:
			game.refresh()
			ui.open("council")
			await shot("supply-guild")
			ui.close()
		assert(c.invest(s,2,null if work else solve(2,0)))
		c.prioritize(2)
	assert("+4 hands" in c.report and reload_game(s).council.plans.stage_load(c,3)[2]==4)
	game.refresh()
	ui.open("council")
	await shot("supply-grown")
	ui.close()
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Stage freight tests passed")
	quit()
