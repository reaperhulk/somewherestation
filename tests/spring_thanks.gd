extends "res://tests/express_stage.gd"

func survey_thanks():
	const Solver = preload("res://tests/excursions.gd")
	var changed := 0
	var rerouted := 0
	var improved := 0
	var cases := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			for host in 3:
				c.winter.supplied = [host]
				o.prepare(c,host)
				var ordinary: int = o.target
				var counts := []
				var routes := []
				for source in c.Builders.stops(home,c.built[0],c.built[1]):
					c.builders[0] = source
					o.prepare(c,host,o.Thanks.ID)
					assert(o.lender==source)
					if path in [0,21,63]: assert(o.target==Solver.exhaustive(c,o,o.at,{}))
					var pos: Array = o.at
					var lines := []
					for step in o.target:
						var line: int = o.suggest_from(c,pos)
						var seats: Array = o.riders(c,pos,line)
						if seats.size()==3:
							var towns := []
							for row in seats: towns.append(o.stops[row*6+pos[row]])
							if line<3: assert(line==source and c.built.count(source)>=2 and towns.count(source)==3)
							elif source==host: assert(towns.count(host)==2 and 5-line not in towns)
							else: assert(line==c.orders.corridor(c,host,source) and source in towns and host in towns)
						pos = o.step(pos,seats)
						lines.append(line)
					assert(pos==o.END)
					routes.append(lines)
					counts.append(o.target)
					if o.target<ordinary: improved += 1
					cases += 1
				if counts[0]!=counts[1]: changed += 1
				if routes[0]!=routes[1]: rerouted += 1
	print("Thank-you trains shorter ",improved," of ",cases,", changing crews changed ",changed," of 576 targets")
	print("Different suggested routes ",rerouted)
	assert([cases,improved,changed]==[1152,1101,129])

func run():
	if not render: survey_thanks()
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,1,0,1,2,0,1,2,0]
	c.builders = [0,1,2]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var w = c.winter
	o.begin(c,0,o.Thanks.ID)
	assert(o.host==-1)
	assert(w.assign(c,0,1))
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	game.refresh()
	ui.open("excursions")
	await shot("thanks-offer")
	case_key(KEY_9)
	assert(o.host==-1)
	case_key(KEY_7)
	assert(o.host==0 and o.lender==1 and o.charter==o.Thanks.ID)
	assert(o.riders(c,o.at,3)==[0,1,2])
	var target: int = o.target
	await shot("thanks-outing")
	ui.close()
	var joint = ui.chapter.board.joint
	joint.begin(ui)
	assert(joint.forecast.outings.lender==1)
	for item in joint.offers:
		assert(o.forecast(c,item.plan,item.held).left==item.left)
	ui.open("excursions")
	case_key(KEY_4)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	var view = cab.spring_view
	assert(view.thanks==0 and view.destinations==[1,0,0] and game.cars[2].lender==1)
	for tick in 35: game._process(.04)
	await capture("thanks-coach")
	for i in 3:
		case_key(KEY_1+i)
		assert(cab.label.text==o.Thanks.TALK[0][i])
		for tick in 10: game._process(.04)
		if i==2: await capture("thanks-reply")
	case_key(KEY_P)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving)
	while o.host>=0:
		var saved = reload_game(s).council.outings
		assert(saved.lender==1 and saved.at==o.at and saved.charter==o.Thanks.ID and saved.target==target)
		dispatch(s,o.suggest(c))
	assert(o.gold[0])
	for i in [1,2]:
		assert(w.begin(c,i))
		while w.job>=0:
			w.plan = [w.suggest(w.tracks)]
			dispatch(s,w.plan.front())
		o.begin(c,i,o.Thanks.ID)
		assert(o.lender==[1,0,2][i])
		while o.host>=0: dispatch(s,o.suggest(c))
	var restored = reload_game(s).council.outings
	assert(restored.gold==[true,true,true] and restored.records==[14,14,14])
	o.tickets.earned = 7
	ui.open("excursions")
	await shot("thanks-full")
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	print("Spring thanks tests passed")
	quit()
