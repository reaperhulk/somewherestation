extends "res://tests/spare_bay.gd"

func run():
	for town in 2:
		var s = opening_trip(town)
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		var ch = ui.chapter
		ch.enabled = true
		game.refresh()
		ui.update()
		assert(ch.bay_button.is_visible_in_tree() and ch.bay_routes()==[town*3+1-town,town*3+2])
		assert(game.Driving.pair_route(s,[town,2])=="Silver Bend")
		await capture("spare-desk-%d"%town)
		case_key(KEY_1,true)
		assert(ui.page=="spare_bay")
		await capture("spare-routes-%d"%town)
		if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
		case_key(KEY_ESCAPE)
		assert(not s.done and not game.moving and ui.page=="")
		ch.bay_button.pressed.emit()
		case_key(KEY_2)
		var cab = game.driver
		assert(cab and cab.bay_local and not cab.junction and not cab.line and game.spare_car)
		assert(s.register.entries[0].train=="local" and s.register.entries[0].pair==[town,2])
		await stop_at(cab,0)
		assert(s.stamps[town]==2 and not reload_game(s).council.plans.linked(town,2))
		await stop_at(cab,1)
		assert(s.stamps[2]==2 and cab.flags.earned_reload)
		var restored = reload_game(s).council
		assert(restored.plans.linked(town,2))
		assert(restored.winter_crew(town+4) and not restored.winter_crew(3))
		case_key(KEY_ESCAPE)
		game._process(35.)
		assert(not game.moving and ch.bay_button.visible)
		await capture("spare-next-%d"%town)
		if render: assert(root.get_visible_rect().encloses(ui.menu.get_global_rect()))
		case_key(KEY_1,true)
		await capture("spare-links-%d"%town)
		s.council.plans.focus = town
		case_key(KEY_1)
		cab = game.driver
		assert(cab and cab.flags.second_bay)
		await stop_at(cab,0)
		await stop_at(cab,1)
		case_key(KEY_ESCAPE)
		game._process(35.)
		assert(ch.bay_button.visible and ch.bay_routes()==[3*(1-town)+2,6+(1-town)])
		var saved = reload_game(s)
		assert(saved.council.plans.partner==town)
		for destination in [1-town,2]: assert(saved.council.plans.reloads(destination))
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Spare routes tests passed")
	quit()
