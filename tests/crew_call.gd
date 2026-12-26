extends "res://tests/transfer_car.gd"

func run():
	if not render: check_bills()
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
	game.build_shop(4)
	for owner in 3:
		for supply in range(-1,4):
			if render and supply!=(0 if owner==2 else 1): continue
			c.home = (owner+2)%3
			c.built = [owner]
			if supply>=1: c.built.append(owner)
			if supply==2: c.built.append_array([c.home,owner])
			c.first = c.first.get_script().new()
			c.first.restore(c,[c.home,3,2,7^(1<<owner)])
			c.stock = [0,0,0]
			if owner==2 and supply==0: c.stock = [1,2,2]
			game.refresh()
			var cab = launch([3,2,0][owner])
			var car = game.transfer_car
			print("Workshop ",owner," request ",supply)
			assert(cab.crew_call and car)
			var before: Array = c.stock.duplicate()
			var called := false
			for tick in 4800:
				if not game.driver: break
				if cab.booking.paused: case_key(KEY_ESCAPE)
				elif cab.waiting<=0.:
					var final: bool = cab.selected!=2 or cab.second_leg
					if supply>=0 and (owner==2 or (owner==1 and supply in [0,3])) and not called and cab.speed>1.8 and cab.lever==0: case_key(KEY_RIGHT)
					if final and not called and (cab.speed>0. if owner==2 else cab.speed>=[1.5,4.,5.5][supply%3]) and game.whistle_ready():
						if supply<0:
							case_key(KEY_X)
							assert(car.called==-1)
							called = true
						else:
							if not cab.watching_wagon: case_key(KEY_W)
							if owner==0: case_key([KEY_UP,KEY_RIGHT,KEY_SPACE][supply%3])
							cab.instruments()
							assert(cab.crew_call.button.visible)
							if car.called<0:
								await capture("crew-call-%d"%owner)
								assert(cab.crew_call.sheet.visible)
								assert(cab.crew_call.rows.size()==c.options().size())
							assert(cab.size.x<=1280)
							case_key(KEY_X)
							if owner!=2 or car.called==2:
								assert(cab.crew_call.headers[2].text=="Called    "+car.gold_load())
								if render and owner==0: await capture("crew-confirm")
							if owner!=2 or car.called==supply%3: case_key(KEY_UP)
							called = owner!=2 or car.called==supply%3
							assert(car.called>=0 and (not called or car.called==supply%3))
							if called:
								case_key(KEY_W)
								assert(not cab.crew_call.sheet.visible)
					if (not final or supply!=3) and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
						case_key(KEY_SPACE)
				game._process(1./30.)
			assert(called)
			if supply!=3:
				before[car.gold_supply()] += 1 if supply<0 else 2+supply
				if car.star_supply>=0: before[car.star_supply] += 1
			home()
			assert(c.stock==before)
			assert(reload_game(s).council.stock==before)
	for owner in 3:
		for other in 3:
			if owner==other or (render and [owner,other]!=[2,0]): continue
			await relay(owner,other,0)
	if not render:
		await relay(1,0,1)
		await relay(0,2,2)
	DirAccess.remove_absolute(slot)
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.35).timeout
	print("Crew call tests passed")
	quit()

func check_bills():
	var car = preload("res://transfer_car.gd").new()
	var checks := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for step in 8:
				var town := home if step%3==2 else (home+1+((path>>(step-step/3))&1))%3
				c.built.append(town)
				var owner: int = c.built[0]
				c.bid_pin.clear()
				c.pin_bill([step+1,c.goal(),owner,1])
				assert(c.bid_pin)
				c.stock = [step,path%7,home+2]
				var before: Array = c.stock.duplicate()
				for site in c.options():
					var bill: Array = c.Bids.bill(c,site,owner,1) if site==c.goal() else c.price(site)
					for star in range(-1,3):
						car.star_supply = star
						for supply in 3:
							var amount: int = c.first.call_units(c)
							var need := preload("res://crew_call.gd").remaining(c,site,car,supply,amount)
							for i in 3:
								assert(need[i]==maxi(0,bill[i]-before[i]-int(i==star)-amount*int(i==supply)))
							checks += 1
				assert(c.stock==before)
	for lead in 3:
		car.first_call = lead
		car.first_units = 2
		for second in 3:
			car.called = second
			car.called_units = 3
			for star in range(-1,3):
				car.star_supply = star
				var expected := [0,0,0]
				for i in 3: expected[i] = 2*int(i==lead)+3*int(i==second)+int(i==star)
				assert(car.gold_goods()==expected)
				assert(car.gold_load().count("+")==3-expected.count(0))
	car.free()
	print("Checked ",checks," workshop forecasts across 192 railways")

func relay(owner: int,other: int,mode: int):
	var s = ui.s
	var c = s.council
	c.home = 3-owner-other
	c.charge = 0
	c.built = [owner,other,c.home,other]
	c.first = c.first.get_script().new()
	c.first.restore(c,[c.home,3,2,7^(1<<owner)])
	c.stock = [1,2,3]
	game.refresh()
	if render:
		for page in ["council","first_work"]:
			ui.open(page)
			await capture("second-call-"+page)
			assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
			ui.close()
	var cab = launch([3,2,0][owner])
	var car = game.transfer_car
	var call = cab.crew_call
	var before: Array = c.stock.duplicate()
	var phase := 0
	print("Relay ",owner," to ",other," mode ",mode)
	for tick in 4800:
		if not game.driver: break
		if cab.booking.paused: case_key(KEY_ESCAPE)
		elif cab.waiting<=0.:
			var final: bool = cab.selected!=2 or cab.second_leg
			if final and phase<2 and cab.speed>1.8 and cab.lever==0: case_key(KEY_RIGHT)
			if final and phase<2 and cab.lever==1 and game.whistle_ready():
				if phase==0:
					case_key(KEY_W)
					case_key(KEY_B)
					assert(car.first_call<0)
					case_key(KEY_X)
					assert(call.partner_button.visible and car.called==int(owner==0))
					await capture("second-call-switch")
					case_key(KEY_B)
					assert(car.first_call==int(owner==0) and car.called<0 and call.owner==other)
					assert(call.amount==2 and not call.partner_button.visible)
					phase = 2 if mode==1 else 1
				else:
					await capture("second-call-offer")
					assert(cab.size.x<=1280 and call.button.visible)
					case_key(KEY_X)
					assert(car.called==int(other==0))
					case_key(KEY_B)
					assert(car.first_call==int(owner==0))
					phase = 2
				if phase==2:
					await capture("second-call-earned")
					case_key(KEY_W)
					case_key(KEY_UP)
			if (not final or mode!=2) and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
		game._process(1./30.)
	assert(phase==2)
	if mode!=2:
		before[int(owner==0)] += 2
		if mode!=1: before[int(other==0)] += 2
		if car.star_supply>=0: before[car.star_supply] += 1
		assert(car.gold_load() in str(s.register.entries[0].notes))
	home()
	assert(c.stock==before)
	assert(reload_game(s).council.stock==before)
