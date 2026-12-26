extends "res://tests/pioneer.gd"

func verify(p,c):
	var count := 0
	var pairs := 0
	var sample = p.forecast(c)
	for home in 3:
		sample.home = home
		for line in range(3,6):
			sample.plans.pioneer = line
			var o = sample.outings
			for n in 7:
				sample.built = []
				for i in 6:
					sample.built.append((home+(1 if i<n else 2))%3)
					if i%2: sample.built.append(home)
				for host in 3:
					o.sponsor = -1 if n%2==0 else home
					var offers: Dictionary = p.schools.connections(sample,host)
					for bit in offers:
						var pos: Array = o.at
						var actual := 0
						var served := {}
						for train in offers[bit]:
							var seats: Array = o.riders(sample,pos,train)
							assert(seats)
							actual = o.road_bit(sample,pos,train,seats)
							if actual: served[0 if actual<8 else 1 if actual<64 else 2] = true
							pos = o.step(pos,seats)
						assert(offers[bit].size()+o.distance(sample,pos)==o.target)
						if bit==p.schools.BOTH:
							assert(served.size()==2)
							pairs += 1
						else: assert(bit==actual)
						count += 1
	print("Gold school connections replayed ",count)
	print("School pairs ",pairs)
	assert(count>100 and pairs>0)

func run():
	var s = network(0,1)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	s.fair.opened = true
	ui.chapter.enabled = true
	game.build_shop(4)
	game.refresh()
	var c = s.council
	var p = ui.chapter.board.planner
	p.prepare(ui)
	var start := [1,1,0,2,2,0,1,1,0]
	p.draft = start.duplicate()
	if not render: verify(p,c)
	var before: Array = c.pack().duplicate(true)
	ui.open("works_plan")
	case_key(KEY_C)
	await shot("school-coaches")
	var t := Time.get_ticks_msec()
	case_key(KEY_S)
	print("School forecast ms ",Time.get_ticks_msec()-t)
	assert(ui.page=="school_forecast" and p.schools.host==0)
	assert(p.schools.connections(p.forecast(c),0)[64]==[3,4])
	await shot("school-forecast")
	case_key(KEY_B)
	assert(p.schools.host==1)
	await shot("school-blossom")
	case_key(KEY_D)
	assert(p.schools.host==2)
	case_key(KEY_ESCAPE)
	assert(ui.page=="coach_forecast" and before==c.pack())
	case_key(KEY_S)
	case_key(KEY_4)
	assert(ui.page=="works_plan" and p.draft.count(1)==3 and p.service_edits==["6"])
	case_key(KEY_Z)
	assert(p.draft==start and before==c.pack())
	c.built = start.slice(0,4)
	case_key(KEY_C)
	case_key(KEY_S)
	case_key(KEY_1)
	assert(ui.page=="school_forecast" and p.draft==start)
	await shot("school-fixed")
	case_key(KEY_3)
	assert(p.draft.slice(0,4)==c.built and p.draft.count(1)==2)
	c.built = start.duplicate()
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	var o = c.outings
	o.begin(c,0,o.PIONEER)
	ui.open("excursions")
	await shot("school-both")
	var offer: Array = p.schools.proposal(c)
	assert(offer==[2,[3,3,4,3]])
	print("Proposed path ",offer)
	case_key(KEY_S)
	assert(ui.page=="spring_plan" and o.plan.steps==offer[1])
	assert(reload_game(s).council.outings.plan.steps==offer[1])
	await shot("school-together")
	while o.plan.steps: dispatch(s,o.plan.steps.front())
	assert(c.markets.school_routes==72 and o.tickets.earned&1)
	assert(o.distance(c,o.at)+o.history.size()==o.target)
	if render:
		for frame in 4: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("School forecast tests passed")
	quit()
