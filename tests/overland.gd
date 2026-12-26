extends "res://tests/stage_drive.gd"

func tap(sign,i: int):
	var center: Vector2 = sign.panels[i][0].get_center()
	var point = sign.CENTER+Vector3(center.x,center.y,.052)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = game.camera.unproject_position(point)
	assert(sign.hit(game.camera,ev.position)==sign.panels[i][1])
	ev.pressed = true
	game._unhandled_input(ev)
	ev.pressed = false
	game._unhandled_input(ev)

func profile(sign):
	var original: int = game.quality
	for tier in 3:
		game.quality = tier
		game.configure()
		game.update_view()
		for shown in [false,true]:
			sign.visible = shown
			for frame in 4: await RenderingServer.frame_post_draw
			var counts := []
			for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
				for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
					counts.append(root.get_render_info(pass_type,metric))
			print("Overland tier ",tier," visible ",shown," ",counts)
	game.quality = original
	game.configure()
	game.update_view()

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = take_express(choice(0),0)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	var p = c.plans
	p.trained_road = 8
	joint(s,0,2)
	game.refresh()
	ui.update()
	var stop = game.stage_stop
	var sign = stop.signboard
	var original = sign.mesh
	game.refresh()
	assert(sign.mesh==original and original.get_surface_count()==1)
	assert(sign.global_position.is_equal_approx(sign.CENTER))
	assert(sign.global_position.z+sign.get_aabb().position.z>=2.129)
	ui.open("town_plans")
	case_key(KEY_V)
	await capture("overland-stop")
	tap(sign,1)
	assert(stop.reading and ui.chapter.plate_button.visible)
	await capture("overland-school")
	tap(sign,0)
	assert(not game.stage_drive)
	tap(sign,1)
	assert(game.stage_drive.line==2)
	drive(game.stage_drive,.05)
	case_key(KEY_ESCAPE)
	assert(stop.reading and stop.watching and sign.mesh!=original)
	await capture("overland-licence")
	if render: await profile(sign)
	print("Sign geometry ",sign.mesh.surface_get_array_index_len(0)/3)
	case_key(KEY_B)
	assert(not stop.reading)
	case_key(KEY_ESCAPE)
	ui.close()
	p.express_from = -1
	p.express_to = -1
	p.double_stage = 2
	p.driver_badges = 0
	game.refresh()
	stop = game.stage_stop
	sign = stop.signboard
	ui.open("town_plans")
	case_key(KEY_V)
	case_key(KEY_B)
	for i in 2:
		tap(sign,i)
		assert(game.stage_drive.line==2-2*i)
		drive(game.stage_drive,.05)
		case_key(KEY_ESCAPE)
	assert(p.driver_badges==5)
	await capture("overland-double")
	case_key(KEY_ESCAPE)
	ui.close()
	p.double_stage = 0
	p.stage_hub = 1
	p.driver_badges = 16
	game.refresh()
	ui.open("town_plans")
	case_key(KEY_V)
	ui.chapter.plate_button.pressed.emit()
	assert(game.stage_stop.signboard.panels.size()==3)
	await capture("overland-hub")
	tap(game.stage_stop.signboard,1)
	assert(game.stage_drive.line==4)
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(ui.page=="town_plans" and not ui.chapter.plate_button.visible)
	ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Overland tests passed")
	quit()
