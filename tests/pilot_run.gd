extends "res://tests/transfer_car.gd"

func attempt(owner: int,other: int,win: bool):
	var s = ui.s
	var c = s.council
	var f = c.first
	assert(f.assign(c,other))
	if owner==1: f.reserve = 3
	if owner==2: f.last = 2
	game.refresh()
	ui.open("first_work")
	if win and other==(owner+1)%3:
		await capture("pilot-offer-%d"%owner)
		assert(ui.sheet.get_parent().size.y<=720)
	var line: int = f.trial_line(c)
	var before: Array = f.bonus(c,line)
	var seals: int = f.seals
	case_key(KEY_G)
	var cab = game.driver
	assert(cab and f.pending==-1)
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	var trial = cab.pilot
	assert(trial and trial.workshop==owner and trial.route==other and game.transfer_car)
	print("Pilot ",owner," to ",other," span ",trial.span," win ",win)
	var shot := false
	for tick in 4800:
		if not game.driver: break
		if cab.booking.paused: case_key(KEY_ESCAPE)
		elif cab.waiting<=0. and not cab.second_leg and trial.active() and win:
			if not shot and trial.progress>.29 and other==(owner+1)%3:
				shot = true
				await capture("pilot-drive-%d"%owner)
				assert(cab.size.x<=1280)
			match owner:
				0:
					if trial.progress>.55 or (trial.progress>.19 and trial.progress<.42):
						if cab.lever!=1: case_key(KEY_RIGHT)
					elif cab.lever!=0: case_key(KEY_UP)
				1:
					if cab.speed>=5. and cab.lever==0: case_key(KEY_RIGHT)
					elif cab.speed<4.2 and cab.lever==1: case_key(KEY_UP)
				2:
					if trial.inside(): case_key(KEY_X)
		elif cab.waiting<=0. and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
			case_key(KEY_SPACE)
		game._process(1./30.)
	home()
	assert(f.seals==(seals|(1<<other) if win else seals))
	assert(game.landmarks[owner].seals==f.seals)
	assert(reload_game(s).council.first.seals==f.seals)
	if owner==1: f.reserve = 3
	if owner==2: f.last = 2
	if win: before[f.unit(c)] += 1
	assert(f.bonus(c,line)==before)
	if win:
		assert("per starred run" in str(s.register.entries[0].notes))
		ui.open("first_work")
		case_key(KEY_G)
		assert(not game.driver)
		if owner==1 and other==2: await capture("pilot-earned")
		ui.close()

func check_points(c):
	for override in [true,false]:
		game.refresh()
		ui.open("first_work")
		case_key(KEY_G)
		var cab = game.driver
		assert(cab.junction)
		if override: cab.choose(1)
		for tick in 300:
			if not cab.junction: break
			game._process(.05)
		assert(not cab.pilot if override else cab.pilot!=null)
		case_key(KEY_ESCAPE)
		home()
		assert(not c.first.seals and c.first.pending<0)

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
		c.home = (owner+2)%3
		c.built = [owner]
		c.first = c.first.get_script().new()
		c.first.restore(c,[(owner+1)%3,0,-1])
		game.fit_works()
		assert(not c.first.seals)
		if not render and not owner: check_points(c)
		if not render: await attempt(owner,(owner+1)%3,false)
		await attempt(owner,(owner+1)%3,true)
		await attempt(owner,(owner+2)%3,true)
		assert(c.first.seals==(7^(1<<owner)))
		await both_crews(c,owner)
		for rank in [1,6]:
			c.built = [owner]
			if rank==6: c.built = [owner,owner,c.home,owner,owner,c.home,owner,owner,c.home]
			game.fit_works()
			var site = game.landmarks[owner]
			assert(site.level==rank and site.seals==c.first.seals)
			assert(not game.landmarks[c.home] or not game.landmarks[c.home].seals)
			game.fit_works()
			assert(site==game.landmarks[owner])
			ui.open("works_ledger")
			press("Crew badges")
			assert(game.visiting==owner and game.distance==3.65)
			for pin in [1,2]:
				var box: AABB = site.signs[pin]
				var rim := box.get_center()+Vector3.RIGHT*.15*signf(box.get_center().x)
				assert(site.hit_sign(game.camera,game.camera.unproject_position(site.to_global(rim))))
			await capture("crew-pin-%d-%d"%[owner,rank])
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.35).timeout
	print("Pilot run tests passed")
	quit()

func both_crews(c,owner: int):
	var f = c.first
	assert(f.paired(c) and f.UNLOCK[owner] in str(ui.s.register.entries[0].notes))
	var other := (owner+1)%3
	var priority: int = f.target
	var train := other+2 if owner==0 else other
	if owner==2: f.last = priority
	var expected: Array = [[0,2,0],[0,1,0],[1,1,1]][owner]
	assert(f.bonus(c,train)==expected)
	ui.open("first_work")
	await capture("both-crews-%d"%owner)
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	ui.close()
	var stores: Array = c.stock
	c.stock = [0,0,0]
	ui.open("council")
	case_key(KEY_P)
	assert(ui.page=="opening_pair")
	var pair = ui.chapter.board.guide.pair
	await capture("both-orders-%d"%owner)
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	for offer in pair.offers:
		var v = c.Pair.copy(c)
		v.first.assign(v,offer.choice[2])
		for line in offer.path: pair.deliver(v,line)
		var cost: Array = v.price(offer.choice[1])
		for i in 3: assert(v.stock[i]-cost[i]==offer.left[i])
	assert(f.target==priority and c.stock==[0,0,0])
	ui.close()
	c.stock = stores
	var gain: Array = c.yield_for(train)
	var before: Array = c.stock.duplicate()
	launch(train)
	assert(game.transfer_car and game.transfer_car.manifest==expected)
	for i in 3: assert(c.stock[i]==before[i]+gain[i])
	home()
	var copy = reload_game(ui.s).council
	assert(copy.first.paired(copy) and copy.first.target==priority)
	match owner:
		0:
			assert(copy.first.bonus(copy,4)==[0,0,3])
			assert(f.assign(c,other) and f.bonus(c,3)==[0,3,0] and f.bonus(c,4)==[0,0,2])
		1:
			assert(copy.first.reserve==3 and copy.first.bonus(copy,0)==[0,4,0])
			f.arrive(c,0)
			assert(not f.reserve and not f.bonus(c,2).max())
		2:
			assert(copy.first.last==other and copy.first.bonus(copy,priority)==[1,2,1])
			assert(not f.bonus(c,other).max() and f.assign(c,other) and f.last==other)
			assert(f.bonus(c,2)==[2,1,1])
