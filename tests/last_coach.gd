extends "res://tests/acequia.gd"

func profiles():
	var totals := []
	for home in 3:
		for size in 7:
			var c = preload("res://valley_council.gd").new()
			c.built = [home,home,home]
			for i in 6: c.built.append((home+1+int(i>=size))%3)
			for other in 3:
				c.winter.supplied = [(other+1)%3,(other+2)%3,other]
				var total := 0
				for i in 6:
					c.coach.begin(c,i)
					total += c.coach.par
				totals.append(total)
	assert(totals.min()<totals.max())
	print("Last coach across 63 networks ",totals.min()," to ",totals.max()," trains")

func run():
	if not render: profiles()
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
	var w = c.coach
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	assert(not w.available(c))
	c.ditch.best = c.ditch.depths.duplicate()
	game.build_shop(4)
	game.refresh()
	assert(ui.chapter.keys.front()==-14)
	ui.open("council")
	press("Last coach")
	await capture("coach-board")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	for i in 6:
		ui.open("last_coach")
		case_key(KEY_1+i)
		assert(w.job==i)
		if i==0:
			w.pending = 0
			dispatch(s,1)
			assert(w.state==w.START and w.pending<0 and not w.aboard)
		var count := 0
		while w.job>=0:
			assert(count<w.par)
			ui.open("last_coach")
			case_key(KEY_H)
			assert(root.gui_get_focus_owner().name=="CoachHint")
			var to: int = w.hint
			var groups: Dictionary = w.choices(c,w.state)
			var after: Array = groups[to]
			var roster := []
			for person in 3:
				var path: Array = w.ROUTES[i][person]
				var index: int = after[person+1]
				if index==w.state[person+1]: continue
				roster.append([person,i,to%4,path[index+1] if index+1<path.size() else -1])
			if (i==0 and count==0) or w.home(after):
				if not count:
					await capture("coach-first")
					assert(groups.size()==5)
					assert(groups[1]==[1,1,1,0] and groups[5]==[1,0,1,1] and groups[9]==[1,1,0,1])
				case_key(KEY_1+groups.keys().find(to))
				var cab = game.driver
				assert(cab)
				for tick in 500:
					if not cab.junction: break
					game._process(.03)
				assert(cab.spring_seats==roster and roster)
				var near: float = game.camera.near
				var pos: float = cab.metres
				case_key(KEY_P)
				var view = cab.spring_view
				assert(view and view.garden and view.get_child_count()==4)
				assert(view.stage_ticket==-1 and cab.label.text.contains(w.TITLES[i]))
				if not count: await capture("garden-coach")
				for n in roster.size():
					case_key(KEY_1+n)
					assert(view.chosen==n and cab.label.text==view.Tickets.line(roster[n]))
					assert(view.controls.get_child(n).text.contains(w.GUESTS[roster[n][0]]))
					for frame in 10: game._process(.05)
				if count: await capture("garden-ride-%d"%i)
				case_key(KEY_P)
				assert(not cab.spring_view and cab.buttons.visible and game.camera.near==near and cab.metres==pos)
				for tick in 2200:
					if not game.moving: break
					game._process(.05)
				assert(not game.moving)
			else:
				if i==5 and count==2:
					await capture("coach-night")
					assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
				ui.close()
				w.pending = to
				dispatch(s,w.line(c,w.state[0],to%4))
			assert(w.aboard==roster)
			count += 1
			assert(w.state==after or w.job<0)
			if count==2 or w.job<0:
				var loaded = reload_game(s)
				assert(loaded.council.coach.pack()==w.pack() and loaded.council.coach.state==w.state)
				assert(loaded.council.coach.gold==w.gold)
		assert(w.best[i]==count and count==w.par)
	var receipt := {}
	s.pair_quote(1,0,receipt)
	assert(receipt["Last coach"]==6)
	w.restore(c,[w.best,1,[0,0]])
	assert(w.job==-1 and not w.history)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Last coach tests passed")
	quit()
