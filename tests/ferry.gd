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
	await capture("ferry-finished")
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
