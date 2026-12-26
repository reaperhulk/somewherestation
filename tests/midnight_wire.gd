extends "res://tests/town_plans.gd"

func setup_year(s,stop_before_mail := false,coop := false):
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,2,0,1,1,0,1,1,0] if coop else [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	for town in [1,2,0]:
		c.outings.begin(c,town)
		while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	finish_seasons(s,stop_before_mail)

func finish_seasons(s,stop_before_mail := false):
	var c = s.council
	for town in [0,1,2]:
		c.water.prepare(c,town)
		while c.water.job>=0:
			var w = c.water
			w.pending = w.search(w.tanks,w.goal)[w.goal][1]
			dispatch(s,w.line(c,w.pending))
	if stop_before_mail: return
	for town in [2,0,1]:
		assert(not c.midnight.unlocked(c))
		c.mail.prepare(c,town)
		while c.mail.job>=0:
			c.mail.pending = c.mail.search(c.mail.state)[1]
			dispatch(s,c.mail.pending)

func ride(slot: int,town: int,cancel := false):
	var s = game.service
	var m = s.council.midnight
	var before: Array = m.visits.duplicate()
	if slot<before.size(): m.start(ui,town,slot)
	else: case_key(KEY_1+town)
	var cab = game.driver
	assert(cab)
	for tick in 600:
		if not cab.junction: break
		game._process(.04)
	var panel = cab.relay_panel
	assert(panel and panel.index==slot and panel.town==town)
	var pos: float = cab.metres
	for tick in 55: game._process(.05)
	case_key(KEY_ENTER)
	assert(not panel.sent and cab.metres==pos)
	if not cancel:
		case_key(KEY_1)
		assert(panel.setting==1)
		case_key(KEY_X)
		assert(not panel.setting)
		case_key(KEY_H)
		if slot in [0,4,8]:
			await capture("wire-%d"%slot)
			if render:
				assert(root.get_visible_rect().encloses(cab.get_global_rect()))
				assert(cab.label.size.x+cab.report.size.x<=cab.size.x)
		if slot in [4,8]:
			case_key(KEY_2)
			assert(panel.crossed(panel.setting)==(3 if slot==4 else 130))
			case_key(KEY_H)
			await capture("wire-key-%d"%slot)
			case_key(KEY_X)
		for step in 10:
			var bit: int = panel.suggest()
			if bit<0: break
			if step==0 and render:
				var tap := InputEventMouseButton.new()
				tap.pressed = true
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.position = panel.centre(bit)
				panel._gui_input(tap)
			else: case_key(KEY_1+bit)
		assert(not panel.send.disabled and panel.trace(panel.setting)==panel.goal)
		if slot==8: await capture("wire-joined")
		if slot==2:
			assert(panel.assisted() and panel.relief=="Cottonwood")
			await capture("wire-relief")
			case_key(KEY_ESCAPE)
			assert(not game.driver and m.gold&4)
		else:
			if slot==1: assert(not panel.assisted())
			case_key(KEY_ENTER)
		assert(panel.sent)
		if slot==3: assert(reload_game(s).council.midnight.visits==m.visits)
	if cancel or (slot==1 and before.size()==1): case_key(KEY_ESCAPE)
	for tick in 3600:
		if not game.driver and not game.moving: break
		if game.driver and cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.22: case_key(KEY_SPACE)
		game._process(.04)
	assert(not game.driver and not game.moving)
	if cancel: assert(m.visits==before)
	else:
		assert(m.visits[slot]==town and game.wire_lamps.order==m.visits)
		assert(bool(m.gold&(1<<slot))==(slot!=1 or before.size()>1))

func check_links():
	for n in [7,9]:
		for town in 3:
			var panel = preload("res://wire_panel.gd").new()
			panel.mechanism = town
			for i in n: panel.links[1<<i] = panel.linkage(i,n)
			assert(panel.crossed(2)==[6,3,2|(1<<(n-2))][town])
			assert(panel.crossed(1<<(n-1))==((1<<n)-1 if town==1 else 1<<(n-1)))
			var seen := {}
			for keys in 1<<n:
				var wires: int = panel.crossed(keys)
				assert(wires in range(1<<n) and not seen.has(wires))
				seen[wires] = true
			panel.free()

func sweep():
	check_links()
	var boards := [0,0,0]
	var linked := [0,0,0]
	var unique := {}
	var changes := 0
	var depth := []
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.winter.supplied = [2,0,1]
			c.outings.sponsor = 1
			c.water.served = [0,1,2]
			c.mail.delivered = [2,0,1]
			for i in 9:
				var panel = preload("res://wire_panel.gd").new()
				var town := (i+home)%3
				panel.prepare(c,town,i)
				assert(panel.pairs.size()==5+2*(i/3) and panel.solutions and panel.goal!=panel.start)
				unique[[panel.start,panel.goal,panel.pairs,panel.mechanism]] = true
				if i>=3:
					var maker: int = c.built[3*(i/3)]
					assert(panel.mechanism==maker)
					boards[maker] += 1
					if panel.solutions.all(func(k): return panel.crossed(k)!=k): linked[maker] += 1
				else: assert(panel.mechanism==-1)
				var taps := 0
				while panel.setting not in panel.solutions:
					var bit: int = panel.suggest()
					assert(bit>=0 and taps<9)
					panel.setting ^= 1<<bit
					taps += 1
				assert(panel.trace(panel.setting)==panel.goal)
				assert(taps==panel.par)
				depth.append(taps)
				panel.setting = (1<<panel.pairs.size())-1
				for move in panel.pairs.size():
					var next: int = panel.suggest(true)
					if next<0: break
					panel.setting ^= 1<<next
				assert(panel.setting in panel.solutions and panel.distance(panel.setting)==panel.par)
				if i==3:
					var alternate = panel.get_script().new()
					c.midnight.visits.reverse()
					alternate.prepare(c,town,i)
					if alternate.pairs!=panel.pairs or alternate.goal!=panel.goal: changes += 1
					c.midnight.visits.reverse()
					alternate.free()
				c.midnight.visits.append(town)
				panel.free()
	print("Watch equipment ",boards," no solo solution ",linked)
	assert(linked.min()>0)
	assert(changes>0 and unique.size()>100)
	print("Midnight wire ",depth.size()," boards, ",unique.size()," distinct, ",depth.min()," to ",depth.max()," throws, ",changes," changed by previous stop")

func run():
	if not render: sweep()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	game.build_shop(4)
	game.refresh()
	var m = s.council.midnight
	assert(ui.chapter.keys.front()==-11)
	ui.open("council")
	await capture("wire-council")
	press("Midnight wire")
	await capture("wire-start")
	await ride(0,0,true)
	for i in 9:
		case_key(KEY_1)
		assert(ui.page=="midnight_wire")
		await ride(i,[2,1,0,0,1,2,1,2,0][i])
	assert(m.gold==509 and game.sunset and not m.celebration)
	ui.open("midnight_wire")
	await ride(1,1)
	assert(m.gold==511 and m.bonus(1)==3)
	var saved = reload_game(s)
	assert(saved.council.midnight.gold==511 and saved.council.midnight.visits==m.visits)
	assert(saved.register.entries[0].charges["Smooth stop"]==6)
	for bad in [[0,0],[1,2,3],[-1],[true],range(10)]:
		var test = m.get_script().new()
		test.restore(s.council,[bad,1])
		assert(not test.visits and not test.gold)
	ui.open("midnight_wire")
	await capture("wire-finish")
	press("See the depot lamps")
	game.advance_light(3.)
	ui.hide()
	await capture("wire-lamps")
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	await create_timer(.4).timeout
	print("Midnight wire tests passed")
	quit()
