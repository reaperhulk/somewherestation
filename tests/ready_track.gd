extends "res://tests/desk.gd"

const Track = preload("res://ready_track.gd")
const Service = preload("res://service.gd")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for data in [null,["RSC","RC","S",0,2,1],["RRS","S","R",-1,-1,2],["B","C","S",-1,-1,2],["","C","S",2,0,1],["R",null,0,2,0,1]]:
		var test := Track.new()
		test.restore(data,1,9)
		assert(test.pack()==Track.new().pack())
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	var yard = s.siding
	assert(not yard.open(s))
	assert(s.book_pair(2,2) and s.serve(2) and s.dispatch()>0)
	ui.construct()
	assert(s.level==1 and yard.open(s))
	var slot := "user://ready-track-%d.cfg"%OS.get_process_id()
	ui.reserve(0,0)
	ui.choose(1)
	await capture("ready-fares")
	press("Pull a car")
	assert(ui.page=="siding")
	await capture("ready-tracks")
	case_key(KEY_2)
	case_key(KEY_1)
	assert(yard.tracks==yard.START)
	case_key(KEY_3)
	assert(yard.tracks==["RSC","R","SC"] and not yard.shunt(2,1))
	await capture("ready-move")
	case_key(KEY_U)
	assert(yard.tracks==yard.START)
	var board = ui.sheet.get_child(-1)
	assert(not board.can_drop(Vector2.ZERO,board.rails[1],0))
	assert(board.can_drop(Vector2.ZERO,board.rails[1],2))
	await process_frame
	await process_frame
	var origin: Vector2 = board.rails[1].global_position+Vector2(300,31)
	var target: Vector2 = board.rails[2].global_position+Vector2(300,31)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = origin
	click.pressed = true
	click.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(click,true)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = target
	drag.relative = target-origin
	root.push_input(drag,true)
	assert(root.gui_is_dragging())
	click = click.duplicate()
	click.pressed = false
	click.button_mask = 0
	click.position = target
	root.push_input(click,true)
	assert(yard.tracks==["RSC","R","SC"])
	case_key(KEY_ENTER)
	assert(s.manifest==[0,0] and yard.booked==1)
	var price: int = s.quote()
	assert(s.select(1,1) and yard.booked==-1 and s.select(1,0) and s.quote()==price-8)
	for i in 6:
		var track: int = [1,0,2,0,0,2][i]
		var town: int = yard.end(track)
		ui.reserve(0,town)
		var base: int = s.pair_quote(town,town)
		case_key(KEY_2,true)
		assert(ui.page=="siding")
		case_key(KEY_1+track)
		case_key(KEY_ENTER)
		var extra := 8 if i==0 else 12
		assert(ui.page=="" and s.quote()==base+extra and "Ready track" in ui.instruction.text)
		var next = s.next_day(town*4)
		assert(next.siding.left()==5-i and yard.left()==6-i)
		assert(next.siding.booked==-1 and next.siding.move_from==-1)
		assert(s.save_game(slot,1)==OK)
		var restored := Service.new()
		assert(restored.try_restore(slot)==1 and restored.siding.pack()==yard.pack() and restored.quote()==s.quote())
		var cash: int = s.funds
		game.act(2)
		game.act(3)
		game._process(15.)
		assert(s.register.entries[0].charges["Ready track"]==extra and s.funds==cash+base+extra)
		assert(s.register.total(0)==base+extra and yard.pack()==next.siding.pack())
		if s.ready_to_build(): ui.construct()
	assert(not yard.open(s) and s.level==3)
	assert(s.save_game(slot,1)==OK)
	var final := Service.new()
	assert(final.try_restore(slot)==1 and not final.siding.left() and final.register.total(0)==s.register.total(0))
	DirAccess.remove_absolute(slot)
	game.street_view()
	ui.controls.hide()
	await capture("ready-roof")
	game.focus = Vector3(game.street.SHOP_X[0],2.45,-1.04)
	game.distance = 5.
	game.update_view()
	await capture("ready-brass")
	if render:
		await process_frame
		game.queue_free()
		await process_frame
	print("Ready track tests passed")
	quit()
