extends "res://tests/desk.gd"

const Service = preload("res://service.gd")
const Track = preload("res://table_track.gd")

func clinic(s):
	for pair in [8,8,8,6,7,2,5]:
		assert(s.book_pair(pair/3,pair%3) and s.serve(2))
		assert(s.dispatch(false,false,false,false,false,s.stamps[2]>0))
	s.birds.order = [0,3,2,1]
	assert(s.book_pair(2,2) and s.serve(2) and s.dispatch(false,false,false,false,false,true))

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for stage in 4:
		var track := Track.new(stage)
		assert(not track.trace())
		assert(track.resume(track.target) and track.trace())
		assert(track.route.size()==track.PATHS[stage].size() and track.boarded==2)
		for i in track.PATHS[stage]:
			track.turn(i)
			assert(not track.trace() and track.hint()==i)
			assert(track.resume(track.target))
	for mask in 16:
		var s := Service.new()
		clinic(s)
		var story = s.birds.pia
		for i in 4:
			var track := Track.new(i)
			story.solved = true
			story.tables[i] = track.turns
			if mask&(1<<i):
				story.tables[i] = track.target
				story.days.append(0)
				story.solved = false
			else:
				var key: int = story.key(s.birds,i)
				assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
				assert(story.tables[i]==[])
		var check = preload("res://window_trains.gd").new()
		check.restore(s,[story.days,false,story.tables])
		assert(check.days==story.days and check.tables==story.tables)
		for bad in [[[],[],[],[]],[null,[],[],[]],[[1],[],[],[]],[Track.new(0).turns,[],[],[]]]:
			var invalid = preload("res://window_trains.gd").new()
			invalid.restore(s,[[0],false,bad])
			assert(not invalid.days)
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	clinic(s)
	game.refresh()
	var pia = s.birds.pia
	var slot := "user://model-%d.cfg"%OS.get_process_id()
	assert(s.book_pair(1,0))
	var before := [s.day,s.manifest.duplicate(),s.done,s.funds]
	case_key(KEY_B,true)
	press("Four Little Birds")
	press("Pia’s Railway")
	for stage in 4:
		for hook in pia.HOOKS[stage]: case_key(KEY_1+hook)
		assert(pia.solved)
		if stage==0: await capture("model-choice")
		press("Run Pia")
		var model = ui.tabletop
		assert(ui.page=="table_track" and not model.replay)
		await capture("table-start-"+str(stage))
		assert(not model.is_processing())
		if render and (selected.is_empty() or selected.has("table-start-"+str(stage))):
			assert(RenderingServer.viewport_get_update_mode(model.view.get_viewport_rid())==RenderingServer.VIEWPORT_UPDATE_DISABLED)
		if stage==0:
			await process_frame
			case_key(KEY_SPACE)
			model._process(12.)
			assert(not model.arrived and not model.running and model.highlight>=0)
			var e := InputEventMouseButton.new()
			e.pressed = true
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = model.size*.5
			var old: int = model.track.turns[4]
			model._gui_input(e)
			assert(model.track.turns[4]!=old)
			case_key(KEY_1)
			assert(s.save_game(slot,1)==OK)
			var copy := Service.new()
			assert(copy.restore(slot)==1 and copy.birds.pia.tables[0]==model.track.turns)
			case_key(KEY_ESCAPE)
			press("Run Pia")
			model = ui.tabletop
			assert(model.track.turns==copy.birds.pia.tables[0])
		for i in 9:
			if model.track.trace(): break
			case_key(KEY_H)
		assert(model.track.trace())
		case_key(KEY_SPACE)
		var board_at: float = (model.marks[0]+.342-model.START)/model.SPEED+model.HOP*.5
		model._process(board_at)
		assert(model.toys[0].position.y>.4 and model.picked==0)
		model._process(.45)
		assert(model.picked==1)
		model.set_process(false)
		await capture("table-run-"+str(stage))
		model._process(12.)
		assert(model.arrived and model.picked==2 and not pia.solved and pia.days.size()==stage+1)
		assert([s.day,s.manifest,s.done,s.funds]==before)
		await capture("table-end-"+str(stage))
		case_key(KEY_SPACE)
		assert(ui.page=="window_trains")
		assert(s.save_game(slot,1)==OK)
		var back := Service.new()
		assert(back.restore(slot)==1 and back.birds.pia.days==pia.days and back.birds.pia.tables==pia.tables)
	await capture("table-letters")
	var saved: Array = pia.tables.duplicate(true)
	press("Model 4")
	assert(ui.tabletop.replay)
	for i in 9: case_key(KEY_H)
	case_key(KEY_SPACE)
	ui.tabletop._process(12.)
	assert(ui.tabletop.arrived and pia.tables==saved and pia.days==[0,0,0,0])
	case_key(KEY_ESCAPE)
	press("Meet Pia")
	assert(game.with_pia())
	DirAccess.remove_absolute(slot)
	print("Pia tests passed")
	quit()
