extends "res://tests/midnight_wire.gd"

func run():
	if "--census" in OS.get_cmdline_user_args():
		census()
		quit()
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	var w = c.coach
	ui.open("last_coach")
	case_key(KEY_R)
	assert(ui.page=="express_trials" and not w.fleet and not w.scores)
	ui.open("last_coach")
	c.winter.trials.medals = 2
	case_key(KEY_R)
	assert(w.fleet==2 and w.relief_seats(c)==3)
	case_key(KEY_R)
	assert(not w.fleet)
	c.winter.trials.medals = 3
	var times := []
	var baseline := []
	var filmed := false
	for mode in 3:
		if mode: case_key(KEY_R)
		assert(w.fleet==mode)
		if mode==1:
			await capture("relief-loan")
			assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		var trains := 0
		for evening in 6:
			case_key(KEY_1+evening)
			assert(w.job==evening)
			assert(w.solve(c,w.state)==reference(c,w.state))
			trains += w.par
			if mode and evening==0:
				case_key(KEY_R)
				assert(w.current==4)
				var old: Array = w.state.duplicate()
				w.pending = w.departures(c).keys()[0]
				dispatch(s,(w.line(c,w.state[4],w.pending%4)+1)%6)
				assert(w.state==old and w.pending<0)
			for leg in w.par:
				if w.job<0: break
				ui.open("last_coach")
				case_key(KEY_H)
				var action: int = w.hint
				assert(w.departures(c).has(action))
				var before: Array = w.state
				var after: Array = w.choices(c,before)[action]
				var aboard: bool = after.slice(1,4)!=before.slice(1,4)
				if mode: assert(before[4-w.current]==after[4-w.current])
				if action>=16 and aboard and not filmed:
					filmed = true
					await capture("relief-pickup")
					assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
					case_key(KEY_1+w.departures(c).keys().find(action))
					var cab = game.driver
					assert(cab)
					while cab.junction: game._process(.05)
					assert(cab.spring_seats and w.aboard==cab.spring_seats)
					case_key(KEY_P)
					assert(cab.spring_view)
					await capture("relief-passenger")
					case_key(KEY_P)
					case_key(KEY_ESCAPE)
					for tick in 2400:
						if not game.moving: break
						game._process(.05)
				else:
					ui.close()
					w.pending = action
					dispatch(s,w.line(c,w.origin_for(action),action%4))
				assert(w.state==after or w.job<0)
				if mode and evening==1 and leg==2:
					var loaded = reload_game(s)
					assert(loaded.council.coach.pack()==w.pack() and loaded.council.coach.state==w.state)
			assert(w.job<0 and w.scores[mode][evening]==w.par and w.stars[mode][evening])
			ui.open("last_coach")
		times.append(trains)
	print("Last Coach trains by fleet ",times)
	assert(filmed and times.min()<times[0])
	var resumed = reload_game(s)
	assert(resumed.council.coach.pack()==w.pack() and resumed.council.coach.gold==w.gold)
	var receipt := {}
	s.pair_quote(1,0,receipt)
	assert(receipt["Last coach"]==6)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Relief coach tests passed")
	quit()

# Breadth first search includes empty positioning legs. Queue entries carry
# only distance and the first departure, so no paths need to be copied.
func reference(c,start: Array) -> Array:
	var queue := [start]
	var seen := {}
	seen[start] = [0,-1]
	var head := 0
	while head<queue.size():
		var at: Array = queue[head]
		head += 1
		var info: Array = seen[at]
		if c.coach.home(at): return info
		var groups: Dictionary = c.coach.choices(c,at)
		for to in groups:
			var after: Array = groups[to]
			if seen.has(after): continue
			seen[after] = [info[0]+1,to if head==1 else info[1]]
			queue.append(after)
	return []

# All distributions of six neighbour works and all express pairs.
func census():
	var saved := []
	var classic := []
	var packages := []
	var times := []
	var baseline := []
	var networks := 0
	var distinct := 0
	var faster := 0
	for home in 3:
		for size in 7:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			c.built = [home,home,home]
			for i in 6: c.built.append((home+1+int(i>=size))%3)
			for other in 3:
				c.winter.supplied = [(other+1)%3,(other+2)%3,other]
				c.winter.trials.medals = 3
				var data := []
				var total := []
				for mode in 3:
					c.coach.fleet = mode
					var trips := []
					var count := 0
					for i in 6:
						var before := Time.get_ticks_usec()
						c.coach.begin(c,i)
						times.append(Time.get_ticks_usec()-before)
						before = Time.get_ticks_usec()
						var original := reference(c,c.coach.state)
						baseline.append(Time.get_ticks_usec()-before)
						assert(c.coach.solve(c,c.coach.state)==original)
						var at: Array = c.coach.state
						for leg in c.coach.par:
							var step: Array = c.coach.solve(c,at)
							assert(step[0]==c.coach.par-leg)
							at = c.coach.choices(c,at)[step[1]]
						assert(c.coach.home(at) and c.coach.solve(c,at)==[0,-1])
						count += c.coach.par
						trips.append(c.coach.par)
						if mode: assert(c.coach.par<=data[0][i])
					data.append(trips)
					total.append(count)
				networks += 1
				classic.append(total[0])
				if data[1]!=data[2]: distinct += 1
				for mode in [1,2]:
					saved.append(total[0]-total[mode])
					packages.append(total[mode])
					if total[mode]<total[0]: faster += 1
	times.sort()
	baseline.sort()
	assert(networks==63 and faster==126 and distinct==36)
	assert(saved.min()==2 and saved.max()==11)
	print("One coach ",classic.min()," to ",classic.max()," trains, relief ",packages.min()," to ",packages.max())
	print("Trains saved ",saved.min()," to ",saved.max()," across ",faster," loans. Different schedules by lender on ",distinct," railways.")
	print("Planner microseconds, median ",times[times.size()/2]," p95 ",times[times.size()*95/100]," max ",times.max())
	print("Reference microseconds, median ",baseline[baseline.size()/2]," p95 ",baseline[baseline.size()*95/100]," max ",baseline.max())
