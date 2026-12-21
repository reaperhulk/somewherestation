extends "res://tests/desk.gd"

const Service = preload("res://service.gd")
const Birds = preload("res://little_birds.gd")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var fits := []
	for state in 256:
		var turns := [state%4,state/4%4,state/16%4,state/64]
		if 0 not in Birds.Case.layout(turns): fits.append(turns)
	assert(fits==[[0,0,0,0],[0,2,0,0]])
	for mask in 15:
		var railway := Service.new()
		begin(railway)
		var birds = railway.birds
		for i in 4:
			if mask&(1<<i): ride(railway,birds.KEYS[i],true)
		var original: Array = birds.dates.duplicate()
		var legacy := Birds.new()
		legacy.restore(railway,[original,birds.order])
		assert(legacy.dates==original)
		birds.turns = fits[mask%2]
		ride(railway,8,false)
		assert(birds.dates==original)
		var day := railway.day
		ride(railway,8,true)
		assert(birds.count()==4)
		for i in 4:
			assert(birds.dates[i]==(original[i] if mask&(1<<i) else day))
		var saved := Birds.new()
		saved.restore(railway,[birds.dates,birds.order,birds.turns])
		assert(saved.dates==birds.dates)
		for invalid in [null,Birds.START,[-1,2,0,0],[0,4,0,0],["0",0,0,0]]:
			var broken := Birds.new()
			broken.restore(railway,[birds.dates,birds.order,invalid])
			assert(not broken.count())
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	begin(s)
	game.refresh()
	var slot := "user://case-%d.cfg"%OS.get_process_id()
	case_key(KEY_B,true)
	press("Four Little Birds")
	await capture("case-request")
	press("Pack the case")
	await capture("case-pins")
	var board = null
	for child in ui.sheet.get_children():
		if child is Birds.Case: board = child
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(88,86)
	board._gui_input(click)
	assert(s.birds.turns==[2,3,2,1])
	assert(s.save_game(slot,1)==OK)
	var restored := Service.new()
	assert(restored.restore(slot)==1 and restored.birds.turns==s.birds.turns)
	case_key(KEY_ESCAPE)
	press("Pack the case")
	for key in [1,1,2,3,3,4,4,4]: case_key(KEY_1+key-1)
	assert(s.birds.packed())
	await capture("case-packed")
	var arrival: int = s.day
	press("Send case and ride")
	assert(game.moving and ui.ride_map.touring and s.birds.dates.count(arrival)==4)
	game._process(17.5)
	assert(not game.moving and ui.page=="birds" and not s.birds.open_rail)
	await capture("case-arrival")
	press("Delivery notes")
	await capture("case-letters")
	for letter in Birds.LETTERS:
		var matches := 0
		for node in ui.sheet.get_children():
			if node is Label and node.text==letter: matches += 1
		assert(matches==1)
	case_key(KEY_ESCAPE)
	case_key(KEY_2)
	case_key(KEY_4)
	assert(s.birds.balanced())
	press("Book")
	press("Fill tender")
	press("Ride")
	game._process(17.5)
	assert(s.birds.count()==5 and game.bend_stop.mobile)
	assert(s.save_game(slot,1)==OK)
	restored = Service.new()
	assert(restored.restore(slot)==1 and restored.birds.dates==s.birds.dates)
	assert(restored.birds.order==s.birds.order)
	DirAccess.remove_absolute(slot)
	print("Bird case tests passed")
	quit()

func begin(s):
	for i in 3: ride(s,8,i>0)
	assert(s.birds.unlocked(s) and s.birds.count()==0)

func ride(s,key: int,bend: bool):
	assert(s.book_pair(key/3,key%3) and s.serve(2))
	assert(s.dispatch(false,false,false,false,false,bend))
