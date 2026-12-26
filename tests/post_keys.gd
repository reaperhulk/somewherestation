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
	game.build_night_office()
	ui.open("autumn_mail")
	press("Visit ")
	assert(game.at_night_office() and keys.next()==0)
	assert("Crew keys" in ui.instruction.text)
	if render:
		for i in 3:
			var pos: Vector3 = booth.batches[5].get_instance_transform(keys.bases[i]).origin
			assert((pos.z>0.)==(i!=1))
	await capture("crew-counter")
	case_key(KEY_K)
	assert(game.at_night_office() and keys.current==0 and keys.next()==2)
	await capture("crew-bluff")
	for i in 3:
		if i==1:
			c.mail.riders.earned = 7
			game.build_night_office()
		if i: case_key(KEY_K)
		assert(keys.current==i and keys.wait>0. and ui.chapter.keys==[-21,-18])
		var taps := 0
		for frame in 500:
			var before: bool = keys.down
			keys.advance(game,.016)
			if not before and keys.down: taps += 1
			if not keys.wait: break
		assert(not keys.down and not keys.wait and taps==[7,6,7][i])
		case_key(KEY_1)
		assert(keys.wait>0.)
		keys.advance(game,.2)
		assert(keys.down)
		if i==1:
			game.evening = .72
			game.lighting()
			await capture("crew-cottonwood")
		if i==2: await capture("crew-silver")
	case_key(KEY_2)
	assert(keys.current<0 and not keys.down and game.at_night_office())
	for i in 3:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = game.camera.unproject_position(booth.to_global(keys.center(i)))
		assert(keys.pick(booth,game.camera,e.position)==i)
		e.pressed = true
		game._unhandled_input(e)
		e.pressed = false
		game._unhandled_input(e)
		assert(keys.current==i)
		case_key(KEY_2)
	if render:
		ui.hide()
		for i in 3:
			game.quality = i
			game.configure()
			booth.batches[5].visible_instance_count = keys.start
			await capture("post-plate-before-keys%d"%i)
			booth.batches[5].visible_instance_count = -1
			await capture("post-plate-with-keys%d"%i)
		ui.show()
	case_key(KEY_K)
	case_key(KEY_R)
	assert(keys.current<0 and booth.selected==0)
	case_key(KEY_K)
	assert(keys.current==0 and booth.selected<0)
	game.distance = 9.
	game.update_view()
	assert(not game.at_night_office() and not booth.near_rail and keys.current<0)
	if render: assert(booth.batches[5].visible_instance_count==booth.first_detail)
	game.free()
	await create_timer(.3).timeout
	print("Post keys tests passed")
	quit()
