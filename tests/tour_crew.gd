extends "res://tests/town_plans.gd"

func wait_for_train():
	for tick in 500:
		game._process(.05)
		if game.moving and not game.driver and game.journey>.18: return
	assert(false)

func finish_leg():
	for tick in 2100:
		if not game.driver and not game.moving: return
		if game.driver: game.driver.delegate()
		game._process(.06)
	assert(false)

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
	c.built = [1,1,0,2,1,0,1,2,0]
	c.yard.host = 1
	c.first.seals = 5
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	var crew = c.dispatcher
	ui.open("council")
	for kind in 2:
		if kind: press("Guild express")
		assert(ui.page=="council" and not c.finished())
		var board = ui.sheet.get_node("TourBoard")
		assert(board.crew.disabled)
		case_key(KEY_C)
		assert(not crew.banner and not game.driver)
		for i in 18:
			if board.at==[9,9]: break
			case_key(KEY_1 if t.recommended(board.at)==t.next(board.at,0) else KEY_2)
		var schedule: Array = t.plan.duplicate()
		assert(not board.crew.disabled and schedule.size()==t.remaining(t.cursor))
		case_key(KEY_Z)
		assert(board.crew.disabled)
		case_key(KEY_C)
		assert(not crew.banner)
		case_key(KEY_1 if schedule.back()==t.next(board.at,0) else KEY_2)
		assert(t.plan==schedule)
		await capture("charter-crew" if kind else "tour-crew")
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		var day: int = s.day
		s.penciled = [day,2]
		case_key(KEY_C)
		assert(not crew.banner and not game.driver and t.plan==schedule)
		assert("booking" in board.advice.text)
		s.penciled = []
		case_key(KEY_C)
		assert(crew.banner and crew.next_button and crew.total==schedule.size())
		wait_for_train()
		assert(t.runs==schedule.slice(0,1))
		await capture("charter-ride" if kind else "tour-ride")
		if render: assert(crew.banner.get_global_rect().end.x<=crew.next_button.get_global_rect().position.x)
		case_key(KEY_ESCAPE)
		assert(not crew.banner and not crew.next_button)
		finish_leg()
		var saved = reload_game(s).council
		assert(saved.tour.pack()==t.pack() and not saved.dispatcher.banner and saved.tour.plan==schedule.slice(1))
		ui.open("council")
		press("C    Crew")
		wait_for_train()
		case_key(KEY_D)
		assert(crew.take_over)
		crew.next_button.pressed.emit()
		assert(not crew.take_over and t.ABBR[schedule[2]] in crew.next_button.text)
		case_key(KEY_D)
		for tick in 1000:
			game._process(.05)
			if not crew.banner: break
		assert(game.driver and not crew.banner and not crew.next_button and not crew.take_over)
		finish_leg()
		assert(t.plan==schedule.slice(3) and s.day==day+3)
		ui.open("council")
		case_key(KEY_C)
		for tick in 12000:
			game._process(.05)
			if not crew.banner: break
		print("Duty ",kind,"   ",t.runs," on page ",ui.page)
		assert(not crew.banner and not game.driver and not game.moving)
		assert(ui.page=="council" and c.finished() and t.runs==schedule and not t.plan)
		assert(s.day==day+schedule.size() and (t.charter_record if kind else t.record)==schedule)
		assert(reload_game(s).council.tour.pack()==t.pack())
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Tour crew tests passed")
	quit()

func profile_coach(view):
	var saved: int = game.quality
	for k in view.batches:
		var b = view.batches[k]
		print("shape ",k,": ",b.instance_count," x ",b.mesh.get_faces().size()/3)
	for tier in 3:
		game.quality = tier
		game.configure()
		game.update_view()
		for shown in [false,true]:
			view.visible = shown
			for step in 4: await RenderingServer.frame_post_draw
			var counts := []
			for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					counts.append(root.get_render_info(kind,metric))
			print("Coach tier ",tier," visible ",shown," ",counts)
	game.quality = saved
	game.configure()
	game.update_view()
