extends "res://tests/winter_visits.gd"

func survey():
	const Solver = preload("res://tests/excursions.gd")
	var wins := [0,0,0,0]
	var losses := 0
	var count := 0
	for path in 64:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		for i in 6:
			c.built.append(1+((path>>i)&1))
			if i%2: c.built.append(0)
		var o = c.outings
		var meal = c.winter.breakfast
		for host in 3:
			o.prepare(c,host)
			var par: int = o.target
			for i in 4:
				meal.gifts = [1,2,4,7][i]
				o.prepare(c,host,meal.BASE+meal.gifts)
				if o.target<par: wins[i] += 1
				if o.target>par: losses += 1
				if path in [0,21,63]: assert(o.target==Solver.exhaustive(c,o,o.at,{}))
				count += 1
	print("Breakfast outings ",count," shorter ",wins," longer ",losses)
	assert(wins.min()>0)

func run():
	if not render: survey()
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
	c.built = [1,2,0,2,1,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	var w = c.winter
	w.supplied = [1]
	game.build_shop(4)
	game.refresh()
	var meal = w.breakfast
	var o = c.outings
	assert(meal.BASE+2 not in o.coach_options(c))
	meal.packed = 1
	dispatch(s,5)
	assert(meal.gifts==2 and not meal.valid(meal.BASE+7))
	game.refresh()
	ui.open("winter")
	case_key(KEY_8)
	case_key(KEY_C)
	assert(ui.page=="spring_coaches" and not game.pantry_dock)
	assert(root.gui_get_focus_owner().name=="BreakfastPick")
	await shot("breakfast-coaches")
	case_key(KEY_4)
	assert(o.charter==meal.BASE+2 and o.host==0)
	var original: int = o.target
	var seats: Array = o.riders(c,o.at,5)
	print("Breakfast ",seats," stops ",o.stops," target ",o.target)
	assert(seats==[0,1,2] and o.breakfast_seat(o.at,5,seats)==2)
	await shot("breakfast-picnic")
	case_key(KEY_6)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view and cab.spring_view.breakfast_guest==2)
	case_key(KEY_3)
	assert(cab.label.text==meal.TALES[1])
	await capture("breakfast-ride")
	case_key(KEY_P)
	for tick in 1900:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(o.at==[1,1,1])
	meal.packed = 0
	dispatch(s,3)
	assert(meal.gifts==3 and o.charter==meal.BASE+2)
	var copy = reload_game(s).council
	assert(copy.outings.at==o.at and copy.outings.target==original and copy.outings.charter==o.charter)
	var joint = ui.chapter.board.joint
	joint.begin(ui)
	assert(joint.forecast.outings.charter==o.charter)
	for item in joint.offers: assert(o.forecast(c,item.plan,item.held).left==item.left)
	await shot("breakfast-joint")
	ui.close()
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(reload_game(s).council.outings.records[0]==meal.BASE+2)
	meal.packed = 2
	dispatch(s,4)
	assert(meal.gifts==7)
	ui.open("spring_coaches")
	ui.sheet.find_child("BreakfastPick",true,false).grab_focus()
	await shot("breakfast-complete")
	case_key(KEY_5)
	assert(o.host==1 and o.charter==meal.BASE+7)
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(reload_game(s).council.outings.gold[1])
	c.clocks.jewels = 7
	c.shift.shop.owner = 0
	c.plans.driver_badges = 2
	c.plans.partner = 0
	c.plans.loan_from = 1
	c.feeders = [-1,0,0]
	ui.open("spring_coaches")
	await shot("breakfast-full-list")
	ui.close()
	joint.begin(ui)
	joint.select(ui,meal.BASE+7)
	await shot("breakfast-full-joint")
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Breakfast car tests passed")
	quit()
