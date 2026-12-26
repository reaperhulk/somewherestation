extends "res://tests/tour_crew.gd"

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
		cargo_survey(true)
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
	# A Cottonwood order goes to Red Bluff instead of the first town.
	# Its through coach can meet either town’s loaders, but not both.
	s.council = c.get_script().new()
	c = s.council
	c.home = 0
	c.built = [2,1,0,1,1,0,1,1,0]
	trade_links(c,1)
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	case_key(KEY_B)
	var mixed = ui.chapter.board.loads
	assert(mixed.pick[0].size()==11)
	await capture("winter-options")
	case_key(KEY_R)
	case_key(KEY_S)
	assert(mixed.wanted==5 and mixed.pick[0].size()==13 and mixed.target==7)
	case_key(KEY_O)
	case_key(KEY_3)
	assert(mixed.wanted==5 and mixed.pins==0)
	await capture("winter-towns")
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
	case_key(KEY_R)
	case_key(KEY_O)
	assert(mixed.wanted==6 and mixed.crews[mixed.target]==2)
	case_key(KEY_X)
	assert(mixed.wanted==0 and mixed.pick[0].size()==11)
	case_key(KEY_R)
	case_key(KEY_S)
	case_key(KEY_ENTER)
	assert(c.tour.plan.size()==13 and not c.tour.freight_stars)
	case_key(KEY_B)
	assert(mixed.booked==5 and not mixed.wanted and not mixed.earned)
	ui.close()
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
	assert(board.target==7 and board.boarding_steps[7]==7)
	var t2 = c.tour
	var crew = c.dispatcher
	var day: int = s.day
	var schedule: Array = board.pick[0].duplicate()
	ui.open("works_ledger")
	case_key(KEY_B)
	var index: int = t2.queues[0].find(t2.queues[1][7])
	case_key(KEY_1+index)
	assert(game.visit_dock.target==7)
	case_key(KEY_ENTER)
	assert(ui.page=="tour_loads" and board.target==7 and board.pick[0]==schedule)
	s.penciled = [day,2]
	case_key(KEY_D)
	assert(ui.page=="tour_loads" and not t2.plan and not crew.banner)
	s.penciled = []
	case_key(KEY_D)
	assert(crew.banner and crew.board_at==7)
	wait_for_train()
	await capture("meet-running")
	case_key(KEY_ESCAPE)
	assert(crew.board_at==-1)
	finish_leg()
	var saved = reload_game(s).council
	assert(saved.tour.plan==schedule.slice(1) and saved.dispatcher.board_at==-1)
	ui.open("council")
	case_key(KEY_B)
	case_key(KEY_8)
	assert(board.target==7 and not board.pick[0])
	await capture("meet-resume")
	case_key(KEY_D)
	var last := false
	for tick in 10000:
		if game.driver and game.driver.spring_view: break
		if crew.banner and crew.next_button.disabled:
			last = true
			assert(crew.next_button.text=="Boarding next")
		game._process(.05)
	assert(last and not crew.banner and crew.board_at==-1)
	assert(game.driver and game.driver.spring_view and game.driver.spring_view.loader>=0)
	assert(t2.runs==schedule.slice(0,8) and t2.plan==schedule.slice(8) and s.day==day+8)
	var distance: float = game.driver.metres
	for frame in 12: game._process(.04)
	assert(game.driver.metres==distance)
	await capture("meet-boarded")
	case_key(KEY_P)
	finish_leg()
	assert(reload_game(s).council.tour.plan==schedule.slice(8))
	while not c.finished(): dispatch(s,t2.plan.front())
	assert(t2.record==schedule)
	assert(t2.freight_stars and reload_game(s).council.tour.freight_stars==t2.freight_stars)
	var earned: int = t2.freight_stars
	t2.freight_stars = 0
	t2.recover_relays(0,1<<17)
	assert(t2.freight_stars==earned)
	ui.open("works_ledger")
	case_key(KEY_B)
	var display = game.visit_dock
	assert(display.ranks==[0,1,0,0,1,1,2,3,2])
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	for i in 9:
		click.position = game.camera.unproject_position(display.to_global(display.center(i)))
		game._unhandled_input(click)
		assert(display.selected==i)
	var stars := 0
	for i in 9:
		case_key(KEY_1+i)
		if display.story.text.begins_with("★"):
			stars += 1
			await capture("case-star"+str(i))
	assert(stars==3)
	await capture("case-last")
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_ledger" and not game.visit_dock)
	case_key(KEY_B)
	case_key(KEY_9)
	case_key(KEY_ENTER)
	assert(ui.page=="order_offer" and ui.chapter.board.order_town==0)
	ui.close()
	var w = c.winter
	assert(w.begin(c,0))
	assert(w.loading_stops==4 and w.star_ready())
	w.engine_used = true
	w.workshop_used = true
	game.refresh()
	ui.open("winter")
	case_key(KEY_A)
	var table = ui.sheet.get_node("YardTimetable")
	while not table.labels: await process_frame
	assert(table.positions.back()==w.goal and "★ Crew" in table.steps)
	assert(table.offers[0].trains==4)
	case_key(KEY_ESCAPE)
	assert(w.star_ready())
	case_key(KEY_W)
	assert(ui.page=="switch_engine")
	var yard = ui.sheet.get_node("SwitchEngine")
	var chosen := -1
	for i in 9:
		if not yard.cards[i][2].disabled:
			assert(yard.cards[i][0]==2)
			if chosen<0: chosen = i
	assert(chosen>=0)
	case_key(KEY_1+w.ids[chosen])
	assert(w.distances[yard.at]==w.distances[w.tracks]-1)
	await capture("crew-pull")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	var today: int = s.day
	case_key(KEY_ENTER)
	assert(w.star_used and not w.star_ready() and s.day==today)
	var resumed = reload_game(s).council
	assert(resumed.winter.star_used and not resumed.winter.courtesy(resumed,2))
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.35).timeout
	print("Tour routes tests passed")
	quit()

