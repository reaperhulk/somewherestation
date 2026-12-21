extends "res://tests/desk.gd"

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
		case_key(KEY_ESCAPE)
		assert(ui.page=="" and not game.rounds and game.bluff.paper_boxes.visible)
		assert(s.day==day and s.funds==cash and ui.actions[3].disabled)
		assert(s.save_game(slot,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(slot)==1)
		assert(restored.bluff_street.papers==s.bluff_street.papers and restored.bluff_street.gold==(i==4))
		if i==4: await capture("paper-brass")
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
	game.free()
	await process_frame
	print("Paper round tests passed")
	quit()
