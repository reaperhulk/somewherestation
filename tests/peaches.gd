extends "res://tests/desk.gd"

const Tray = preload("res://peach_tray.gd")
const KEYS := [KEY_LEFT,KEY_UP,KEY_DOWN,KEY_RIGHT]

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for crop in [1,2]:
		var tray := Tray.new(crop)
		for invalid in [tray.GOAL[crop-1],[1,1,1],[2,3,-1],["a",1,2]]:
			tray.resume(invalid)
			assert(tray.fruit==tray.START[crop-1])
		var seen := {}
		var queue := [tray.fruit]
		for state in queue:
			state.sort()
			if seen.has(state): continue
			seen[state] = true
			tray.fruit = state
			if tray.count()!=3: assert(tray.hint()>=0)
			for step in Tray.STEP: queue.append(tray.slide(state,step))
		assert(seen.size()==[95,66][crop-1])
		await play(crop)
	await play(2,true)
	print("Peaches tests passed")
	quit()

func play(crop: int, ice := false):
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	for pair in [[0,1],[1,0]]:
		var flags = preload("res://flag_stops.gd").new()
		flags.calls = flags.offers(s,pair)
		assert(s.book_pair(pair[0],pair[1]) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	for pair in ([12,23,31,23,12,23,31] if crop==1 else [13,32,13,32,21,32,13]):
		assert(s.rain.move(pair/10-1,pair%10-1))
	s.rain.planted = s.rain.crop()
	game.refresh()
	if crop==2:
		assert(s.book_pair(2,2) and s.serve(2) and s.dispatch()>0)
		game.refresh()
		if ice:
			assert(s.book_pair(2,2) and s.serve(2) and s.dispatch()>0)
			game.refresh()
		ui.reserve(0,2)
		ui.reserve(1,2)
	case_key(KEY_4)
	var cab = game.driver
	assert(cab and cab.peach_button and s.stamps[2]==crop+int(ice))
	var day: int = s.day
	if crop==2: assert(cab.line==game.bend_stop)
	if ice:
		assert(cab.dairy)
		for j in 45: game._process(.04)
		var start: float = cab.metres
		var v: float = cab.speed
		case_key(KEY_2)
		for j in 70: game._process(.04)
		case_key(KEY_ESCAPE)
		assert(cab.dairy.visible and cab.metres==start and cab.speed==v)
		case_key(KEY_ESCAPE)
		game.free()
		await process_frame
		return
	await capture("peach-ticket-"+str(crop))
	case_key(KEY_2)
	assert(cab.peaches)
	var car = game.cars[3]
	assert(car.roof_parts.size()==11)
	game._process(.04)
	if render: assert(car.boxes.get_instance_transform(car.roof_start).origin.y<1.)
	case_key(KEY_ESCAPE)
	assert(not cab.peaches and not s.rain.harvest and cab.peach_button.visible)
	if render: assert(car.boxes.get_instance_transform(car.roof_start).origin.y>1.8)
	cab.peach_button.pressed.emit()
	var run = cab.peaches
	var tray = run.puzzle
	if crop==1: await capture("peach-tray")
	case_key(KEY_H)
	assert("Elena" in cab.label.text)
	case_key(KEYS[tray.hint()])
	for i in 24: game._process(.04)
	case_key(KEY_Z)
	assert(tray.fruit==tray.START[crop-1])
	var slot := "user://peaches-%d.cfg"%OS.get_process_id()
	var loaded = preload("res://service.gd").new()
	for i in 12:
		if run.done: break
		var next: int = tray.hint()
		if i%2: run.row.get_child(next).pressed.emit()
		else: case_key(KEYS[next])
		for frame in 20: game._process(.05)
		if i==2:
			await capture("peach-roll-"+str(crop))
			var prior: Array = tray.fruit.duplicate()
			case_key(KEYS[tray.hint()])
			game._process(.09)
			case_key(KEY_ESCAPE)
			assert(s.rain.packing==prior)
			assert(s.save_game(slot,1)==OK and loaded.try_restore(slot)==1 and loaded.rain.packing==prior)
			case_key(KEY_2)
			run = cab.peaches
			tray = run.puzzle
			assert(tray.fruit==prior)
	assert(run.done and tray.count()==3 and s.rain.harvest==day-1)
	for i in 90: game._process(.25)
	assert(game.moving and cab.target-cab.metres>7.99 and s.day==day)
	await capture("peach-packed-"+str(crop))
	case_key(KEY_ENTER)
	assert(not cab.peaches and not cab.peach_button.visible)
	case_key(KEY_ESCAPE)
	for i in 120:
		game._process(.25)
		if not game.moving: break
	assert(not game.moving and game.bend_stop.peaches and s.day==day)
	assert(game.focus.is_equal_approx(game.bend_stop.Plaza.SQUARE+Vector3(0,1.14,.42)))
	if crop==1: await capture("peach-band")
	else: assert("Mr. Bell" in ui.instruction.text)
	assert(s.save_game(slot,1)==OK and loaded.try_restore(slot)==1 and loaded.rain.harvest==day-1)
	assert(not preload("res://peach_run.gd").available(loaded))
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
