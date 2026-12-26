extends "res://tests/town_plans.gd"

# Independent reverse relaxation. Seed every possible crew position
# with its suffix cost, then propagate back over ordinary departures.
func prices(w,first: int) -> Dictionary:
	var result: Dictionary = w.distances.duplicate()
	var queue := []
	for pos in w.distances:
		if pos==w.goal: continue
		for town in 3:
			if town==first: continue
			var next: Array = pos.duplicate()
			if first==2:
				var a: int = w.offsets[first]
				var b: int = w.offsets[town]
				next.insert(a+w.sizes[first]-1,next.pop_at(a))
				next.insert(b,next.pop_at(b+w.sizes[town]-1))
			else:
				var a: int = w.offsets[first]+(1 if first==0 else w.sizes[first]-1)
				var b: int = w.offsets[town]+int(first==0)
				next[a] = pos[b]
				next[b] = pos[a]
			if result[pos]>w.distances.get(next,99):
				result[pos] = w.distances[next]
				queue.append(pos)
	for pos in queue:
		for line in 6:
			var before: Array = w.step(pos,line,true)
			if result[before]>result[pos]+1:
				result[before] = result[pos]+1
				queue.append(before)
	return result

func survey():
	var tables := {}
	var wins := [0,0,0]
	var waits := [0,0,0]
	var cases := 0
	var full := "--exhaustive" in OS.get_cmdline_user_args()
	for home in 3:
		for path in (range(64) if full else [0,21,42,63]):
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var first: int = c.built.front()
			for opening in 3:
				for direction in [1,2]:
					var supplied := []
					for stage in 3:
						var town: int = (opening+stage*direction)%3
						var key := [c.built.count(0),c.built.count(1),stage,town if stage==2 else -1,first]
						if not tables.has(key):
							var yard = preload("res://winter_freight.gd").new()
							yard.supplied = supplied.duplicate()
							yard.prepare(c)
							tables[key] = [yard,prices(yard,first)]
						var w = tables[key][0]
						w.supplied = supplied.duplicate()
						w.tracks = w.initial(c,town)
						var best: Dictionary = w.workshop_route(first)
						assert(tables[key][1][w.tracks]==best.moves)
						if best.town>=0:
							var pos: Array = w.tracks
							for line in best.path: pos = w.step(pos,line)
							pos = w.workshop_move(first,best.town,pos)
							assert(pos and best.moves==best.path.size()+w.distances[pos])
							wins[first] += 1
							if best.path: waits[first] += 1
						supplied.append(town)
						cases += 1
	print("Workshop schedules ",cases," saved ",wins," waiting helps ",waits)
	assert(wins.min()>0 and waits.min()>0)

func shot(title: String):
	await capture(title)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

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
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	case_key(KEY_C)
	await shot("winter-starts")
	case_key(KEY_1)
	await shot("winter-preview")
	ui.close()
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	assert(w.begin(c,0))
	ui.open("winter")
	await shot("winter-crew")
	var modified := InputEventKey.new()
	modified.command_or_control_autoremap = true
	modified.keycode = KEY_R
	modified.pressed = true
	game._unhandled_input(modified)
	assert(ui.page=="winter")
	var before: Array = w.pack().duplicate(true)
	case_key(KEY_R)
	assert(ui.page=="winter_workshop")
	case_key(KEY_1)
	await shot("winter-reserve")
	case_key(KEY_ESCAPE)
	assert(ui.page=="winter" and w.pack()==before)
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	assert(w.begin(c,1))
	ui.open("winter")
	press("R    Packing shed")
	case_key(KEY_H)
	var board = ui.sheet.get_node("Workshop")
	assert(board.prefix==[1,1] and board.selected==2)
	assert(board.prior_rows==w.step(w.step(w.tracks,1),1))
	assert(board.at==w.workshop_move(1,2,board.prior_rows))
	await shot("winter-wait")
	case_key(KEY_ENTER)
	assert(ui.page=="winter" and w.plan==[1,1] and not w.call_workshop(c,2))
	ui.close()
	while w.plan: dispatch(s,w.plan.front())
	w.credit = true
	c.outings.begin(c,1)
	var day: int = s.day
	ui.open("winter")
	case_key(KEY_R)
	case_key(KEY_H)
	board = ui.sheet.get_node("Workshop")
	assert(board.selected==2 and not board.prefix)
	var after: Array = board.at.duplicate()
	await shot("winter-use")
	case_key(KEY_ENTER)
	assert(w.tracks==after and w.workshop_used and not w.call_workshop(c,0))
	assert(s.day==day and not w.engine_used and w.credit and c.outings.at==[0,0,0])
	assert(reload_game(s).council.winter.pack()==w.pack())
	var legacy = w.get_script().new()
	legacy.restore(c,w.pack().slice(0,9))
	assert(not legacy.workshop_used and legacy.credit)
	case_key(KEY_R)
	assert(ui.page=="winter")
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	assert(w.begin(c,2) and not w.workshop_used)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Winter workshop tests passed")
	quit()
