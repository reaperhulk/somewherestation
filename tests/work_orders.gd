extends "res://tests/tour_crew.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	ui.chapter.enabled = true
	s.celebrated = true
	if not render:
		s.fair.opened = true
		survey(s)
		s.fair.opened = false
	var c = s.council
	assert(c.found(s,1))
	game.refresh()
	ui.chapter.orders.pressed.emit()
	assert(ui.page=="work_orders")
	await capture("compare-works")
	press("Red Bluff")
	assert(ui.page=="council" and c.goal()==0 and not c.built)
	await capture("work-investment")
	ui.close()
	c.focus = -1
	c.built = [0,2,1]
	game.build_shop(4)
	game.refresh()
	for town in 3:
		await ride(town,false)
		await ride(town,true)
	assert(c.orders.sent==[[1],[2],[0]])
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.council.orders.sent==c.orders.sent)
	var bad = preload("res://work_orders.gd").new()
	bad.restore(c,[[0],[0,0],["2"]])
	assert(bad.sent==[[],[],[]])
	c.built.append_array([0,2,1])
	game.refresh()
	ui.chapter.orders.pressed.emit()
	await capture("trading-links")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	ui.close()
	c.built.append_array([0,2])
	s.fair.opened = true
	c.stock = c.price(1)
	assert(c.invest(s,1,solve(1,1)))
	game.refresh()
	ui.chapter.council_button.pressed.emit()
	await capture("partner-tour")
	var t = c.tour
	assert(t.linked==[1,1,1] and t.queues[0][0][0]==3 and t.queues[0][1][0]==4 and t.queues[0][2][0]==5)
	var board = ui.sheet.get_node("TourBoard")
	assert("Cottonwood" in board._get_tooltip(Vector2(125,15)))
	board.edit(0)
	var booked: Array = t.queues.duplicate(true)
	ui.close()
	dispatch(s,0)
	assert(c.orders.settle(s,0,2,1)!="")
	assert(s.save_game(slot,1)==OK)
	assert(copy.try_restore(slot)==1 and copy.council.tour.queues==booked and copy.council.tour.plan==[3])
	assert(copy.council.orders.sent[0]==[1,2])
	var old = preload("res://closing_tour.gd").new()
	old.restore(c,[[],[],[0]])
	assert(old.queues[0][0][0]==0 and old.plan==[0])
	ui.chapter.orders.pressed.emit()
	await capture("orders-book")
	ui.close()
	var receipt := {}
	s.pair_quote(0,1,receipt)
	assert(receipt["Work orders"]==2)
	for town in 3:
		c.home = (town+2)%3
		c.built = [town]
		c.orders = c.orders.get_script().new()
		c.first = c.first.get_script().new()
		c.first.restore(c,[(town+1)%3,0,-1,7^(1<<town)])
		game.build_shop(4)
		game.refresh()
		await ride(town,false,1,true)
		await ride(town,true,1,true)
		if town==0: await paired_orders(s)
		c.built.append(town)
		game.build_shop(4)
		game.refresh()
		await ride(town,true,2,true)
		assert(c.orders.returns[town]==3)
		assert(s.save_game(slot,1)==OK)
		copy = Service.new()
		assert(copy.try_restore(slot)==1)
		var restored = copy.council
		assert(restored.orders.returns==c.orders.returns)
		var preview = c.Pair.copy(c)
		for line in range(3,6):
			assert(restored.orders.bonus(restored,line)==c.orders.bonus(c,line))
			assert(preview.orders.bonus(preview,line)==c.orders.bonus(c,line))
		var reverse := (town+1)%3
		assert(c.orders.crew_link(c,reverse,town))
		assert(not c.orders.crew_link(c,reverse,c.home))
		var legacy = c.orders.get_script().new()
		legacy.restore(c,c.orders.sent)
		for partner in [reverse,c.home]:
			var link: int = c.orders.corridor(c,town,partner)
			var regular: Array = legacy.bonus(c,link)
			assert(regular[partner]==1 and not regular[town])
			var ordinary = c.Pair.copy(c)
			ordinary.orders = legacy
			var expected: Array = ordinary.yield_for(link)
			expected[partner] -= 1
			expected[town] += 1
			assert(c.yield_for(link)==expected)
		legacy.restore_returns(c,["bad",-1,64])
		assert(legacy.returns==[0,0,0])
		c.first.seals = 0
		legacy.restore_returns(c,[63,63,63])
		assert(legacy.returns==[0,0,0])
	await timetable(s)
	DirAccess.remove_absolute(slot)

	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.35).timeout
	print("Work orders tests passed")
	quit()

