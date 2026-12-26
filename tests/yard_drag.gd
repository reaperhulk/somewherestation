extends "res://tests/town_plans.gd"

var board

func point(town: int,index := 0) -> Vector2:
	return board.global_position+Vector2(568+80*index,46+town*51)

func click(pos: Vector2,down: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pos
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(event,true)

func move(pos: Vector2):
	var event := InputEventMouseMotion.new()
	event.position = pos
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event,true)

func try_line(line: int,reverse: bool,shot := ""):
	var w = board.yard
	var before: Array = w.pack().duplicate(true)
	var a: int = line if line<3 else w.PAIRS[line-3][int(reverse)]
	var b: int = line if line<3 else w.PAIRS[line-3][int(not reverse)]
	var target := point(b,w.sizes[b]-1)
	var after: Array = w.step(board.at,line)
	click(point(a),true)
	move(target)
	assert(board.gesture.line==line and board.gesture.preview==after)
	assert(w.pack()==before and board.at==w.preview())
	if shot: await capture(shot)
	click(target,false)
	assert(board.gesture.source<0 and not board.gesture.preview)
	assert(board.at==after and w.plan==before[3]+[line])
	assert(w.tracks==before[2] and reload_game(ui.s).council.winter.pack()==w.pack())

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
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	var seen := 0
	for town in [2,0,1]:
		assert(w.begin(c,town))
		ui.open("winter")
		board = ui.sheet.get_node("WinterBoard")
		await process_frame
		await process_frame
		await process_frame
		var original: Array = w.pack().duplicate(true)
		for i in 3:
			click(point(i,1),true)
			click(point((i+1)%3),false)
			click(point(i),true)
			move(point((i+1)%3))
			click(point(i),false)
			click(point(i),true)
			move(point(i,1))
			click(board.global_position-Vector2(8,8),false)
			assert(board.gesture.source<0 and original==w.pack())
		for line in 6:
			if not w.legal(board.at,line): continue
			seen |= 1<<line
			await try_line(line,true,"wagon-express" if w.width(line)==2 else "wagon-local" if town==2 and line==1 else "")
			case_key(KEY_Z)
			assert(w.pack()==original)
		for i in 18:
			if board.at==w.goal: break
			case_key(KEY_H)
			var line: int = board.gesture.indicated
			assert(line==w.suggest(board.at))
			await try_line(line,false,"wagon-swap" if not i and town==2 else "")
		assert(board.at==w.goal and not board.crew.disabled)
		var final: Array = w.plan.duplicate()
		click(point(0),true)
		click(point(1),false)
		assert(w.plan==final)
		ui.close()
		for line in final: dispatch(s,line)
		assert(w.job<0)
	assert(seen==63)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Yard drag tests passed")
	quit()
