extends "res://tests/partner_bay.gd"

const Independent = preload("res://tests/yard_timetable.gd")
const Planner = preload("res://engine_route.gd")

func audit_bay():
	var wins := [0,0]
	var checked := 0
	var total := 0
	for home in 3:
		for path in [0,21,42,63]:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			c.tour.cursor = [9,9]
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for stage in 3:
				var w = c.winter.get_script().new()
				c.winter = w
				w.supplied = [0,1,2].slice(0,stage)
				c.plans.loan_from = -1
				assert(w.begin(c,stage))
				var base: int = w.workshop_route(c.built[0]).moves
				for lender in 3:
					c.plans.partner = lender
					for sender in 3:
						if sender==lender: continue
						c.plans.loan_from = sender
						w.fit_bay(c)
						assert(w.paired_bay==(c.built.count(sender)>=3))
						assert(w.bay==[sender,lender,3-sender-lender])
						var best: Dictionary = w.workshop_route(c.built[0])
						assert(best.moves<=base)
						if best.moves<base: wins[best.town-w.BAY] += 1
						total += 1
						for action in [w.BAY,w.DOUBLE_BAY]:
							var ids: Array = w.crew_order(c.built[0],action,range(9))
							if action==w.DOUBLE_BAY and not w.paired_bay:
								assert(not ids)
								continue
							assert(w.crew_order(0,action,w.crew_order(0,action,ids))==range(9))
						if "--exhaustive" in OS.get_cmdline_user_args() or (path==21 and sender==home and lender==(home+1)%3):
							var guide := Planner.new()
							guide.find(c,true)
							assert(guide.trains==Independent.departures(c,false))
							checked += 1
	print("Bay routes ",total," shortened with three or six wagons ",wins," independent checks ",checked)
	assert(total==216 and wins.min()>0)

func run():
	if not render: audit_bay()
	var s = signed(0)
	if render:
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.open("spare_bay")
		await shot("partner-bay")
		game.free()
		await process_frame
	joint(s,2,1)
	s = finish_opening(s,0,0)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	s.fair.opened = true
	var c = s.council
	game.build_shop(4)
	game.refresh()
	var planner = ui.chapter.board.planner
	planner.begin(ui)
	case_key(KEY_R)
	assert(planner.draft.count(1)==0)
	case_key(KEY_B)
	assert(planner.draft.count(1)==3)
	await shot("winter-bay-works")
	ui.close()
	for site in [1,2,0,1,2,0,1,2,0]:
		c.stock = c.price(site)
		assert(c.invest(s,site,solve(site,c.built.count(site)/2) if c.needs_job(site) else null))
		if site==1 and c.built.count(1)==3: assert("six wagons" in c.report)
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	assert(w.begin(c,1) and w.paired_bay)
	var day: int = s.day
	w.credit = true
	# Invert a six-wagon cycle with two forward turns.
	w.tracks = w.crew_order(1,w.DOUBLE_BAY,w.crew_order(1,w.DOUBLE_BAY,w.goal))
	var before: Array = w.pack().duplicate(true)
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_L)
	var panel = ui.sheet.get_node("Workshop")
	assert(panel.selected==w.BAY and panel.at!=w.goal)
	case_key(KEY_P)
	assert(panel.selected==w.DOUBLE_BAY and panel.at==w.goal)
	await shot("winter-bay")
	case_key(KEY_ESCAPE)
	assert(w.pack()==before)
	case_key(KEY_A)
	var board = ui.sheet.get_node("YardTimetable")
	while not board.labels: await process_frame
	assert(board.steps==["Bay ×6"] and board.offers[0].trains==0)
	await shot("winter-bay-plan")
	case_key(KEY_ENTER)
	assert(s.day==day and w.credit and w.job<0 and w.supplied==[1])
	ui.close()
	assert(w.begin(c,2))
	var target: Array = w.step(w.goal,3)
	w.tracks = w.crew_order(1,w.BAY,w.crew_order(1,w.BAY,target))
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_L)
	case_key(KEY_ENTER)
	assert(w.workshop_used and w.tracks==target and not w.call_workshop(c,w.DOUBLE_BAY))
	var copy = reload_game(s).council.winter
	assert(copy.bay==w.bay and copy.paired_bay and copy.pack()==w.pack())
	assert(copy.ids==w.crew_order(1,w.BAY,range(9)))
	if not render:
		# Fit the densest set of crews together at the minimum window size.
		w.workshop_used = false
		w.sister_line = 5
		w.fit_sisters(c)
		w.store_slots = [0,4,2]
		w.pact_partner = 1
		w.builders = [2,0]
		w.teamsters = 2
		c.plans.express_from = 0
		c.plans.express_to = 2
		c.plans.driver_badges = 4
		w.fit_stage(c)
		ui.open("winter_workshop")
		await process_frame
		await process_frame
		print("All crews ",ui.sheet.get_parent().get_global_rect())
		assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Winter bay tests passed")
	quit()
