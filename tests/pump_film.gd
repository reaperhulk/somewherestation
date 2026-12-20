extends "res://tests/desk.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	assert(ui.s.book_pair(0,0))
	game.refresh()
	game.record_train = true
	for i in 3: case_key(KEY_6,true)
	assert(game.rod_view==3)
	case_key(KEY_H)
	var pump = game.cars[0].metalwork
	var strikes := 0
	for frame in 120:
		if frame==24:
			case_key(KEY_H)
			case_key(KEY_3)
			case_key(KEY_H)
			assert(game.scenery.crane.elapsed>=0.)
		# Ease down to the piston before the first stroke. Rise over the
		# flange for a wider view as the crane swings away.
		game.yaw = .14+.29*smoothstep(0.,32.,frame)+.26*smoothstep(74.,120.,frame)
		game.pitch = .115+.13*(1.-smoothstep(0.,26.,frame))+.22*smoothstep(74.,120.,frame)
		game.distance = 1.04+.54*smoothstep(74.,120.,frame)
		var before: int = game.rail_sound.next
		game._process(1./24.)
		if game.rail_sound.next!=before: strikes += 1
		await RenderingServer.frame_post_draw
	assert(strikes==6 and pump.get_instance_shader_parameter("pump_lift")==0.)
	game.silence_train()
	game.queue_free()
	for i in 4: await process_frame
	print("Pump film finished")
	quit()
