extends "res://tests/six_starts.gd"

# Explore complete states by departure count. A crew move stays in
# the same layer and consumes the free turn.
func minimum(board) -> int:
	var w = board.yard
	var states := [[w.tracks,true]]
	var seen := {}
	for n in 7:
		var later := []
		for item in states:
			if seen.has(item): continue
			seen[item] = true
			if item[0]==w.goal: return n
			if item[1]:
				for crew in board.crew_moves:
					states.append([w.crew_order(0,crew,item[0]),false])
			for i in 6: later.append([w.step(item[0],i),item[1]])
		states = later
	return -1

func survey():
	var wins := 0
	var n := 0
	for home in 3:
		for pattern in [0,1,3,7,21,42,56,60,62,63]:
			var sites := []
			for i in 6:
				sites.append((home+1+((pattern>>i)&1))%3)
				if i%2: sites.append(home)
			var board = preload("res://yard_practice.gd").new()
			board.prepare(home,sites)
			for job in 3:
				board.reset_job(job)
				assert(board.targets[job]==minimum(board))
				if board.targets[job]<board.yard.distances[board.yard.tracks]: wins += 1
				for i in 7:
					if board.yard.tracks==board.yard.goal: break
					assert(board.play(board.next_action()))
				assert(board.yard.tracks==board.yard.goal and board.trains==board.targets[job])
				while board.moves: board.undo()
				assert(board.yard.tracks==board.starts[job] and board.yard.ids==range(9) and not board.spent)
				n += 1
			board.free()
	print("Checked ",n," starts, improved ",wins)
	assert(wins>0)

func run():
	if not render: survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.s.celebrated = true
	ui.s.fair.opened = true
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	var p = ui.chapter.board.planner
	var c = ui.s.council
	var before = c.pack().duplicate(true)
	ui.open("council")
	press("Red Bluff")
	press("Nine works")
	case_key(KEY_B)
	var sites: Array = p.draft.duplicate()
	await capture("practice-offer")
	fits()
	case_key(KEY_Y)
	assert(ui.page=="yard_practice")
	var board = ui.sheet.get_node("YardPractice")
	assert(board.yard.relay and board.yard!=c.winter)
	case_key(KEY_B)
	case_key(KEY_F)
	assert(board.yard.job==1 and board.following_id==0)
	case_key(KEY_J)
	assert(board.spent)
	await capture("practice-relay")
	fits()
	case_key(KEY_Z)
	assert(not board.spent and board.yard.tracks==board.starts[1])
	case_key(KEY_C)
	case_key(KEY_P)
	assert(p.winter_order==[2,0,1])
	case_key(KEY_B)
	case_key(KEY_P)
	assert(p.winter_order==[1,2,0])
	case_key(KEY_H)
	assert(board.message.text.begins_with("Try "))
	for i in 7:
		if board.yard.tracks==board.yard.goal: break
		case_key(board.code_for(board.next_action()))
	assert("Perfect" in board.status.text and board.trains==4 and "Your route" in board.message.text)
	print("Pantry ",board.message.text)
	await capture("practice-done")
	fits()
	case_key(KEY_X)
	assert(not board.moves and board.yard.tracks==board.starts[1])
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_plan" and p.draft==sites and c.pack()==before)
	case_key(KEY_L)
	press("Y    Try yard")
	board = ui.sheet.get_node("YardPractice")
	assert(board.yard.job==1 and board.yard.reunion and board.targets[1]==2)
	case_key(KEY_J)
	assert(board.spent)
	await capture("practice-exchange")
	fits()
	case_key(KEY_ESCAPE)
	assert(not c.winter.preferred and c.pack()==before)
	press("Keep for practice")
	press("Confirm permanent home")
	assert(c.winter.preferred==[1,2,0] and c.winter.job==-1)
	var saved = reload_game(ui.s).council
	assert(saved.winter.preferred==[1,2,0] and saved.sites==p.draft)
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Yard practice tests passed")
	quit()
