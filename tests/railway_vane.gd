extends "res://tests/council.gd"

func check_vane(site,town: int,n: int):
	var vane = site.vane
	assert(vane and vane.cars==(2 if n>=3 else 1))
	assert(vane.first+vane.rest.size()==site.placard_start)
	assert(site.placard_start<site.batches[5].visible_instance_count)
	assert(vane.rest.size()<=140)
	# Yaw never changes the minimum height of a piece. Test its full box.
	if town==0:
		for piece: Transform3D in vane.rest:
			var half := (absf(piece.basis.x.y)+absf(piece.basis.y.y)+absf(piece.basis.z.y))*.5
			assert(piece.origin.y-half>3.062)
	assert(not site.is_processing())
	vane.gust(site)
	site._process(.25)
	assert(site.is_processing())
	var pos: Transform3D = vane.rest[1]
	if render:
		var moved: Transform3D = site.batches[5].get_instance_transform(vane.first+1)
		assert(moved.origin.distance_to(pos.origin)>.25)
		assert(is_equal_approx(moved.origin.distance_to(vane.pivot),pos.origin.distance_to(vane.pivot)))
	site._process(5.)
	assert(not site.is_processing())
	if render: assert(site.batches[5].get_instance_transform(vane.first+1).is_equal_approx(pos))
	if n==6: print("Town ",town," moving trim ",vane.rest.size()," pieces in existing batch")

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
	game.build_shop(4)
	game.refresh()
	var c = s.council
	for town in 3:
		c.home = (town+1)%3
		c.plans.partner = c.home
		c.plans.loan_from = town
		c.built = []
		for n in range(1,7):
			c.built.append(town)
			if n%2==0: c.built.append(c.home)
			game.fit_works()
			var site = game.landmarks[town]
			assert(site.bay_owner==c.home)
			check_vane(site,town,n)
			game.fit_works()
			assert(site==game.landmarks[town])
			if n not in [1,3,6]: continue
			game.refresh()
			ui.open("works_ledger")
			await process_frame
			await process_frame
			assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
			case_key(KEY_V)
			assert(ui.page=="" and site.is_processing())
			site._process(5.)
			assert(game.shadow_range==game.ShadowRange.DETAIL)
			ui.hide()
			await capture("vane-%d-%d"%[town,n])
			ui.show()
			if n==6:
				ui.chapter.board.visit(ui,town)
				if render:
					var top: Vector3 = site.to_global(site.vane.pivot+Vector3.UP*.48)
					assert(game.camera.unproject_position(top).y>8.)
				ui.hide()
				await capture("vane-site-%d"%town)
				ui.show()
		var original = game.landmarks[town]
		var draws: int = original.get_child_count()
		game.journey = .51
		game.stop_events([game.bluff,game.east,game.bend_stop][town],.49,5.,10.,false)
		assert(original.is_processing() and original.vane.time>0.)
		original._process(4.)
		assert(not original.is_processing())
		game.journey = 0.
		c.plans.loan_from = -1
		game.fit_works()
		assert(not game.landmarks[town].vane and game.landmarks[town].get_child_count()==draws)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Railway vane tests passed")
	quit()
