extends "res://tests/night_office.gd"

func tap(booth,i: int,drag := 0.):
	var p: Vector3 = booth.RAIL+Vector3.RIGHT*((i-1)*.26)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = game.camera.unproject_position(booth.to_global(p))
	assert(root.get_visible_rect().has_point(e.position))
	assert(booth.plate_at(game.camera,e.position)==i)
	e.pressed = true
	game._unhandled_input(e)
	e.pressed = false
	e.position.x += drag
	game._unhandled_input(e)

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
	ui.open("autumn_mail")
	press("Visit ")
	assert(game.at_night_office())
	tap(booth,1,9.)
	assert(booth.selected==-1 and not ui.page)
	tap(booth,1)
	assert(ui.chapter.keys==[-17,-18] and "One way" in ui.instruction.text)
	if render:
		for i in 3:
			var pose: Transform3D = booth.batches[5].get_instance_transform(booth.reverses[i])
			assert((pose.origin.z>booth.RAIL.z)==(i!=1))
	await capture("post-plate-one")
	case_key(KEY_1)
	assert(booth.selected==2 and "Winter" in ui.instruction.text)
	tap(booth,0)
	assert(booth.selected==0 and "Shared" in ui.instruction.text)
	await capture("post-plate-tour")
	c.mail.job = 2
	assert("New jobs" in booth.caption(c))
	c.mail.job = -1
	case_key(KEY_2)
	assert(booth.selected<0 and game.at_night_office())
	case_key(KEY_R)
	assert(booth.selected==0)
	case_key(KEY_R)
	assert(booth.selected<0)
	c.tour.post = 7
	game.build_night_office()
	tap(booth,2)
	assert(booth.two_way==7 and "and tour" in ui.instruction.text)
	if render:
		var head: Transform3D = booth.batches[5].get_instance_transform(booth.reverses[1])
		assert(head.origin.z>booth.RAIL.z)
	game.evening = .8
	game.lighting()
	await capture("post-plate-dusk")
	if render:
		ui.hide()
		var tier: int = game.quality
		for i in 3:
			game.quality = i
			game.configure()
			booth.batches[5].visible_instance_count = booth.first_detail
			await capture("post-plate-base%d"%i)
			booth.batches[5].visible_instance_count = -1
			await capture("post-plate-full%d"%i)
		game.quality = tier
		game.configure()
		ui.show()
	case_key(KEY_ENTER)
	assert(ui.page=="autumn_mail")
	press("Visit ")
	assert(booth.selected<0)
	await capture("post-plate-office")
	game.distance = 9.
	game.update_view()
	assert(not game.at_night_office() and not booth.near_rail)
	if render: assert(booth.batches[5].visible_instance_count==booth.first_detail)
	game.free()
	await create_timer(.35).timeout
	print("Post plates tests passed")
	quit()
