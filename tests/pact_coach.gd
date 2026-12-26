extends "res://tests/tour_crew.gd"

func check_dialogues():
	var lines := {}
	for home in 3:
		for direction in [1,2]:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			var sponsor := (home+1)%3
			var partner: int = (sponsor+direction)%3
			var other := (home+2)%3
			c.built = [sponsor,sponsor,home,other,other,home,sponsor,sponsor,home]
			c.peddler.partners[sponsor] = partner
			var t = c.tour
			t.prepare(c)
			var found := false
			for kind in 2:
				t.select_schedule(bool(kind))
				for i in 8:
					for j in 8:
						t.cursor = [i,j]
						if not t.pact(t.cursor): continue
						assert(t.arrive(c,t.next(t.cursor,1)) and not t.pact_aboard())
						t.cursor = [i,j]
						assert(t.arrive(c,t.next(t.cursor,0)) and t.pact_aboard())
						assert(t.aboard[0][0]==sponsor and t.aboard[1][0]==partner)
						found = true
			assert(found)
			for line in preload("res://tour_stories.gd").PACT[sponsor][partner]:
				lines[line] = true
	assert(lines.size()==12)

func check_carvings():
	# Exercise all six pairs with the three hat styles. The gesture and
	# hat indices must still point at the right seat after trimming the legs.
	for source in 3:
		for stop in 3:
			if source==stop: continue
			for rank in 3:
				var view = preload("res://spring_windows.gd").new()
				view.tour = true
				view.feeder_stop = stop
				view.partners = [stop,source]
				view.pair = [0,1]
				view.build([[stop,rank,0],[source,rank,1]])
				for i in 2:
					var x := -.57+.38*i
					var hand: Array = view.gestures[i]
					assert((hand[3].origin.x-x)*(1-2*i)>0.)
					var parts := [0,0,0,0,0,0,0]
					for piece in view.carvings[i]:
						parts[piece[0]] += 1
						assert(piece[1] in range(view.batches[piece[0]].instance_count))
						assert(absf(piece[2].origin.x-x)<.07)
					assert(parts[view.HEAD]==1 and parts[1]==3 and parts[2]>=5)
					view.speaker = i
					view.conversation_time = 0.
					for frame in 32: view.wave(1./24.)
					assert(not view.lifting.has(true))
				view.free()

func run():
	check_dialogues()
	check_carvings()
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
	c.built = [1,1,0,2,2,0,1,1,0]
	c.peddler.partners = [-1,2,-1]
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	ui.open("council")
	for tick in 18:
		var line: int = t.recommended()
		if t.pact(t.cursor) and line==t.next(t.cursor,0):
			ui.chapter.board.choose(ui,line)
			break
		ui.close()
		dispatch(s,line)
		game.refresh()
		ui.open("council")
	var cab = game.driver
	assert(cab)
	for i in 500:
		if not cab.junction: break
		game._process(.03)
	assert(t.pact_aboard())
	var far: float = game.camera.far
	var pos: float = cab.metres
	case_key(KEY_P)
	var view = cab.spring_view
	assert(view.partners==[1,2] and view.speaker==0 and view.get_child_count()==4)
	var opening_line: String = cab.label.text
	assert("peach crate" in opening_line)
	if render:
		assert(is_equal_approx(game.camera.far,game.distance+.22))
		for level in 3:
			game.quality = level
			game.configure()
			for depth in [far,game.camera.far]:
				game.camera.far = depth
				for frame in 4: await RenderingServer.frame_post_draw
				print("Pact ",level," far ",depth," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," primitives ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
				root.get_texture().get_image().save_png("build/pact-window%d-%s.png"%[level,"full" if depth==far else "close"])
	case_key(KEY_3)
	assert(view.speaker==1 and "summer" in cab.label.text)
	for tick in 6: game._process(.04)
	await capture("pact-reply")
	assert(cab.metres==pos)
	case_key(KEY_1)
	assert(view.speaker==-1 and cab.label.text!=opening_line)
	case_key(KEY_RIGHT)
	assert(view.chosen==1 and "Freight agent" in cab.report.text)
	view.pact_button.pressed.emit()
	assert(cab.label.text==opening_line)
	case_key(KEY_P)
	assert(not cab.spring_view and game.camera.far==far)
	finish_leg()
	game.free()
	await create_timer(.35).timeout
	print("Pact coach tests passed")
	quit()
