extends "res://tests/charter_flags.gd"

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
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	assert(not game.coach_brakes)
	var o = c.outings
	o.begin(c,2)
	for mask in [1,2,4,3,5,6,7]:
		o.tickets.earned = mask
		game.refresh()
		var brakes = game.coach_brakes
		assert(brakes.get_parent()==game.cars[2] and brakes.fitted==mask)
		var mesh: Mesh = brakes.mesh
		assert(mesh.get_surface_count()==1 and mesh.get_faces().size()<12000)
		assert(brakes.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		for v in mesh.get_faces():
			assert(v.y>.30 and v.y<=.631 and absf(v.x)<.44)
		game.refresh()
		assert(brakes.mesh==mesh)
		if mask not in [1,7]: continue
		ui.open("excursions")
		case_key(KEY_R)
		if mask==7: await capture("brakes-tickets")
		case_key(KEY_B)
		assert(ui.page=="" and not game.moving)
		ui.controls.hide()
		await capture("brakes-coach-%d"%mask)
		if render and mask==7:
			print("Triangles ",mesh.get_faces().size()/3)
			for tier in 3:
				game.quality = tier
				game.configure()
				for depth in [1.26,18.]:
					game.distance = depth
					game.update_view()
					brakes.hide()
					var before := await counters()
					brakes.show()
					var after := await counters()
					print("Brakes ",tier," at ",depth," ",before," -> ",after)
					if depth<2.: await capture("brakes-tier-%d"%tier)
		ui.controls.show()
		game.reset_view()
	o.host = -1
	ui.open("excursions")
	case_key(KEY_B)
	assert(ui.page=="" and game.distance<2.)
	o.tickets.earned = 0
	game.refresh()
	assert(not game.coach_brakes)
	game.free()
	await create_timer(.35).timeout
	print("Coach brakes tests passed")
	quit()
