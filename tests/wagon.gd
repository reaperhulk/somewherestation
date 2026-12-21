extends "res://tests/desk.gd"

func click_at(point: Vector2):
	var tap := InputEventMouseButton.new()
	tap.pressed = true
	tap.position = point
	tap.button_index = MOUSE_BUTTON_LEFT
	game._unhandled_input(tap)

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for choice in 3:
		game = preload("res://station.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.cover.show_cover()
		ui.cover.drive_button.pressed.emit()
		var cab = game.driver
		for frame in 700:
			game._process(.04)
			if cab.lesson_hold: break
		assert(cab.inspecting() and not cab.at_stage())
		if choice==0:
			await capture("wagon-choice")
			assert(cab.flags.posts[0][1].packing=="stakes")
		elif choice==1:
			case_key(KEY_V)
			assert(cab.at_stage() and cab.scouting)
			game._process(.25)
			await capture("wagon-signal")
		else:
			case_key(KEY_2)
			for frame in 700:
				game._process(.04)
				if cab.lesson_hold: break
			assert(cab.at_stage() and not cab.scouting)
			assert(cab.flags.bounce.visible)
			var phase: float = cab.flags.phase
			game._process(.28)
			assert(cab.flags.phase>phase)
			await capture("wagon-road")
		click_at(Vector2(32,40))
		assert(cab.inspecting() and not cab.signalled)
		var target: Vector2 = cab.pickup_point()
		assert(root.get_visible_rect().has_point(target) and target.y<cab.get_global_rect().position.y)
		click_at(target)
		assert(not cab.lesson_hold and cab.signalled==(choice==1))
		assert(not cab.flags.bounce or not cab.flags.bounce.visible)
		for frame in 800:
			game._process(.04)
			if cab.flags.transfer>=0: break
		assert(cab.flags.transfer==(0 if choice==0 else 3))
		assert(ui.s.stamps==([1,0,0] if choice==0 else [0,1,0]))
		if choice==0:
			for i in 9:
				var stops = cab.Flags.new()
				var freight: String = ui.s.CARGO[i/3][i%3]
				stops.calls = [{"side":0,"at":24.,"load":freight}]
				stops.install(game)
				var truck = stops.posts[0][1]
				assert(truck.packing==["stakes","tin","press","timber","desk","trees","paper","pipe","medicine"][i])
				var cost := 0
				for node in truck.get_children():
					cost += node.multimesh.mesh.get_faces().size()/3*node.multimesh.instance_count
				print(freight,"   ",truck.get_child_count()," batches   ",cost," triangles")
				assert(truck.get_child_count() in [2,3] and cost>0 and cost<=1500)
				stops.markers.free()
		game.free()
		await process_frame
	print("Wagon tests passed")
	quit()
