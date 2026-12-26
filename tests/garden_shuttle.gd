extends "res://tests/relief.gd"

func survey():
	var savings := []
	var rides := 0
	for owner in 3:
		for size in 7:
			if owner and size==3: continue
			var c = preload("res://valley_council.gd").new()
			c.built = [owner,owner,owner]
			for i in 6: c.built.append((owner+1+int(i>=size))%3)
			var w = c.coach
			for express in 3:
				c.winter.supplied = [express,(express+1)%3,(express+2)%3]
				for evening in 6:
					w.fleet = 0
					w.begin(c,evening)
					var standard: int = w.par
					for town in 3:
						c.ditch.night.leads = [town,town,town]
						for row in 3:
							w.fleet = row+3
							w.begin(c,evening)
							var at: Array = w.state
							if size==0 and not express: assert(w.solve(c,at)==reference(c,at))
							savings.append(standard-w.par)
							for leg in w.par:
								var hint: Array = w.solve(c,at)
								assert(hint[0]==w.par-leg and hint[1]<16)
								var after: Array = w.choices(c,at)[hint[1]]
								assert(after[4]==w.shuttle.other(at[4]))
								var shuttle: int = w.shuttle.boarding(w.ROUTES[evening],at)
								for i in 3:
									assert(after[i+1]-at[i+1] in [0,1])
									if shuttle&(1<<i):
										assert(after[i+1]==at[i+1]+1)
										rides += 1
								at = after
							assert(w.home(at))
	print("Garden shuttle ",savings.size()," evenings, savings ",savings.min()," to ",savings.max()," changed ",savings.size()-savings.count(0)," rides ",rides)
	assert(savings.min()>=0 and savings.max()>0)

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
	c.midnight.visits = [1,0,2,2,1,0,0,2,1]
	var d = c.ditch
	assert(d.buy(s,1))
	d.best = d.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	var w = c.coach
	ui.open("last_coach")
	case_key(KEY_G)
	assert(ui.page=="last_coach")
	for row in 3:
		d.begin_job(9+row)
		while d.job>=0:
			d.pending = d.search(d.tanks,d.goal)[d.goal][1]
			dispatch(s,d.line(c,d.pending))
		ui.open("last_coach")
		case_key(KEY_G)
		assert(ui.page=="garden_shuttle")
		if row==0:
			case_key(KEY_3)
			assert(w.fleet==0 and ui.page=="garden_shuttle")
			await shot("shuttle-first")
	await shot("shuttle-options")
	var drove := false
	for i in 3:
		if i: case_key(KEY_G)
		case_key(KEY_1+i)
		assert(ui.page=="last_coach" and w.fleet==3+i)
		if not i:
			await shot("shuttle-board")
			assert(reload_game(s).council.coach.fleet==3)
		for evening in 6:
			case_key(KEY_1+evening)
			assert(w.job==evening and w.solve(c,w.state)==reference(c,w.state))
			case_key(KEY_P)
			for leg in w.par:
				case_key(KEY_H)
				var at: Array = w.plan.trace(c,w.plan.steps).back()
				var choices := {}
				w.add_choices(c,at,0,choices)
				assert(choices.has(w.hint))
				case_key(KEY_1+choices.keys().find(w.hint))
				if i==0 and evening==0 and leg==1: await shot("shuttle-plan")
				if i==0 and evening==0 and leg==0: await shot("shuttle-pickup")
			assert(w.plan.complete(c))
			if i==1 and evening==5:
				await shot("shuttle-ready")
				var saved = reload_game(s).council
				assert(saved.coach.plan.steps==w.plan.steps and saved.coach.plan.complete(saved))
			ui.close()
			while w.job>=0:
				var before: Array = w.state
				var action: int = w.plan.steps[0]
				var bus: int = w.shuttle.boarding(w.ROUTES[w.job],before)
				var after: Array = w.choices(c,before)[action]
				if bus and not drove:
					drove = true
					ui.open("last_coach")
					case_key(KEY_D)
					var cab = game.driver
					while cab.junction: game._process(.05)
					assert(cab.shuttle_strip and cab.shuttle_strip.passengers!="Empty")
					for tick in 250:
						if cab.shuttle_strip.last>67: break
						game._process(.05)
					assert(cab.destination in cab.label.text)
					await capture("shuttle-ride")
					case_key(KEY_ESCAPE)
					for tick in 3000:
						if not game.moving: break
						game._process(.05)
					assert(not game.moving)
				else:
					w.pending = action
					dispatch(s,w.line(c,before[0],action%4))
				for rider in w.aboard:
					assert(not bus&(1<<rider[0]) and rider[2]==action%4)
				if w.job>=0:
					assert(w.state==after)
					if i==1 and evening==5 and w.history.size()==2:
						var resumed = reload_game(s).council.coach
						assert(resumed.state==w.state and resumed.pack()==w.pack())
						ui.open("last_coach")
						await shot("shuttle-change")
						ui.close()
			assert(w.scores[3+i][evening]==w.par and w.gold[evening])
			ui.open("last_coach")
	await shot("shuttle-earned")
	var data: Array = w.pack()
	assert(drove and data.size()==10 and reload_game(s).council.coach.pack()==data)
	case_key(KEY_G)
	case_key(KEY_0)
	assert(not w.fleet and w.scores[0]==[0,0,0,0,0,0])
	var bad = data.duplicate(true)
	bad[3] = 6
	var test = w.get_script().new()
	test.restore(c,bad)
	assert(not test.fleet and not test.scores)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.3).timeout
	print("Garden shuttle tests passed")
	quit()
