extends "res://tests/home_contract.gd"

func survey():
	var c := preload("res://valley_council.gd").new()
	var counts := [0,0,0]
	for home in 3:
		c.home = home
		for pattern in 64:
			c.built.clear()
			for round_no in 3:
				for i in 2:
					var town := (home+1+((pattern>>(round_no*2+i))&1))%3
					c.built.append(town)
					for source in [(home+1)%3,(home+2)%3]:
						c.contract = false
						var line: int = c.Contract.line_for(source)
						assert(not (c.MASK[line]&(1<<source)))
						var before: Array = c.yield_for(line)
						c.Contract.restore(c,[home,source,round_no])
						assert(c.contract and not c.Contract.can_sign(c))
						var rate := 1+mini(2,c.built.count(source)/2)
						before[source] += rate
						assert(c.yield_for(line)==before)
						counts[rate-1] += 1
				c.built.append(home)
				if round_no<2: assert(c.Contract.can_sign(c))
	print("Supplier yields 1, 2, 3 across the building orders ",counts)
	assert(counts.min()>0)

func run():
	if not render: survey()
	for town in 3:
		game = preload("res://station.tscn").instantiate()
		game.service = opening()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		var s = ui.s
		s.celebrated = true
		s.fair.opened = true
		var c = s.council
		assert(c.found(s,town))
		var old = c.get_script().new()
		old.home = town
		for invalid in [[town,town,0],[town,(town+1)%3,1],[town,false,0],[],true]:
			old.Contract.restore(old,invalid)
			assert(not old.contract)
		var a := (town+2)%3
		c.sites = [a,a,town,a,a,town,(town+1)%3,(town+1)%3,town]
		c.prioritize(a)
		assert(c.Contract.growth(c,a)=="+2 after work 2    •    +3 after work 5")
		assert(c.Contract.growth(c,(town+1)%3)=="+2 after work 8")
		old.Contract.restore(old,town)
		assert(old.contract and old.contract_source==(town+2)%3)
		game.build_shop(4)
		game.refresh()
		ui.open("council")
		press("G    Supply")
		case_key(KEY_ESCAPE)
		assert(ui.page=="council" and not c.contract)
		if town==0: await capture("supply-start")
		ui.close()
		await drive(1,true,1)
		ui.open("council")
		case_key(KEY_G)
		case_key(KEY_1)
		assert(not game.driver and ui.page=="supply_contract")
		ui.close()
		c.built = [a,a,town]
		assert(c.Contract.growth(c,a)=="+3 after work 5")
		game.build_shop(4)
		game.refresh()
		if not render:
			await drive(0,false,0)
			await drive(1,false,0)
		await drive(1,true,0)
		c.built.append_array([a,a,town])
		c.prioritize((town+1)%3)
		game.build_shop(4)
		game.refresh()
		assert(c.Contract.rate(c,a)==3 and c.Contract.can_sign(c))
		ui.open("council")
		if town==0: await capture("switch-council")
		case_key(KEY_G)
		if town==0: await capture("switch-triple")
		press("Drive 2")
		assert(game.driver.supply_town==(town+1)%3)
		game.driver.choose(1)
		for tick in 300:
			if not game.driver.junction: break
			game._process(.05)
		assert(not game.driver.trade)
		case_key(KEY_ESCAPE)
		for tick in 1500:
			if not game.moving: break
			game._process(.06)
		assert(c.contract_source==a)
		if not render: await drive(1,true,1)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	await create_timer(.3).timeout
	print("Supply contract tests passed")
	quit()
