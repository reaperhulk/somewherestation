extends "res://tests/partner_bay.gd"

func survey_bay():
	const Solver = preload("res://tests/excursions.gd")
	var wins := [0,0]
	var different := 0
	var cases := 0
	for path in 64:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		c.plans.partner = 0
		for i in 6:
			c.built.append(1+((path>>i)&1))
			if i%2: c.built.append(0)
		var o = c.outings
		assert(o.Bay.ID not in o.coach_options(c))
		for town in 3:
			o.prepare(c,town)
			var regular: int = o.target
			var counts := []
			for sender in [1,2]:
				c.plans.loan_from = sender
				if not c.built.has(sender):
					assert(o.Bay.ID not in o.coach_options(c))
					continue
				o.prepare(c,town,o.Bay.ID)
				if path in [0,1,21,42,63]: assert(o.target==Solver.exhaustive(c,o,o.at,{}))
				if o.target<regular: wins[o.Bay.capacity(c)-1] += 1
				counts.append(o.target)
				cases += 1
			if counts.min()!=counts.max(): different += 1
	print("Return bay ",cases," faster ",wins," switching supplier changed ",different)
	assert(wins.min()>0 and different>0)

func run():
	if not render: survey_bay()
	var s = signed(0)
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
	for site in [1,2,0,1,2,0,1,2,0]:
		c.stock = c.price(site)
		assert(c.invest(s,site,solve(site,c.built.count(site)/2) if c.needs_job(site) else null))
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	ui.open("excursions")
	case_key(KEY_C)
	var buttons = ui.sheet.find_children("*","Button",true,false)
	var bay = buttons[3*o.coach_options(c).find(o.Bay.ID)]
	bay.grab_focus()
	await shot("spring-bay")
	bay.pressed.emit()
	assert(o.charter==o.Bay.ID and o.host==0)
	await shot("bay-picnic")
	assert(o.target==8)
	assert(o.riders(c,o.at,3)==[0,1,2])
	case_key(KEY_4)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.bay_seats==[0,1])
	for i in 2:
		case_key(KEY_1+i)
		assert(cab.label.text==o.Bay.STORIES[1][i])
	for i in 99: game._process(.06)
	await capture("bay-story")
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving and o.at==[1,1,1])
	var copy = reload_game(s).council
	assert(copy.outings.charter==o.Bay.ID and copy.outings.at==o.at)
	var joint_board = ui.chapter.board.joint
	joint_board.begin(ui)
	assert(joint_board.forecast.outings.charter==o.Bay.ID)
	for item in joint_board.offers: assert(o.forecast(c,item.plan,item.held).left==item.left)
	await shot("bay-pair")
	ui.close()
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(reload_game(s).council.outings.records[0]==o.Bay.ID)
	c.clocks.jewels = 7
	c.winter.supplied = [1]
	c.shift.shop.owner = 0
	c.plans.driver_badges = 2
	c.feeders = [-1,0,0]
	ui.open("spring_coaches")
	await shot("bay-full")
	ui.close()
	joint_board.begin(ui)
	joint_board.select(ui,o.Bay.ID)
	await shot("bay-full-joint")
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Spring bay tests passed")
	quit()
