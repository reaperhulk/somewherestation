extends "res://tests/yard_timetable.gd"

func survey():
	var n := 0
	var full := 0
	var saves := 0
	var tested := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var t = c.tour
			var r = t.reunions
			if not r.balanced(c): continue
			n += 1
			t.prepare(c)
			for charter in [false,true]:
				t.select_schedule(charter)
				r.paths = r.routes(t,[0,0],{})
				r.pins = 0
				r.invite(c)
				var best: Array = r.best(r.pins,false)
				var cost := [r.missing_crews(c,best[1]).size(),best[0].size()]
				for bits in r.paths:
					assert(cost<=[r.missing_crews(c,bits).size(),r.paths[bits].size()])
				r.earned |= best[1]
				if not charter and not r.missing_crews(c): full += 1
			if r.missing_crews(c): continue
			t.cursor = [9,9]
			var w = c.winter
			assert(w.begin(c,n%3) and not w.reunion and w.relay)
			var ids := range(9)
			for i in 3: ids = w.crew_order(0,w.RELAY+2,ids)
			assert(ids==range(9))
			var plan: Dictionary = w.workshop_route(c.built[0])
			if path in [7,56]:
				var guide := Guide.new()
				guide.find(c,true)
				assert(guide.trains==departures(c,false))
			w.relay = []
			if plan.moves<w.workshop_route(c.built[0]).moves: saves += 1
			tested += 1
	print("Balanced ",n," tour alone ",full," with charter ",tested," shorter ",saves)
	assert(n==60 and full==60 and tested==60 and saves==22)

func run():
	if not render: survey()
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
	c.built = [1,2,0,1,2,0,1,2,0]
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	var w = c.winter
	ui.open("council")
	case_key(KEY_R)
	case_key(KEY_J)
	var r = t.reunions
	assert(not w.relay and not r.earned)
	await shot("winter-relay-plan")
	case_key(KEY_ENTER)
	ui.close()
	while not c.finished(): dispatch(s,t.plan.front())
	print("Earned ",r.earned," missing ",r.missing_crews(c))
	assert(w.relay==[0,1,2] and w.begin(c,1))
	assert(reload_game(s).council.winter.relay==w.relay)
	var day: int = s.day
	w.tracks = [1,1,1,2,2,2,0,0,0]
	ui.open("winter")
	case_key(KEY_R)
	var panel = ui.sheet.get_node("Workshop")
	case_key(KEY_N)
	assert(panel.tags[1]==[6,1,2,0,4,5,3,7,8])
	case_key(KEY_K)
	assert(panel.tags[1]==[6,7,2,0,1,5,3,4,8])
	case_key(KEY_J)
	assert(panel.at==w.goal and panel.tags[1]==[6,7,8,0,1,2,3,4,5])
	await shot("winter-relay-crew")
	case_key(KEY_ESCAPE)
	var board = await timetable()
	assert(board.steps==["Relay ×9"] and board.offers[0].trains==0)
	await shot("winter-relay-route")
	case_key(KEY_ENTER)
	assert(s.day==day and w.job<0 and w.supplied==[1])
	ui.close()
	assert(w.begin(c,2))
	w.tracks = [0,1,1,2,2,2,0,1,0]
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_J)
	case_key(KEY_ENTER)
	assert(w.workshop_used and not w.call_workshop(c,w.RELAY+2))
	var restored = reload_game(s).council.winter
	assert(restored.ids==w.ids and restored.pack()==w.pack())
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Winter relay tests passed")
	quit()
