extends "res://tests/town_plans.gd"

const Guide = preload("res://engine_route.gd")

# Independent search by departure count. Finish all free yard moves before
# exploring the next train. No tariff, shortcut, bound or hint code.
func minimum(c) -> int:
	var w = c.winter
	var first: int = w.engine_home(c.built)
	var queue := [[w.tracks,not w.engine_used,w.credit,c.plans.host>=0 and not w.clock_used,w.star_ready()]]
	var visited := {}
	for cost in 20:
		var departures := []
		var index := 0
		while index<queue.size():
			var state: Array = queue[index]
			index += 1
			if visited.has(state): continue
			visited[state] = true
			var at: Array = state[0]
			if at==w.goal: return cost
			for line in 6:
				var after: Array = w.step(at,line)
				if line==c.plans.partner: queue.append([after,state[1],state[2],state[3],state[4]])
				else:
					departures.append([after,state[1],state[2],state[3],state[4]])
					if line<3 and state[2]: queue.append([after,state[1],false,state[3],state[4]])
			for town in 3:
				var loan: bool = (town==first or w.reach&(1<<town)) and state[1] and not (w.reach and town==c.plans.host and state[3])
				var timed: bool = town==c.plans.host and state[3] and not loan
				var star: bool = state[4] and w.loading_stops&(1<<town) and not timed and (not loan or (w.engine_stops(c.built)&w.loading_stops==w.loading_stops and w.loading_stops!=w.engine_stops(c.built)))
				if star: loan = false
				if not star and not loan and not timed and (not state[2] or c.built.count(town)<3): continue
				for k in range(1,w.sizes[town]):
					var first_slot: int = w.offsets[town]
					var after := at.duplicate()
					after.insert(first_slot,after.pop_at(first_slot+k))
					if after!=at: queue.append([after,state[1] and not loan,state[2] and (loan or timed or star),state[3] and not timed,state[4] and not star])
		queue = departures
	return -1

func audit():
	var tests := 0
	var expanded := 0
	var later := 0
	for sites in [[1,1,0,1,1,0,2,1,0],[2,1,0,1,1,0,2,2,0]]:
		var c := preload("res://valley_council.gd").new()
		c.home = 0
		c.built = sites
		c.tour.cursor = [9,9]
		var w = c.winter
		for stage in [[],[0],[0,1]]:
			w.supplied = stage.duplicate()
			w.prepare(c)
			for town in 3:
				if town in stage: continue
				for partner in [-1,0,1,2]:
					c.plans.partner = partner
					for flags in [0,1,2]:
						w.job = town
						w.supplied = stage.duplicate()
						w.tracks = w.initial(c,town)
						w.credit = flags>0
						w.engine_used = flags==2
						var g := Guide.new()
						g.find(c)
						assert(g.trains==minimum(c))
						expanded += g.expanded
						if g.route[0]<Guide.PULL and g.route.max()>=Guide.PULL: later += 1
						var paid := 0
						for move in g.route:
							assert(w.job==town)
							if move>=Guide.PULL:
								var wagon: int = move-Guide.PULL
								var i: int = w.goal[wagon]
								assert(w.pull(c,i,wagon-w.offsets[i]))
							elif move>=Guide.SHUNT:
								w.plan = [move-Guide.SHUNT]
								assert(w.shunt(c))
							else:
								w.plan = [move]
								w.arrive(c,move,[])
								paid += 1
						assert(w.job<0 and paid==g.trains)
						tests += 1
						w.supplied = stage.duplicate()
						w.prepare(c)
	print("Verified ",tests," freight routes, ",later," delayed pulls, ",expanded," nodes")
	assert(tests==144 and later>0)

func run():
	if not render: audit()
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
	w.supplied = [0]
	assert(w.begin(c,1))
	ui.open("winter")
	for move in [1,5,13]:
		var old: Array = w.pack().duplicate(true)
		case_key(KEY_W)
		case_key(KEY_H)
		var board = ui.sheet.get_node("SwitchEngine")
		assert(board.guide.route.front()==move and old==w.pack())
		if move==1:
			for k in range(1,w.sizes[1]):
				var after: Array = w.pull_preview(c,1,k)
				assert(w.distances[after]>=7)
			await capture("freight-wait")
		if move==13: await capture("freight-now")
		assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
		case_key(KEY_ENTER)
		assert(ui.page=="winter" and reload_game(s).council.winter.pack()==w.pack())
		if move<6:
			assert(w.plan==[move])
			dispatch(s,move)
			ui.open("winter")
	assert(w.engine_used and w.runs==2 and w.distances[w.tracks]==4)
	ui.close()
	while w.job>=0:
		w.plan = [w.suggest(w.tracks)]
		dispatch(s,w.plan.front())
	c.plans.partner = 0
	assert(w.begin(c,2))
	ui.open("winter")
	case_key(KEY_W)
	press("H    Freight route")
	var page = ui.sheet.get_node("SwitchEngine")
	assert(page.guide.route[0]==Guide.SHUNT and page.guide.trains==6)
	await capture("freight-shunt")
	var day: int = s.day
	case_key(KEY_ENTER)
	assert(w.plan==[0])
	case_key(KEY_S)
	assert(not w.plan and not w.engine_used and s.day==day)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Engine route tests passed")
	quit()