func paired_orders(s):
	var c = s.council
	var notes: Dictionary = c.orders.Pairs.notes(c)
	assert(notes[0].source==2 and notes[0].recipient==1 and not notes[0].ready)
	var restored = reload_game(s).council
	assert(c.orders.Pairs.notes(restored)==notes)
	ui.open("work_orders")
	await capture("pair-next-site")
	case_key(KEY_F)
	assert(ui.page=="works_plan" and ui.sheet.has_node("PairForecast"))
	var initial: String = ui.sheet.get_node("PairForecast").text
	assert("Hiring hall" in initial and "Charter 11" in initial)
	await capture("pair-draft")
	case_key(KEY_2)
	assert(ui.chapter.board.planner.draft[1]==1)
	case_key(KEY_Z)
	assert(ui.sheet.get_node("PairForecast").text==initial and not c.sites)
	ui.close()
	# Play out the follow-up on the reloaded branch. The other branch
	# still needs the original cargo, crew and engine charge.
	s.council = restored
	restored.built = [0,0,2]
	game.build_shop(4)
	game.refresh()
	ui.open("work_orders")
	assert(ui.sheet.has_node("PairedOrder"))
	case_key(KEY_F)
	assert(ui.page=="order_offer" and ui.chapter.board.order_town==2)
	await capture("pair-next-order")
	ui.open("works_ledger")
	case_key(KEY_B)
	case_key(KEY_1)
	assert(game.visit_dock.pair.ready and game.visit_dock.pair.recipient==1)
	assert(game.visit_dock.lit==12)
	case_key(KEY_2)
	assert(game.visit_dock.lit==-1)
	case_key(KEY_1)
	if render and "--profile-pickups" in OS.get_cmdline_user_args():
		var prior: int = game.quality
		for tier in 3:
			game.quality = tier
			game.configure()
			case_key(KEY_2)
			assert(game.visit_dock.lit==-1)
			var plain := await freight_counters()
			case_key(KEY_1)
			assert(game.visit_dock.lit==12)
			var painted := await freight_counters()
			print("Case tier ",tier," ",plain," -> ",painted)
			assert(plain[0]>0 and plain==painted)
		game.quality = prior
		game.configure()
	await capture("pair-next-case")
	case_key(KEY_ENTER)
	assert(ui.page=="order_offer" and not game.driver)
	await ride(2,true,2,false,true)
	notes = c.orders.Pairs.notes(restored)
	assert(notes[0].met.begins_with("Cottonwood crew"))
	assert(c.orders.Pairs.notes(reload_game(s).council)==notes)
	s.council = c

