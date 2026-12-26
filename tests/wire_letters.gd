extends "res://tests/midnight_wire.gd"

const WireBoard = preload("res://wire_panel.gd")

func compare_tools(c):
	var counts := [0,0,0]
	var built: Array = c.built
	var m = c.midnight
	for order in 64:
		c.built = []
		for i in 6:
			c.built.append(1+((order>>i)&1))
			if i%2: c.built.append(0)
		for watch in [1,2]:
			m.visits = [2,1,0] if watch==1 else [2,1,0,1,0,2]
			for town in 3:
				if not m.offer(c,town,watch*3,town): continue
				var board := WireBoard.new()
				board.prepare(c,town,watch*3)
				var sockets := board.goal.duplicate()
				var normal := board.par
				board.refit(town)
				counts[1+signi(board.par-normal)] += 1
				assert(board.goal==sockets and board.solutions and board.par>0)
				for answer in board.solutions: assert(board.trace(answer)==sockets)
				board.free()
	m.visits = []
	c.built = built
	print("Local tools, fewer / same / more keys ",counts)
	assert(counts==[154,50,28])

func photo(title: String):
	await capture(title)
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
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
	c.built = [2,2,0,1,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.winter.supplied = [2,0,1]
	s.cab_grades = 7
	c.feeders = [-1,0,0]
	for town in [1,2,0]:
		var o = c.outings
		o.begin(c,town,o.Returns.route(c) if town==0 else -1)
		if town==0: dispatch(s,0)
		while o.host>=0: dispatch(s,o.suggest(c))
	finish_seasons(s)
	assert(c.mail.networks[0]>>10==24)
	var m = c.midnight
	if not render: compare_tools(c)
	m.visits = [2,1,0]
	game.build_shop(4)
	game.refresh()
	c.mail.visit(ui)
	case_key(KEY_L)
	case_key(KEY_ENTER)
	assert(ui.page=="wire_letter" and m.letters.current==2 and m.letters.options==[2])
	case_key(KEY_RIGHT)
	assert(m.letters.current==0 and game.night_office.letters.current==0)
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and game.at_night_office())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	var envelope = game.night_office.letters
	envelope.advance(.6)
	click.position = game.camera.unproject_position(envelope.page.global_position)
	for down in [true,false]:
		click.pressed = down
		game._unhandled_input(click)
	assert(ui.page=="wire_letter" and m.letters.current==0)
	case_key(KEY_ESCAPE)
	ui.open("midnight_wire")
	await photo("wire-post")
	case_key(KEY_P)
	assert(m.letters.current==2)
	case_key(KEY_LEFT)
	assert(m.letters.current==1)
	await photo("wire-orchard")
	case_key(KEY_LEFT)
	assert(m.letters.current==0 and m.letters.options==[0,2])
	await photo("wire-signers")
	case_key(KEY_ESCAPE)
	assert(ui.page=="midnight_wire")
	case_key(KEY_P)
	case_key(KEY_RIGHT)
	assert(m.letters.options==[0,2])
	var expected := WireBoard.new()
	expected.prepare(c,0,3)
	expected.refit(2)
	for cancel in [true,false]:
		if not cancel: m.letters.read(ui,0)
		case_key(KEY_2)
		var cab = game.driver
		assert(cab and m.loan<0)
		for tick in 600:
			if not cab.junction: break
			game._process(.04)
		var panel = cab.relay_panel
		assert(panel.mechanism==2 and panel.solutions==expected.solutions and panel.goal==expected.goal)
		if not cancel:
			await capture("wire-borrowed")
			for i in 10:
				var bit: int = panel.suggest(true)
				if bit<0: break
				case_key(KEY_1+bit)
			assert(panel.assisted())
		case_key(KEY_ESCAPE)
		for tick in 3600:
			if not game.driver and not game.moving: break
			game._process(.04)
		assert(not game.driver and not game.moving)
		if cancel: assert(m.borrowed.max()<0 and m.visits.size()==3)
	assert(m.borrowed==[-1,3,-1] and m.gold==8)
	var saved = reload_game(s).council
	assert(saved.midnight.pack()==m.pack())
	var replay := WireBoard.new()
	replay.prepare(saved,0,3)
	assert(replay.mechanism==2 and replay.solutions==expected.solutions)
	assert(not m.offer(c,2,4,2))
	expected.free()
	replay.free()
	var invalid = m.get_script().new()
	invalid.restore(c,[m.visits,8,[[-1,3,6],[-1,1,1]]])
	assert(invalid.borrowed.max()<0)
	ui.open("midnight_wire")
	await photo("wire-after-loan")
	ui.close()
	DirAccess.remove_absolute(slot)
	var later = m.get_script().new()
	later.restore(c,m.pack())
	later.settle(c,2,4,false)
	later.settle(c,1,5,false)
	assert(later.offer(c,0,6,0))
	later.settle(c,0,6,true,0)
	assert(later.borrowed==[-1,3,6] and later.supplier(c,6)==0 and later.supplier(c,3)==2)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	print("Wire letters tests passed")
	quit()
