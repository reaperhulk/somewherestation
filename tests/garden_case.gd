extends "res://tests/midnight_wire.gd"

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
	setup_year(s)
	var c = s.council
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	assert(game.headgate.cabinet.selected==-1)
	var coach = c.coach
	for i in [4,1,3,5,0,2]:
		coach.begin(c,i)
		coach.best[i] = coach.par+i%2
		coach.gold[i] = i%2==0
		coach.begin(c,-1)
		game.refresh()
		var cabinet = game.headgate.cabinet
		assert(cabinet.records==coach.best)
		game.refresh()
		assert(game.headgate.cabinet==cabinet)
		if i==4:
			ui.open("last_coach")
			press("Keepsake cabinet")
			assert(game.at_cabinet() and game.at_garden())
			await capture("case-start")
			case_key(KEY_1)
			assert(ui.page=="")
			case_key(KEY_ENTER)
			assert(ui.page=="keepsakes" and cabinet.selected==4)
			case_key(KEY_ESCAPE)
			assert(ui.page=="")
	var loaded = reload_game(s)
	assert(loaded.council.coach.gold==coach.gold and loaded.council.coach.best==coach.best)
	DirAccess.remove_absolute(slot)
	var m = game.headgate
	var box = m.cabinet
	assert(m.batches.size()==5)
	c.ditch.visit(ui)
	await capture("case-garden")
	var center: Vector2 = game.camera.unproject_position(m.to_global(box.slot(1)))
	for down in [true,false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = center
		tap.pressed = down
		game._unhandled_input(tap)
	assert(game.at_cabinet() and ui.chapter.keys==[-14,-15])
	ui.chapter.board.choose(ui,-15)
	assert(game.at_garden() and not game.at_cabinet())
	ui.open("last_coach")
	await capture("case-link")
	press("Keepsake cabinet")
	assert(game.at_cabinet() and "Return" in ui.instruction.text)
	await capture("case-full")
	for i in 6:
		var pos: Vector2 = game.camera.unproject_position(m.to_global(box.slot(i)))
		assert(box.pick(game,pos)==i)
		for down in [true,false]:
			var tap := InputEventMouseButton.new()
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.position = pos
			tap.pressed = down
			game._unhandled_input(tap)
		assert(ui.page=="keepsakes" and box.selected==i)
		if i==5: await capture("case-lantern")
		case_key(KEY_RIGHT)
		assert(box.selected==(i+1)%6)
		case_key(KEY_LEFT)
		assert(box.selected==i)
		case_key(KEY_ESCAPE)
		assert(game.at_cabinet() and ui.page=="")
	case_key(KEY_2)
	assert(box.selected==1)
	press("Last coach")
	assert(ui.page=="last_coach")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Garden case tests passed")
	quit()
