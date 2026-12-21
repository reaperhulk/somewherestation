extends "res://tests/desk.gd"

const Rain = preload("res://porch_water.gd")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var seen := {}
	var states := [[8,0,0]]
	for v in states:
		if seen.has(v): continue
		seen[v] = true
		for a in 3:
			for b in 3:
				var after := Rain.pour(v,a,b)
				if after: states.append(after)
		var puzzle := Rain.new()
		puzzle.levels = v
		for j in 16:
			if puzzle.crop(): break
			var tip := puzzle.hint()
			assert(tip>=0 and puzzle.move(tip/3,tip%3))
		assert(puzzle.crop())
	assert(seen.size()==16)
	for bad in [[[8,0,0],[4,4,0],1],[[8,0,0],[3,5,0],1],[[8,0,0],["3",2,3],2]]:
		var puzzle := Rain.new()
		puzzle.restore(bad)
		assert(not puzzle.planted)
	var long_game := Rain.new()
	for i in 90:
		assert(long_game.move(0,1) and long_game.move(1,0))
	assert(long_game.trail.size()<=64)
	var restored := Rain.new()
	restored.restore(long_game.record())
	restored.undo()
	assert(restored.levels==[3,5,0])
	for crop in [1,2]: await porch(crop)
	print("Rain tests passed")
	quit()

func porch(crop: int):
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	for pair in [[0,1],[1,0]]:
		var flags = preload("res://flag_stops.gd").new()
		flags.calls = flags.offers(s,pair)
		assert(s.book_pair(pair[0],pair[1]) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	s.tags.choose(s,1,crop-1)
	s.seats.choose(s,1,0)
	game.refresh()
	var slot := "user://rain-%d.cfg"%OS.get_process_id()
	case_key(KEY_V,true)
	assert(game.site_work.question==-1)
	if crop==1: case_key(KEY_3)
	else: game.site_work.options[0].pressed.emit()
	var visit = game.site_work
	visit.set_process(false)
	if crop==1: await capture("rain-table")
	case_key(KEY_H)
	assert("suggests" in visit.message.text)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.camera.unproject_position(visit.table.tubs[0].global_position+Vector3.UP*.24)
	game._unhandled_input(click)
	assert(visit.source==0)
	case_key(KEY_2)
	visit._process(.5)
	assert(visit.table.stream.visible)
	if crop==1: await capture("rain-pour")
	case_key(KEY_ESCAPE)
	assert(not game.site_work and s.rain.levels==[3,5,0])
	assert(s.save_game(slot,1)==OK)
	var loaded = preload("res://service.gd").new()
	assert(loaded.try_restore(slot)==1 and loaded.rain.levels==[3,5,0])
	loaded.rain.undo()
	assert(loaded.rain.levels==[8,0,0])
	case_key(KEY_V,true)
	case_key(KEY_3)
	visit = game.site_work
	visit.set_process(false)
	case_key(KEY_Z)
	var path := [12,23,31,23,12,23,31] if crop==1 else [13,32,13,32,21,32,13]
	for pair in path:
		case_key(KEY_1+pair/10-1)
		case_key(KEY_1+pair%10-1)
		assert(visit.destination>=0)
		visit._process(.51)
		visit._process(.5)
	assert(s.rain.crop()==crop and visit.accept.visible)
	if crop==2: await capture("rain-ready")
	case_key(KEY_ENTER)
	assert(not game.site_work and game.homestead.home.crop==crop)
	await capture("rain-beds-"+str(crop))
	assert(s.save_game(slot,1)==OK and loaded.try_restore(slot)==1 and loaded.rain.planted==crop)
	DirAccess.remove_absolute(slot)
	game.act(4)
	assert(s.book_pair(2,2) and s.serve(2) and s.dispatch()>0)
	if not s.ready_to_build(): assert(s.book_pair(2,2) and s.serve(2) and s.dispatch()>0)
	game.act(4)
	assert(game.bluff and game.bluff.home.crop==crop)
	game.ortega_view()
	assert(not ui.offer_water())
	game.free()
	await process_frame
