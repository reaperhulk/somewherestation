extends "res://tests/acequia.gd"

# Breadth first through the actual boarding menus. The hint solver uses
# packed tickets, so a bad phase transition there would change this par.
func minimum(c,w) -> int:
	var queue := [w.state]
	var seen := {w.state:0}
	for at in queue:
		var distance: int = seen[at]+1
		for after in w.choices(c,at).values():
			if seen.has(after): continue
			if w.home(after): return distance
			seen[after] = distance
			queue.append(after)
	return -1

func survey():
	var c = preload("res://valley_council.gd").new()
	var w = c.coach
	var times := []
	for index in range(12,21):
		var buyer: int = (index-12)/3
		var source: int = (buyer+maxi(1,index%3))%3
		var other: int = 3-buyer-source
		var second: int = other if index%3==0 else source
		c.built = [source,second,buyer,source,second,buyer,source,second,buyer]
		c.winter.supplied = [source,buyer,other]
		c.orders.sent = [[],[],[]]
		c.orders.sent[source].append(buyer)
		assert(not w.works.unlocked(c,index))
		c.orders.sent[second].append(buyer)
		assert(w.works.unlocked(c,index))
		for person in 3:
			var path: Array = w.ROUTES[index][person]
			assert(path.front()==3 and path.back()==person)
			for next in [buyer,-1]:
				assert(preload("res://garden_tickets.gd").line([person,index,person,next]))
		w.begin(c,index)
		assert(w.par==minimum(c,w) and w.par<=w.plan.LIMIT)
		times.append(w.par)
		var start: Array = w.state
		var moved: Array = w.choices(c,start).values().front()
		if index%3==0: assert(moved[4]==1)
		else: assert(moved[4]==source)
		var shared := false
		for step in w.par:
			var hint: Array = w.solve(c,w.state)
			assert(hint[0]==w.par-step)
			w.pending = hint[1]
			w.aboard.clear()
			w.arrive(c,w.line(c,w.state[0],w.pending%4),[])
			if w.aboard.size()>1: shared = true
		assert(w.job==-1 and w.works.gold[index-12] and not w.fair.nights and not w.best.max())
		assert(shared)
		assert(w.works.fee(source,buyer)==(2 if index%3==0 else 4))
		assert(w.works.fee(source,other)==0)
		w.works.best.fill(0)
	print("Nine works evenings ",times)
	c.ditch.best.fill(1)
	c.water.drills.fill(1)
	w.separate_records()
	w.fleet = 7
	w.begin(c,20)
	w.pending = w.solve(c,w.state)[1]
	w.arrive(c,w.line(c,3,w.pending%4),[])
	assert(w.fleet==0 and w.works.previous_fleet==7)
	var restored = w.get_script().new()
	restored.restore(c,w.pack())
	assert(restored.job==20 and restored.state==w.state)
	restored.begin(c,-1)
	assert(restored.fleet==7)
	var broken: Array = w.pack().duplicate(true)
	broken[2] = [46]
	broken[3].fill(1)
	restored.restore(c,broken)
	assert(restored.job<0 and not restored.works.best.max())

func shot(title: String):
	await process_frame
	await process_frame
	print(title," ",ui.sheet.get_parent().size)
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
	await capture(title)

func check_layout(c,w):
	for job in range(12,21):
		w.begin(c,job)
		w.plan.editing = true
		var at: Array = w.state
		for step in w.par:
			if step in [0,13]:
				ui.open("last_coach")
				await process_frame
				await process_frame
				var bounds: Vector2 = ui.sheet.get_parent().size
				assert(bounds.x<=1280 and bounds.y<=720,"%d trip %d %s"%[job,step,bounds])
			var move: int = w.solve(c,at)[1]
			w.plan.steps.append(move)
			at = w.choices(c,at)[move]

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
	setup_year(s)
	var c = s.council
	var w = c.coach
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	ui.open("last_coach")
	case_key(KEY_T)
	assert(ui.page=="works_evenings")
	case_key(KEY_1)
	assert(w.job<0)
	case_key(KEY_O)
	assert(ui.page=="freight_links")
	ui.close()
	for buyer in [0,0,2,2]:
		dispatch(s,1)
		assert(c.orders.settle(s,1,buyer,c.orders.sent[1].size()))
	ui.open("last_coach")
	case_key(KEY_T)
	await shot("works-invites")
	case_key(KEY_1)
	assert(w.job==13)
	await shot("works-extra")
	case_key(KEY_P)
	var steps := []
	var at: Array = w.state
	while not w.home(at):
		var move: int = w.solve(c,at)[1]
		var options: Dictionary = w.choices(c,at)
		case_key(KEY_1+options.keys().find(move))
		steps.append(move)
		assert(w.plan.steps==steps)
		at = options[move]
		if steps.size()==12: await shot("works-timetable")
	assert(w.plan.complete(c))
	await shot("works-overnight")
	ui.close()
	while w.job>=0:
		var to: int = steps.pop_front()
		if w.history.size()==5:
			ui.open("last_coach")
			case_key(KEY_D)
			var cab = game.driver
			assert(cab)
			for tick in 500:
				if not cab.junction: break
				game._process(.03)
			assert(cab.spring_seats.size()==3)
			case_key(KEY_P)
			assert(cab.spring_view and cab.spring_view.garden)
			case_key(KEY_2)
			await capture("works-passengers")
			case_key(KEY_P)
			case_key(KEY_ESCAPE)
			for tick in 3000:
				if not game.moving: break
				game._process(.06)
			assert(not game.moving)
		else:
			w.pending = to
			dispatch(s,w.line(c,w.state[0],to%4))
		if w.history.size()==6 or w.job<0:
			var loaded = reload_game(s).council.coach
			assert(loaded.pack()==w.pack() and loaded.plan.steps==steps and loaded.state==w.state)
	assert(w.works.gold[1] and not w.best.max())
	assert("Ripe peach" in str(s.register.entries[0].notes))
	game.refresh()
	var forge = game.landmarks[0]
	assert(forge.gilt and forge.evening==13)
	ui.chapter.board.visit(ui,0)
	ui.hide()
	await capture("peach-crest")
	ui.show()
	case_key(KEY_E,true)
	assert(ui.page=="evening_carving")
	await shot("peach-memory")
	case_key(KEY_ESCAPE)
	game.reset_view()
	var bill := {}
	s.pair_quote(0,1,bill)
	assert(bill["Works evenings"]==4)
	ui.open("works_evenings")
	await shot("works-earned")
	case_key(KEY_ESCAPE)
	case_key(KEY_1)
	assert(w.job==0 and w.state==w.START)
	assert(reload_game(s).council.coach.pack()==w.pack())
	w.begin(c,-1)
	c.built = [1,2,0,1,2,0,1,2,0]
	c.orders.sent = [[1,2],[0,2],[0,1]]
	ui.open("works_evenings")
	await shot("works-shared")
	case_key(KEY_2)
	assert(w.job==15)
	case_key(KEY_P)
	case_key(KEY_1)
	await shot("works-rotate")
	if not render: await check_layout(c,w)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Works evenings tests passed")
	quit()
