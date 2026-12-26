extends "res://tests/transfer_car.gd"

func run():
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
			if render and supply!=1: continue
			c.home = (owner+2)%3
			c.built = [owner]
			if supply>=1: c.built.append(owner)
			if supply==2: c.built.append_array([c.home,owner])
			c.first = c.first.get_script().new()
			c.first.restore(c,[c.home,3,2,7^(1<<owner)])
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
							if car.called<0: await capture("crew-call-%d"%owner)
							assert(cab.size.x<=1280)
							case_key(KEY_X)
							if owner!=2 or car.called==supply%3: case_key(KEY_UP)
							called = owner!=2 or car.called==supply%3
							assert(car.called>=0 and (not called or car.called==supply%3))
							if called: case_key(KEY_W)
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
	DirAccess.remove_absolute(slot)
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.35).timeout
	print("Crew call tests passed")
	quit()
