extends "res://tests/desk.gd"

func early_route(slot: String):
	var s = game.service
	for key in [5,6,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		s.improve()
	assert(s.level==2 and s.stamps==[1,1,1])
	game.build_shop(2)
	game.refresh()
	ui.reserve(0,0)
	ui.reserve(1,0)
	ui.choose(2)
	game.run_west()
	game._process(36.)
	assert(not game.east and s.bluff_street.count()==1)
	case_key(KEY_4)
	var panel = game.rounds
	case_key(KEY_SPACE)
	for j in 140:
		if not panel.throws and panel.ready_to_throw: case_key(KEY_SPACE)
		game._process(.04)
		if panel.finished: break
	assert(panel.choices==[0] and "via stage" in panel.towns[0].text)
	case_key(KEY_2)
	assert(game.driver and game.driver.destination=="Depot" and game.moving)
	case_key(KEY_ESCAPE)
	game._process(40.)
	assert(game.east and ui.guide.at_tray() and s.parcels.stamp(0,1)==5)
	assert(s.save_game(slot,1)==OK)
	var restored = preload("res://service.gd").new()
	assert(restored.try_restore(slot)==1 and restored.parcels.ledger==s.parcels.ledger)

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	var slot := "user://paper-round-%d.cfg"%OS.get_process_id()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for town in [0,1,2,0,1,2,0,1,2]:
		assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
		if s.level<3: s.improve()
	assert(s.level==3)
	game.build_shop(3)
	game.refresh()
	for i in 5:
		var key: int = s.bluff_street.TRAINS[i]
		ui.reserve(0,key/3)
		ui.reserve(1,key%3)
		ui.choose(2)
		game.run_west()
		game._process(36.)
		assert(not game.moving and s.bluff_street.latest(s.day)==i)
		assert("Paper route" in ui.actions[3].text)
		if i in [1,2,3]: continue
		var cash: int = s.funds
		var day: int = s.day
		if i==0: await capture("paper-invite")
		case_key(KEY_4)
		var panel = game.rounds
		assert(panel and panel.route.size()==i+1)
		await capture("paper-ready-%d"%i)
		case_key(KEY_SPACE)
		case_key(KEY_SPACE)
		game._process(.72)
		assert(panel.landed==0 and panel.flight<0.)
		case_key(KEY_SPACE)
		game._process(.16)
		assert(panel.flight>0. and panel.packet.rotation.x>0.)
		case_key(KEY_R)
		assert(panel.packet.rotation==Vector3.ZERO and panel.flight<0.)
		if i==4:
			assert("brass trim" in panel.label.text)
			case_key(KEY_F)
		panel.action.pressed.emit()
		for j in 1400:
			var step: float = .04 if i==0 else .016
			if panel.flight<0. and panel.target(panel.marker.position.x)>=0:
				if i==0: await capture("paper-aim")
				case_key(KEY_SPACE)
				if i==4 and not panel.landed:
					var predicted: Vector3 = panel.end
					case_key(KEY_F)
					game._process(.3)
					assert(panel.end==predicted)
					case_key(KEY_F)
					case_key(KEY_P)
					var at: Vector3 = panel.packet.position
					game._process(3.)
					assert(panel.packet.position==at)
					case_key(KEY_P)
					await capture("paper-flight")
			game._process(step)
			if panel.finished: break
		assert(panel.finished and panel.landed==(1<<(i+1))-1 and panel.throws==i+1)
		assert(s.bluff_street.gold==(i==4) and s.bluff_street.papers==panel.landed)
		await capture("paper-finish-%d"%i)
		assert(s.day==day and s.funds==cash)
		var shop := 0
		if i==0:
			assert(panel.choices==[0])
			case_key(KEY_2)
		else:
			assert(panel.choices==[4,3,2,1])
			case_key(KEY_1)
			shop = panel.choices.front()
			assert(shop==3)
			panel.towns[1].pressed.emit()
		assert(not game.rounds and game.driver and game.moving)
		assert(game.driver.destination==s.TOWNS[1+i/4])
		assert(s.day==day+1 and s.parcels.stamp(shop,1+i/4)==day)
		case_key(KEY_ESCAPE)
		game._process(40.)
		assert(not game.moving and ui.guide.at_tray() and ui.guide.selected==shop+5*(i/4))
		if i==0: await capture("paper-tray")
		var tray = game.scenery.parcel_tray
		var point: Vector2 = game.camera.unproject_position(tray.to_global(tray.CARD))
		assert(tray.pick(game.camera,point)==ui.guide.selected)
		if i==0: case_key(KEY_ENTER)
		else:
			await capture("paper-west-card")
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = point
			for down in [true,false]:
				event.pressed = down
				game._unhandled_input(event)
		assert(ui.page=="parcel_reply")
		if i==0: await capture("paper-letter")
		case_key(KEY_ESCAPE)
		assert(s.save_game(slot,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(slot)==1)
		assert(restored.parcels.ledger==s.parcels.ledger and not restored.parcels.offered(restored,shop))
		assert(restored.bluff_street.papers==s.bluff_street.papers and restored.bluff_street.gold==(i==4))
		if i==4:
			game.bluff_view(4)
			await capture("paper-brass")
		if i==0:
			var empty = preload("res://bluff_street.gd").new()
			empty.restore_round(63)
			assert(not empty.papers and not empty.gold)
	case_key(KEY_6)
	press("Bluff Street")
	press("Paper route")
	assert(game.rounds)
	case_key(KEY_ESCAPE)
	assert(game.bluff.delivery_mask==63)
	# The same sender can still fill its other slot by normal freight.
	assert(s.book_pair(0,0) and s.serve(2) and s.dispatch(true)>0)
	assert(s.parcels.waiting()==0 and not s.parcels.offered(s,1))
	assert(s.book_pair(1,2) and s.serve(2) and s.dispatch()>0)
	assert(s.parcels.full(0) and s.parcels.total()==3)
	assert(s.save_game(slot,1)==OK)
	var mixed = preload("res://service.gd").new()
	assert(mixed.try_restore(slot)==1 and mixed.parcels.ledger==s.parcels.ledger)
	var invalid = preload("res://bluff_parcels.gd").new()
	var twice: Array = s.parcels.ledger.duplicate(true)
	twice[2][1] = twice[2][2]
	invalid.restore(s,twice)
	assert(invalid.ledger.is_empty())
	mixed.bluff_street.papers = 0
	invalid.restore(mixed,s.parcels.ledger)
	assert(invalid.ledger.is_empty())
	game.free()
	await process_frame
	if not render:
		game = preload("res://station.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		early_route(slot)
		game.free()
		await process_frame
	print("Paper round tests passed")
	quit()