func ride(town: int,good: bool,offset := 1,guest := false,from_case := false):
	var s = ui.s
	var c = s.council
	var other := (town+offset)%3
	var loading := other if guest else town
	var rank: int = c.orders.sent[town].size()
	var line: int = c.orders.corridor(c,town,other)
	var gain: Array = c.yield_for(town)
	var before: Array = c.stock.duplicate()
	if not from_case:
		ui.chapter.orders.pressed.emit()
		assert(ui.page=="work_orders")
		press(c.WORKS[town][rank])
	if town==0 and good and not rank:
		await capture("guest-loader" if guest else "order-choice")
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	if guest and good and not rank:
		var issued: Array = c.orders.sent.duplicate(true)
		var day: int = s.day
		case_key(KEY_W)
		var view = ui.chapter.board.order_crews
		assert(ui.page=="order_crews" and view.rows.size()==4)
		assert(view.possible==1)
		assert(view.rows.all(func(r): return r[3].begins_with("Then ")))
		case_key(view.Loads.TOWN_KEYS[other])
		assert(not view.wanted)
		if town==0:
			var paired = c.orders.preview(c,0,1,true,2,1)
			paired.select_schedule(true)
			var planner = preload("res://tour_loads.gd").new()
			planner.prepare(paired)
			var pair: Array = planner.route(0,2,false)
			assert(view.rows[1][3].ends_with("Charter "+str(pair[0].size())))
			assert(paired.replay(pair[0])==[9,9])
		if town==0: await capture("order-winter")
		var row: int = 1 if other<((town+2)%3) else 3
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		case_key(KEY_ESCAPE)
		assert(ui.page=="order_offer" and c.orders.sent==issued and s.day==day)
		press("W    Compare")
		case_key(KEY_1+row)
	else: press(("Invite " if guest else "Send to ")+c.NAMES[other])
	assert(game.driver)
	var cab = game.driver
	var shown := false
	var dt: float = 1./[12.,30.,60.][town]
	for tick in 4500:
		if not game.driver: break
		if cab.junction:
			game._process(.06)
			continue
		var job = cab.order
		assert(job and job.town==loading and job.rank==rank)
		if good and not job.complete():
			if not shown and job.position_at>job.marks[0]-2.:
				if guest: await capture("return-load-%d-%d"%[town,other])
				else: await capture(["steam-test","orchard-pickup","band-signals"][town])
				shown = true
			match loading:
				0:
					if cab.lever!=job.required(job.hit) and (job.required(job.hit)==0 or job.marks[job.hit]-job.position_at<1.4): case_key(KEY_RIGHT if not cab.lever else KEY_UP)
				1:
					if job.position_at>=job.marks[0]-.35 and cab.lever!=2: case_key(KEY_SPACE)
				2:
					if job.position_at>=job.marks[job.hit]-.65: case_key(KEY_X)
		if good and job.complete() and cab.speed==0. and cab.target-cab.metres>3.: case_key(KEY_UP)
		if cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.19: case_key(KEY_SPACE)
		game._process(dt)
	for tick in 900:
		if not game.moving: break
		game._process(.08)
	assert(not game.moving and not game.driver)
	assert(c.orders.sent[town].size()==rank+int(good))
	var site = game.landmarks[town]
	var next := rank+int(good)
	assert(site.pickup==(next if next<site.level else -1))
	assert(c.orders.bonus(c,line)[town if guest else other]==int(good))
	for i in 3: assert(c.stock[i]==before[i]+gain[i]+(2 if i==other and good else 0))
	if good: assert(not c.orders.settle(s,town,other,rank))

