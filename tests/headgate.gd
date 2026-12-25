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
	game.build_shop(4)
	game.refresh()
	assert(not game.headgate)
	ui.open("acequia")
	press("Cottonwood")
	press("Build permanently")
	var w = c.ditch
	assert(game.headgate and game.headgate.blooms==0)
	press("Visit the garden")
	assert(not game.follow and game.focus.distance_to(game.headgate.position)<.5)
	await capture("headgate-start")
	for i in 9:
		w.best[i] = w.depths[i]+i%2
		game.refresh()
		var garden = game.headgate
		assert(garden.blooms==i+1)
		game.refresh()
		assert(garden==game.headgate)
		if i==3: await capture("headgate-four")
	var angle: float = game.headgate.wheel.rotation.z
	game._process(.15)
	assert(angle!=game.headgate.wheel.rotation.z)
	await capture("headgate-full")
	assert(game.at_garden() and "Return" in ui.instruction.text)
	case_key(KEY_ENTER)
	assert(ui.page=="garden_letters" and w.plot==w.hub)
	await capture("headgate-letters")
	press("Silver Bend")
	assert(w.plot==2)
	press("Back to garden")
	if render:
		for i in 3:
			var tap := InputEventMouseButton.new()
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.position = game.camera.unproject_position(game.headgate.to_global(Vector3((i-1)*.92,.38,.36)))
			tap.pressed = true
			game._unhandled_input(tap)
			tap.pressed = false
			game._unhandled_input(tap)
			assert(ui.page=="garden_letters" and w.plot==i)
			press("Back to garden")
	case_key(KEY_ENTER)
	press("Open projects")
	assert(ui.page=="acequia")
	await capture("headgate-board")
	if render: await process_frame
	ui.close()
	var meshes := 0
	for node in game.headgate.get_children()+game.headgate.wheel.get_children():
		if node is MultiMeshInstance3D:
			meshes += 1
			assert(node.visibility_range_end<=32. and node.visibility_range_end>0.)
	assert(meshes==5)
	game.reset_view()
	game.update_view()
	assert(not game.at_garden())
	angle = game.headgate.wheel.rotation.z
	game._process(.2)
	assert(angle==game.headgate.wheel.rotation.z)
	game.free()
	await create_timer(.35).timeout
	print("Headgate tests passed")
	quit()