func cargo_survey(mixed := false):
	var tradeoffs := 0
	var inspected := 0
	var varied := 0
	var detours := 0
	var pairs := 0
	var planner = preload("res://tour_loads.gd").new()
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			if mixed: trade_links(c,1 if c.built[0]!=c.built[1] else 2)
			else: trade_links(c)
			var t = c.tour
			for charter in [false,true]:
				t.select_schedule(charter)
				var solver = planner.solver
				planner.prepare(t)
				var shortest: Array = solver.best(0,false)
				assert(shortest[0].size()==t.remaining([0,0]))
				var most: Array = solver.best(0,true)
				if most[0].size()>shortest[0].size():
					if tradeoffs==0: print("Crew example ",c.home,c.built,charter,shortest,most)
					tradeoffs += 1
				var reach := {}
				for mask in solver.paths:
					var stars := 0
					var loaders := 0
					var pos := [0,0]
					var found := 0
					for line in solver.paths[mask]:
						assert(line in t.options(pos))
						stars |= t.star_at(pos,line)
						if t.meeting(pos) and line==t.next(pos,0):
							found |= 1<<pos[1]
							var call: Array = t.queues[1][pos[1]]
							var origin: int = call[1]
							var rank: int = call[2]
							loaders |= 1<<(c.orders.sent[origin][rank] if c.orders.returns[origin]&(1<<rank) else origin)
						pos = t.advance(pos,line)
					assert(t.loading_stops(stars)==loaders)
					assert(planner.coverage[mask]==loaders)
					reach[loaders] = mini(reach.get(loaders,100),solver.paths[mask].size())
					assert(found==mask and pos==[9,9])
					assert(solver.count(found)<=solver.count(most[1]))
					inspected += 1
				if reach.size()>1: varied += 1
				for wanted in range(1,8):
					var best := 100
					for stops in reach:
						if (stops&wanted)==wanted: best = mini(best,reach[stops])
					var offer: Array = planner.route(0,wanted,false)
					assert(offer.is_empty()==(best==100))
					if not offer: continue
					assert(offer[0].size()==best and planner.coverage[offer[1]]&wanted==wanted)
					if best>shortest[0].size():
						detours += 1
					if solver.count(wanted)>1: pairs += 1
	print("Winter detours ",detours," multi-town routes ",pairs)
	print("Schedules with a choice of winter loading stops ",varied)
	assert(varied>0 and detours>0)
	if mixed: assert(pairs>0)
	print("Freight plans ",inspected," schedules trading speed for more meetings ",tradeoffs)
	assert(tradeoffs>0)

func trade_links(c,divert := -1):
	var first: int = c.built[0]
	c.first.seals = 7^(1<<first)
	var t = c.tour
	for i in 8:
		var town: int = c.built[i]
		var other: int = first if town!=first else (first+1+i%2)%3
		if i==divert: other = 3-town-first
		elif divert<0 and i%3==0: c.orders.returns[town] |= 1<<t.linked[town]
		c.orders.sent[town].append(other)
		t.linked[town] += 1
	c.yard.host = first
	t.prepare(c)
