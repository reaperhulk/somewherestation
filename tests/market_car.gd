extends "res://tests/midnight_wire.gd"

func ride_market(line: int,delegate := false):
	var m = ui.s.council.markets
	var before: Array = m.state.slice(1)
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
			assert(back.slots==m.state.slice(1))
			if game.driver: assert(is_equal_approx(cab.thrust,1.65/back.weight()))
			if line==3:
				assert(back.band==2 and back.slots==[0,2,2])
				if cab.booking.paused: case_key(KEY_ESCAPE)
				await capture("market-return")
	assert(not game.moving and not game.driver and changed==(line>=3))
	var bill: Dictionary = ui.s.register.entries[0].charges
	assert(bill.get("Market freight",0)==(0 if delegate else reward))
	if m.job>=0:
		assert(game.market_car.slots==m.state.slice(1))
		assert(reload_game(ui.s).council.markets.pack()==m.pack())
	else: assert(not game.market_car)

func inspect_loads():
	for kind in 3:
		var car := preload("res://market_car.gd").new()
		car.build(kind,[kind,kind,kind,kind,kind],true)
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
		print(car.GOODS[kind]," market wagon triangles ",counts)
		car.free()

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
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Market car tests passed")
	quit()
