extends "res://tests/midnight_wire.gd"

func inspect_layouts():
	var counts := []
	var checked := 0
	for home in 3:
		for size in 7:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			c.built = [home,home,home]
			for i in 6: c.built.append((home+1+int(i>=size))%3)
			c.midnight.visits = [0,1,2,2,1,0,1,2,0]
			for hub in 3:
				for meter in 3:
					var w = c.ditch
					c.water.served = [meter]
					w.hub = hub
					w.layout(c)
					var paths: Dictionary = w.search(w.START)
					var plain = preload("res://water_trains.gd").new()
					plain.set_limits(c)
					plain.prior = [meter]
					var rail: Dictionary = plain.search(w.START)
					for i in 9:
						var at: Array = w.targets[i]
						assert(w.targets.count(at)==1 and paths[at][0]==w.depths[i])
						assert(not rail.has(at) or rail[at][0]>w.depths[i])
						assert(at.reduce(func(a,b):return a+b)==13)
						checked += 1
					counts.append(w.depths.reduce(func(a,b):return a+b))
	print("Acequia ",checked," projects, ",counts.min()," to ",counts.max()," trains")
	assert(checked==1701)

func run():
	if not render: inspect_layouts()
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
	var w = c.ditch
	assert(not w.buy(s,0))
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	c.report = "First light    •    All nine lamps are burning"
	game.build_shop(4)
	game.refresh()
	assert(ui.chapter.keys.front()==-13)
	ui.open("council")
	await capture("ditch-council")
	press("The acequia")
	var funds: int = s.funds
	s.funds = 0
	assert(not w.buy(s,1) and w.hub==-1)
	s.funds = funds
	press("Cottonwood")
	assert(s.funds==funds and w.hub==-1)
	await capture("ditch-price")
	press("Build permanently")
	assert(w.hub==1 and not w.buy(s,0) and s.funds==funds-w.price(c,1))
	assert(reload_game(s).council.ditch.pack()==w.pack())
	await capture("ditch-projects")
	w.begin_job(4)
	assert(w.job<0)
	var guided := false
	var rail_moves := 0
	for i in [1,0,2,3,5,4,8,7,6]:
		if ui.page!="acequia": ui.open("acequia")
		press(w.PROJECTS[i/3][i%3])
		assert(w.job==i)
		if i==1:
			case_key(KEY_G)
			assert(w.gate>=0)
			case_key(KEY_Z)
			assert(w.gate<0)
			w.pending = 12
			dispatch(s,1)
			assert(w.pending==-1 and w.runs==0 and w.tanks==w.START)
		var moves := 0
		while w.job>=0:
			if ui.page!="acequia": ui.open("acequia")
			case_key(KEY_H)
			var code: int = w.hint
			var after: Array = w.step(w.tanks,code)
			assert(after and code>=0 and moves<w.target)
			if not guided and code>=32:
				guided = true
				await capture("ditch-gate")
				var load_size: int = w.tanks[w.source]-w.rail(w.tanks,code)[w.source]
				case_key(KEY_M if code%32>=16 else KEY_1+code%4)
				var cab = game.driver
				assert(cab)
				for tick in 600:
					if not cab.junction: break
					game._process(.04)
				assert(game.water_wagon and game.water_wagon.count==load_size)
				assert(game.water_wagon.metered==(code%32>=16))
				case_key(KEY_W)
				await capture("ditch-wagon")
				case_key(KEY_ESCAPE)
				for tick in 1600:
					if not game.moving: break
					game._process(.05)
				assert(not game.moving and not game.water_wagon)
			else:
				ui.close()
				w.pending = code
				dispatch(s,w.line(c,code))
			moves += 1
			rail_moves += 1
			assert(w.tanks==after or w.job<0)
			var resumed = reload_game(s)
			assert(resumed.council.ditch.pack()==w.pack())
			assert(resumed.register.entries[0].charges==s.register.entries[0].charges)
		assert(w.best[i]==moves and moves==w.depths[i])
	assert(guided and w.count()==9 and w.fee(1)==6 and w.fee(2)==3)
	for town in 3:
		var receipt := {}
		s.pair_quote((town+1)%3,town,receipt)
		assert(receipt["Acequia"]==w.fee(town))
	game.refresh()
	ui.open("acequia")
	await capture("ditch-finish")
	press(w.PROJECTS[0][1])
	assert(w.job==1 and w.count()==9 and w.fee(1)==6)
	var broken = w.pack().duplicate(true)
	broken[3] = [13,13,13,13]
	var restored = w.get_script().new()
	restored.restore(c,broken)
	assert(restored.job<0 and restored.count()==9)
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Acequia tests passed in ",rail_moves," trains")
	quit()
