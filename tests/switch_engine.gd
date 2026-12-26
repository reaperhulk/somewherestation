extends "res://tests/town_plans.gd"

func survey():
	var tables := {}
	var saved := 0
	var moves := 0
	var highest := 0
	var starts := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var first: int = c.winter.engine_home(c.built)
			assert(first!=home and c.built.count(first)>=3)
			for opening in 3:
				for direction in [1,2]:
					var supplied := []
					for stage in 3:
						var town: int = (opening+stage*direction)%3
						var key := [c.built.count(0),c.built.count(1),stage,town if stage==2 else -1]
						if not tables.has(key):
							var yard = preload("res://winter_freight.gd").new()
							yard.supplied = supplied.duplicate()
							yard.prepare(c)
							tables[key] = yard
						var w = tables[key]
						w.supplied = supplied.duplicate()
						w.job = town
						w.tracks = w.initial(c,town)
						var saving := 0
						for i in 3:
							for k in range(1,w.sizes[i]):
								var after: Array = w.pull_preview(c,i,k)
								if not after: continue
								assert(i==first and after!=w.tracks and w.distances.has(after))
								var check: Array = after.duplicate()
								var cargo = check.pop_at(w.offsets[i])
								check.insert(w.offsets[i]+k,cargo)
								assert(check==w.tracks)
								saving = maxi(saving,w.distances[w.tracks]-w.distances[after])
								moves += 1
						highest = maxi(highest,saving)
						if saving: saved += 1
						starts += 1
						supplied.append(town)
	print("Free pulls ",moves," opening savings ",saved," of ",starts," max ",highest)
	assert(starts==3456 and moves==6598 and saved==1532 and highest==4)

func pull_gesture(board,from: int,to: int):
	var pixel: Vector2 = board.global_position+Vector2(234,46)
	var start := pixel+Vector2(80*int(board.cards[from][1]),51*int(board.cards[from][0]))
	var end := pixel+Vector2(80*int(board.cards[to][1]),51*int(board.cards[to][0]))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = start
	click.pressed = true
	click.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(click,true)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = end
	drag.relative = end-start
	root.push_input(drag,true)
	click = click.duplicate()
	click.pressed = false
	click.button_mask = 0
	click.position = end
	root.push_input(click,true)

func run():
	if not render: survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	ui.open("winter")
	press("Cottonwood")
	var old: Array = w.pack().duplicate(true)
	var day: int = s.day
	var cash: int = s.funds
	await capture("engine-sidings")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	case_key(KEY_W)
	assert(ui.page=="switch_engine")
	var board = ui.sheet.get_node("SwitchEngine")
	await process_frame
	await process_frame
	await process_frame
	pull_gesture(board,5,0)
	assert(board.town<0 and w.pack()==old)
	pull_gesture(board,5,3)
	assert(board.town==1 and board.slot==2)
	assert(w.distances[board.at]==3 and w.pack()==old)
	await capture("engine-pull")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	case_key(KEY_ESCAPE)
	assert(ui.page=="winter" and w.pack()==old)
	press("W    Switch engine")
	case_key(KEY_6)
	case_key(KEY_ENTER)
	assert(ui.page=="winter" and w.engine_used and w.distances[w.tracks]==3)
	assert(s.day==day and s.funds==cash and not w.runs)
	assert(not w.pull(c,1,1) and not w.pull(c,0,1))
	case_key(KEY_W)
	assert(ui.page=="winter")
	w.credit = true
	c.outings.begin(c,1)
	case_key(KEY_1+w.suggest(w.tracks))
	case_key(KEY_B)
	assert(w.held==1 and w.plan and not w.pull(c,0,1))
	var copy = reload_game(s).council.winter
	assert(copy.pack()==w.pack() and copy.engine_used and copy.credit)
	assert(w.ids==w.pull_order(range(9),1,5-w.offsets[1]) and copy.ids==w.ids)
	var invalid := preload("res://winter_freight.gd").new()
	invalid.restore(c,w.pack(),[0,1,2,3,4,5,6,7,7])
	assert(invalid.ids==range(9) and invalid.pack()==w.pack())
	var legacy := preload("res://winter_freight.gd").new()
	legacy.restore(c,w.pack().slice(0,7))
	assert(not legacy.engine_used and legacy.held==1 and legacy.credit)
	case_key(KEY_X)
	case_key(KEY_W)
	case_key(KEY_2)
	await capture("engine-gold")
	assert(not w.pull(c,2,1))
	case_key(KEY_ENTER)
	assert(w.engine_used and not w.credit and c.outings.at==[0,0,0])
	assert(s.day==day and s.funds==cash and reload_game(s).council.winter.pack()==w.pack())
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	assert(w.begin(c,2) and not w.engine_used)
	w.credit = true
	for k in range(1,w.sizes[1]):
		if w.pull(c,1,k): break
	assert(w.credit and w.engine_used)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Switch engine tests passed")
	quit()
