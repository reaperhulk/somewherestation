extends "res://tests/pioneer.gd"

func verify_exchange(c):
	var m = c.markets
	var offered := false
	for route in m.comparison.find_roads(c):
		if route.bit!=64: continue
		assert(route.coach==c.outings.PIONEER and route.host==0 and route.steps==[3,4] and route.extra==0)
		offered = true
	assert(offered)
	m.prepare(c)
	for day in [2,3]:
		var warehouse := 0 if day==2 else 2
		assert(m.requests[day]==2 and m.search(day,warehouse,m.opening,2)[0]==10)
		m.school_routes = 64
		assert(m.search(day,warehouse,m.opening,2)[0]==9)
		m.school_routes = 0
	c.built[0] = 2
	c.built[1] = 2
	c.built[6] = 2
	assert(not c.plans.school_supplier(c,2,1))
	assert(not c.plans.school_supplier(c,0,2))

func run():
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	c.built = [1,1,0,2,2,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	if not render: verify_exchange(reload_game(s).council)
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	o.begin(c,0,o.PIONEER)
	ui.open("excursions")
	case_key(KEY_4)
	var cab = game.driver
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	case_key(KEY_P)
	assert(cab.spring_view.pioneer==3 and cab.spring_view.destinations==[1,0,1])
	var view = cab.spring_view
	assert(o.invitation.seat==1 and o.invitation.school==2 and o.invitation.source==0)
	assert(not c.plans.linked(0,2) and not c.markets.accepts(2,0))
	await capture("school-call")
	case_key(KEY_F)
	assert(view.chosen==1 and not view.request_button.disabled)
	assert("lanterns" in cab.label.text and "brake" in cab.report.text)
	await capture("school-invite")
	o.plan.steps = [0]
	case_key(KEY_F)
	assert(o.plan.steps==[0])
	o.plan.clear()
	case_key(KEY_F)
	assert(o.plan.steps==[4] and view.request_button.disabled)
	assert(reload_game(s).council.outings.plan.steps==[4])
	await capture("school-promised")
	case_key(KEY_P)
	case_key(KEY_ESCAPE)
	for i in 1600:
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(not game.moving and not game.driver)
	ui.open("excursions")
	await shot("school-introduction")
	case_key(KEY_P)
	await shot("school-train")
	assert(o.plan.ready(c))
	var diverted = reload_game(s)
	assert(diverted.council.outings.tickets.pending==3)
	dispatch(diverted,3)
	assert(diverted.council.outings.tickets.earned&1)
	assert(not diverted.council.markets.accepts(2,0) and not diverted.council.outings.plan.steps)
	case_key(KEY_D)
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for i in 1600:
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(not (o.tickets.earned&1))
	assert(c.markets.school_routes==64 and "Silver Bend school" in str(s.register.entries[0].notes))
	assert(c.markets.parcel([7,0],2)==0)
	assert(c.markets.parcel_note([7,0],2)=="School accepts tin in place of cloth")
	assert(not o.plan.steps and reload_game(s).council.markets.school_routes==64)
	assert(s.save_game(slot,1)==OK)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	data.erase_section_key("station","school_routes")
	assert(data.save(slot)==OK)
	var replayed := Service.new()
	assert(replayed.try_restore(slot)==1 and replayed.council.markets.school_routes==64)
	while o.host>=0: dispatch(s,o.suggest(c))
	var restored = reload_game(s)
	assert(restored.council.markets.school_routes&64)
	restored.council.markets.school_routes = 0
	restored.council.outings.records[0] = -1
	restored.council.markets.restore_roads(restored.council,64)
	assert(restored.council.markets.accepts(2,0))
	if render:
		for frame in 4: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("School invites tests passed")
	quit()
