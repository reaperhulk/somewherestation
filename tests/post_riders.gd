extends "res://tests/midnight_wire.gd"

func survey():
	var extras := []
	var varied := 0
	for home in 3:
		for history in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((history>>i)&1))%3)
				if i%2: c.built.append(home)
			c.winter.supplied = [home,(home+1)%3,(home+2)%3]
			c.outings.sponsor = c.built[0]
			c.water.served = [home]
			var m = c.mail
			m.prepare(c,history%3)
			var lengths := []
			for edge in m.routes[3]:
				var n: int = m.riders.search(m,edge[0],m.START,0)[0]
				assert(n>=m.target)
				lengths.append(n)
				extras.append(n-m.target)
			if lengths[0]!=lengths[1]: varied += 1
	print("Post riders ",extras.size()," orders, ",extras.count(0)," gold, up to ",extras.max()," extra trains. Order matters on ",varied," railways")
	assert(extras.min()==0 and extras.max()>0 and varied>0)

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
	setup_year(s)
	game.build_shop(4)
	game.refresh()
	var c = s.council
	var m = c.mail
	var r = m.riders
	var records: Array = m.best.duplicate()
	assert(not r.earned and c.midnight.relief(c,0,2)=="")
	for job in [2,0,1]:
		m.prepare(c,job)
		ui.open("autumn_mail")
		case_key(KEY_R)
		assert(ui.page=="post_riders")
		if job==2: await capture("rider-orders")
		case_key(KEY_1+job%2)
		assert(r.first==job%2 and m.planning)
		if job==2:
			case_key(KEY_R)
			await process_frame
			await process_frame
			assert(ui.sheet.get_parent().size.y<=720)
			case_key(KEY_X)
			assert(r.first<0 and not m.plan)
			case_key(KEY_R)
			case_key(KEY_1)
			assert(r.advance(m,0,1,0,0)==0)
			for bad in [[0,0,4],[0,2,0],[0,false,1],[0,1,"x"]]:
				var check = r.get_script().new()
				check.restore(c,bad)
				assert(check.first<0 and not check.earned)
			m.plan = []
			for i in 15: m.plan.append(0)
			ui.open("autumn_mail")
			await process_frame
			await process_frame
			await process_frame
			await capture("rider-long")
			print("15 legs layout ",ui.sheet.get_parent().size)
			assert(ui.sheet.get_parent().size.y<=720)
			case_key(KEY_Z)
			m.revise(ui,0)
		var n: int = r.search(m,r.first,m.START,0)[0]
		assert(n<=m.LIMIT)
		for i in n:
			case_key(KEY_H)
			var at: int = m.trace(m.plan).back()
			var choice := -1
			for k in m.routes[at&3].size():
				if m.routes[at&3][k][1]==m.hint: choice = k
			assert(choice>=0)
			case_key(KEY_1+choice)
			assert(r.phase==0 and m.plan.size()==i+1)
		assert(r.preview(m,m.trace(m.plan))==4 and m.trace(m.plan).back()==m.END)
		if job==2: await capture("rider-plan")
		await process_frame
		await process_frame
		assert(ui.sheet.get_parent().size.y<=720)
		ui.close()
		for i in n:
			m.pending = m.plan.front()
			dispatch(s,m.pending)
			var copy = reload_game(s).council.mail
			assert(copy.riders.first==r.first and copy.riders.phase==r.phase and copy.riders.earned==r.earned)
			if job==2 and r.phase==1:
				ui.open("autumn_mail")
				case_key(KEY_Z)
				assert(m.plan.size()==n-i-2)
				case_key(KEY_H)
				var tail: int = m.trace(m.plan).back()
				for k in m.routes[tail&3].size():
					if m.routes[tail&3][k][1]==m.hint:
						case_key(KEY_1+k)
						break
				ui.close()
		assert(m.job<0 and r.earned&(1<<job) and m.best==records and r.first<0)
		if job==2:
			ui.open("midnight_wire")
			await capture("rider-crew")
			case_key(KEY_3)
			var cab = game.driver
			while cab.junction: game._process(.04)
			var panel = cab.relay_panel
			assert(panel.relief=="Silver Bend post")
			while panel.suggest()>=0: case_key(KEY_1+panel.suggest())
			assert(panel.assisted())
			await capture("rider-wire")
			case_key(KEY_ESCAPE)
			for tick in 3000:
				if not game.moving: break
				game._process(.05)
			assert(c.midnight.gold==1 and not game.moving)
	assert(r.earned==7)
	ui.open("autumn_mail")
	await capture("rider-finish")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.3).timeout
	print("Post rider tests passed")
	quit()
