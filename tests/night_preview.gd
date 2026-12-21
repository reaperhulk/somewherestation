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
	for trip in 9:
		var town := 2-trip%3
		assert(s.book_pair(town,town) and s.serve(2))
		assert(preload("res://tests/lamp_routes.gd").send(s)>0)
		assert(s.seats.choose(s,s.seats.aboard,trip%2))
		assert(s.tags.choose(s,town*3+trip/3,trip%2))
		s.improve()
	assert(s.level==4 and s.charter.invite(s,6))
	s.shades.hung = 0x26996
	game.build_shop(4)
	game.refresh()
	var money: int = s.funds
	var day: int = s.day
	ui.open("finale")
	var ticket = ui.dedication_ticket
	var camera: Transform3D = game.camera.transform
	var light: float = game.evening
	await capture("preview-ticket")
	case_key(KEY_N)
	var fill: Array = ui.night_picks.duplicate()
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = ticket.visit_rect().get_center()
	ticket._gui_input(tap)
	var panel = game.site_work
	assert(panel and not ui.shade.visible)
	case_key(KEY_1)
	case_key(KEY_LEFT)
	assert(panel.index==8)
	case_key(KEY_RIGHT)
	assert(panel.index==0)
	for i in 9:
		case_key(KEY_1+i)
		assert(panel.index==i)
		case_key(KEY_SPACE)
		assert(game.porch_music.playing and ticket.phrase and is_equal_approx(ticket.phrase.get_length(),4.))
		if i==6:
			panel._process(.01)
			assert(panel.visits.solo)
			await capture("preview-cornet")
		if i==7: assert(game.bend_stop.town.fingering[1]==0)
	case_key(KEY_ESCAPE)
	assert(not game.site_work and ui.shade.visible and ui.night_picks==fill and s.charter.town_views==0)
	assert(camera.is_equal_approx(game.camera.transform) and light==game.evening)
	case_key(KEY_N)
	assert(ui.night_picks==[-1,-1,-1])
	case_key(KEY_F)
	case_key(KEY_5)
	for i in 9:
		assert(ticket.face.get_string_size(ticket.back_title(i),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=ticket.visit_rect().position.x-32)
	await capture("preview-back")
	case_key(KEY_V)
	assert(game.site_work.index==4)
	await capture("preview-shades")
	game.muted = true
	case_key(KEY_SPACE)
	var rehearsal = game.site_work
	rehearsal._process(.01)
	var far: float = game.distance
	rehearsal._process(4.)
	assert(game.distance<far and not game.porch_music.playing)
	game.muted = false
	case_key(KEY_ENTER)
	assert(ticket.reverse and ui.night_picks==[-1,4,-1] and s.charter.town_views==16)
	case_key(KEY_F)
	for i in [0,6,4]:
		case_key(KEY_V)
		case_key(KEY_1+i)
		if i==4: case_key(KEY_T)
		else: case_key(KEY_ENTER)
	assert(ui.night_picks==[0,4,6] and s.charter.town_views==65)
	await capture("preview-cast")
	var path := "user://preview-%d.cfg"%OS.get_process_id()
	assert(s.save_game(path,1)==OK)
	var other = preload("res://service.gd").new()
	assert(other.try_restore(path)==1 and other.charter.town_views==65)
	var data := ConfigFile.new()
	assert(data.load(path)==OK)
	data.set_value("station","town_views",512)
	assert(data.save(path)==OK and other.try_restore(path)==1 and not other.charter.town_views)
	DirAccess.remove_absolute(path)
	assert(s.charter.tales.count()==0 and s.charter.tiles==0)
	press("Ride the night train")
	for i in 4:
		game._process(2. if i==0 else 4.)
		assert(game.special.visiting()==(i in [0,2]))
		if i==2: assert(game.special.visits.stops[i]==0)
	game._process(2.1)
	assert(s.charter.tales.count()==1 and s.day==day and s.funds==money)
	# Let the printed tale and queued ride nodes finish a frame before teardown.
	if render:
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Night preview tests passed")
	quit()
