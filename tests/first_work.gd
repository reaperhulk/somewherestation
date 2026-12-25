extends "res://tests/home_guide.gd"

func paths(s):
	var changed := [0,0,0]
	var jobs := {}
	for home in 3:
		for path in 64:
			var counts := []
			var owner := (home+1+(path&1))%3
			for offset in [1,2]:
				var c = s.council.get_script().new()
				c.home = home
				var trips := 0
				for i in 9:
					var town := home if i%3==2 else (home+1+((path>>(i-i/3))&1))%3
					c.prioritize(town)
					if i==1: assert(c.first.assign(c,(owner+offset)%3))
					while c.missing(town).max():
						var line: int = c.suggestions(s).front()
						var before: Array = c.stock.duplicate()
						var gain: Array = c.yield_for(line)
						c.arrive(s,c.LINES[line],[])
						for j in 3: assert(c.stock[j]==before[j]+gain[j])
						trips += 1
						assert(trips<90)
					var key := [town,c.built.count(town)/2]
					if not jobs.has(key): jobs[key] = solve(town,key[1])
					assert(c.invest(s,town,jobs[key]))
				assert(not c.first.active(c))
				counts.append(trips)
			if counts[0]!=counts[1]: changed[owner] += 1
	print("Different construction trip counts by destination ",changed)
	assert(changed.min()>0)

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	if not render: paths(s)
	var c = s.council
	assert(c.found(s,0))
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	await capture("founder-pick")
	for owner in 3:
		ui.close()
		c.home = (owner+2)%3
		c.built = [owner]
		c.first = c.first.get_script().new()
		var f = c.first
		var target := (owner+1)%3
		assert(not f.assign(c,owner))
		game.refresh()
		ui.open("council")
		press(f.TITLES[owner])
		press(c.NAMES[target])
		assert(f.target==target)
		if owner==0: assert(f.bonus(c,3)==[0,2,0] and f.bonus(c,4)==[0,0,0])
		if owner==1:
			for line in [1,3,5,1,1]: dispatch(s,line)
			assert(f.reserve==4 and f.bonus(c,target)==[0,4,0])
		if owner==2:
			dispatch(s,2)
			dispatch(s,1)
			assert(f.last==2 and f.bonus(c,target)==[1,1,1])
		assert(s.save_game(slot,1)==OK)
		var loaded := Service.new()
		assert(loaded.try_restore(slot)==1)
		var saved = loaded.council.first
		assert([saved.target,saved.last,saved.reserve]==[target,f.last,f.reserve])
		ui.open("first_work")
		assert(root.gui_get_focus_owner().name=="FirstDeparture" and root.gui_get_focus_owner().text.begins_with("★"))
		await capture("founder-%d"%owner)
		fits()
		assert(f.assign(c,c.home) and f.last<0)
		if owner==1:
			assert(f.reserve==4)
			dispatch(s,c.home)
			assert(not f.reserve)
		if owner==2:
			dispatch(s,c.home)
			assert(f.bonus(c,2)==[1,1,1])
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("First work tests passed")
	quit()
