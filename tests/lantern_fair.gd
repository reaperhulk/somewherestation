extends "res://tests/garden_shuttle.gd"

func census_fair():
	var goals := []
	var misses := 0
	var spread := []
	for owner in 3:
		for size in 7:
			if owner and size==3: continue
			if "--exhaustive" not in OS.get_cmdline_user_args() and size!=2: continue
			var c = preload("res://valley_council.gd").new()
			c.built = [owner,owner,owner]
			for i in 6: c.built.append((owner+1+int(i>=size))%3)
			for base in 3:
				for direction in [1,2]:
					c.winter.supplied = [base,(base+direction)%3,(base+2*direction)%3]
					var f := preload("res://lantern_fair.gd").new()
					f.prepare(c)
					var sums := []
					for code in 729:
						var tally := [0,0,0]
						var cost := 0
						for i in 6:
							var town: int = code%3
							code /= 3
							tally[town] += 1
							cost += f.times[i][town]
						if tally==[2,2,2]: sums.append(cost)
					assert(sums.size()==90 and sums.min()==f.goal)
					goals.append(f.goal)
					spread.append(sums.max()-f.goal)
					for i in 6:
						var row: Array = f.times[i].duplicate()
						assert(row.min()>0 and row.max()<=18)
						for town in 3:
							if not f.remaining()[town]: row[town] = 100
						f.record(row.find(row.min()),row.min())
					if f.total()>f.goal: misses += 1
	print("Fair railways ",goals.size()," gold ",goals.min()," to ",goals.max()," spread ",spread.min()," to ",spread.max()," greedy misses ",misses)
	assert(misses and spread.max()>0)

func run():
	if not render:
		census_fair()
		if "--audit" in OS.get_cmdline_user_args():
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
	c.midnight.visits = [1,0,2,2,1,0,0,2,1]
	var d = c.ditch
	assert(d.buy(s,1))
	d.best = d.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	var w = c.coach
	ui.open("last_coach")
	case_key(KEY_F)
	case_key(KEY_1)
	assert(ui.page=="lantern_fair" and w.job<0)
	case_key(KEY_ESCAPE)
	for i in 3:
		c.water.prepare(c,3+i)
		while c.water.job>=0:
			c.water.pending = c.water.search(c.water.tanks,c.water.goal)[c.water.goal][1]
			dispatch(s,c.water.line(c,c.water.pending))
	var f = w.fair
	assert(not f.ready(c))
	for i in 6:
		w.begin(c,i)
		while w.job>=0:
			w.pending = w.solve(c,w.state)[1]
			dispatch(s,w.line(c,w.origin_for(w.pending),w.pending%4))
	assert(f.ready(c))
	var original: Array = w.best.duplicate()
	for i in 6:
		ui.open("last_coach")
		if not i: await shot("lantern-opening")
		case_key(KEY_F)
		assert(ui.page=="lantern_fair" and f.hint<0)
		if not i: await shot("lantern-routes")
		case_key(KEY_H)
		assert(f.hint>=0 and f.finish_with(f.hint)==f.goal)
		if not i: await shot("lantern-crew")
		if i==3: await shot("lantern-roster")
		var selected: int = f.hint
		assert(root.gui_get_focus_owner().name=="FairHint")
		case_key(KEY_1+selected)
		assert(w.job==6+i and w.fleet==6+selected and w.par==f.times[i][selected])
		if i==5: await shot("lantern-finale")
		if i==0: assert(w.solve(c,w.state)==reference(c,w.state))
		case_key(KEY_P)
		for j in w.par:
			case_key(KEY_H)
			var choice = root.gui_get_focus_owner()
			assert(choice.name=="CoachHint")
			choice.pressed.emit()
		assert(w.plan.complete(c))
		ui.close()
		while w.job>=0:
			w.pending = w.plan.steps.front()
			dispatch(s,w.line(c,w.origin_for(w.pending),w.pending%4))
			for ticket in w.aboard:
				assert(preload("res://garden_tickets.gd").line(ticket))
			if w.history.size()==2:
				var saved = reload_game(s).council.coach
				assert(saved.pack()==w.pack() and saved.plan.steps==w.plan.steps)
		assert(f.nights.size()==i+1 and original==w.best)
	assert(f.total()==f.goal and f.fee()==5)
	var slower := preload("res://lantern_fair.gd").new()
	var runs: Array = f.nights.duplicate(true)
	runs[2][1] += 1
	assert(slower.restore(c,[runs,f.goal+1]) and slower.fee()==3)
	runs[2][0] = (runs[2][0]+1)%3
	assert(not slower.restore(c,[runs,f.goal+1]))
	var receipt := {}
	s.pair_quote(1,2,receipt)
	assert(receipt["Lantern Fair"]==5)
	receipt.clear()
	s.pair_quote(-1,2,receipt)
	assert(not receipt.has("Lantern Fair"))
	assert(reload_game(s).council.coach.fair.fee()==5)
	ui.open("last_coach")
	case_key(KEY_F)
	await shot("lantern-finish")
	var bad: Array = w.pack().duplicate(true)
	bad[13][0][0][1] = 0
	c.coach = preload("res://last_coach.gd").new()
	c.coach.restore(c,bad)
	assert(not c.coach.fair.best and c.coach.best==original)
	c.coach = w
	case_key(KEY_Z)
	assert(f.nights.size()==5 and f.best==f.goal)
	for town in 3:
		if not f.remaining()[town]:
			case_key(KEY_1+town)
			assert(w.job<0)
	f.record(f.remaining().find(1),50)
	assert(f.best==f.goal)
	case_key(KEY_R)
	assert(not f.nights and reload_game(s).council.coach.fair.best==f.goal)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Lantern Fair tests passed")
	quit()
