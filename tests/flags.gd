extends "res://tests/desk.gd"

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	var slot := "user://flags-%d.cfg"%OS.get_process_id()
	for trip in 3:
		var pair: Array = [[0,1],[2,0],[2,0]][trip]
		var cash: int = s.funds+s.pair_quote(pair[0],pair[1])
		if trip==0:
			await check_previews()
			case_key(KEY_1)
			var form = ui.sheet.get_child(-1)
			case_key(KEY_M)
			assert(form.pair==pair and "canyon road" in form.advice.text and "corral" in form.advice.text)
			await capture("dispatch-split")
			case_key(KEY_4)
		elif trip==1:
			ui.reserve(0,pair[0])
			ui.choose(1)
			var form = ui.sheet.get_child(-1)
			assert(form.pair==pair)
			form.ride.pressed.emit()
		else:
			ui.choose(0)
			var form = ui.sheet.get_child(-1)
			form.picks[pair[0]].grab_focus()
			form.pick_map(pair[1])
			form.book.pressed.emit()
			assert(s.manifest==pair and not game.moving)
			assert("extra pickup" in ui.instruction.text)
			case_key(KEY_4)
		assert(s.register.entries[0].pair==pair)
		var cab = game.driver
		assert(cab.flags.calls.size()==(2 if trip<2 else 1))
		var before: Array = s.stamps.duplicate()
		if trip==1: case_key(KEY_2)
		var near := false
		var delta: float = 1./[12.,30.,60.][trip]
		for frame in 2400:
			if not cab.flags.calls: break
			var gap: float = cab.aim_distance()-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
			if trip!=2 and cab.lever!=cab.Lever.BRAKE and gap<=.32:
				assert(before==s.stamps)
				# The driver must see both the engine and the post before braking.
				var view := root.get_visible_rect()
				view.size.y = cab.get_global_rect().position.y
				for node in [game.cars[0],cab.flags.posts[trip][0],cab.flags.posts[trip][1]]:
					assert(view.has_point(game.camera.unproject_position(node.global_position)))
				if trip==1:
					assert(cab.flags.phase>0 and cab.flags.guest.is_visible_in_tree())
					assert(view.has_point(game.camera.unproject_position(cab.flags.guest.global_position)))
				await capture("flag-approach-%d"%trip)
				case_key(KEY_SPACE)
			if trip!=2 and not near and cab.aim_distance()-cab.metres<2.:
				near = true
				await capture("flag-landing-%d"%trip)
			game._process(delta)
		assert(not cab.flags.calls and game.driver and cash==s.funds)
		if trip!=2:
			assert(cab.speed==0. and s.stamps[0]==trip+1)
			assert(not cab.flags.posts[trip][1].visible)
			assert(cab.flags.picked in s.register.entries[0].notes)
			assert(s.charter.dates[trip]==trip+1)
			assert(s.seats.days[trip]==trip+1)
			await capture("flag-arrival-%d"%trip)
			await meet_transfer(trip,cab)
			case_key(KEY_UP)
			game._process(.3)
			assert(cab.speed>0 and cab.next_visit()=="home_note")
		else:
			assert(not cab.flags.picked and before==s.stamps and s.seats.roadside<0)
			case_key(KEY_2)
			assert(ui.page=="")
		assert(s.save_game(slot,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(slot)==1 and copy.stamps==s.stamps)
		assert(copy.seats.choices==s.seats.choices and copy.tags.choices==s.tags.choices)
		assert(copy.seats.days==s.seats.days and copy.charter.held==s.charter.held)
		assert(copy.charter.dates==s.charter.dates and copy.charter.early_freight==s.charter.early_freight)
		case_key(KEY_ESCAPE)
		game._process(45.)
		assert(not game.moving and s.seats.roadside<0)
	check_flag_transfers(slot)
	# Compare local and branch options before committing a ticket.
	for key in [5,6,1,5,6,1,5,6,1,5,6,1]:
		if s.stamps.min()>=3 and s.level==3: break
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		s.improve()
		if s.level==2 and s.stamps[2]==1:
			ui.choose(1)
			var early = ui.sheet.get_child(-1)
			early.pick_map(2)
			await capture("dispatch-orders")
			ui.close()
	game.build_shop(s.level)
	game.refresh()
	ui.choose(1)
	var routes = ui.sheet.get_child(-1)
	routes.pick_map(1)
	assert("Creek switch" in routes.ride.text and "lamps" in routes.advice.text)
	await capture("dispatch-lamps")
	routes.ride.pressed.emit()
	assert(game.driver and game.driver.junction)
	case_key(KEY_3)
	game._process(.55)
	assert(game.driver.line==game.through)
	case_key(KEY_ESCAPE)
	game._process(70.)
	assert(s.lamp_mask()==3 and not game.moving)
	DirAccess.remove_absolute(slot)
	if render:
		await process_frame
		game.queue_free()
		await process_frame
	print("Flag stop tests passed")
	quit()

func meet_transfer(trip: int,cab):
	var s = ui.s
	var original: int = s.seats.aboard
	var position: float = cab.metres
	assert(cab.flags.transfer==trip and cab.pass_button.visible)
	assert(s.seats.roadside==(-1 if trip==0 else trip))
	if trip==1:
		var windows: Vector4 = game.cars[2].boxes.mesh.material.get_shader_parameter("profiles")
		assert(windows==Vector4(4,0,3,7))
	for step in 2:
		if step==0: case_key(KEY_2)
		else: cab.pass_button.pressed.emit()
		game._process(2.)
		assert(not cab.visible and cab.metres==position)
		if step==trip:
			assert(ui.page=="freight_tag" and ui.tag_index==trip)
			press(s.tags.TAGS[trip][1])
		else:
			assert(ui.page=="seat" and ui.seat_index==trip)
			if trip==1: await capture("flag-elena")
			press(s.seats.STORIES[trip][1][1])
		case_key(KEY_ESCAPE)
		assert(ui.page=="" and cab.visible and cab.speed==0.)
	assert(ui.HomeNote.ready(s,trip) and cab.next_visit()=="home_note")
	case_key(KEY_2)
	assert(ui.page=="home_note" and ui.note_return=="" and ui.tag_index==trip)
	if trip==1: await capture("flag-letter")
	if trip==0: case_key(KEY_ESCAPE)
	else: press("Back to the train")
	assert(cab.visible and s.seats.aboard==original)
	case_key(KEY_1)
	assert(ui.page=="seat" and ui.seat_index==original)
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and cab.visible and cab.metres==position)

