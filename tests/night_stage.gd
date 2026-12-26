extends "res://tests/mixed_shift.gd"

func survey():
	var changed := 0
	var inferior := 0
	var total := 0
	var sample := []
	for home in 3:
		for path in 64:
			if not "--exhaustive" in OS.get_cmdline_user_args() and path not in [0,7,42,63]: continue
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var m = c.markets.mixed
			m.night_stage = true
			for first in 3:
				c.winter.supplied = [first,(first+1)%3,(first+2)%3]
				for deal in range(1,7):
					m.number = deal
					var best := []
					var schedules := []
					var lanes := []
					for hub in 3:
						c.plans.stage_hub = hub
						m.prepare(c)
						if not lanes: lanes = m.lanes.duplicate(true)
						assert(lanes==m.lanes)
						var at: Array = m.initial()
						var plan := []
						best.append(m.solve(c,at)[0])
						for i in 8:
							var k: int = m.solve(c,at)[1]
							plan.append(k)
							var next: Array = m.step(c,at,k)
							var line: int = next[4]
							var fare := 3 if line<3 else 2 if line==m.express else 1
							if [at[4],line] in [[hub,5-hub],[5-hub,hub]]:
								fare += 6 if c.built.count(hub)>=2 else 4
							elif m.relay(c,at[4],line): fare += 2
							assert(next[5]==at[5]+fare)
							at = next
						assert(at[5]==best.back())
						schedules.append(plan)
					for hub in 3:
						total += 1
						var other := (hub+1)%3
						if best[other]!=best[hub]: changed += 1
						c.plans.stage_hub = other
						m.prepare(c)
						if m.trace(c,schedules[hub])[5]<best[other]:
							inferior += 1
							if not sample: sample = [home,path,first,deal,best,schedules]
	print("Night stage comparisons ",total," different targets ",changed," old plan misses gold ",inferior," example ",sample)
	assert(inferior>0 and changed>0)

func run():
	if not render and "--play" not in OS.get_cmdline_user_args(): survey()
	if "--audit" in OS.get_cmdline_user_args():
		quit()
		return
	open_shift()
	var s = ui.s
	var c = s.council
	var m = c.markets.mixed
	await shot("stage-night")
	case_key(KEY_G)
	assert(not m.night_stage and m.pack().size()==4)
	case_key(KEY_G)
	case_key(KEY_T)
	case_key(KEY_S)
	assert(m.pupils and m.sidings)
	assert(m.solve(c,m.initial())[2]==0)
	await shot("stage-school")
	case_key(KEY_S)
	assert(m.pupils==2)
	var seen := false
	for i in 8:
		case_key(KEY_H)
		var choice = root.gui_get_focus_owner()
		assert(choice.name=="NextChapter")
		if not seen and "Stage" in choice.text:
			seen = true
			await shot("stage-change")
		choice.pressed.emit()
		case_key(KEY_G)
		assert(m.night_stage and m.plan.size()==i+1)
	assert(seen)
	var planned: Array = m.plan.duplicate()
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	case_key(KEY_C)
	assert(c.dispatcher.banner)
	var fares := 0
	var paid := 0
	for tick in 24000:
		if not game.driver and not game.moving and not c.dispatcher.banner: break
		game._process(.06)
		if m.history.size()>paid:
			paid += 1
			fares += int(s.register.entries[0].charges["Mixed shift"])
			if paid<=5: assert(not m.stage_trip)
			else: assert(m.stage_trip==[1,0 if paid==7 else 1,6])
	assert(paid==8 and fares==46 and fares==m.solve(c,m.initial())[0])
	assert(m.history==planned and m.gold==1)
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	await shot("stage-earnings")
	case_key(KEY_N)
	assert(m.night_stage and m.sidings and not m.pupils)
	c.plans.stage_hub = -1
	c.plans.double_stage = 2
	ui.open("mixed_shift")
	assert(m.stage_fare(0,2)==6 and m.stage_fare(2,0)==4)
	assert(not m.stage_fare(2,3))
	await shot("stage-locals")
	c.plans.double_stage = 0
	var trial = m.get_script().new()
	trial.restore(c,m.pack(),s.day)
	assert(not trial.night_stage)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Night stage tests passed")
	quit()

func open_shift(use_store := false):
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	prepare_year(s,true)
	var c = s.council
	var market = c.markets
	market.prepare(c)
	market.supplier = 2
	market.books = 63
	market.best = market.targets[2].duplicate()
	market.week.prepare(c,market)
	market.week.best = market.week.targets.duplicate()
	if use_store: c.shift.shop.restore(c,[0,2,false])
	market.hospital.prepare(c,market,use_store)
	market.hospital.best = market.hospital.targets.duplicate()
	game.build_shop(4)
	game.refresh()
	var m = market.mixed
	ui.open("night_register")

	case_key(KEY_M)
	assert(ui.page=="mixed_shift")
	case_key(KEY_G)
	assert(not m.night_stage)
	s.charter.dates = [1,3,4,2,3,5,2,4,5]
	s.charter.stage_guests = (1<<4)|(1<<7)|(1<<5)
	c.plans.read_waybills(s.charter)
	assert(c.plans.stage_hub==1)
	ui.open("mixed_shift")
	case_key(KEY_G)
	assert(m.night_stage and m.road==[1,4] and m.tolls==[6,6])
	assert(m.solve(c,m.initial())[2]==5)
	assert(reload_game(s).council.markets.mixed.night_stage)
