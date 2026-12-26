extends "res://tests/council.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	var c = s.council
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	assert(game.landmarks==[null,null,null])
	for town in 3:
		c.home = (town+1)%3
		c.built.clear()
		var previous := 0
		for n in range(1,7):
			c.built.append(town)
			if n%2==0: c.built.append(c.home)
			game.build_shop(4)
			var site = game.landmarks[town]
			assert(site.level==n and not game.landmarks[(town+2)%3])
			if n==6:
				for rank in 6:
					site.show_pickup(rank)
					assert(site.batches[5].visible_instance_count>site.carving_start)
				site.show_pickup(0)
			var pieces := 0
			for batch in site.get_children():
				if batch is MultiMeshInstance3D: pieces += batch.multimesh.instance_count
			assert(pieces>previous)
			previous = pieces
			game.build_landmarks()
			assert(site==game.landmarks[town])
			ui.open("works_ledger")
			if n==6 and town==0: await capture("landmark-ledger")
			press("Visit "+c.NAMES[town])
			assert(not game.follow and game.focus.distance_to(site.position)<2.1)
			assert(game.order_at_site() and "Return" in ui.instruction.text)
			assert(game.shadow_range==game.ShadowRange.WORKS)
			var yaw: float = game.yaw
			game.yaw += PI
			game.frame_shadows()
			assert(game.shadow_range!=game.ShadowRange.WORKS)
			game.yaw = yaw
			game.frame_shadows()
			assert(game.sun.directional_shadow_max_distance==24.)
			assert(site.pickup==0)
			var tag: Vector2 = game.camera.unproject_position(site.to_global(site.placard.get_center()))
			assert(site.hit_sign(game.camera,tag))
			if n==1:
				await capture("sign-%d"%town)
				if render and not selected:
					var font: Font = ui.instruction.get_theme_font("font")
					assert(font.get_string_size(ui.instruction.text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=ui.instruction.size.x)
				case_key(KEY_ENTER,true)
				assert(ui.page=="")
			if n%2:
				case_key(KEY_ENTER)
			else:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.position = tag if n==2 else game.camera.unproject_position(site.to_global(site.signs.front().get_center()))
				event.pressed = true
				game._unhandled_input(event)
				assert(ui.page=="")
				event.position.x += 12.
				event.pressed = false
				game._unhandled_input(event)
				assert(ui.page=="")
				event.position.x -= 12.
				event.pressed = true
				game._unhandled_input(event)
				event.pressed = false
				game._unhandled_input(event)
			assert(ui.page=="order_offer" and ui.chapter.board.order_town==town)
			ui.close()
			if render and (n in [1,6] or "--all" in OS.get_cmdline_user_args()):
				ui.hide()
				if n==6 and "--profile-pickups" in OS.get_cmdline_user_args():
					await compare_signs(site,town)
				if n==6:
					for rank in 6:
						site.show_pickup(rank)
						await capture("pickup-%d-%d"%[town,rank])
					site.show_pickup(0)
				await capture("landmark-%d-%d"%[town,n])
				print("work ",town," stage ",n," parts ",pieces," visible calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
				if n==6 and "--profile" in OS.get_cmdline_user_args():
					var quality: int = game.quality
					for tier in 3:
						game.quality = tier
						game.configure()
						for frame in 4: await RenderingServer.frame_post_draw
						print("town ",town," preset ",tier," calls ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," primitives ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
					game.quality = quality
					game.configure()
				ui.show()
		ui.open("works_ledger")
		press(["At the hearth","Grain towers","Ring theatre bell"][town])
		var site = game.landmarks[town]
		assert(ui.page=="" and game.focus.distance_to(site.position)<3.5)
		if town==2:
			assert(site.swing==site.DURATION)
			site.advance_bell(.18)
			if render:
				var rim: Transform3D = site.batches[1].get_instance_transform(site.first_bell+2)
				assert(rim.origin.x>.1)
		ui.hide()
		await capture("landmark-detail-%d"%town)
		ui.show()
		if town==2:
			check_bell(site)
			# The local and both through routes share this arrival handler.
			var old: float = game.journey
			game.journey = .51
			game.stop_events(game.bend_stop,.49,5.,10.,false)
			assert(site.swing==site.DURATION)
			site.advance_bell(3.)
			game.journey = old
		ui.chapter.board.visit(ui,town)
		c.orders.sent[town].assign([c.home,c.home,c.home,c.home,c.home,c.home])
		game.fit_works()
		assert(not game.order_at_site() and site.pickup==-1)
		assert(site.batches[5].visible_instance_count==site.placard_start)
		case_key(KEY_ENTER)
		assert(ui.page=="")
		c.orders.sent[town].clear()
	game.reset_view()
	game.update_view()
	assert(game.visiting==-1 and not game.order_at_site())
	game.free()
	if render:
		for frame in 40: await RenderingServer.frame_post_draw
	await create_timer(.35).timeout
	print("Landmarks tests passed")
	quit()

func check_bell(site):
	for frame in 150:
		site.advance_bell(1./60.)
		if render:
			for i in 4:
				var piece: Transform3D = site.batches[1].get_instance_transform(site.first_bell+i)
				var radius: float = piece.basis.x.length()*.5
				var half: float = piece.basis.y.length()*.5
				# Test the entire bell envelope against the posts and roof vent.
				assert(absf(piece.origin.x)+radius+absf(piece.basis.y.x)*.5<.43)
				assert(piece.origin.y-half-radius*absf(piece.basis.x.normalized().y)>3.05)
	assert(site.swing==0.)
	if render:
		for i in 4:
			assert(site.batches[1].get_instance_transform(site.first_bell+i).is_equal_approx(site.bell_parts[i]))

func compare_signs(site,town: int):
	var prior: int = game.quality
	for tier in 3:
		game.quality = tier
		game.configure()
		site.show_pickup(-1)
		var before: Array = await freight_counters()
		site.show_pickup(0)
		var after: Array = await freight_counters()
		print("Pickup ",town," tier ",tier," ",before," -> ",after)
		assert(before[0]>0 and before[0]==after[0] and before.slice(2)==after.slice(2))
		assert(after[1]-before[1] in range(1,385))
	game.quality = prior
	game.configure()
