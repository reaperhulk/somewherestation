extends "res://tests/midnight_wire.gd"

func ride_market(line: int,delegate := false):
	var m = ui.s.council.markets
	var before: Array = m.state.slice(1)
	var forecast: Array = m.step(m.job,m.supplier,m.state,line)
	var back_load: Array = forecast.slice(1)
	if forecast[0]==7:
		var school: int = m.requests[m.job]
		back_load = [school] if school in back_load else []
	ui.open("market_days")
	case_key(KEY_1+line)
	var cab = game.driver
	assert(cab)
	for tick in 400:
		if not cab.junction: break
		game._process(.04)
	var wagon = game.market_car
	assert(wagon and game.tail_car()==wagon and not cab.junction)
	assert(wagon.slots==(before if line>=3 else m.state.slice(1)))
	assert(is_equal_approx(cab.thrust,1.65/wagon.weight()))
	var base: float = cab.resistance*wagon.weight()/wagon.braking()
	assert(wagon.brake_percent==m.boost(wagon.slots))
	var reward: int = wagon.reward
	case_key(KEY_W)
	assert(cab.watching_wagon)
	for i in 300:
		if cab.metres>5.: break
		game._process(.033)
	if line==2: await capture("market-mixed")
	if line==3: await capture("market-outbound")
	if delegate: cab.delegate()
	var changed := false
	for tick in 4200:
		if not game.driver and not game.moving: break
		if game.driver:
			if cab.booking.paused: case_key(KEY_ESCAPE)
			elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
		game._process(1./30.)
		if line>=3 and not changed and game.market_car and not game.market_car.returning:
			changed = true
			var back = game.market_car
			assert(back.slots==back_load)
			if game.driver:
				assert(is_equal_approx(cab.thrust,1.65/back.weight()))
				assert(is_equal_approx(cab.resistance,base*back.braking()/back.weight()))
			if line==3:
				assert(back.band==2 and back.slots==[0,2,m.supplier])
				if cab.booking.paused: case_key(KEY_ESCAPE)
				await capture("market-return")
	assert(not game.moving and not game.driver and changed==(line>=3))
	var bill: Dictionary = ui.s.register.entries[0].charges
	assert(bill.get("Market freight",0)==(0 if delegate else reward))
	if m.job>=0:
		assert(game.market_car.slots==m.state.slice(1))
		assert(reload_game(ui.s).council.markets.pack()==m.pack())
	else: assert(not game.market_car)

func profile_load(kind: int,earned: int) -> Array:
	var car := preload("res://market_car.gd").new()
	car.build(kind,[kind,kind,kind,kind,kind],true,earned)
	var counts := []
	for depth in [5.,30.,50.,5.]:
		car.select_detail(depth,1000.)
		var total := 0
		for child in car.get_children():
			var batch: MultiMesh = child.multimesh
			var n := batch.visible_instance_count
			total += (batch.instance_count if n<0 else n)*batch.mesh.get_faces().size()/3
		counts.append(total)
	assert(counts[0]>counts[1] and counts[1]>counts[2] and counts[0]==counts[3])
	assert(car.batches.size()==(3 if kind==1 else 2))
	print(car.GOODS[kind]," market wagon triangles ",counts," plates ",earned)
	car.free()
	return counts

func inspect_loads():
	for kind in 3:
		var plain := profile_load(kind,0)
		var fitted := profile_load(kind,7)
		assert(fitted[0]>plain[0] and fitted.slice(1,3)==plain.slice(1,3))
		if kind==1: assert(fitted[2]<1544)

func run():
	inspect_loads()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	var m = c.markets
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		assert(not m.available(c))
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)
	assert(m.available(c))
	game.build_shop(4)
	game.refresh()
	assert(ui.chapter.keys.front()==-19)
	case_key(KEY_1)
	assert(ui.page=="market_days")
	case_key(KEY_3)
	case_key(KEY_1)
	for line in [1,0,2,3]: await ride_market(line)
	ui.open("market_days")
	case_key(KEY_W)
	assert(ui.page=="" and game.market_car.band==2)
	await capture("market-parked")
	await ride_market(4,true)
	await ride_market(1)
	await ride_market(5)
	assert(not game.tail_car() and m.best[0]==7)
	await check_plan(c,m)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Market car tests passed")
	quit()

func check_plan(c,m):
	ui.open("market_days")
	case_key(KEY_6)
	case_key(KEY_P)
	assert(m.editing)
	case_key(KEY_4)
	case_key(KEY_1)
	case_key(KEY_2)
	case_key(KEY_C)
	assert(not c.dispatcher.banner and m.plan==[0,1])
	var second: Button
	for button in ui.sheet.find_children("*","Button",true,false):
		if button.text=="2 Fruit": second = button
	assert(second)
	second.mouse_entered.emit()
	var preview = ui.sheet.get_node("MarketWagon")
	assert(preview.before==[0,0,0] and preview.after==[0,0,0,1,1,1])
	second.pressed.emit()
	assert(m.plan==[0])
	case_key(KEY_3)
	case_key(KEY_Z)
	assert(m.plan==[0])
	case_key(KEY_X)
	assert(m.editing and not m.plan)
	for i in 18: case_key(KEY_1+i%2)
	assert(m.plan.size()==18 and not m.solved())
	await capture("market-sheet")
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	case_key(KEY_X)
	var goal: int = m.targets[m.supplier][5]
	for i in goal:
		case_key(KEY_H)
		assert(root.gui_get_focus_owner().name=="MarketHint")
		assert(ui.sheet.get_node("MarketWagon").before==m.forecast(m.plan))
		if i==4: await capture("market-tickets")
		root.gui_get_focus_owner().pressed.emit()
		assert(m.plan.size()==i+1 and not game.driver and not m.runs and m.state==[0])
	assert(m.solved())
	await capture("market-solved")
	var tickets: Array = m.plan.duplicate()
	var loaded = reload_game(ui.s).council.markets
	assert(loaded.plan==tickets and loaded.solved() and loaded.editing)
	for bad in [[-1],[false],[3],range(19),tickets+[0]]:
		var other = m.get_script().new()
		other.restore(c,m.pack().slice(0,7)+[bad])
		assert(other.job==5 and not other.plan)
	m.pending = tickets.front()
	dispatch(ui.s,(m.pending+1)%3)
	assert(m.plan==tickets and m.state==[0])
	case_key(KEY_D)
	assert(game.driver and not c.dispatcher.banner)
	for tick in 2200:
		if game.driver: game.driver.delegate()
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(m.plan==tickets.slice(1) and m.runs==1)
	ui.open("market_days")
	case_key(KEY_C)
	assert(c.dispatcher.banner)
	for tick in 400:
		game._process(.04)
		if game.moving and not game.driver and game.journey>.2: break
	assert(game.moving and c.dispatcher.banner and m.runs==2)
	await capture("market-crew")
	case_key(KEY_ESCAPE)
	for tick in 2200:
		if not game.moving: break
		game._process(.06)
	assert(not c.dispatcher.banner and m.plan==tickets.slice(2))
	var saved = reload_game(ui.s).council
	assert(saved.markets.solved() and saved.markets.plan==m.plan and not saved.dispatcher.banner)
	ui.open("market_days")
	press("C    Crew")
	for tick in 10000:
		game._process(.05)
		if not c.dispatcher.banner: break
	assert(not game.moving and not game.driver and not c.dispatcher.banner)
	assert(m.best[5]==goal and not m.plan and m.job==-1 and ui.page=="market_days")
