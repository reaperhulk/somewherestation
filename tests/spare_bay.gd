extends "res://tests/town_plans.gd"

const Flags = preload("res://flag_stops.gd")

func opening_trip(town: int):
	var s = preload("res://service.gd").new()
	var flags = Flags.new()
	flags.calls = flags.offers(s,[0,1])
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0)
	if town: flags.calls.pop_front()
	assert(flags.collect(s) and flags.sponsor(s)==town)
	assert(flags.sponsor(reload_game(s))==town)
	var other := 1-town
	flags.calls = flags.offers(s,[other,2] if town==0 else [2,other])
	assert(s.book_pair(other,2) if not town else s.book_pair(2,other))
	assert(s.serve(2) and s.dispatch()>0 and flags.collect(s))
	assert(s.stamps==[1,1,1])
	return reload_game(s)

func stop_at(cab,side: int):
	case_key(KEY_V)
	assert(cab.inspecting() and cab.at_stage()==bool(side))
	if side==0 and game.service.day==4: await capture("spare-preview")
	case_key(KEY_SPACE)
	for tick in 1000:
		game._process(.05)
		if cab.flags.picked: break
	assert(cab.flags.picked and cab.speed==0. and cab.flags.calls.size()==1-side)

func run():
	for town in 2:
		var s = opening_trip(town)
		assert(Flags.sponsor(s)==town)
		var pair := [town,1-town]
		assert(Flags.double_call(s,Flags.offers(s,pair)))
		assert(not Flags.double_call(s,Flags.offers(s,[1-town,town])))
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		assert(ui.chapter.keys[1]==town*3+1-town and "both flags" in ui.chapter.trains[1].text)
		await capture("spare-pair-%d"%town)
		ui.chapter.trains[1].pressed.emit()
		var cab = game.driver
		assert(cab and cab.flags.second_bay and cab.flags.calls.size()==2)
		await stop_at(cab,0)
		assert(s.stamps[town]==2 and s.stamps[1-town]==1)
		assert(reload_game(s).charter.held[1-town]==2)
		await capture("spare-stage-%d"%town)
		await stop_at(cab,1)
		assert(s.stamps==[2,2,1] and not s.charter.waiting())
		assert(cab.flags.earned_reload and "clock reload" in cab.report.text)
		if not town: await capture("reload-earned")
		var copy = reload_game(s)
		assert(copy.stamps==s.stamps and copy.seats.days==s.seats.days)
		assert(copy.charter.dates[1]==3 and copy.charter.dates[4]==3)
		case_key(KEY_ESCAPE)
		game._process(35.)
		assert(not game.driver and not game.moving)
		await capture("spare-finish-%d"%town)
		if town==1:
			# With both branches open the third choice returns to the flags.
			s.council.plans.focus = 1
			game.refresh()
			ui.update()
			assert(ui.chapter.keys==[4,5])
			ui.chapter.trains[1].pressed.emit()
			cab = game.driver
			assert(cab.fork and cab.junction and "both flags" in cab.label.text)
			case_key(KEY_3)
			game._process(.05)
			assert(cab.flags.second_bay)
			await stop_at(cab,0)
			assert(s.council.plans.partner==1)
			case_key(KEY_2)
			assert(not cab.flags.calls and cab.flags.transfer==5)
			case_key(KEY_ESCAPE)
			game._process(35.)
			var saved = reload_game(s)
			assert(saved.stamps==[2,3,1] and saved.charter.held[2]==2 and saved.council.plans.partner==1)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Spare bay tests passed")
	quit()