# Hold route, qualification and first payment fixed. Only swap loading crews.
func survey(s):
	var jobs := {}
	var shorter := [0,0,0]
	var longer := [0,0,0]
	var local_wins := [0,0]
	var guest_wins := [0,0]
	for home in 3:
		for path in 64:
			var owner := (home+1+(path&1))%3
			for offset in [1,2]:
				var partner: int = (owner+offset)%3
				var trips := [0,0]
				var schedules := [[],[]]
				for guest in 2:
					var c = s.council.get_script().new()
					c.home = home
					for i in 9:
						var town := home if i%3==2 else (home+1+((path>>(i-i/3))&1))%3
						c.prioritize(town)
						if i==1:
							c.first.restore(c,[partner,0,-1,1<<partner])
							c.arrive(s,c.LINES[owner],[])
							c.orders.sent[owner].append(partner)
							c.orders.returns[owner] = guest
							c.stock[partner] += 2
						while c.missing(town).max():
							var line: int = c.suggestions(s).front()
							c.arrive(s,c.LINES[line],[])
							trips[guest] += 1
							assert(trips[guest]<90)
						var key := [town,c.built.count(town)/2]
						if not jobs.has(key): jobs[key] = solve(town,key[1])
						assert(c.invest(s,town,jobs[key]))
					var t = c.tour
					t.prepare(c)
					assert(t.meetings.size()==1)
					for kind in 2:
						t.select_schedule(bool(kind))
						schedules[kind].append(t.remaining([0,0]))
				for kind in 2:
					if schedules[kind][0]<schedules[kind][1]: local_wins[kind] += 1
					if schedules[kind][1]<schedules[kind][0]: guest_wins[kind] += 1
				if trips[1]<trips[0]: shorter[owner] += 1
				if trips[1]>trips[0]: longer[owner] += 1
	print("Guest loads across 384 openings, fewer trips ",shorter,", more ",longer)
	print("Tour and charter, local wins ",local_wins,", guest wins ",guest_wins)
	assert(local_wins==[0,18] and guest_wins==[6,0])
	assert(shorter.min()>0 and longer.min()>0)

func timetable(s):
	var c = s.council
	c.home = 0
	c.built = [1,2,0,2,2,0,2,1]
	c.first = c.first.get_script().new()
	c.first.restore(c,[2,0,-1,4])
	c.orders = c.orders.get_script().new()
	c.orders.sent = [[],[0],[]]
	c.orders.offer(ui,2)
	case_key(KEY_W)
	var study = ui.chapter.board.order_crews
	case_key(KEY_O)
	assert(study.wanted==2 and study.rows[2][1] and study.available(study.rows[2][2]))
	assert(not study.available(study.current))
	await capture("order-pin")
	case_key(KEY_1)
	assert(ui.page=="order_crews" and not game.driver)
	case_key(KEY_X)
	assert(not study.wanted)
	case_key(KEY_ESCAPE)
	ui.close()
	var prediction: Array = c.orders.estimate(c,2,1,true)
	assert(c.orders.sent[2].is_empty() and c.orders.returns[2]==0)
	c.orders.sent[2].append(1)
	c.orders.returns = [0,0,1]
	c.tour = c.tour.get_script().new()
	c.finale = 0
	c.stock = c.price(0)
	var forecast = preload("res://works_plan.gd").new().projected(c)
	assert(c.invest(s,0,solve(0,1)))
	var t = c.tour
	t.prepare(c)
	assert(prediction==c.peddler.estimate(c))
	assert(t.meetings==forecast.tour.meetings and t.meeting(t.cursor))
	assert(t.options(t.cursor)==[3,5])
	assert(t.advance([0,0],3)==[1,1] and t.advance([0,0],5)==[0,1])
	assert(not t.pilot(t.cursor))
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	var panel = ui.sheet.get_node("TourBoard")
	assert("Valley Limited" in panel._get_tooltip(panel.origin(9)+Vector2(15,15)))
	case_key(KEY_B)
	assert(ui.page=="tour_loads")
	var selector = ui.chapter.board.loads
	case_key(KEY_1)
	assert(selector.pins==1 and selector.pick[0].front()==3)
	case_key(KEY_H)
	assert(selector.most and selector.pick[1]&1)
	await capture("crew-meetings")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	case_key(KEY_X)
	assert(not selector.pins)
	case_key(KEY_ESCAPE)
	assert(ui.page=="council" and not t.plan)
	panel = ui.sheet.get_node("TourBoard")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = panel.origin(9)+Vector2(panel.PITCH-12,7)
	panel._gui_input(click)
	assert(ui.page=="tour_loads" and selector.pins==1)
	case_key(KEY_ESCAPE)
	panel = ui.sheet.get_node("TourBoard")
	case_key(KEY_H)
	await capture("tour-loading")
	case_key(KEY_2)
	assert(panel.at==[0,1])
	case_key(KEY_Z)
	case_key(KEY_1)
	assert(panel.at==[1,1] and panel.numbers[1][0]==1)
	case_key(KEY_B)
	case_key(KEY_ENTER)
	assert(t.plan.front()==3 and t.replay(t.plan)==[9,9])
	assert(reload_game(s).council.tour.plan==t.plan)
	case_key(KEY_B)
	assert(not selector.pick[0])
	case_key(KEY_ESCAPE)
	panel = ui.sheet.get_node("TourBoard")
	panel.edit(0,1)
	ui.close()
	assert(s.save_game(slot,1)==OK)
	var cfg := ConfigFile.new()
	assert(cfg.load(slot)==OK)
	cfg.erase_section_key("station","crew_meetings")
	assert(cfg.save(slot)==OK)
	var old := Service.new()
	assert(old.try_restore(slot)==1)
	var prior = old.council.tour
	assert(not prior.meeting([0,0]) and prior.advance([0,0],3)==[1,0])
	assert(not reload_game(old).council.tour.meetings_enabled)
	assert(reload_game(s).council.tour.plan==[3])
	ui.open("council")
	case_key(KEY_B)
	assert(ui.chapter.board.loads.boarding_steps[0]==0)
	case_key(KEY_D)
	assert(not c.dispatcher.banner and c.dispatcher.board_at==-1)
	var cab = game.driver
	for tick in 500:
		if not cab.junction: break
		game._process(.03)
	assert(t.loading_crew()==1 and cab.spring_view)
	var view = cab.spring_view
	assert(view.loader==1 and view.speaker==0)
	for i in 2:
		if i: case_key(KEY_3)
		assert(cab.label.text==preload("res://tour_stories.gd").MEETING[2][0][2*i])
		for frame in 11: game._process(.04)
		assert(view.heights[i]==1. and view.angles[0].x>0. and view.angles[1].x<0.)
		await capture("loading-crew-%d"%i)
		if i and render and "--profile-coach" in OS.get_cmdline_user_args(): await profile_coach(view)
	case_key(KEY_2)
	assert(view.chosen==1 and view.speaker<0)
	case_key(KEY_3)
	assert(view.speaker==0)
	case_key(KEY_P)
	if not render or "--all-loads" in OS.get_cmdline_user_args(): await cargo_views(c,cab)
	finish_leg()
	assert(t.cursor==[1,1] and t.aboard.size()==2)
	assert(reload_game(s).council.tour.cursor==[1,1])
	while not c.finished(): dispatch(s,t.recommended())
	t.restart(true)
	while not c.finished(): dispatch(s,t.recommended())
	assert(reload_game(s).council.tour.pack()==t.pack())

