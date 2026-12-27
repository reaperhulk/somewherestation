extends "res://tests/town_plans.gd"

func click_cue(cab):
	var cue = cab.order.signal_board
	cue.sync()
	assert(cue.is_visible_in_tree())
	var box: Rect2 = cue.get_global_rect()
	assert(root.get_visible_rect().encloses(box) and box.end.y<cab.global_position.y)
	var hit: int = cab.order.hit
	var action: int = cue.action
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = box.get_center()
	for down in [true,false]:
		click.pressed = down
		root.push_input(click,true)
	if action==cue.WHISTLE: assert(cab.order.hit==hit+1)
	else: assert(cab.lever==action)

func drive(town: int,other: int,good: bool):
	var s = ui.s
	var c = s.council
	var rank: int = c.orders.sent[town].size()
	c.orders.offer(ui,town)
	var button = ui.sheet.get_node("Buyer%d"%other)
	assert(c.orders.JOBS[other] in button.text)
	if town==0 and rank==0:
		await process_frame
		await process_frame
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
		await capture("buyer-choice")
	button.pressed.emit()
	var cab = game.driver
	assert(cab)
	var seen := false
	var checked := false
	var dt: float = 1./[12.,30.,60.][rank%3]
	for tick in 5000:
		if not game.driver: break
		if cab.junction:
			game._process(.06)
			continue
		var job = cab.order
		assert(job)
		if not checked:
			case_key(KEY_H)
			assert(not game.order_signals and not job.signal_board.visible)
			case_key(KEY_H)
			assert(game.order_signals and job.signal_board.visible)
			checked = true
			await process_frame
			await process_frame
		assert(job.payment==4+2*c.built.count(other))
		if job.receiving:
			if other!=1: assert(job.marks.size()==2+int(c.built.count(other)>=3 and job.end>35.))
			assert(job.loaded() and job.town==other)
			var lead: float = 2.25 if other==0 else job.radius
			if not seen and job.position_at>=job.marks[0]-lead:
				seen = true
				if good and (town+1)%3==other: await capture("buyer-%d"%other)
		if not job.missed and not job.complete() and (good or not job.receiving):
			var distance: float = job.marks[job.hit]-job.position_at
			if job.receiving and rank==0:
				var cue = job.signal_board
				cue.sync()
				if cue.urgent and not cue.held: click_cue(cab)
			else:
				match job.town:
					0:
						if cab.lever!=job.required(job.hit) and (job.required(job.hit)==0 or distance<1.4):
							case_key(KEY_RIGHT if job.required(job.hit) else KEY_UP)
					1:
						if distance<.35 and cab.lever!=2: case_key(KEY_SPACE)
					2:
						if distance<.65: case_key(KEY_X)
		if job.loaded() and cab.speed==0. and cab.target-cab.metres>3.: case_key(KEY_UP)
		if cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.19: case_key(KEY_SPACE)
		game._process(dt)
	for tick in 900:
		if not game.moving: break
		game._process(.08)
	assert(not game.moving and not game.driver and seen)
	assert(c.orders.sent[town].size()==rank+1 and c.orders.sent[town].back()==other)
	var entry: Dictionary = s.register.entries[0]
	assert(entry.charges.get("Buyer’s request",0)==(4+2*c.built.count(other) if good else 0))
	print("Buyer ",town," to ",other," ",rank," ",good," ",entry.charges.get("Buyer’s request",0))

func run():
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
	assert(c.found(s,0))
	c.built = [1,2,0,1,2,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	for town in 3:
		await drive(town,(town+1)%3,true)
		if not render:
			await drive(town,(town+2)%3,true)
			await drive(town,(town+1)%3,false)
	var resumed = reload_game(s)
	assert(resumed.council.orders.sent==c.orders.sent and resumed.funds==s.funds)
	if not render:
		# Exercise both high-rank steam and whistle patterns, and a
		# receiving town with no workshop to pay a growth premium.
		for town in 3:
			c.home = (town+1)%3
			c.built = [town,town,c.home,town,town,c.home,town,town,c.home]
			c.orders.sent = [[],[],[]]
			c.orders.sent[town] = [c.home,c.home,c.home,c.home]
			c.tour = c.tour.get_script().new()
			c.tour.linked[town] = 4
			c.tour.prepare(c)
			while not c.finished(): dispatch(s,c.tour.recommended())
			game.build_shop(4)
			game.refresh()
			await drive(town,(town+2)%3,true)
			await drive(town,c.home,true)
	game.free()
	await create_timer(.4).timeout
	print("Buyer run tests passed")
	quit()
