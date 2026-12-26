extends "res://tests/midnight_wire.gd"

func survey(c):
	c.tour.post = 0
	var board = c.mail.riders.roster
	var changed := 0
	var ties := 0
	var max_cost := 0
	for home in 3:
		for history in 64:
			c.home = home
			c.built.clear()
			for i in 6:
				c.built.append((home+1+((history>>i)&1))%3)
				if i%2: c.built.append(home)
			c.outings.sponsor = home
			c.water.served = [(home+1)%3,home,(home+2)%3]
			c.winter.supplied = [home,(home+1)%3,(home+2)%3]
			board.compare(c)
			var base := []
			var full := []
			for office in 3:
				var row: Array = board.rows[office]
				board.wanted = 0
				base.append(board.total(row))
				assert(base.back()==c.mail.forecast(c,office))
				board.wanted = 7
				full.append(board.total(row))
				max_cost = maxi(max_cost,full.back()-base.back())
				for job in 3:
					assert(row[job][2] in [home,(home+1)%3] and row[job][1]>=row[job][0] and row[job][1]<=16)
					board.wanted = 1<<job
					assert(board.total(row)==base.back()+row[job][1]-row[job][0])
			var overlap := false
			for i in 3:
				if base[i]==base.min() and full[i]==full.min(): overlap = true
			if not overlap: changed += 1
			if full.count(full.min())>1: ties += 1
	print("Crew roster 192 histories, disjoint winners ",changed,", tied crew routes ",ties,", largest premium ",max_cost)
	assert(max_cost>0)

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
	setup_year(s,true)
	game.build_shop(4)
	game.refresh()
	var c = s.council
	var m = c.mail
	var r = m.riders
	var board = r.roster
	ui.open("autumn_mail")
	await capture("roster-start")
	var before := Time.get_ticks_msec()
	case_key(KEY_R)
	print("Roster open ms ",Time.get_ticks_msec()-before," rows ",board.rows)
	assert(ui.page=="crew_roster" and board.wanted==7)
	await process_frame
	await process_frame
	await capture("roster-all")
	assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_S)
	case_key(KEY_R)
	case_key(KEY_C)
	assert(not board.wanted)
	case_key(KEY_ESCAPE)
	assert(ui.page=="autumn_mail" and not m.delivered and m.job<0 and not r.requests)
	press("R    Compare")
	case_key(KEY_C)
	assert(board.wanted==5)
	await capture("roster-two")
	case_key(KEY_3)
	assert(m.job==2 and r.requests==1 and r.first==board.rows[2][2][2] and m.planning)
	var restored = reload_game(s).council.mail
	assert(restored.riders.requests==1 and restored.riders.first==r.first)
	for job in [2,1,0]:
		if job!=2:
			ui.open("autumn_mail")
			if job==1: await capture("roster-pending")
			press(m.NAMES[job])
		assert(m.job==job and (r.first>=0)==(job!=1))
		assert(r.requests==(0 if job==0 else 1))
		ui.close()
		var count := 0
		while m.job>=0:
			m.pending = r.search(m,r.first,m.state,r.phase)[1] if r.first>=0 else m.search(m.state)[1]
			assert(m.pending>=0)
			dispatch(s,m.pending)
			count += 1
		assert(count==board.rows[2][job][int(job!=1)])
		restored = reload_game(s).council.mail
		assert(restored.riders.requests==r.requests and restored.riders.earned==r.earned)
	assert(r.earned==5 and not r.requests)
	# A tour after booking may have opened a second direction on a line.
	var trial = c.get_script().new()
	trial.built = c.built.duplicate()
	trial.water.served = c.water.served.duplicate()
	trial.winter.supplied = c.winter.supplied.duplicate()
	trial.outings.sponsor = c.outings.sponsor
	trial.mail.riders.requests = 1
	trial.tour.post = 7
	trial.mail.prepare(trial,0)
	trial.mail.riders.book(trial.mail)
	assert(trial.mail.links==7 and trial.mail.riders.first==board.quote(trial.mail)[2])
	if not render: survey(trial)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.3).timeout
	print("Crew roster tests passed")
	quit()
