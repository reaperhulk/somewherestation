extends "res://tests/music_opening.gd"

func survey():
	var faster := 0
	var largest := 0
	var count := 0
	for path in 64:
		var c = preload("res://valley_council.gd").new()
		c.home = 0
		for i in 6:
			c.built.append(1+((path>>i)&1))
			if i%2: c.built.append(0)
		if mini(c.built.count(1),c.built.count(2))<2: continue
		c.winter.supplied = [2,0,1]
		c.water.served = [0,1,2]
		c.feeders = [-1,0,0]
		var m = c.mail
		for town in 3:
			var o = c.outings
			o.sponsor = town
			m.prepare(c,town)
			var old: int = m.target
			m.job = -1
			o.prepare(c,town,o.Returns.route(c))
			while o.host>=0: o.arrive(c,o.suggest(c),[])
			m.prepare(c,town)
			assert(m.target<=old)
			count += 1
			if m.target<old: faster += 1
			assert(o.best[town])
			largest = maxi(largest,old-m.target)
			m.job = -1
	print("Mail survey ",count," faster ",faster," largest saving ",largest)
	assert([count,faster,largest]==[150,58,3])

func run():
	if not render: survey()
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [2,2,0,1,1,0,1,1,0]
	s.cab_grades = 7
	c.feeders = [-1,0,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	# Isolate the spring connection from tour awards and school wagons.
	c.tour.post = 0
	c.shift.school.crews = 0
	game.build_shop(4)
	game.refresh()
	c.winter.supplied = [2,0,1]
	var o = c.outings
	o.begin(c,0,o.Returns.route(c))
	ui.open("excursions")
	await shot("spring-signers")
	ui.close()
	assert(o.signers==[0,0,0])
	dispatch(s,0)
	assert(o.signers==[24,0,0])
	assert(reload_game(s).council.outings.signers==o.signers)
	while o.host>=0: dispatch(s,o.suggest(c))
	c.feeders = [-1,2,1]
	var forecasts: Array = c.water.mail_costs(c)
	for town in 3:
		c.water.prepare(c,town)
		while c.water.job>=0:
			var w = c.water
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	var m = c.mail
	assert(m.unlocked(c))
	for office in 3: assert(forecasts[0][office]==m.forecast(c,office))
	var old = m.get_script().new()
	old.networks[0] = m.network(c,0)&1023
	old.prepare(c,0,true)
	var legacy = m.get_script().new()
	legacy.restore(c,old.pack())
	assert(legacy.target==old.target and legacy.alternate(m.START)<0)
	ui.open("autumn_mail")
	await shot("signer-letters")
	press("Red Bluff")
	assert(m.job==0 and m.junctions==[-1,0,0])
	print("Night shift ",old.target," to ",m.target)
	assert(old.target==9 and m.target==7)
	await shot("signer-map")
	case_key(KEY_P)
	case_key(KEY_1)
	assert(m.trace(m.plan).back()>>8==1)
	await shot("signer-plan")
	ui.close()
	m.pending = 0
	dispatch(s,0)
	assert(m.state>>8==1 and m.alternate(m.state)==0)
	var resumed = reload_game(s).council
	assert(resumed.mail.pack()==m.pack() and resumed.mail.junctions==m.junctions)
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	assert(m.gold[0] and reload_game(s).council.mail.gold[0])
	m.prepare(c,1)
	assert(m.junctions==[-1,-1,-1])
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	print("Spring signers tests passed")
	quit()
