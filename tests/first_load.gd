extends "res://tests/cab_teacher.gd"

func run():
	if not render: survey_loads()
	for town in ([0] if render else [0,1,2]):
		for trade in [false,true]:
			await freight(town,trade)
	DirAccess.remove_absolute(slot)
	print("First load tests passed")
	quit()

func freight(town: int,trade: bool):
	var cab = await start_lesson(town,false)
	var s = ui.s
	assert(cab.first_load and cab.first_load.choice()==town and s.first_load<0)
	print("First load ",town," remaining ",cab.target-cab.metres)
	if not trade: await capture("first-cargo")
	case_key(KEY_UP)
	var exchanged := false
	for tick in 1600:
		if not game.driver: break
		game._process(.03)
		if not game.driver: break
		if trade and not exchanged:
			if cab.speed>=3. and cab.lever==cab.Lever.POWER: case_key(KEY_RIGHT)
			if cab.first_load.choice()==3:
				exchanged = true
				await capture("first-exchange")
				case_key(KEY_UP)
		var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
		if gap<=.16 and cab.lever!=cab.Lever.BRAKE: case_key(KEY_SPACE)
	assert(exchanged==trade and s.first_load==(3 if trade else town))
	for tick in 300:
		if not game.moving: break
		game._process(.06)
	assert(not game.moving and not game.driver)
	var stock := [1,1,1] if trade else [0,0,0]
	if not trade: stock[town] = 5
	var restored = reload_game(s)
	if not render:
		var data := ConfigFile.new()
		assert(data.load(slot)==OK)
		for bad in [(town+1)%3,"3",4]:
			data.set_value("station","first_load",bad)
			assert(data.save(slot)==OK)
			var copy := Service.new()
			assert(copy.try_restore(slot)==1 and copy.first_load<0)
	assert(restored.first_load==s.first_load and restored.council.stock==[0,0,0])
	var guide = ui.chapter.board.guide
	for home in 3:
		guide.prepare(ui,home)
		assert(guide.trial(s).stock==stock)
	assert(not s.council.stock.max())
	# Complete ordinary local projects until a permanent home is possible.
	var home := (town+1)%3
	while s.stamps[home]<2:
		assert(s.book_pair(home,home) and s.serve(2) and s.dispatch()>0)
	game.refresh()
	guide.open(ui,home)
	if guide.target!=town:
		if trade: press("First project")
		else: case_key(KEY_F)
	assert(guide.target==town)
	if not trade: await capture("first-stores")
	guide.confirm(ui)
	assert(s.council.home==home and s.council.stock==stock)
	assert(reload_game(s).council.stock==stock)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame

func survey_loads():
	var s = Service.new()
	var guide = preload("res://home_guide.gd").new()
	var faster := [0,0,0]
	var steps := []
	for home in 3:
		guide.town = home
		for target in 3:
			if home==target: continue
			guide.target = target
			var counts := []
			for kind in range(-1,4):
				s.first_load = kind
				guide.route = guide.suggest(s)
				assert(not guide.rehearsal(s).missing(target).max())
				counts.append(guide.route.size())
			steps.append(counts)
			for town in 3:
				assert(counts[0]>=counts[town+1] and counts[0]>=counts[4])
				faster[signi(counts[town+1]-counts[4])+1] += 1
	assert(faster[0]>0 and faster[2]>0)
	print("First works [baseline, iron, food, hands, mixed] ",steps," specialist/tied/mixed ",faster)
