extends "res://tests/mixed_shift.gd"

# Replay against physical queues, removing the actual crate at position
# zero or one. No planner state is used to decide which cargo remains.
func check_plan(c,m) -> int:
	var at: Array = m.initial()
	var queues: Array = m.lanes.duplicate(true)
	var spent := []
	var held := [false,false,false,false]
	var target: int = m.solve(c,at)[0]
	for i in 8:
		var k: int = m.solve(c,at)[1]
		var platform := (k%4)/2
		var dock := 2+k%2
		var person: int = queues[platform].pop_front()
		var crate: int = queues[dock].pop_at(int(k>=4))
		if k>=4:
			assert(not held[dock] and c.built.count(crate)>=2 and crate not in spent)
			spent.append(crate)
		held[dock] = k>=4
		assert(m.pair(at,k)==3*person+crate)
		at = m.step(c,at,k)
		for j in [2,3]: assert(m.held(at,j)==held[j])
	assert(at[5]==target and not at[8] and queues==[[],[],[],[]])
	return spent.size()

func audit_yards(deal: int):
	var count := 0
	var gain := []
	var moves := []
	var direct := 0
	for home in 3:
		for path in 64:
			if "--exhaustive" not in OS.get_cmdline_user_args() and path not in [0,7,42,63]: continue
			var c = preload("res://valley_council.gd").new()
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var m = c.markets.mixed
			m.number = deal
			for first in 3:
				c.winter.supplied = [first,(first+1)%3,(first+2)%3]
				m.sidings = false
				m.prepare(c)
				var baseline: int = m.solve(c,m.initial())[0]
				m.sidings = true
				m.prepare(c)
				var opening: Array = m.initial()
				var result: int = m.solve(c,opening)[0]
				gain.append(result-baseline)
				moves.append(check_plan(c,m))
				var required := true
				for k in 4:
					var after: Array = m.step(c,opening,k)
					if after[5]+m.solve(c,after)[0]==result: required = false
				if required: direct += 1
				count += 1
	print("Town sidings deal ",deal," cases ",count," shifts, better ",count-gain.count(0)," gain ",gain.min()," to ",gain.max()," pulls ",moves.max()," first required ",direct)
	assert(gain.min()>=0 and gain.max()>0)

# Work four gives the smaller town a second project. The opening pair,
# passenger sponsors, interchange bonuses and winter line all stay put.
func compare_towns():
	var c = preload("res://valley_council.gd").new()
	var m = c.markets.mixed
	m.sidings = true
	var better := 0
	for home in 3:
		var town := (home+2)%3
		var mask := 7^(1<<town)
		for slot_index in [0,1,4,6,7]:
			for first in 3:
				c.winter.supplied = [first,(first+1)%3,(first+2)%3]
				for deal in range(1,7):
					m.number = deal
					c.built = [1,1,0,1,1,0,1,1,0]
					c.built[slot_index] = 2
					for i in 9: c.built[i] = (home+c.built[i])%3
					m.prepare(c)
					var lanes: Array = m.lanes.duplicate(true)
					var before: int = m.solve(c,m.initial())[0]
					assert(m.hubs==mask and m.switches==mask)
					c.built[3] = town
					m.prepare(c)
					assert(m.hubs==mask and m.switches==7 and lanes==m.lanes)
					var after: int = m.solve(c,m.initial())[0]
					assert(after>=before)
					if after>before:
						if better==0: print("Town ",town," other work ",slot_index+1," deal ",deal," express ",first," from ",before," to ",after)
						better += 1
	print("Work four changes ",better," of 270 shifts")
	assert(better==23)

func run():
	if not render:
		compare_towns()
		for deal in range(1,7 if "--exhaustive" in OS.get_cmdline_user_args() else 2): audit_yards(deal)
	if "--audit" in OS.get_cmdline_user_args():
		quit()
		return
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
	market.hospital.prepare(c,market)
	market.hospital.best = market.hospital.targets.duplicate()
	game.build_shop(4)
	game.refresh()
	var m = market.mixed
	ui.open("night_register")

	case_key(KEY_M)
	assert(ui.page=="mixed_shift")
	case_key(KEY_T)
	assert(m.sidings and m.switches==3)
	assert(reload_game(s).council.markets.mixed.sidings)
	case_key(KEY_R)
	assert(not m.second)
	await shot("sidings-wait")
	case_key(KEY_S)
	assert(m.pupils==61)
	await shot("sidings-start")
	case_key(KEY_R)
	assert(m.second)
	await shot("sidings-pull")
	case_key(KEY_1)
	assert(not m.plan and m.second)
	case_key(KEY_2)
	assert(m.plan==[5] and not m.second)
	var after: Array = m.trace(c,m.plan)
	assert(m.held(after,3) and not m.can_pull(after,3) and after[7]==1)
	assert(m.pair(after,1)%3==2)
	await shot("sidings-held")
	case_key(KEY_T)
	assert(m.sidings)
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	case_key(KEY_Z)
	assert(not m.plan and m.trace(c,[])[7]==3)
	case_key(KEY_R)
	case_key(KEY_2)
	case_key(KEY_D)
	for tick in 3000:
		if game.driver: game.driver.delegate()
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(m.history==[5] and m.riding==4 and s.register.entries[0].charges["Mixed shift"]==3)
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	ui.open("mixed_shift")
	for i in 7:
		case_key(KEY_H)
		var choice = root.gui_get_focus_owner()
		assert(choice.name=="NextChapter")
		choice.pressed.emit()
		assert(m.plan.size()==i+1)
	await shot("sidings-plan")
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	case_key(KEY_C)
	assert(c.dispatcher.banner)
	for tick in 24000:
		if not game.driver and not game.moving and not c.dispatcher.banner: break
		game._process(.06)
	assert(m.history.size()==8 and not m.trace(c,m.history)[8] and ui.page=="mixed_shift")
	await shot("sidings-report")
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	case_key(KEY_N)
	assert(m.sidings and not m.pupils and m.initial()[7]==3)
	case_key(KEY_T)
	assert(not m.sidings and m.pack().size()==4)
	for bad in [[1,0,[5,5],[],61,true],[1,0,[],[4],61,true],[1,0,[],[5],61,false],[1,0,[],[8],61,true]]:
		var trial = m.get_script().new()
		trial.restore(c,bad,s.day)
		assert(not trial.sidings and trial.pack()==[1,0,[],[]])
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Town sidings tests passed")
	quit()
