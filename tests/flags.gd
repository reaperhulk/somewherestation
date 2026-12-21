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
		ui.reserve(0,pair[0])
		ui.reserve(1,pair[1])
		if trip==0: assert("extra pickup" in ui.instruction.text)
		var cash: int = s.funds+s.quote()
		case_key(KEY_4)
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
				await capture("flag-approach-%d"%trip)
				case_key(KEY_SPACE)
			if trip!=2 and not near and cab.aim_distance()-cab.metres<2.:
				near = true
				await capture("flag-landing-%d"%trip)
			game._process(delta)
		assert(not cab.flags.calls and game.driver and cash==s.funds)
		if trip!=2:
			assert(cab.speed==0. and s.stamps[0]==trip+1)
			assert(cab.flags.picked in s.register.entries[0].notes)
			assert(s.charter.dates[trip]==trip+1)
			assert(s.seats.days[trip]==trip+1)
			await capture("flag-arrival-%d"%trip)
			case_key(KEY_UP)
		else: assert(not cab.flags.picked and before==s.stamps)
		assert(s.save_game(slot,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(slot)==1 and copy.stamps==s.stamps)
		assert(copy.seats.days==s.seats.days and copy.charter.held==s.charter.held)
		assert(copy.charter.dates==s.charter.dates and copy.charter.early_freight==s.charter.early_freight)
		case_key(KEY_ESCAPE)
		game._process(45.)
		assert(not game.moving)
	check_flag_transfers(slot)
	DirAccess.remove_absolute(slot)
	if render:
		await process_frame
		game.queue_free()
		await process_frame
	print("Flag stop tests passed")
	quit()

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
					assert(copy.seats.days==s.seats.days and copy.register.entries[0].notes==s.register.entries[0].notes)
