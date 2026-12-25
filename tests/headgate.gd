extends "res://tests/midnight_wire.gd"

func readings():
	var stories := {}
	var model := preload("res://valley_council.gd").new()
	for home in 3:
		for path in 64:
			model.built.clear()
			for site in 6:
				model.built.append((home+1+((path>>site)&1))%3)
				if site%2: model.built.append(home)
			for town in 3:
				var line: String = preload("res://garden_visitors.gd").story(model,town)
				stories[line] = true
	assert(stories.size()==12)

func run():
	readings()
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
		assert(garden.blooms==i+1 and garden.visitors.arms.size()==maxi(0,i-5))
		game.refresh()
		assert(garden==game.headgate)
		if i==3: await capture("headgate-four")
	var angle: float = game.headgate.wheel.rotation.z
	game._process(.15)
	assert(angle!=game.headgate.wheel.rotation.z)
	w.visit(ui)
	await capture("headgate-full")
	assert(game.at_garden() and "Return" in ui.instruction.text)
	case_key(KEY_ENTER)
	assert(ui.page=="garden_letters" and w.plot==w.hub)
	await capture("headgate-letters")
	press("Meet Tomás")
	assert(game.at_visitors() and game.at_garden())
	var guests = game.headgate.visitors
	var before: Transform3D = game.headgate.batches[2].get_instance_transform(guests.arms[1][2])
	for feet in guests.FEET:
		var point: Vector3 = game.headgate.to_global(feet)
		var clearance: float = point.distance_to(game.path.get_closest_point(point))
		print("Garden clearance ",clearance)
		assert(clearance>1.20)
	game._process(.14)
	assert(is_equal_approx(guests.time,3.66))
	if render: assert(before!=game.headgate.batches[2].get_instance_transform(guests.arms[1][2]))
	await capture("garden-guests")
	for i in 3:
		var pixel: Vector2 = game.camera.unproject_position(game.headgate.to_global(guests.FEET[i]+Vector3.UP*.6))
		assert(game.headgate.bed(game.camera,pixel)==i)
	case_key(KEY_ENTER)
	assert(ui.page=="garden_letters" and w.plot==1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and game.at_visitors())
	case_key(KEY_ENTER)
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
	ui.open("seed_letters")
	assert(ui.sheet.find_children("*","Label",true,false).any(func(n): return n.text=="From the two gardens"))
	case_key(KEY_ESCAPE)
	assert(ui.page=="flyer")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	ui.close()
	var meshes := 0
	for node in game.headgate.get_children()+game.headgate.wheel.get_children():
		if node is MultiMeshInstance3D:
			meshes += 1
			assert(node.visibility_range_end<=32. and node.visibility_range_end>0.)
	assert(meshes==6)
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
