extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var s = game.service
	s.stamps = [2,2,2]
	s.level = 3
	game.build_shop(3)
	game.refresh()
	ui = game.desk
	s.book_pair(2,2)
	case_key(KEY_6)
	press("Work the creek switch")
	case_key(KEY_B)
	case_key(KEY_F)
	case_key(KEY_ESCAPE)
	assert(s.manifest==[2,2] and s.done==3)
	ui.close()
	var i := 0
	for pair in [[1,0],[1,2],[0,2],[2,1]]:
		case_key(KEY_6)
		press("Work the creek switch")
		case_key(KEY_B)
		var panel = ui.switch_panel
		for k in 2:
			for step in 3:
				if panel.pair[k]!=pair[k]: case_key([KEY_P,KEY_F][k])
		assert(panel.pair==pair)
		case_key(KEY_1 if i%2==0 else KEY_2)
		assert(panel.send.disabled)
		case_key(KEY_ENTER)
		assert(s.day==i+1 and not game.moving)
		case_key(KEY_2 if i%2==0 else KEY_1)
		assert(not panel.send.disabled)
		game._process(.55)
		await capture("ferry-wire%d"%i)
		case_key(KEY_ENTER)
		assert(s.done==7 and s.manifest==pair and not game.moving)
		var total: int = s.funds+s.quote()
		case_key(KEY_ENTER)
		assert(game.moving and game.westbound()==(i%2==0))
		assert(s.funds==total and s.ferry.dates.size()==i+1)
		game._process(30.)
		assert(not game.moving)
		i += 1
	case_key(KEY_6)
	press("Work the creek switch")
	case_key(KEY_B)
	case_key(KEY_R)
	assert(ui.switch_panel.ringing)
	assert(game.landing and game.landing.foundry==1)
	var bell = game.landing
	assert(bell.mesh==bell.close and bell.close.get_surface_count()==1)
	assert(bell.far.get_faces().size()<bell.close.get_faces().size()/4)
	assert(bell.far.get_faces().size()<=900)
	game._process(.26)
	assert(bell.hits==1)
	if render:
		# The clapper shoulder approaches the inside taper at reversal.
		var turn: Vector4 = bell.get_instance_shader_parameter("swing")
		var angle := atan2(turn.y,turn.x)-atan2(turn.w,turn.z)
		for shoulder in [Vector2(.419,.036),Vector2(.447,.044)]:
			var tip: Vector2 = shoulder.rotated(angle)
			var gap := lerpf(.129,.214,(tip.x-.33)/.12)-tip.y
			assert(gap>=0. and gap<.001)
	await capture("ferry-strike")
	game._process(4.)
	assert(game.landing.hits==8)
	game._process(1.)
	assert(not ui.switch_panel.ringing and ui.switch_panel.visible)
	assert(bell.mesh==bell.far or game.camera.position.distance_to(bell.position)<10.5)
	await capture("ferry-finished")
	case_key(KEY_R)
	case_key(KEY_ESCAPE)
	assert(not ui.switch_panel.ringing and ui.page=="creek_switch")
	if render:
		case_key(KEY_ESCAPE)
		ui.close()
		s.day = 100004
		s.ferry.dates = [100000,100001,100002,100003]
		case_key(KEY_6)
		press("Work the creek switch")
		case_key(KEY_B)
		await capture("ferry-long")
	case_key(KEY_ESCAPE)
	print("Ferry tests passed")
	if render:
		for k in 30: await RenderingServer.frame_post_draw
	quit()
