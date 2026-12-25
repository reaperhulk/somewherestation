extends "res://tests/council.gd"

func audit():
	var routes := {}
	var span := []
	var letters := {}
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var t = c.tour
			t.prepare(c)
			letters[t.letter(c)] = true
			var optimum: int = t.remaining([0,0])
			var signature := []
			for call in t.queues[0]: signature.append(call[0])
			routes[str(home)+str(signature)] = true
			for j in 18:
				if c.finished(): break
				var lines: Array = c.suggestions(null)
				assert(t.recommended() in lines and t.arrive(c,t.recommended()))
			assert(c.finished() and t.runs.size()==optimum and t.bonus()==18-optimum)
			span.append(optimum)
			var best: Array = t.record.duplicate()
			t.restart()
			for j in 18:
				if c.finished(): break
				assert(t.arrive(c,c.suggestions(null).back()))
			assert(c.finished() and t.record==best)
	print("Closing tour    ",routes.size()," guest timetables    ",span.min()," to ",span.max()," optimal departures")
	assert(routes.size()==192 and letters.size()==12)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	audit()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	ui.chapter.enabled = true
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [2,1,0,1,1,0,2,1,0]
	var t = c.tour
	game.refresh()
	assert(ui.chapter.keys.size()==2)
	ui.chapter.council_button.pressed.emit()
	await capture("closing-tour")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	press("Ask the dispatcher")
	assert(ui.sheet.get_node("Advice").disabled)
	var line: int = t.recommended()
	press("Drive "+c.NAMES[line])
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 800:
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(t.runs==[line])
	for i in 6:
		if not i in t.choices(c):
			dispatch(s,i)
			assert(t.runs==[line])
			break
	while t.choices(c).size()==2: dispatch(s,t.recommended())
	game.refresh()
	await capture("shared-run")
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.council.tour.cursor==t.cursor)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	data.erase_section_key("station","closing_tour")
	for n in [1,4]:
		var saved: Array = c.pack()
		saved[4] = n
		data.set_value("station","council",saved)
		assert(data.save(slot)==OK and copy.try_restore(slot)==1)
		assert(copy.council.tour.legacy and copy.council.finished()==(n==4))
		if n==1: assert(copy.council.suggestions(copy)==[c.itinerary()[1]])
	for bad in [[[8],[]],[[null],[1]],["bad",[]],[[],[1]]]:
		data.set_value("station","closing_tour",bad)
		assert(data.save(slot)==OK and copy.try_restore(slot)==1)
		assert(not copy.council.finished() and not copy.council.tour.bonus())
	while not c.finished(): dispatch(s,t.recommended())
	assert(t.bonus()>0 and t.runs.size()==t.remaining([0,0]))
	var receipt := {}
	s.pair_quote(0,0,receipt)
	assert(receipt.get("Shared trains")==t.bonus())
	game.refresh()
	ui.chapter.council_button.pressed.emit()
	await capture("closing-letter")
	press("Run another tour")
	assert(not c.finished() and t.runs.is_empty() and t.bonus()>0)
	assert(s.save_game(slot,1)==OK and copy.try_restore(slot)==1)
	assert(copy.council.tour.bonus()==t.bonus() and not copy.council.finished())
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Closing tour tests passed")
	quit()
