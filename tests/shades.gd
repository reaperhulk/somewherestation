extends "res://tests/desk.gd"
const Quilt = preload("res://school_quilt.gd")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var count := 0
	for bits in 65536:
		if Quilt.balanced(bits): count += 1
	assert(count==90)
	for a in [0x00ff,0x113f,0x898f,0x8771,0x2b71,0xbba0]:
		assert(Quilt.count(a)==8)
		var cloth: int = a
		for step in 8:
			if Quilt.balanced(cloth): break
			var swap := Quilt.hint(cloth)
			assert(swap.min()>=0)
			cloth ^= (1<<swap[0])|(1<<swap[1])
		assert(Quilt.balanced(cloth))
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	var flags = preload("res://flag_stops.gd").new()
	flags.calls = flags.offers(s,[0,1]).slice(1)
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	game.refresh()
	case_key(KEY_6)
	case_key(KEY_2)
	for i in 1500:
		game._process(.04)
		if not game.moving: break
		if game.driver and game.driver.flags.picked: case_key(KEY_UP)
	assert(s.stamps[1]==2 and not game.moving)
	var funds: int = s.funds
	case_key(KEY_V,true)
	case_key(KEY_ENTER)
	case_key(KEY_ENTER)
	assert(game.site_work.question==-1)
	case_key(KEY_3)
	var panel = game.site_work
	assert(panel.bits==Quilt.START and panel.finish.disabled)
	await capture("calico-start")
	case_key(KEY_ENTER)
	assert(game.site_work==panel)
	for cell in [0,15]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		tap.position = game.camera.unproject_position(panel.Cloth.CENTER+Vector3.RIGHT*(cell%4-1.5)*panel.STEP+Vector3.DOWN*(cell/4-1.5)*panel.STEP)
		assert(root.get_visible_rect().has_point(tap.position) and tap.position.y<panel.get_global_rect().position.y)
		game._unhandled_input(tap)
	assert(panel.bits==(Quilt.START^32769))
	case_key(KEY_Z)
	assert(panel.bits==Quilt.START)
	case_key(KEY_D)
	case_key(KEY_H)
	await capture("calico-hint")
	case_key(KEY_SPACE)
	case_key(KEY_SPACE)
	var draft: int = panel.bits
	case_key(KEY_ESCAPE)
	assert(s.shades.draft==draft and not game.cottonwood.shades)
	var file := "user://shades-%d.cfg"%OS.get_process_id()
	assert(s.save_game(file,1)==OK)
	var saved = preload("res://service.gd").new()
	assert(saved.try_restore(file)==1 and saved.shades.draft==draft)
	case_key(KEY_E,true)
	await capture("calico-page")
	press("Sew shades")
	panel = game.site_work
	assert(panel.bits==draft)
	for i in 8:
		if not panel.finish.disabled: break
		case_key(KEY_H)
		case_key(KEY_SPACE)
		case_key(KEY_SPACE)
	var done: int = panel.bits
	assert(Quilt.balanced(done) and done>>16==1)
	await capture("calico-done")
	case_key(KEY_ENTER)
	assert(not game.site_work and s.day==3 and s.funds==funds)
	assert(game.cottonwood.shades.pattern==done and not s.shades.draft)
	await capture("calico-school")
	assert(s.save_game(file,1)==OK and saved.try_restore(file)==1 and saved.shades.hung==done)
	DirAccess.remove_absolute(file)
	saved.shades.restore(saved,[Quilt.START,65535])
	assert(not saved.shades.hung and not saved.shades.draft)
	case_key(KEY_4)
	case_key(KEY_ESCAPE)
	game._process(15.)
	case_key(KEY_E,true)
	press("Sew shades")
	case_key(KEY_D)
	case_key(KEY_ESCAPE)
	assert(game.cottonwood.shades.visible and game.cottonwood.shades.pattern==done and s.shades.draft!=done)
	game.free()
	await create_timer(.35).timeout
	print("Shades tests passed")
	quit()
