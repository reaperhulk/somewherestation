extends "res://tests/midnight_wire.gd"

func survey():
	var lengths := []
	var total := 0
	for size in 7:
		for home in 3:
			if home>0 and size==3: continue
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+int(i>=size))%3)
				if i%2: c.built.append(home)
			c.midnight.visits = [0,1,2,1,2,0,2,0,1]
			for hub in 3:
				for meter in 3:
					c.water.served = [meter]
					var w = c.ditch
					w.hub = hub
					w.layout(c)
					w.best = w.depths.duplicate()
					for town in 3:
						var watch := [town,(town+1)%3,(town+2)%3]
						c.midnight.visits = watch+watch+watch
						w.night.setup(c)
						for row in [2,1,0]:
							w.begin_job(row+9)
							assert(w.night.mode==town and w.goal.reduce(func(a,b):return a+b)==13)
							assert(w.night.goals.count(w.goal)==1)
							assert(not w.rail_only.has(w.goal) or w.rail_only[w.goal][0]>w.target)
							lengths.append(w.target)
							total += 1
	print("Night gardens ",total," projects, ",lengths.min()," to ",lengths.max()," trains")

func shot(label: String):
	await capture(label)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	if not render and "--quick" not in OS.get_cmdline_user_args(): survey()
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
	game.build_shop(4)
	game.refresh()
	ui.open("midnight_wire")
	await shot("night-crew")
	ui.close()
	c.midnight.visits = [0,1,2,1,2,0,2,0,1]
	assert(w.buy(s,1))
	var night = w.night
	for row in 3:
		assert(not w.allowed(9+row))
		for i in range(row*3,row*3+3): w.best[i] = w.depths[i]
		game.refresh()
		ui.open("acequia")
		case_key(KEY_N)
		assert(ui.page=="night_gates")
		if not row:
			await shot("night-jobs")
			case_key(KEY_2)
			assert(w.job<0)
			case_key(KEY_ESCAPE)
			press("N    Night gardens")
		var before: int = w.fee(row)
		case_key(KEY_1+row)
		assert(w.job==row+9 and night.mode==row and w.title(w.job) in c.season_title())
		assert(reload_game(s).council.ditch.pack()==w.pack())
		for i in w.gates().size(): case_key(KEY_G)
		assert(w.gate==-1)
		var used := false
		var moves := 0
		while w.job>=0:
			ui.open("acequia")
			case_key(KEY_H)
			var code: int = w.hint
			var after: Array = w.step(w.tanks,code)
			assert(code>=0 and after and moves<w.target)
			assert(after.reduce(func(a,b):return a+b)==13)
			if not used and code>=32:
				used = true
				await shot("night-gate-%d"%row)
				var rail: Array = w.rail(w.tanks,code)
				assert(rail[w.hub]-after[w.hub]==[2,2,-1][row])
				if row==1:
					for i in w.outlets: assert(after[i]==rail[i]+1)
				var load_size: int = w.tanks[w.source]-rail[w.source]
				case_key(KEY_M if code%32>=16 else KEY_1+code%4)
				assert(game.driver)
				while game.driver.junction: game._process(.04)
				assert(game.water_wagon and game.water_wagon.count==load_size)
				assert(game.sunset and game.water_wagon.gate_crew==row)
				case_key(KEY_W)
				game.advance_light(3.)
				await capture("night-sluice-%d"%row)
				case_key(KEY_ESCAPE)
				for tick in 3000:
					if not game.moving: break
					game._process(.04)
				assert(not game.moving)
			else:
				ui.close()
				w.pending = code
				dispatch(s,w.line(c,code))
			moves += 1
			assert(w.tanks==after or w.job<0)
			assert(reload_game(s).council.ditch.pack()==w.pack())
		assert(used and w.fee(row)==before+3 and night.best[row]==moves)
		var receipt := {}
		s.pair_quote((row+1)%3,row,receipt)
		assert(receipt["Acequia"]==w.fee(row))
		assert(w.count()==3*(row+1) and night.mode<0)
	ui.open("acequia")
	await shot("night-income")
	case_key(KEY_N)
	await shot("night-finish")
	var data: Array = w.pack().duplicate(true)
	data[5] = [1,-1,9999999]
	var test = w.get_script().new()
	test.restore(c,data)
	assert(test.night.best==[0,0,0] and test.count()==9)
	test.begin_job(0)
	assert(test.goal==w.targets[0] and test.night.mode<0)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Night garden tests passed")
	quit()