func check_flag_transfers(slot: String):
	for p in 3:
		for f in 3:
			if p==f: continue
			for side in 2:
				for stage in 3:
					var s = preload("res://service.gd").new()
					for t in [p,f]:
						for n in stage:
							assert(s.book_pair(t,t) and s.serve(2) and s.dispatch()>0)
					assert(s.book_pair(p,f) and s.serve(2))
					var stops = preload("res://flag_stops.gd").new()
					stops.calls = stops.offers(s,s.manifest)
					if side: stops.calls.pop_front()
					assert(s.dispatch()>0)
					var served: int = [p,f][side]
					assert(stops.collect(s)!="" and stops.collect(s)=="")
					assert(s.stamps[served]==stage+1 and s.stamps[p+f-served]==stage)
					assert(s.save_game(slot,1)==OK)
					var copy = preload("res://service.gd").new()
					assert(copy.try_restore(slot)==1 and copy.charter.dates==s.charter.dates)
					assert(copy.seats.choices==s.seats.choices and copy.tags.choices==s.tags.choices)
					assert(copy.seats.days==s.seats.days and copy.register.entries[0].notes==s.register.entries[0].notes)

func check_previews():
	var s = ui.s
	for kind in 2:
		ui.choose(kind)
		var form = ui.sheet.get_child(-1)
		await process_frame
		for i in 3:
			form.picks[i].grab_focus()
			for j in 3:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = true
				event.position = form.inset.SITES[j]+((form.inset.size-form.inset.custom_minimum_size)*.5).round()
				form.inset._gui_input(event)
				assert(form.pair[kind]==i and form.pair[1-kind]==j)
				assert(form.inset.pin==j and s.done==0 and s.manifest==[-1,-1])
				assert("+$%d"%s.pair_quote(form.pair[0],form.pair[1]) in form.income.text)
			form.doubles[i].grab_focus()
			assert(form.pair==[i,i])
		case_key(KEY_ESCAPE)
		form.ride.pressed.emit()
		assert(s.done==0 and not game.driver)
