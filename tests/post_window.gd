extends "res://tests/tour_crew.gd"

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
	c.built = [1,2,0,1,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var o = c.outings
	var seen := []
	# The apprentices write on the last ride of Apple blossom day.
	var blossom := [3,4,5,5,3,3,5,0,3]
	for town in 3:
		o.begin(c,town,o.Pass.ID)
		o.cards.wanted = 7
		while o.host>=0:
			var line: int = blossom[o.history.size()] if town==1 else o.cards.solve(c,o,o.at,o.cards.wanted)[1]
			assert(line>=0)
			var seats: Array = o.riders(c,o.at,line)
			if not (o.cards.wanted&o.cards.stamp(c,o,o.at,line,seats)):
				dispatch(s,line)
				assert(o.writer==-1 and o.post_card==-1)
				continue
			var leaf: int = 3*town+line-3
			var site: int = o.cards.site(town,line-3)
			var writer: int = seats.find(site/3)
			game.refresh()
			ui.open("excursions")
			case_key(KEY_1+line)
			var cab = game.driver
			assert(cab)
			for tick in 500:
				if not cab.junction: break
				game._process(.03)
			assert(o.post_card==leaf and o.writer==writer and leaf not in seen)
			seen.append(leaf)
			if leaf==3: assert(o.host==-1 and o.cards.has_card(leaf))
			print("Card ",leaf," seat ",writer," of ",seats.size()," final ",o.host<0)
			var pos: float = cab.metres
			var near: float = game.camera.near
			case_key(KEY_P)
			var view = cab.spring_view
			assert(view and view.chosen==writer and view.card_button and view.get_child_count()==4)
			for style in view.styles: assert(view.styles.count(style)==1)
			if leaf in [0,3,4,5,7]: await capture("post-writer-%d"%leaf)
			case_key(KEY_M)
			assert(view.letter and view.letter.id==leaf and view.letter.mailed and o.parties[site] in view.letter.signature)
			for tick in 5: game._process(.04)
			if leaf in [0,3,4,5,7]: await capture("post-read-%d"%leaf)
			if render:
				assert(root.get_visible_rect().encloses(view.letter.get_global_rect()))
				assert(view.controls.get_global_rect().end.x<=1280)
			case_key(KEY_ESCAPE)
			assert(not view.letter and view.chosen==writer)
			view.card_button.pressed.emit()
			case_key(KEY_RIGHT)
			assert(not view.letter and view.chosen==(writer+1)%seats.size())
			case_key(KEY_M)
			assert(view.letter and view.chosen==writer and cab.metres==pos)
			case_key(KEY_P)
			assert(not cab.spring_view and not view.letter and game.camera.near==near)
			finish_leg()
			if ui.page: ui.close()
	assert(seen.size()==9 and o.cards.total()==9)
	var saved = reload_game(s).council.outings
	assert(saved.cards.total()==9 and saved.writer<0)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Post window tests passed")
	quit()
