extends "res://tests/apprentices.gd"

func railway(teacher: int,trade: bool):
	var s := Service.new()
	var flags = preload("res://flag_stops.gd").new()
	var a := 1 if teacher==2 else 0
	flags.calls = flags.offers(s,[a,a+1]).slice(mini(teacher,1))
	assert(s.book_pair(a,a+1) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	for town in [0,1,2,0,1,2]:
		assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
		if s.level<2 and s.ready_to_build(): assert(s.improve())
	s.cab_ticket = 1
	s.first_load = 3 if trade else teacher
	assert(s.council.found(s,(teacher+1)%3))
	var saved = reload_game(s)
	assert(saved.first_load==s.first_load and saved.cab_teacher()==teacher)
	return saved

func train(teacher: int,trade: bool):
	game = preload("res://station.tscn").instantiate()
	game.service = railway(teacher,trade)
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.build_shop(2)
	var s = ui.s
	var c = s.council
	var site := (teacher+2)%3 if trade else teacher
	var other: int = 3-c.home-site
	assert(c.first.double_trial(s,site) and not c.first.double_trial(s,other))
	if not render:
		await drive_trial(site,true,.78)
		assert(c.first.apprentices==1<<site and not c.first.both_crews)
		assert(not c.first.training_lock(s))
	await drive_trial(site,true,.23,render)
	assert(c.first.both_crews==1<<site and c.first.training_lock(s)=="Both crews trained")
	var saved = reload_game(s)
	assert(saved.council.first.both_crews==1<<site)
	var forecast = preload("res://works_plan.gd").new()
	assert(forecast.projected(c).first.seals==(7^(1<<site)))
	if render:
		ui.open("council")
		await capture("crews-paired")
		ui.close()
	for target in [site,other]:
		var copy = reload_game(saved)
		var v = copy.council
		copy.celebrated = true
		v.stock = [10,10,10]
		v.prioritize(target)
		assert(v.invest(copy,target,solve(target,0)))
		assert(not v.first.apprentices and not v.first.both_crews)
		assert(v.first.paired(v)==(target==site))
		if site==target:
			assert(v.first.UNLOCK[site] in v.report)
			# Exercise the line that a single home qualification cannot serve.
			v.first.arrive(v,site if site!=2 else v.home)
			var line: int = other+2 if site==0 else other
			assert(v.first.bonus(v,line).max()>0)
			var late = opening()
			late.celebrated = true
			late.fair.opened = true
			late.council = v
			var resumed = reload_game(late).council
			assert(resumed.first.paired(resumed))
			assert(resumed.first.bonus(resumed,line)==v.first.bonus(v,line))
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	data.set_value("station","apprentices",7)
	for bad in [-1,"3",8,1<<other]:
		data.set_value("station","paired_apprentices",bad)
		assert(data.save(slot)==OK)
		var clean := Service.new()
		assert(clean.try_restore(slot)==1 and not clean.council.first.both_crews)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame

func run():
	for teacher in ([1] if render else [0,1,2]):
		await train(teacher,false)
		if not render: await train(teacher,true)
	DirAccess.remove_absolute(slot)
	print("Double training tests passed")
	quit()