# Isolate each painted cargo and both loading arrangements from the live run.
func cargo_views(c,cab):
	var current = c.tour
	var batches := 0
	for town in 3:
		for rank in 6:
			for guest in 2:
				var partner := (town+1)%3
				var loader := partner if guest else town
				var line: int = c.orders.corridor(c,town,partner)
				var coach: int = c.orders.meeting_line(c,town,partner,bool(guest))
				var trial = current.get_script().new()
				trial.meetings[town*6+rank] = coach
				trial.queues = [[[coach,3-town-partner,0]],[[line,town,rank]]]
				trial.calls = c.MASK
				trial.cursor = [1,1]
				trial.aboard = [[3-town-partner,0,0],[town,rank,1]]
				c.tour = trial
				cab.spring_seats = trial.aboard
				case_key(KEY_P)
				var view = cab.spring_view
				assert(view.loader==loader and view.speaker==0)
				case_key(KEY_3)
				assert(cab.label.text==preload("res://tour_stories.gd").MEETING[town][rank][guest+1])
				if not batches: batches = view.get_child_count()
				assert(view.get_child_count()==batches)
				if render and guest:
					for frame in 11: game._process(.04)
					await capture("waybill-%d-%d"%[town,rank])
				case_key(KEY_P)
	c.tour = current
	cab.spring_seats = current.aboard
	print("36 loading crew conversations, coach batches ",batches)
