extends "res://tests/council.gd"

func click(booth,drag: float):
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = game.camera.unproject_position(booth.to_global(booth.SLOT))
	assert(root.get_visible_rect().has_point(e.position) and booth.hit(game.camera,e.position))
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
	assert(not game.night_office)
	for town in 3:
		c.home = (town+1)%3
		c.built = [town,town,c.home,town,town,c.home,town,town,c.home]
		c.tour.cursor = [9,9]
		c.plans.host = town
		c.plans.partner = c.home
		var m = c.mail
		m.delivered = [town]
		m.best = [0,0,0]
		m.best[town] = 9
		m.gold = [false,false,false]
		game.evening = 0.
		game.lighting()
		game.build_shop(4)
		game.refresh()
		var booth = game.night_office
		assert(booth and booth.host==town and booth.batches.size()==2)
		for i in 3:
			assert(booth.sorted_letters[i]==int(town==i))
			if render:
				var letter: Transform3D = booth.batches[5].get_instance_transform(booth.rack[i])
				assert((letter.origin.z>0)==(town==i))
		assert(booth.position.distance_to(game.exchange_clock.position)>1.)
		if town==1:
			# The loading steps fill the width of the platform end.
			assert(booth.position.z-.405>5.5+1.53+.695)
		assert(not booth.lamp.visible and not booth.lamp.shadow_enabled)
		ui.open("autumn_mail")
		press("Visit "+m.NAMES[town])
		assert(game.at_night_office() and game.shadow_range==game.ShadowRange.PLATFORM)
		await capture("night-post-%d"%town)
		for i in 3:
			var spot: Vector3 = booth.RAIL+Vector3.RIGHT*((i-1)*.26)
			var pixel: Vector2 = game.camera.unproject_position(booth.to_global(spot))
			assert(root.get_visible_rect().has_point(pixel) and booth.plate_at(game.camera,pixel)==i)
		case_key(KEY_R)
		assert(game.at_night_office() and booth.selected==0)
		case_key(KEY_R)
		assert(booth.selected<0 and game.at_night_office())
		click(booth,12.)
		assert(ui.page=="")
		click(booth,0.)
		assert(ui.page=="autumn_mail")
		m.delivered.append_array([c.home,(town+2)%3])
		m.gold[c.home] = true
		game.build_night_office()
		assert(game.night_office==booth and booth.sorted_letters[c.home]==2)
		press("Visit ")
		game.evening = 1.
		game.lighting()
		assert(booth.lamp.visible)
		ui.hide()
		await capture("night-post-%d-dusk"%town)
		ui.show()
		case_key(KEY_ENTER)
		assert(ui.page=="autumn_mail")
		ui.close()
		game.evening = 0.
		game.lighting()
		ui.chapter.board.visit(ui,town)
		assert(not game.at_night_office())
		ui.hide()
		await capture("night-post-%d-wide"%town)
		ui.show()
		click(booth,0.)
		assert(game.at_night_office() and ui.page=="" and game.visiting==-1)
		game.exchange_clock.free()
		game.exchange_clock = null
		booth.free()
		game.night_office = null
	game.free()
	await create_timer(.35).timeout
	print("Night office tests passed")
	quit()
