extends "res://tests/town_plans.gd"

func survey():
	var planner = preload("res://tour_routes.gd").new()
	var premium := 0
	var count := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.yard.host = c.built[0]
			c.shift.school.restore(c,7)
			var t = c.tour
			t.prepare(c)
			for kind in 2:
				t.select_schedule(bool(kind))
				var paths: Dictionary = planner.routes(t,t.cursor,{})
				var fastest: int = t.remaining(t.cursor)
				assert(planner.best_for(paths,0)[0].size()==fastest)
				for mask in paths:
					var pos: Array = t.cursor
					var actual := 0
					for line in paths[mask]:
						assert(line in t.options(pos))
						actual |= t.connection(pos,line)
						pos = t.advance(pos,line)
					assert(actual==mask and pos==[9,9])
					count += 1
				var most: Array = planner.best_for(paths,0,true)
				if most[0].size()>fastest:
					if premium<3: print("Example ",c.built," ",kind," ",paths.keys()," ",most)
					premium += 1
	print("Verified ",count," finishes, ",premium," schedules with a mail tradeoff")
	assert(premium>0)

func run():
	if not render:
		survey()
		cargo_survey()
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
	c.built = [1,2,0,2,1,0,1,2,0]
	c.yard.host = 1
	c.shift.school.restore(c,7)
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	ui.open("council")
	case_key(KEY_F)
	assert(ui.page=="tour_routes")
	var p = ui.chapter.board.dispatch_map
	while p.choices.size()==1:
		case_key(KEY_ESCAPE)
		case_key(KEY_1)
		case_key(KEY_F)
	var prefix: Array = t.plan.duplicate()
	await capture("tour-choices")
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
	case_key(KEY_1)
	assert(p.wanted==1)
	case_key(KEY_H)
	print("Pinned ",p.wanted," ",p.selected)
	await capture("tour-mail")
	case_key(KEY_X)
	assert(not p.wanted)
	case_key(KEY_ESCAPE)
	assert(ui.page=="council" and t.plan==prefix)
	case_key(KEY_X)
	case_key(KEY_1)
	var first: int = t.plan.front()
	case_key(KEY_F)
	case_key(KEY_H)
	var pick: int = 0 if p.selected[0] else 1
	var mask: int = p.selected[pick][1]
	case_key(KEY_A+pick)
	assert(ui.page=="council" and t.plan.front()==first and not t.post)
	assert(t.replay(t.plan)==[9,9] and reload_game(s).council.tour.plan==t.plan)
	ui.close()
	while not c.finished(): dispatch(s,t.plan.front())
	assert(t.post==mask)
	s.council = c.get_script().new()
	c = s.council
	c.home = 0
	c.built = [2,2,0,1,1,0,1,1,0]
	trade_links(c)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	case_key(KEY_B)
	var board = ui.chapter.board.loads
	assert(board.pick[0].size()==9 and board.pick[1]==5)
	await capture("meet-fast")
	case_key(KEY_H)
	assert(board.pick[0].size()==11 and board.pick[1]==133)
	case_key(KEY_8)
	case_key(KEY_H)
	assert(board.pins==128 and board.pick[0].size()==11)
	await capture("meet-pinned")
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
	case_key(KEY_ENTER)
	assert(c.tour.replay(c.tour.plan)==[9,9])
	ui.close()
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.35).timeout
	print("Tour routes tests passed")
	quit()

func cargo_survey():
	var tradeoffs := 0
	var inspected := 0
	var planner = preload("res://tour_loads.gd").new()
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			trade_links(c)
			var t = c.tour
			for charter in [false,true]:
				t.select_schedule(charter)
				var solver = planner.solver
				solver.paths = solver.routes(t,[0,0],{},true)
				var shortest: Array = solver.best(0,false)
				assert(shortest[0].size()==t.remaining([0,0]))
				var most: Array = solver.best(0,true)
				if most[0].size()>shortest[0].size():
					if tradeoffs==0: print("Crew example ",c.home,c.built,charter,shortest,most)
					tradeoffs += 1
				for mask in solver.paths:
					var pos := [0,0]
					var found := 0
					for line in solver.paths[mask]:
						assert(line in t.options(pos))
						if t.meeting(pos) and line==t.next(pos,0): found |= 1<<pos[1]
						pos = t.advance(pos,line)
					assert(found==mask and pos==[9,9])
					assert(solver.count(found)<=solver.count(most[1]))
					inspected += 1
	print("Freight plans ",inspected," schedules trading speed for more meetings ",tradeoffs)
	assert(tradeoffs>0)

func trade_links(c):
	var first: int = c.built[0]
	c.first.seals = 7^(1<<first)
	var t = c.tour
	for i in 8:
		var town: int = c.built[i]
		var other: int = first if town!=first else (first+1+i%2)%3
		if i%3==0: c.orders.returns[town] |= 1<<t.linked[town]
		c.orders.sent[town].append(other)
		t.linked[town] += 1
	c.yard.host = first
	t.prepare(c)
