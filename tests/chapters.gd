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
	assert(s.remaining(1,[2,1,0])==0 and s.remaining(1,[1,2,0])==0)
	assert(s.remaining(1,[0,2,1])==1 and s.remaining(2,[3,3,0])==1)
	assert(s.remaining(2,[3,2,1])==0 and s.remaining(3,[3,3,2])==1)
	var flags = preload("res://flag_stops.gd").new()
	flags.calls = flags.offers(s,[0,1])
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	var c = ui.chapter
	for opening in 3:
		for policy in 4: check_route(c,opening,policy)
	ui.cover.show_cover()
	ui.cover.start_button.pressed.emit()
	assert(c.visible and not ui.footer.visible and c.keys==[5,3])
	assert("Canyon road" in ui.instruction.text and "Roofing tin" in c.trains[1].text)
	await capture("town-crossroads")
	c.toggle.pressed.emit()
	assert(ui.footer.visible and not c.visible)
	c.toggle.pressed.emit()
	c.build_now.pressed.emit()
	assert(s.level==1 and c.shunts[1].is_visible_in_tree())
	await capture("town-office")
	c.shunts[1].pressed.emit()
	assert(ui.page=="siding" and c.target==3)
	case_key(KEY_2)
	var board = ui.sheet.get_child(-1)
	assert(board.pull.disabled)
	case_key(KEY_3)
	assert(not board.pull.disabled)
	await capture("town-shunt")
	case_key(KEY_ENTER)
	assert(game.driver and s.siding.left()==5 and s.stamps==[1,1,0])
	var cab = game.driver
	for i in 1500:
		game._process(.04)
		if not game.moving: break
		if not game.driver: continue
		if "Space now" in cab.label.text and not cab.assist: case_key(KEY_SPACE)
		if cab.flags.picked: case_key(KEY_UP)
		if "Brake now" in cab.label.text: case_key(KEY_SPACE)
	assert(not game.moving and s.stamps==[2,1,0] and c.visible)
	print("Specialized route ",s.stamps," till $",s.funds)
	assert(not s.project_need())
	assert("Corral" in ui.instruction.text and "Ortega home" in ui.instruction.text)
	assert(c.keys==[8,2])
	assert("both flags" in c.trains[1].text)
	await capture("town-fork")
	if s.funds<40:
		assert(s.book_pair(0,0) and s.serve(2) and s.dispatch()>0)
		game.refresh()
	assert(s.ready_to_build() and game.Works.available(s))
	await capture("town-trestle")
	var slot := "user://chapter-%d.cfg"%OS.get_process_id()
	assert(s.save_game(slot,1)==OK)
	var saved = preload("res://service.gd").new()
	assert(saved.try_restore(slot)==1 and saved.ready_to_build())
	assert(saved.improve() and saved.level==2 and saved.stamps==s.stamps and saved.stamps[2]==0)
	c.build_now.pressed.emit()
	var bridge = game.works
	assert(bridge)
	for turn in 10:
		if bridge.solved: break
		var move: Vector2i = bridge.next_move(bridge.levels)
		bridge.select(move.x)
		bridge.shift(move.y)
	assert(bridge.solved)
	bridge.commit(1)
	assert(s.level==2 and c.visible and not s.stamps[2])
	await capture("town-west")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Chapter tests passed")
	quit()

# Play from each first-day outcome, taking either card and missing or
# making the extra transfers. No market bonus or driving tips required.
func check_route(c,opening: int,policy: int):
	var s = preload("res://service.gd").new()
	for turn in 18:
		while s.ready_to_build(): assert(s.improve())
		if s.level==4: break
		var choices: Array = c.offers(s) if turn else [1]
		var key: int = choices.back() if policy&1 else choices.front()
		assert(c.caption(s,key)!="")
		var pair := [key/3,key%3]
		var route: String = game.Driving.pair_route(s,pair)
		var flags = preload("res://flag_stops.gd").new()
		flags.calls = flags.offers(s,pair)
		var pickup: bool = not flags.calls.is_empty() and route in ["Depot","Creek switch",game.Driving.FORK]
		if not turn: flags.calls = flags.calls.slice(opening)
		assert(s.book_pair(pair[0],pair[1]) and s.serve(2))
		assert(s.dispatch(route=="Creek switch" and not pickup,route=="Cottonwood",false,false,false,route=="Silver Bend")>0)
		if pickup and ((not turn and opening<2) or (turn and policy&2)): assert(flags.collect(s))
	assert(s.level==4 and s.stamps==[3,3,3] and s.lamp_mask()==7)
