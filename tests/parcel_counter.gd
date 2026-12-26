extends "res://tests/town_plans.gd"

func run():
	var valley = preload("res://valley_council.gd").new()
	valley.built = [1,2,0,1,1,0,2,1,0]
	valley.mail.networks[1] = 6<<7
	valley.mail.job = 1
	valley.mail.restore_contracts(valley,[2,0,2])
	assert(valley.mail.contracts==[-1,-1,-1])
	valley.mail.restore_contracts(valley,[-1,2,1])
	assert(valley.mail.contracts==[-1,2,1])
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
	assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_1+m.routes[0].size()-1)
	assert(m.plan==[0,0] and m.trace(m.plan).back()>>8==1)
	ui.close()
	m.pending = 0
	dispatch(s,0)
	ui.open("autumn_mail")
	case_key(KEY_D)
	var cab = game.driver
	for tick in 300:
		if not cab.junction: break
		game._process(.04)
	assert(cab and cab.wagon_trip==[1,0,0])
	assert(m.state>>8==1)
	var before: float = cab.metres
	var camera: Transform3D = game.camera.transform
	var price: int = s.pair_quote(0,1)
	var reverse: int = s.pair_quote(1,0)
	case_key(KEY_K)
	var view = cab.spring_view
	assert(view and view.order.size()==3)
	await capture("parcel-counter")
	case_key(KEY_1+view.order[2])
	assert(not view.stacked)
	for i in 2:
		case_key(KEY_1+view.order[i])
		for frame in 13: game._process(.03)
	assert(m.contracts.max()<0)
	case_key(KEY_K)
	assert(not cab.spring_view and cab.metres==before)
	case_key(KEY_K)
	view = cab.spring_view
	for i in view.order:
		case_key(KEY_1+i)
		for frame in 13: game._process(.03)
	assert(m.contracts==[-1,0,-1] and s.pair_quote(0,1)==price+4 and s.pair_quote(1,0)==reverse)
	await capture("parcel-stack")
	assert(reload_game(s).council.mail.contracts==m.contracts)
	case_key(KEY_ESCAPE)
	assert(cab.metres==before and game.camera.transform.is_equal_approx(camera))
	case_key(KEY_ESCAPE)
	for tick in 3000:
		if not game.moving: break
		game._process(.06)
	assert(m.state>>8==1 and m.state&3==3)
	assert(reload_game(s).council.mail.contracts==m.contracts)
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Parcel counter tests passed")
	quit()
