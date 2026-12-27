extends "res://tests/first_evening.gd"

func inspect(cab,job: int):
	# Hold the riders and camera constant across all three stories.
	cab.spring_seats = [[0,job,1,0],[1,job,1,-1],[2,job,1,2]]
	cab.visit_spring()
	var view = cab.spring_view
	assert(view.garden and view.get_child_count()==4)
	var triangles := 0
	for batch in view.get_children():
		var m: MultiMesh = batch.multimesh
		triangles += m.instance_count*m.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
	print("Window ",job," mesh triangles ",triangles)
	case_key(KEY_2)
	await capture("windows-home-%d"%job)
	var normal: float = game.distance
	case_key(KEY_R)
	assert(view.reading_pin and view.chosen==1 and game.distance<normal)
	if render:
		assert(game.valley_far>0. and game.camera.far<1.)
	await capture("windows-model-%d"%job)
	case_key(KEY_LEFT)
	assert(view.reading_pin and view.chosen==0)
	if render:
		assert(game.camera.far<1.)
		var yaw: float = game.yaw
		game.yaw += .2
		game.update_view()
		assert(game.valley_far==0. and game.camera.far>1.)
		game.yaw = yaw
		game.update_view()
	case_key(KEY_RIGHT)
	case_key(KEY_R)
	assert(not view.reading_pin and is_equal_approx(game.distance,normal))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.camera.unproject_position(view.to_global(Vector3(-.237,1.39,.627)))
	view.click_window(click)
	assert(view.reading_pin and view.chosen==1)
	if job==22:
		var tier: int = game.quality
		for mode in [0,2]:
			game.quality = mode
			game.configure()
			await capture("windows-pit-%d"%mode)
		game.quality = tier
		game.configure()
	case_key(KEY_P)
	await process_frame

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
	setup_year(s)
	var c = s.council
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	ui.open("last_coach")
	case_key(KEY_T)
	case_key(KEY_4)
	case_key(KEY_2)
	var cab = game.driver
	assert(cab)
	for tick in 500:
		if not cab.junction: break
		game._process(.03)
	var near: float = game.camera.near
	for job in range(21,24):
		await inspect(cab,job)
		assert(not cab.spring_view and game.camera.near==near)
	case_key(KEY_ESCAPE)
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Window souvenirs tests passed")
	quit()
