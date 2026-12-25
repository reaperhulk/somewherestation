extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for town in [1,1,2]:
		assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
	game.refresh()
	ui.update()
	ui.choose(0)
	var form = ui.sheet.get_child(-1)
	form.picks[1].grab_focus()
	form.pick_map(2)
	assert("Valley fork" in form.ride.text and "orchard or fountain" in form.advice.text)
	await capture("valley-ticket")
	case_key(KEY_ESCAPE)
	for trip in 4:
		var day: int = s.day
		var cash: int = s.funds
		var p := 1 if trip%2==0 else 2
		ui.reserve(0,p)
		ui.reserve(1,3-p)
		assert("Valley fork" in ui.actions[3].text)
		var fare: int = s.quote()
		case_key(KEY_4)
		var cab = game.driver
		assert(cab.junction and cab.fork)
		game._process(6.)
		assert(not game.moving and s.day==day and s.funds==cash)
		if trip==0:
			assert("orchard or fountain" in cab.buttons.get_child(2).text)
			await capture("valley-fork")
			case_key(KEY_3)
		elif trip==1:
			assert("Pace for cream" in cab.buttons.get_child(1).text)
			case_key(KEY_3)
			assert(cab.selected<0)
			case_key(KEY_1)
		elif trip==2:
			cab.buttons.get_child(1).pressed.emit()
		else: case_key(KEY_ESCAPE)
		game._process(.05)
		assert(game.moving and s.day==day+1 and s.funds==cash+fare)
		assert(s.register.entries[0].train==["local","bend","east","east"][trip])
		if trip==0:
			assert(cab.flags.calls.size()==2)
			for i in 600:
				if not cab.flags.calls: break
				var gap: float = cab.aim_distance()-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
				if cab.lever!=cab.Lever.BRAKE and gap<=.32: case_key(KEY_SPACE)
				game._process(.03)
			assert(s.stamps==[0,3,1] and cab.flags.picked)
			await capture("valley-orchard")
			var slot := "user://valley-fork-%d.cfg"%OS.get_process_id()
			assert(s.save_game(slot,1)==OK)
			var copy = preload("res://service.gd").new()
			assert(copy.try_restore(slot)==1 and copy.stamps==s.stamps and copy.charter.held==s.charter.held)
			DirAccess.remove_absolute(slot)
		elif trip==2: assert(cab.dairy and cab.dairy.town==1)
		if game.driver: case_key(KEY_ESCAPE)
		game._process(42.)
		assert(not game.driver and not game.moving)
		if trip==0:
			assert(ui.WireVisit.latest(s)==5 and ui.site_button.visible)
			case_key(KEY_V,true)
			assert(game.site_work.index==5)
			case_key(KEY_ENTER)
			case_key(KEY_ENTER)
			case_key(KEY_3)
			assert(ui.page=="orchard" and not game.site_work)
			ui.close()
		elif trip==1: assert(ui.WireVisit.latest(s)==-1)
	if render:
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Valley fork tests passed")
	quit()
