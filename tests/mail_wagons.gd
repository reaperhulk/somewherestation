extends "res://tests/town_plans.gd"

func survey():
	var saved := [0,0]
	var changed := [0,0]
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.water.served = [home]
			c.outings.sponsor = c.built[0]
			c.winter.supplied = [home,c.built[0],3-home-c.built[0]]
			var m = c.mail
			var kind := int(c.built[0]!=c.built[1])
			for town in 3:
				c.shift.school.crews = 0
				m.prepare(c,town)
				var old: int = m.target
				c.shift.school.restore(c,7)
				m.prepare(c,town)
				assert(m.target>0 and m.target<=old)
				for edge in m.routes[m.DEPOT]:
					assert(m.riders.search(m,edge[0],m.START,0)[0]>=m.target)
				if m.target<old:
					changed[kind] += 1
					saved[kind] += old-m.target
	print("Guild and co-op faster letters ",changed," trains saved ",saved)
	assert(changed.min()>0)

func mixed():
	var c = preload("res://valley_council.gd").new()
	c.home = 0
	c.built = [1,2,0,1,2,0,2,1,0]
	c.water.served = [0,1,2]
	c.outings.sponsor = 0
	c.winter.supplied = [0,1,2]
	c.outings.cards.mailed[0] = 5
	c.tour.post = 3
	var m = c.mail
	c.shift.school.restore(c,2)
	m.prepare(c,0)
	assert(m.meets==[0,4,0] and m.clerk==0 and m.links==3)
	assert(m.wagon(2)==1 and m.wagon(0)==-1)
	var first: int = m.step(m.START,[0,0])
	assert(first==(5<<5|4))
	c.shift.school.restore(c,6)
	var restored = m.get_script().new()
	restored.restore(c,m.pack())
	assert(restored.meets==m.meets and restored.target==m.target)
	m.prepare(c,1)
	assert(m.meets==[0,4,2] and m.wagon(1)==2 and m.wagon(0)==-1)

func run():
	mixed()
	if not render: survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.shift.school.restore(c,7)
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	var m = c.mail
	for town in [0,1,2]:
		assert(not m.unlocked(c))
		c.water.prepare(c,town)
		while c.water.job>=0:
			var w = c.water
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	assert(m.unlocked(c))
	game.build_shop(4)
	game.refresh()
	var legacy = m.get_script().new()
	c.shift.school.crews = 0
	legacy.prepare(c,0)
	c.shift.school.restore(c,7)
	m.restore(c,legacy.pack())
	assert(m.job==0 and not m.meets.max() and m.target==legacy.target)
	m.job = -1
	m.prepare(c,0)
	assert(m.meets==[0,5,0])
	ui.open("autumn_mail")
	case_key(KEY_P)
	case_key(KEY_1)
	assert(m.plan==[0] and m.wagon(m.trace(m.plan).back())==1)
	await capture("mail-wagon")
	assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_1+m.routes[0].size()-1)
	assert(m.plan==[0,0] and m.trace(m.plan).back()>>8==1)
	var copy = reload_game(s).council.mail
	assert(copy.pack()==m.pack() and copy.meets==m.meets)
	ui.close()
	for i in 2:
		m.pending = 0
		dispatch(s,0)
	assert(m.state>>8==1 and m.state&3==3)
	assert(reload_game(s).council.mail.state==m.state)
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	assert(reload_game(s).council.mail.best==m.best)
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Mail wagons tests passed")
	quit()
