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
	assert(ui.sheet.get_node("TourBoard").advice.text!="Ask the dispatcher")
	var board = ui.sheet.get_node("TourBoard")
	assert(board.cell(Vector2(0,0))==-1 and board.cell(board.origin(17)+Vector2.ONE)==17)
	assert(board._get_tooltip(board.origin(0)).contains("Track hands"))
	case_key(KEY_2)
	assert(t.plan==[1] and t.cursor==[0,0] and t.runs.is_empty())
	case_key(KEY_Z)
	assert(not t.plan)
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = board.origin(0)+Vector2.ONE
	board._gui_input(click)
	case_key(KEY_2)
	assert(t.plan==[2,1] and board.numbers[0][1]==2 and board.numbers[1][0]==2)
	click.position = board.origin(9)+Vector2.ONE
	board._gui_input(click)
	assert(t.plan==[2])
	case_key(KEY_X)
	assert(not t.plan)
	for i in 18:
		if board.at==[9,9]: break
		case_key(KEY_1 if t.recommended(board.at)==t.next(board.at,0) else KEY_2)
	assert(board.at==[9,9])
	assert(t.plan.size()==t.remaining([0,0]))
	await capture("pencilled-tour")
	assert(s.save_game(slot,1)==OK)
	var saved_plan := Service.new()
	assert(saved_plan.try_restore(slot)==1 and saved_plan.council.tour.plan==t.plan)
	var test_tour = saved_plan.council.tour
	test_tour.arrive(saved_plan.council,1)
	assert(test_tour.plan.is_empty() and test_tour.runs==[1])
	var check = preload("res://closing_tour.gd").new()
	check.restore(c,[[],[],[9]])
	assert(check.plan.is_empty())
	check.restore(c,[[2],[]])
	assert(check.cursor==[1,0] and not check.plan)
	var line: int = t.recommended()
	assert(t.plan.front()==line)
	press("Drive "+c.NAMES[line])
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 800:
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(t.runs==[line] and t.plan.size()==t.remaining([0,0])-1)
	var kept: Array = t.plan.duplicate()
	for i in 6:
		if not i in t.choices(c):
			dispatch(s,i)
			assert(t.runs==[line] and t.plan==kept)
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
	assert(not t.plan and t.bonus()>0 and t.runs.size()==t.remaining([0,0]))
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
