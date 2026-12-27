extends "res://tests/autumn_mail.gd"

func survey():
	var faster := [0,0,0,0]
	var saved := [0,0,0,0]
	var peak := [0,0,0,0]
	var checked := 0
	for home in 3:
		var c := preload("res://valley_council.gd").new()
		c.home = home
		for order in 64:
			c.built = []
			for i in 6:
				c.built.append((home+1+((order>>i)&1))%3)
				if i%2: c.built.append(home)
			c.winter.supplied = [home,(home+1)%3,(home+2)%3]
			c.outings.sponsor = c.built.front()
			c.water.served = [home]
			var m = c.mail
			var kind: int = c.outings.Special.kind(c)
			for host in 3:
				c.outings.panels = 0
				m.prepare(c,host)
				var ordinary: int = m.target
				assert(m.special==-1)
				c.outings.panels = 1<<host
				m.prepare(c,host)
				assert(m.special==kind and m.target>0 and m.target<=ordinary)
				var gain: int = ordinary-m.target
				faster[kind] += int(gain>0)
				saved[kind] += gain
				peak[kind] = maxi(peak[kind],gain)
				match kind:
					0:
						assert(m.routes[0].has([1,3]) and m.routes[1].has([0,3]))
						assert(m.routes[0].has([2,4]) and m.routes[2].has([0,4]))
						assert(m.step(0,[2,4])&4)
					1:
						assert(m.step(2,[1,5])&16 and not (m.step(2,[0,4])&16))
					2:
						assert(m.step((3<<8)|2,[3,2])>>8==4)
						assert(m.step((2<<8)|2,[3,2])>>8==2)
					3:
						var origin: int = m.signatures[0]
						var edge: Array = m.routes[origin][0]
						assert(edge[0]!=m.DEPOT and m.step(origin,edge)>>8==1)
						assert(m.step(origin,[3,origin])>>8==0)
				if order%16==0:
					for edge in m.routes[3]:
						assert(m.riders.search(m,edge[0],m.START,0)[0]>=m.target)
				checked += 1
	print("Enamel mail ",checked," faster ",faster," saved ",saved," peak ",peak)
	assert(checked==576 and faster.min()>0)

func photo(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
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
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	var o = c.outings
	o.begin(c,1,o.Special.ID)
	while o.host>=0: dispatch(s,o.suggest(c))
	for town in 3:
		c.water.prepare(c,town)
		while c.water.job>=0:
			var w = c.water
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	game.build_shop(4)
	game.refresh()
	var m = c.mail
	assert(m.unlocked(c) and o.panels==2)
	ui.open("autumn_mail")
	await photo("enamel-mail")
	press("Cottonwood")
	assert(m.special==1 and m.networks[1]&m.PANEL)
	await photo("enamel-map")
	case_key(KEY_P)
	# Approach Red Bluff over the canyon without stamping its local.
	for town in [1,2,0]:
		var point: int = m.trace(m.plan).back()
		var index: int = m.routes[point&3].find_custom(func(e):return e[0]==town)
		assert(index>=0)
		case_key(KEY_1+index)
	assert(m.plan==[1,5,4])
	await photo("enamel-pickup")
	var edge := [1,3]
	assert(edge in m.routes[0])
	var from_bluff: int = m.trace(m.plan).back()
	assert(not (from_bluff&4) and m.step(from_bluff,edge)&4)
	press("Clear")
	for i in m.target:
		case_key(KEY_H)
		var at: int = m.trace(m.plan).back()
		var slot_index: int = m.routes[at&3].find_custom(func(e):return e[1]==m.hint)
		assert(slot_index>=0)
		case_key(KEY_1+slot_index)
	assert(m.trace(m.plan).back()==m.END)
	await photo("enamel-route")
	assert(reload_game(s).council.mail.pack()==m.pack())
	# The panel bit is independent of both founding pass bits.
	var trial = m.get_script().new()
	trial.networks[1] = m.networks[1]|(2<<16)
	trial.prepare(c,1,true)
	assert(trial.special==1 and trial.stamp_line==m.seal_line(c,2))
	var forged: Array = m.pack().duplicate(true)
	forged[6][0] |= m.PANEL
	var rejected = m.get_script().new()
	rejected.restore(c,forged)
	assert(rejected.job<0)
	ui.close()
	while m.job>=0:
		m.pending = m.plan.front()
		dispatch(s,m.pending)
	assert(m.gold[1])
	# A panel earned after taking a letter cannot rewrite its timetable.
	m.prepare(c,0)
	var before: int = m.target
	o.begin(c,0,o.Special.ID)
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(o.panels==3 and m.special==-1)
	var resumed = reload_game(s).council.mail
	assert(resumed.gold[1] and resumed.job==0 and resumed.special==-1 and resumed.target==before)
	while m.job>=0:
		m.pending = m.search(m.state)[1]
		dispatch(s,m.pending)
	m.prepare(c,0)
	assert(m.special==-1 and m.target==before)
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Special mail tests passed")
	quit()
