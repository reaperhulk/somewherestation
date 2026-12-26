extends "res://tests/night_office.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	var c = s.council
	ui.chapter.enabled = true
	game.build_shop(4)
	c.home = 0
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.cursor = [9,9]
	c.tour.post = 1
	c.winter.supplied = [1,2,0]
	c.mail.delivered = [1]
	c.mail.best[1] = 9
	game.build_shop(4)
	game.refresh()
	var booth = game.night_office
	assert(booth.two_way==5 and booth.batches.size()==2)
	var keys = booth.keys
	assert(keys.earned==0 and keys.next()==-1)
	c.mail.delivered = [1,0,2]
	c.mail.best = [10,9,8]
	c.mail.riders.earned = 5
	c.midnight.visits = [0,2,1,1,0,2,0,1,2]
	c.midnight.gold = 1+2+4+32+64
	c.mail.networks = [24<<10,2<<10,0]
	c.mail.gold = [true,true,false]
	game.build_night_office()
	ui.open("autumn_mail")
	press("Visit ")
	var replies = booth.letters
	assert("Letters" in ui.instruction.text)
	game.evening = .52
	game.lighting()
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = game.camera.unproject_position(booth.to_global(replies.slot(0)))
	assert(replies.pick(booth,game.camera,e.position)==0)
	for offset in [10.,0.]:
		e.pressed = true
		game._unhandled_input(e)
		e.pressed = false
		e.position.x += offset
		game._unhandled_input(e)
		e.position.x -= offset
		assert(replies.current==(-1 if offset else 0))
	assert(replies.routes==[[1,0],[2,0]] and "Red Bluff" in ui.instruction.text)
	for i in 60:
		replies.advance(.01)
		var p: Vector3 = replies.page.position
		if p.z>.26: assert(p.y-.08>.952)
		if p.y>1.: assert(p.z>.211)
	assert(replies.page.position.is_equal_approx(replies.target(0)))
	await capture("post-plate-reply0")
	case_key(KEY_1)
	assert(replies.current==2 and replies.routes.is_empty())
	replies.advance(.6)
	await capture("post-plate-reply2")
	case_key(KEY_L)
	assert(replies.current==1 and replies.routes==[[0,2]])
	replies.advance(.6)
	await capture("post-plate-reply1")
	if render:
		ui.hide()
		for i in 3:
			game.quality = i
			game.configure()
			replies.page.hide()
			await capture("post-plate-plain%d"%i)
			replies.page.show()
			await capture("post-plate-seal%d"%i)
		ui.show()
	case_key(KEY_2)
	assert(game.at_night_office() and not replies.page and replies.current<0)
	case_key(KEY_L)
	assert(replies.current==1)
	case_key(KEY_K)
	assert(keys.current==0 and replies.current<0)
	case_key(KEY_L)
	assert(keys.current<0 and replies.current==1)
	case_key(KEY_R)
	assert(booth.selected==0 and not replies.page)
	case_key(KEY_L)
	assert(replies.current==1 and booth.selected<0)
	game.distance = 9.
	game.update_view()
	assert(not replies.page and not game.at_night_office())
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	if render:
		for i in 5: await RenderingServer.frame_post_draw
	await process_frame
	print("Post replies tests passed")
	quit()
