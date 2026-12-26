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
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	var w = c.winter
	for route in 3:
		var pair: Array = w.PAIRS[route]
		w.supplied = [pair[0],pair[1],3-pair[0]-pair[1]]
		w.trials.medals = 0
		game.refresh()
		ui.open("winter")
		case_key(KEY_E)
		case_key(KEY_3)
		assert(ui.page=="express_trials" and not game.driver)
		case_key(KEY_ESCAPE)
		assert(ui.page=="winter")
		await drive_trial(route,1 if route==1 else 0,false)
		assert(w.trials.medals==0)
		for i in [0,1,2,2]:
			await drive_trial(route,i,true)
			assert(w.trials.medals==[1,3,7][i])
			assert(w.fee(pair[1],pair[0])==10+2*i)
			assert(w.fee(pair[0],w.supplied[2])==5)
		var loaded = reload_game(s)
		assert(loaded.council.winter.trials.medals==7)
		if not render:
			w.supplied = [pair[1],pair[0],w.supplied[2]]
			w.trials.medals = 3
			await drive_trial(route,2,true)
			assert(w.trials.medals==7)
			ui.open("winter")
			case_key(KEY_E)
			case_key(KEY_1)
			game.driver.choose(1)
			while game.driver.junction: game._process(.05)
			assert(not game.driver.express)
			case_key(KEY_ESCAPE)
			home()
		var cab = launch(3+route)
		assert(not cab.express)
		assert(s.register.entries[0].charges["Winter freight"]==14)
		case_key(KEY_ESCAPE)
		home()
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Express trials tests passed")
	quit()

func drive_trial(route: int,index: int,win: bool):
	ui.open("winter")
	case_key(KEY_E)
	if route==0 and index==2 and ui.s.council.winter.trials.medals==3: await capture("express-warrant")
	case_key(KEY_1+index)
	var cab = game.driver
	assert(cab)
	while cab.junction: game._process(.05)
	var task = cab.express
	assert(ui.s.register.entries[0].charges["Winter freight"]==ui.s.council.winter.trials.premium())
	assert(task and cab.booking.index<0)
	var step: float = 1./[12.,30.,60.][route]
	var picture := win and index<2 and (route==0 or (route==1 and index==1))
	for tick in 4500:
		if not game.driver: break
		if cab.waiting<=0. and cab.lever!=2:
			if cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23:
				case_key(KEY_SPACE)
			elif win:
				if task.job==0 and task.power_needed(cab)<=-.4 and cab.lever==0: case_key(KEY_RIGHT)
				if task.job==1:
					if cab.speed>task.limit-.48 and cab.lever==0: case_key(KEY_RIGHT)
					elif cab.speed<task.limit-1.1 and cab.lever==1: case_key(KEY_UP)
				if task.job==2:
					if not task.collected and task.predicted(cab)>=task.limit-.1 and cab.lever==0: case_key(KEY_RIGHT)
					elif task.collected and cab.lever==1: case_key(KEY_UP)
				if picture and cab.lever==1:
					await capture("express-cab-"+str(task.job))
					picture = false
		game._process(step)
	assert(task.job==ui.s.council.winter.supplied[1 if index==2 else index])
	assert(not game.driver and win==task.failure.is_empty())
	home()
