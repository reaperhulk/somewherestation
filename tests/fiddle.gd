extends "res://tests/tour_loans.gd"

func run():
	for line in ([4] if render else [4,5]):
		await trip(line)
	print("Fiddle tests passed")
	quit()

func trip(line: int):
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
	assert(c.found(s,line-4))
	c.built = [2,2,0,2,1,0,1,1,0] if line==4 else [2,2,1,2,2,1,2,2,1]
	c.first.seals = 7^(1<<c.built[0])
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var o = c.outings
	assert(w.begin(c,2))
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	w.restore_fiddle(c,[line,4])
	assert(w.fiddle_line<0)
	o.begin(c,6-line,o.relief_route(c))
	dispatch(s,line)
	assert(w.fiddle_line==line and not w.verse)
	assert(reload_game(s).council.winter.fiddle_line==line)
	game.refresh()
	ui.open("winter")
	await shot("fiddle-offer")
	case_key(KEY_G)
	var dock = game.visit_dock
	assert(dock and dock.showing)
	for v in 3:
		case_key(KEY_1)
		assert(dock.index==0)
		for tick in 110: game._process(.04)
		assert(not dock.showing)
		if v==0:
			case_key(KEY_1+(dock.phrase.front()+1)%3)
			assert(not dock.index)
			case_key(KEY_SPACE)
			for tick in 20: game._process(.04)
			await capture("fiddle-song")
			for tick in 75: game._process(.04)
		for note in dock.phrase:
			var tap := InputEventMouseButton.new()
			tap.position = game.camera.unproject_position(dock.bells[note].global_position)
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.pressed = true
			game._unhandled_input(tap)
		assert(w.verse==v+1 and reload_game(s).council.winter.verse==v+1)
	await capture("fiddle-earned")
	case_key(KEY_ENTER)
	assert(not game.visit_dock)
	w.credit = false
	dispatch(s,9-line)
	assert(not w.credit)
	dispatch(s,line)
	assert(w.credit and reload_game(s).council.winter.credit)
	for town in [0,1]:
		assert(w.begin(c,town))
		while w.job>=0:
			w.plan = [w.suggest(w.tracks)]
			dispatch(s,w.plan.front())
	assert(not w.credit)
	dispatch(s,line)
	assert(not w.credit)
	for i in 3:
		for j in 3:
			var receipt := {}
			s.pair_quote(i,j,receipt)
			assert(receipt.get("Fiddle concert",0)==(3 if i==2 and c.orders.corridor(c,i,j)==line else 0))
	# Short llvmpipe captures need the same warmup as the desk gallery.
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for frame in 5: await RenderingServer.frame_post_draw
	await process_frame
	DirAccess.remove_absolute(slot)
