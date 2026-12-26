extends "res://tests/winter_visits.gd"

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
	game.build_shop(4)
	for town in 3:
		var c = s.council
		c.home = (town+2)%3
		c.built = [town,town,c.home,(town+1)%3,(town+1)%3,c.home,town,town,c.home]
		c.tour = c.tour.get_script().new()
		c.tour.prepare(c)
		c.tour.cursor = [9,9]
		c.tour.charter_record = [1]
		c.tour.reunions.earned = 128
		var w = c.winter
		w.supplied = [town]
		game.fit_works()
		game.refresh()
		ui.open("winter")
		assert(w.reunion==[town,c.home])
		case_key(KEY_7+town)
		case_key(KEY_TAB)
		game.update_view()
		var box = game.reunion_box
		assert(box and not box.is_processing() and cost(box)[0]==2)
		print("Reunion box ",town," batches and pieces ",cost(box))
		var before: Array = w.pack().duplicate(true)
		if town==1: await capture("tin-before")
		case_key(KEY_SPACE)
		assert(box.running and box.is_processing())
		box.set_process(false)
		box._process(box.STEP*.5)
		if town==1: await capture("tin-trade")
		box._process(3.*box.STEP)
		assert(not box.running and box.reversed)
		for i in 3:
			var a: int = box.order[i]
			var part = box.pieces[a][0]
			if render: assert(box.batches[5].get_instance_transform(part[1]).origin.is_equal_approx(box.origin[i+3]))
		await capture("tin-%d"%town)
		box.key.pressed.emit()
		assert(box.running)
		for i in 220:
			if box.running: box._process(1./60.)
		for piece in box.pieces:
			var item = piece.front()
			if render: assert(box.batches[5].get_instance_transform(item[1]).is_equal_approx(item[2]))
		assert(not box.reversed and not box.is_processing() and w.pack()==before)
		case_key(KEY_P)
		assert(box.playing and not box.running and box.panel.visible)
		var tin = box.puzzle
		assert(tin.distances.size()==720)
		for at in tin.hints:
			var next: Array = tin.step(at,tin.hints[at])
			assert(tin.distances[next]==tin.distances[at]-1)
			for a in 4: assert(tin.distances[tin.step(at,a)]>=tin.distances[at]-1)
		if town==1: await capture("tin-first")
		case_key(KEY_1)
		box.slide(1.)
		var saved = tin.get_script().new()
		saved.restore(box.order,tin.pack())
		assert(saved.board==tin.board and saved.moves==[0])
		case_key(KEY_Z)
		box.slide(1.)
		assert(tin.board==tin.starts[0] and not tin.moves)
		var pars := []
		for stage in tin.COUNT:
			var par: int = tin.distances[tin.starts[stage]]
			pars.append(par)
			case_key(KEY_H)
			assert(box.result.text.begins_with("Try"))
			if town==1 and stage==1: await capture("tin-hint")
			for i in par:
				case_key(KEY_1+tin.hints[tin.board])
				assert(box.running)
				box.slide(2.)
			assert(tin.mark(stage)==2 and tin.board==tin.GOAL)
			if town==1 and stage==6: await capture("tin-gold")
			case_key(KEY_N)
		print("Tin par ",town," ",pars)
		saved.restore(box.order,tin.pack())
		assert(saved.records==tin.records and saved.level==0)
		assert(w.pack()==before)
		case_key(KEY_P)
		assert(not box.playing)
		w.tin = tin.get_script().new()
		if town==0:
			box.strip.get_child(0).get_child(2).pressed.emit()
			assert(not game.reunion_box)
			case_key(KEY_TAB)
		if town==2:
			game.reset_view()
			assert(not game.reunion_box)
		else:
			case_key(KEY_ENTER)
			assert(not game.reunion_box and ui.page=="winter" and ui.controls.get_node("StationDock").visible)
			ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.porch_music.silence()
	game.free()
	await create_timer(.35).timeout
	print("Reunion box tests passed")
	quit()
