extends "res://tests/town_plans.gd"

func audit():
	var faster := [0,0]
	var different := [0,0]
	var savings := [0,0]
	var total := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var owner: int = c.built.front()
			for host in [-1,owner]:
				c.yard.host = host
				var times := [[],[]]
				for seals in [0,1<<home,1<<(3-owner-home),7^(1<<owner)]:
					c.first.seals = seals
					var t = c.tour.get_script().new()
					t.prepare(c)
					for kind in 2:
						t.restart(bool(kind))
						var best: int = t.remaining(t.cursor)
						times[kind].append(best)
						while t.cursor!=[9,9]:
							var line: int = t.recommended()
							var left: int = t.left(t.cursor)
							var relay: bool = t.pilot(t.cursor) and line==t.next(t.cursor,0)
							var pos: Array = t.cursor.duplicate()
							assert(t.arrive(c,line))
							if relay:
								assert(t.cursor.slice(0,2)==[pos[0]+1,pos[1]+1])
								if t.cursor!=[9,9]: assert(t.left(t.cursor)==left)
						assert(t.runs.size()==best and t.replay(t.runs)==[9,9])
						total += 1
				for kind in 2:
					var n: Array = times[kind]
					assert(n[0]==n.max() and n[3]==n.min())
					if host<0:
						if n[3]<n[0]: faster[kind] += 1
						if n[1]!=n[2]: different[kind] += 1
						savings[kind] = maxi(savings[kind],n[0]-n[3])
	print("Checked ",total," schedules. Faster ",faster," destination matters ",different," savings ",savings)
	assert(total==3072 and different.min()>0)

func run():
	if not render: audit()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1]
	assert(c.first.assign(c,0))
	# Six Cottonwood works and a Red Bluff home benefit on both schedules.
	c.prioritize(1)
	c.restore_sites([1,1,0,1,1,0,1,1,0])
	assert(c.first.estimate(c)==[[11,11],[10,10]])
	game.build_shop(4)
	game.refresh()
	ui.open("first_work")
	await capture("pilot-forecast")
	assert(ui.sheet.get_parent().size.y<=720)
	ui.close()
	c.sites.clear()
	c.focus = -1
	c.built = [1,1,0,2,1,0,1,2]
	c.stock = c.price(0)
	c.yard.host = 1
	assert(c.first.assign(c,0))
	c.first.seals = 4
	var preview: Array = c.first.estimate(c)
	assert(c.first.seals==4 and not c.tour.queues[0])
	c.first.seals = 5
	var p = ui.chapter.board.planner
	p.base = 0
	p.draft = c.built+[0]
	var estimate = p.forecast(c)
	assert(c.invest(s,0,solve(0,1)))
	var t = c.tour
	t.prepare(c)
	assert(t.pilots==estimate.tour.pilots and t.remaining([0,0])==estimate.tour.remaining([0,0]))
	game.build_shop(4)
	for kind in 2:
		if kind: t.restart(true)
		assert(t.remaining([0,0])==preview[1][kind])
		while not t.pilot(t.cursor) and not c.finished(): dispatch(s,t.recommended())
		assert(t.pilot(t.cursor))
		game.refresh()
		ui.open("council")
		var board = ui.sheet.get_node("TourBoard")
		var old: Array = t.cursor.duplicate()
		var left: int = t.left(old)
		var depleted: Array = [old[0],old[1],t.tickets]
		assert(t.pilot(depleted) and t.transfer(depleted))
		assert(t.advance(depleted,t.next(old,0))==[old[0]+1,old[1]+1,t.tickets])
		case_key(KEY_H)
		await capture("pilot-charter" if kind else "pilot-tour")
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		case_key(KEY_2)
		assert(board.at.slice(0,2)==[old[0],old[1]+1])
		case_key(KEY_Z)
		case_key(KEY_1)
		assert(board.at.slice(0,2)==[old[0]+1,old[1]+1] and t.left(board.at)==left)
		var restored = reload_game(s).council
		assert(restored.first.seals==5 and restored.tour.pilots==t.pilots and restored.tour.pack()==t.pack())
		ui.close()
		dispatch(s,t.plan.front())
		assert(t.left(t.cursor)==left and t.cursor.slice(0,2)==[old[0]+1,old[1]+1])
		if kind:
			var kept: Array = t.runs.duplicate()
			var position: Array = t.cursor.duplicate()
			t.pause_charter()
			var resumed = reload_game(s).council
			resumed.tour.restart(true)
			assert(resumed.tour.runs==kept and resumed.tour.cursor==position)
			t.restart(true)
		while not c.finished(): dispatch(s,t.recommended())
		assert(reload_game(s).council.tour.pack()==t.pack())
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Tour pilots tests passed")
	quit()
