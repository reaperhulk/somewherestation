extends "res://tests/express_stage.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = take_express(choice(0),0)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	assert(not game.stage_stop)
	var s = ui.s
	var c = s.council
	c.plans.focus = 0
	joint(s,0,2)
	game.refresh()
	ui.update()
	var stop = game.stage_stop
	assert(stop.booking==[0,2,1])
	# Leave clearance for the hotel steps and the depot platform.
	for x in [-.9,2.95]:
		for z in [-.55,.55]:
			var point = stop.to_global(Vector3(x,0,z))
			assert(point.z>.35 and point.z<2.2)
	game.refresh()
	assert(game.stage_stop==stop and stop.carriage.get_child_count()==4)
	ui.open("town_plans")
	await shot("stop-plans")
	case_key(KEY_V)
	assert(stop.watching and not stop.close and ui.page=="")
	assert(game.camera.fov==54.)
	assert(not ui.site_button.visible and not ui.neighbors_button.visible)
	await capture("stop-wide")
	case_key(KEY_1)
	stop.greet(2.)
	assert(stop.close and stop.fill.visible)
	await capture("stop-close")
	case_key(KEY_ESCAPE)
	assert(not stop.watching and not stop.fill.visible and ui.page=="town_plans")
	assert(game.camera.fov==37.)
	ui.close()
	assert(game.StageStop.route(reload_game(s).council)==stop.booking)
	finish_opening(s,0,0)
	game.build_shop(4)
	game.refresh()
	ui.update()
	for i in 3:
		c.built = [0,0]
		if i==1:
			c.plans.express_from = -1
			c.plans.express_to = -1
			c.plans.double_stage = 2
		if i==2:
			c.plans.double_stage = 0
			c.plans.links = 7
			c.plans.stage_hub = 1
		game.refresh()
		stop = game.stage_stop
		assert(stop.travelers.size()==(3 if i==2 else 2))
		ui.open("town_plans")
		press("V    Stage road")
		assert(stop.watching)
		stop.greet(2.3)
		await capture("stop-road-%d"%i)
		ui.chapter.trains[0].pressed.emit()
		assert(stop.close)
		await capture("stop-party-%d"%i)
		ui.chapter.trains[1].pressed.emit()
		assert(ui.page=="town_plans" and not stop.watching)
		ui.close()
	c.plans.stage_hub = -1
	c.plans.links = 0
	game.refresh()
	assert(not game.stage_stop)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Stage stop tests passed")
	quit()
