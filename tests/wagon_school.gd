extends "res://tests/transfer_car.gd"

func shot(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func survey():
	var faster := [0,0]
	var changed := [0,0]
	var maximum := [0,0]
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var times := [[],[]]
			for mask in [0,1<<c.built[0],1<<c.built[1],7]:
				c.shift.school.restore(c,mask)
				assert(not c.shift.school.crews&(1<<home))
				var t = c.tour.get_script().new()
				t.prepare(c)
				for kind in 2:
					t.restart(bool(kind))
					var n: int = t.remaining(t.cursor)
					times[kind].append(n)
					while t.cursor!=[9,9]: assert(t.arrive(c,t.recommended()))
					assert(t.runs.size()==n and t.replay(t.runs)==[9,9])
			for kind in 2:
				var n: Array = times[kind]
				assert(n[0]==n.max() and n[3]==n.min())
				if n[3]<n[0]: faster[kind] += 1
				if n[1]!=n[2]: changed[kind] += 1
				maximum[kind] = maxi(maximum[kind],n[0]-n[3])
	print("192 plans, standard and charter faster ",faster," co-op crew matters ",changed," max savings ",maximum)
	assert(faster.min()>0 and changed.max()>0)

func pickup(city: int,win: bool):
	var s = ui.s
	var c = s.council
	var f = c.shift
	var school = f.school
	var before: int = school.crews
	f.ticket = c.built.find(city)
	var load: Array = f.payload(c)
	game.refresh()
	ui.open("founders_shift")
	if win and city==1: await shot("training-entry")
	case_key(KEY_G)
	assert(ui.page=="wagon_school" and school.pending==-1 and not c.tour.queues[0])
	if win: await shot("training-guild" if c.built[0]==c.built[1] else "training-%d"%city)
	case_key(KEY_ESCAPE)
	assert(ui.page=="founders_shift")
	case_key(KEY_G)
	case_key(KEY_D)
	var cab = game.driver
	assert(cab and school.pending==-1)
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	var trial = cab.pilot
	assert(trial and trial.pickup and trial.workshop==city and not c.first.seals)
	var shown := false
	for tick in 4800:
		if not game.driver: break
		if trial.active() and win:
			if not shown and trial.progress>.29:
				shown = true
				await capture("training-drive-%d"%city)
			match city:
				0:
					if trial.progress>.55 or (trial.progress>.18 and trial.progress<.43):
						if cab.lever!=1: case_key(KEY_RIGHT)
					elif cab.lever!=0: case_key(KEY_UP)
				1:
					if cab.speed>=5. and cab.lever==0: case_key(KEY_RIGHT)
					elif cab.speed<4.2 and cab.lever==1: case_key(KEY_UP)
				2:
					if trial.inside(): case_key(KEY_X)
		elif cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.23: case_key(KEY_SPACE)
		game._process(1./30.)
	home()
	print("Pickup ",city," win ",win," crews ",school.crews," step ",f.step)
	assert(f.step==1 and school.crews==(before|(1<<city) if win else before))
	if win: load[city] += 1
	assert(f.payload(c)==load and not c.first.seals)
	var restored = reload_game(s).council
	assert(restored.shift.school.crews==school.crews,str(c.pack()," saved ",restored.pack()))
	dispatch(s,f.next(c))
	f.clear()
	assert(school.crews==reload_game(s).council.shift.school.crews)

func run():
	if not render: survey()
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
	for city in 3:
		c.home = (city+2)%3
		c.charge = 0
		c.stock = [0,0,0]
		c.built = [city,(city+1)%3] if city else [0,0]
		c.shift.school.crews = 0
		if not render: await pickup(city,false)
		await pickup(city,true)
		if city==0:
			var f = c.shift
			for i in 2:
				f.ticket = i
				assert(f.payload(c)[0]==1)
				ui.open("founders_shift")
				case_key(KEY_G)
				case_key(KEY_D)
				assert(ui.page=="wagon_school" and not game.driver)
				ui.close()
				f.clear()
	c.built.append(c.home)
	await pickup(0,true)
	assert(c.shift.school.crews==5)
	c.built = [2,0,1,2,0,1,0,2,1]
	c.tour.prepare(c)
	assert(c.tour.locals=={0:[2],2:[0]})
	game.refresh()
	ui.open("council")
	await shot("training-tour")
	ui.close()
	while not c.finished(): dispatch(s,c.tour.recommended())
	var saved = reload_game(s).council
	assert(saved.tour.locals==c.tour.locals and saved.finished())
	c.first.seals = 3
	c.peddler.partners = [1,2,0]
	c.yard.host = 2
	c.tour = c.tour.get_script().new()
	c.tour.prepare(c)
	c.tour.restart(true)
	dispatch(s,c.tour.recommended())
	game.refresh()
	ui.open("council")
	await shot("training-full")
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Wagon school tests passed")
	quit()
