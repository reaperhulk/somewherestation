extends "res://tests/pioneer.gd"

func linked_opening(train: int,first: int):
	var b := 1 if train==3 else 2
	var s = choice(first) if train==3 else alternate(first)
	var flag := Flags.new()
	flag.calls = Flags.offers(s,[b,0])
	assert(s.book_pair(b,0) and s.serve(2) and s.dispatch()>0 and flag.collect(s))
	joint(s,first,b if first==0 else 0)
	assert(("Fence trade opened" if train==3 else "Band supper opened") in str(s.register.entries.front().notes))
	return reload_game(s)

func construction(train: int):
	var quicker := 0
	var changed := 0
	for first in [0,1 if train==3 else 2]:
		var s = linked_opening(train,first)
		var c = s.council
		assert(c.plans.pioneer==train)
		var g = c.plans.Guide.new()
		for home in 3:
			g.town = home
			for target in 3:
				if home==target: continue
				g.target = target
				for partner in [-1,0,1,2]:
					c.plans.partner = partner
					c.plans.pioneer = -1
					var before: Array = g.suggest(s)
					c.plans.pioneer = train
					g.route = g.suggest(s)
					assert(g.route.size()<=before.size() and not g.rehearsal(s).missing(target).max())
					quicker += int(g.route.size()<before.size())
					changed += int(g.route!=before)
		c.home = 0
		c.plans.partner = -1
		for works in [[],[0,0],[1,1],[2,2],[0,0,2,2],[0,1,2,0,1,2,0,1,2]]:
			c.built = works
			for line in 6:
				c.plans.pioneer = -1
				var expected: Array = c.yield_for(line)
				c.plans.pioneer = train
				if works.size()<9:
					if train==3 and line<2: expected[1-line] += 1+int(works.count(1-line)>=2)
					if train==4 and line==4: expected[1] += 2+int(works.count(0)>=2)+int(works.count(2)>=2)
				assert(c.yield_for(line)==expected)
		c.built = []
		var trip := 0 if train==3 else 4
		var total: Array = c.yield_for(trip)
		var notes := []
		c.arrive(s,c.LINES[trip],notes)
		assert(c.stock==total and c.plans.pioneer_note(c,trip) in notes)
	assert(quicker>0 and changed>0)
	print("Opening ",train," shortened ",quicker," and rerouted ",changed," of 48 first works plans")

func run():
	if not render:
		for train in [3,4]: construction(train)
	else:
		game = preload("res://station.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.cover.show_cover()
		await capture("pioneer-intro")
		assert(root.get_visible_rect().encloses(ui.cover.column.get_global_rect()))
		game.free()
		await process_frame
		game = preload("res://station.tscn").instantiate()
		game.service = alternate(0)
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		case_key(KEY_1,true)
		case_key(KEY_M)
		await shot("pioneer-roads")
		for diagram in ui.sheet.find_children("*","Control",true,false):
			if diagram.get_script()!=Survey: continue
			for label in diagram.get_children():
				assert(diagram.get_global_rect().encloses(label.get_global_rect()),label.text)
		for frame in 12: await RenderingServer.frame_post_draw
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Pioneer supplies tests passed")
	quit()
