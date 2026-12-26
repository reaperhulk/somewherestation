extends "res://tests/yard_timetable.gd"

func survey_pacts():
	var saves := 0
	var changes := 0
	var cases := 0
	var cache := {}
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.tour.cursor = [9,9]
			for town in 3:
				if c.built.slice(0,8).count(town)<2: continue
				var key := [c.built.count(0),c.built.count(1)]
				if not cache.has(key):
					var winter = c.winter.get_script().new()
					winter.prepare(c)
					cache[key] = winter
				var w = cache[key]
				c.winter = w
				w.job = town
				w.tracks = w.initial(c,town)
				w.pact_partner = -1
				var base: int = w.workshop_route(c.built[0]).moves
				var results := []
				for direction in [1,2]:
					cases += 1
					w.pact_partner = (town+direction)%3
					var guide: Dictionary = w.workshop_route(c.built[0])
					results.append(guide.moves)
					assert(guide.moves<=base)
					if guide.moves<base:
						saves += 1
				if results[0]!=results[1]: changes += 1
	print("First delivery saves ",saves," of ",cases," split ",changes)
	assert([saves,cases,changes]==[177,1068,173])

func check_express():
	# The hiring hall normally rotates rows. Its pact can also fix
	# two misplaced wagons even when an express is working the leads.
	var c := preload("res://valley_council.gd").new()
	c.built = [2,1,0,1,1,0,2,1,0]
	c.home = 0
	c.tour.cursor = [9,9]
	c.peddler.partners = [1,2,0]
	var w = c.winter
	assert(w.begin(c,1))
	assert(w.call_workshop(c,w.PACT) and w.job==-1 and w.supplied==[1])
	w.supplied.append(0)
	assert(w.begin(c,2) and w.pact_partner==0)
	c.plans.partner = 1
	c.plans.host = 2
	w.credit = true
	for save in [false,true]:
		var g := Guide.new()
		g.find(c,true,save)
		assert(g.trains==departures(c,save))

func run():
	if not render: check_express()
	if "--exhaustive" in OS.get_cmdline_user_args(): survey_pacts()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	var sites := [1,1,0,1,2,0,1,1,0]
	c.built = sites.slice(0,6)
	c.restore_sites(sites)
	c.stock = [3,3,3]
	game.build_shop(4)
	game.refresh()
	ui.open("trade_circuit")
	case_key(KEY_T)
	await shot("rear-offer")
	assert(ui.page=="circuit_tour" and not c.winter.tracks and not c.winter.goal)
	ui.close()
	c.built = sites
	c.peddler.partners[0] = 2
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	ui.open("winter")
	await shot("rear-delivery")
	ui.close()
	assert(w.begin(c,0) and w.pact_partner==2)
	assert(w.workshop_route(c.built[0]).moves==2)
	var before: Array = w.pack().duplicate(true)
	var result: Array = w.tracks.duplicate()
	var a: int = w.goal.rfind(0)
	var b: int = w.goal.rfind(2)
	result[a] = w.tracks[b]
	result[b] = w.tracks[a]
	assert(result!=w.tracks and w.distances[result]==2)
	assert(departures(c,false)==2)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_3)
	var panel = ui.sheet.get_node("Workshop")
	assert(panel.at==result and panel.selected==w.PACT)
	await shot("rear-swap")
	case_key(KEY_ESCAPE)
	assert(w.pack()==before)
	var board = await timetable()
	assert(board.steps[0]=="Pact" and board.positions[1]==result and board.offers[0].trains==2)
	await shot("rear-plan")
	case_key(KEY_ENTER)
	assert(w.tracks==result and w.workshop_used and not w.call_workshop(c,0))
	var saved = reload_game(s).council.winter
	assert(saved.pack()==w.pack() and saved.pact_partner==2)
	ui.close()
	c.winter = w.get_script().new()
	w = c.winter
	w.restore(c,before)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_H)
	case_key(KEY_ENTER)
	assert(w.tracks==result and w.workshop_used)
	ui.close()
	var day: int = s.day
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	assert(s.day==day+2 and w.supplied==[0])
	assert(w.begin(c,2) and w.pact_partner==-1 and not w.call_workshop(c,w.PACT))
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Pact yard tests passed")
	quit()
