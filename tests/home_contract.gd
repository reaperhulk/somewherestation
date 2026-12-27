extends "res://tests/early_services.gd"

func drive(choice: int,win: bool,offer := -1):
	var s = ui.s
	var c = s.council
	var town: int = c.home
	var unit: int = (town+(1 if offer==1 else 2))%3
	var line: int = c.Contract.line_for(unit)
	var old: bool = c.contract
	var previous: int = c.contract_source
	var label := "trade" if offer<0 else ("switch" if old else "supply")
	ui.open("council")
	if offer>=0:
		case_key(KEY_G)
		assert(ui.page=="supply_contract")
	if win and (offer<0 or town==0): await capture(label+"-board-%d"%town)
	case_key(KEY_1+(line if offer<0 else offer))
	var cab = game.driver
	assert(cab)
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	assert(cab.trade and cab.trade.source==unit and cab.selected==2 and cab.booking.index<0)
	var stock: Array = c.stock.duplicate()
	var contract = cab.trade
	var decided := false
	var shot := false
	for tick in 6000:
		if not game.driver: break
		if contract.paused:
			assert(not decided and not cab.second_leg)
			var time: float = game.journey
			game._process(.1)
			assert(is_equal_approx(time,game.journey))
			if win:
				if offer<0 or town==0: await capture(label+"-choice-%d"%town)
				await process_frame
				await process_frame
				assert(root.get_visible_rect().encloses(cab.get_global_rect()))
			case_key(KEY_ESCAPE if choice<0 else KEY_1+choice)
			decided = true
		elif cab.waiting<=0. and cab.pilot and cab.pilot.active() and win:
			var trial = cab.pilot
			if not shot and trial.progress>.38:
				shot = true
				if offer<0 or town==0: await capture(label+"-drive-%d"%town)
				await process_frame
				await process_frame
				assert(root.get_visible_rect().encloses(cab.get_global_rect()))
			match town:
				0:
					if trial.progress>.26 and cab.lever!=1: case_key(KEY_RIGHT)
				1:
					if cab.speed>=5. and cab.lever==0: case_key(KEY_RIGHT)
					elif cab.speed<4.2 and cab.lever==1: case_key(KEY_UP)
				2:
					if shot and trial.inside(): case_key(KEY_X)
		elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
			case_key(KEY_SPACE)
		game._process(1./30.)
	assert(decided and not game.driver)
	finish(line)
	if choice==0 and not old: stock[town] += 2
	if win and not old: stock[unit] += 4
	var sisters: Array = s.charter.sister_goods(c,line)
	if sisters:
		for i in 3: stock[i] += sisters[i]
	print("Trade ",town," choice ",choice," win ",win," expected ",stock," actual ",c.stock)
	assert(c.stock==stock and c.contract==(win or old))
	var saved = reload_game(s).council
	assert(saved.contract==(win or old) and saved.stock==stock)
	if offer>=0:
		assert(saved.contract_source==(unit if win else previous))
		assert(saved.contract_round==c.contract_round and saved.letters.choices==[[],[],[]])
		return
	if win:
		assert(shot and "until work nine" in str(s.register.entries[0].notes))
		var regular = reload_game(s).council
		regular.contract = false
		for i in 6:
			var forecast: Array = regular.yield_for(i,true)
			if i==line: forecast[unit] += 1
			assert(c.yield_for(i,true)==forecast)
		ui.open("council")
		await capture("trade-earned-%d"%town)
		await process_frame
		await process_frame
		print("Board ",ui.sheet.get_parent().size)
		assert(ui.sheet.get_parent().size.y<=720)
		case_key(KEY_P)
		var guide = ui.chapter.board.guide
		assert(guide.trial(s).contract)
		ui.close()

func compare_contracts():
	var c := preload("res://valley_council.gd").new()
	var count := 0
	for town in 3:
		c.home = town
		var line: int = preload("res://early_services.gd").SPECIAL[town]
		for pattern in 64:
			c.built.clear()
			for i in 10:
				if i:
					var bit := (i-1)/3*2+(i-1)%3
					c.built.append(town if i%3==0 else (town+1+((pattern>>bit)&1))%3)
				for actual in 6:
					c.contract = false
					var regular: Array = c.yield_for(actual)
					if i<9 and actual==line: regular[(town+2)%3] += 1+mini(2,c.built.count((town+2)%3)/2)
					c.contract = true
					assert(c.yield_for(actual)==regular)
					count += 1
	print("Construction supply comparisons ",count)

func run():
	if not render: compare_contracts()
	for town in 3:
		game = preload("res://station.tscn").instantiate()
		game.service = start()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		assert(ui.s.council.found(ui.s,town))
		game.build_shop(2)
		game.refresh()
		if not render:
			await drive(-1,false)
			await drive(0,false)
			await drive(1,false)
		await drive(1,true)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	await create_timer(.3).timeout
	print("Home contract tests passed")
	quit()
