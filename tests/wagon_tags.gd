extends "res://tests/yard_timetable.gd"

func check(board):
	var w = board.yard
	for col in 2:
		var ids: Array = board.tags[col]
		var sorted := ids.duplicate()
		sorted.sort()
		assert(sorted==range(9))
		var cargo: Array = board.at if col else (board.prior_rows if board.prior_rows else w.tracks)
		for pos in 9:
			var row: int = w.goal[pos]
			var p := Vector2(234+334*col+80*(pos-w.offsets[row]),46+row*51)
			assert(board.tag_at(p)==ids[pos])
			assert(cargo[pos]==w.tracks[w.ids.find(ids[pos])])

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
	c.built = [1,1,0,1,2,0,1,1,0]
	c.peddler.partners[0] = 2
	c.shift.shop.owner = 0
	c.shift.shop.opened = 2
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	w.supplied = [0,1]
	assert(w.begin(c,2))
	w.credit = true
	var initial: Array = w.pack().duplicate(true)
	ui.open("winter")
	var board = ui.sheet.get_node("WinterBoard")
	check(board)
	case_key(KEY_F)
	assert(board.following_id==0)
	for i in 5:
		if board.at==w.goal: break
		var line: int = w.suggest(board.at)
		case_key(KEY_1+line)
		check(board)
	await shot("tag-plan")
	case_key(KEY_Z)
	check(board)
	case_key(KEY_X)
	check(board)
	assert(w.pack()==initial)
	case_key(KEY_W)
	var engine = ui.sheet.get_node("SwitchEngine")
	for i in 9:
		if not engine.cards[i][2].disabled:
			case_key(KEY_1+i)
			check(engine)
			assert(engine.tags[1][w.offsets[w.goal[i]]]==i)
	case_key(KEY_F)
	assert(engine.following_id==0)
	case_key(KEY_ESCAPE)
	var table = await timetable()
	case_key(KEY_F)
	assert(table.following_id==0)
	for i in table.steps.size():
		check(table)
		assert(table.following_id==0)
		if i==1: await shot("tag-table")
		case_key(KEY_RIGHT)
	case_key(KEY_ESCAPE)
	assert(w.pack()==initial)
	w.tracks = w.goal.duplicate()
	var a: int = w.goal.rfind(0)
	var b: int = w.goal.find(2)
	var d: int = w.goal.rfind(1)
	w.tracks[a] = 2
	w.tracks[b] = 1
	w.tracks[d] = 0
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_S)
	var panel = ui.sheet.get_node("Workshop")
	assert(panel.selected==w.STORE)
	check(panel)
	assert(panel.tags[1][b]==a and panel.tags[1][d]==b and panel.tags[1][a]==d)
	await shot("tag-crew")
	var motion := InputEventMouseMotion.new()
	motion.position = panel.global_position+Vector2(568,148)
	root.push_input(motion,true)
	assert(panel.hovered_id==a)
	await shot("tag-follow")
	for i in 10: case_key(KEY_F)
	assert(panel.hovered_id==-1 and panel.following_id==-1)
	case_key(KEY_H)
	check(panel)
	case_key(KEY_ESCAPE)
	assert(not w.workshop_used and w.credit and w.job==2)
	ui.close()
	# Select by painted number after a real train has scrambled the positions.
	w.plan = [0]
	dispatch(s,0)
	assert(w.ids!=range(9))
	ui.open("winter")
	check(ui.sheet.get_node("WinterBoard"))
	case_key(KEY_W)
	engine = ui.sheet.get_node("SwitchEngine")
	var tested := false
	for i in 9:
		if w.ids[i]==i or engine.cards[i][2].disabled: continue
		case_key(KEY_1+w.ids[i])
		check(engine)
		assert(engine.tags[1][w.offsets[w.goal[i]]]==w.ids[i])
		tested = true
	assert(tested)
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Wagon tag tests passed")
	quit()
