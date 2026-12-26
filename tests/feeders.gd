extends "res://tests/express_stage.gd"

const Feeder = preload("res://feeder.gd")

func trip(source: int,leg: int):
	var home := (source+2)%3
	var s = opening()
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,home))
	c.built = [source,source,home]
	s.cab_grades = (1<<home)|(1<<source)
	var stops: Array = Feeder.STOPS[source]
	var old: int = stops[1] if leg==0 else stops[0]
	if leg!=0: c.feeders[source] = old
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.build_shop(4)
	game.refresh()
	if leg==1 and source==1:
		var row := HBoxContainer.new()
		ui.chapter.board.line_button(ui,row,old)
		assert("Cottonwood feeder" in row.get_child(0).tooltip_text and "Marta" in row.get_child(0).tooltip_text)
		row.free()
	ui.chapter.orders.pressed.emit()
	if source==1 and leg==1:
		await shot("feeder-orders")
		case_key(KEY_R)
		assert(ui.page=="feeders")
		case_key(KEY_ESCAPE)
		assert(ui.page=="cab_school")
		case_key(KEY_ESCAPE)
		assert(ui.page=="work_orders")
	case_key(KEY_L)
	if source==1 and leg==1: await shot("feeder-school")
	case_key(KEY_R)
	assert(ui.page=="feeders")
	if source==1 and leg==1: await shot("feeder-choice")
	if render:
		var third := 3-source-home
		c.built.append_array([third,third,home])
		s.cab_grades |= 1<<third
		ui.open("feeders")
		await shot("feeder-two")
		s.cab_grades &= ~(1<<third)
		c.built.resize(3)
		ui.open("feeders")
	case_key(KEY_1+home)
	assert(ui.page=="feeders")
	case_key(KEY_1+source)
	var cab = game.driver
	assert(cab and cab.school and cab.selected==2)
	var called := false
	for tick in 3500:
		game._process(.035)
		if not game.driver: break
		if cab.junction or cab.waiting>0.: continue
		assert(cab.fitting==home and cab.destination==c.NAMES[stops[int(cab.second_leg)]])
		if not called and int(cab.second_leg)==leg and cab.speed>1. and game.whistle_ready():
			case_key(KEY_X)
			assert(cab.school.called)
			called = true
		var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
		if gap<=.16 and cab.lever!=2:
			if source==1 and leg==1: await capture("feeder-stop-"+str(int(cab.second_leg)))
			case_key(KEY_SPACE)
	var target: int = stops[leg] if leg>=0 else old
	assert(not game.driver and c.feeders[source]==target)
	var saved = reload_game(s)
	assert(saved.council.feeders==c.feeders)
	var model = preload("res://opening_pair.gd").copy(c)
	model.feeders[source] = -1
	assert(c.feeders[source]==target)
	for line in 6:
		assert(c.yield_for(line)[source]-model.yield_for(line)[source]==(2 if line==target else 0))
	dispatch(saved,target)
	c.built.append_array([source,source,home])
	assert(c.feeder_load(source)==3)
	c.built.append_array([source,source,home])
	var receipt := {}
	var fare: int = s.pair_quote(target,target,receipt)
	assert(receipt["Feeder trains"]==6)
	Feeder.restore(s,[0,1,2])
	assert(c.feeders==[-1,-1,-1] and fare==s.pair_quote(target,target)+6)
	print("Feeder ",source," leg ",leg," to ",target)
	game.free()
	await process_frame

func shared_local():
	var s = opening()
	var c = s.council
	s.celebrated = true
	assert(c.found(s,0))
	c.built = [1,1,0,2,2,0]
	s.cab_grades = 7
	var baseline: Array = c.yield_for(0)
	Feeder.restore(s,[-1,0,0])
	assert(c.yield_for(0)==[baseline[0],baseline[1]+2,baseline[2]+2])
	assert(reload_game(s).council.feeders==[-1,0,0])
	c.built.append_array([1,1,0])
	var receipt := {}
	s.pair_quote(0,0,receipt)
	assert(receipt["Feeder trains"]==10)
	s.cab_grades = 3
	Feeder.restore(s,[1,2,0])
	assert(c.feeders==[-1,2,-1])

func run():
	shared_local()
	await trip(1,1)
	if not render:
		await trip(1,0)
		await trip(1,-1)
		for i in [0,2]:
			for leg in 2: await trip(i,leg)
	DirAccess.remove_absolute(slot)
	print("Feeder tests passed")
	quit()
