extends "res://tests/supper_relay.gd"

func run():
	var s = start()
	for town in 3: train(s,4*town)
	assert(s.improve())
	for key in s.bluff_street.TRAINS: train(s,key,true)
	for i in 5:
		for town in [2,1]:
			train(s,s.bluff_street.TRAINS[i],true)
			train(s,s.parcels.COURIERS[i]*3+town)
	var b = s.juniper
	for key in b.KEYS: train(s,key,true)
	b.sharing = true
	for key in [4,5]: train(s,key,true)
	b.sharing = false
	assert(b.party()==4 and b.together(0)==2)
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.hide()
	game.picnic_view()
	var party = game.bluff.party
	party.set_process(false)
	party._process(.89)
	game.update_view()
	await capture("juniper-bend")
	ui.show()
	if "--plate" not in OS.get_cmdline_user_args():
		await shoot(s)
	game.free()
	await process_frame
	print("Rosa tests passed")
	quit()

func shoot(s):
	var book = s.juniper
	var day: int = s.day
	var light: float = game.evening
	ui.open("halt")
	press("Take photograph")
	var session = game.rosa
	assert(session and not ui.visible)
	case_key(KEY_P)
	case_key(KEY_L)
	game._process(.94)
	assert(session.focus_guest==0 and session.clock>.9 and game.evening!=light)
	await capture("rosa-lens")
	if render:
		case_key(KEY_ENTER)
		for i in 3: await process_frame
	else:
		session.develop(load("res://art/juniper_print.png").get_image())
	assert(session.reviewing and session.caught and not book.gilt and not book.plate)
	await capture("rosa-proof")
	case_key(KEY_R)
	assert(not session.reviewing)
	case_key(KEY_ESCAPE)
	assert(ui.visible and not game.rosa and not book.plate and game.evening==light)
	train(s,4,true)
	game.refresh()
	var print_node = game.bluff.portrait
	assert(print_node.albumen.get_shader_parameter("plate").resource_path.ends_with("juniper_bend.png"))
	ui.open("halt")
	press("Take photograph")
	assert(not print_node.visible)
	game._process(.93)
	if render:
		case_key(KEY_ENTER)
		for i in 3: await process_frame
	else:
		game.rosa.develop(load("res://art/juniper_bend.png").get_image())
	case_key(KEY_ENTER)
	assert(not game.rosa and print_node.visible and book.plate and s.day==day+1)
	assert(print_node.albumen.get_shader_parameter("plate") is ImageTexture)
	for key in [5,7,8]: train(s,key,true)
	game.refresh()
	game.print_view()
	ui.hide()
	await capture("rosa-signed")
	ui.show()
	assert(print_node.albumen.get_shader_parameter("paw"))
	var copy = reload_game(s)
	assert(copy.juniper.plate==book.plate and copy.juniper.signatures()==4 and copy.juniper.gilt)
	assert(print_node.albumen.get_shader_parameter("gilt"))
	ui.open("halt")
	press("Retake photograph")
	case_key(KEY_ESCAPE)
	assert(book.plate==copy.juniper.plate)
	print("Portable print bytes ",book.plate.length())
	DirAccess.remove_absolute(slot)
