extends "res://tests/cab_teacher.gd"

func run():
	if not render: survey_loads()
	for town in ([2,1,0] if render else [0,1,2]):
		for trade in [false,true]:
			if not render or town==0 or not trade: await freight(town,trade)
	DirAccess.remove_absolute(slot)
	print("First load tests passed")
	quit()

func freight(town: int,trade: bool):
	var cab = await start_lesson(town,false)
	var s = ui.s
	assert(cab.first_load and cab.first_load.choice()==town and s.first_load<0)
	print("First load ",town," remaining ",cab.target-cab.metres)
	assert(cab.first_load.coupled and game.return_car.manifest==cab.first_load.contents(town))
	var full: float = cab.resistance
	case_key(KEY_W)
	assert(cab.watching_wagon)
	if not trade: await capture("first-wagon-%d"%town)
	case_key(KEY_W)
	assert(not cab.watching_wagon)
	if town==0 and not trade: await capture("first-cargo")
	case_key(KEY_B)
	assert(cab.first_load.sheet.visible and cab.first_load.sheet.get_child_count()==40)
	assert(s.first_load<0 and not s.council.stock.max())
	var sheet = cab.first_load.sheet
	assert(sheet.get_combined_minimum_size().x<=1200)
	var forecast := []
	for i in 6: forecast.append(sheet.get_child(5*(i+1)+(4 if trade else 3)).text)
	if town!=2 and not trade: await capture("first-compare" if town==0 else "first-fruit")
	if render and not trade: assert(root.get_visible_rect().encloses(cab.get_global_rect()))
	cab.first_load.button.pressed.emit()
	assert(not cab.first_load.sheet.visible)
	case_key(KEY_B)
	case_key(KEY_T,true)
	assert(not cab.first_load.requested)
	case_key(KEY_T)
	assert(cab.first_load.requested and cab.first_load.choice()==town)
	if (not trade and town!=2) or (trade and town==1): cab.first_load.exchange.pressed.emit()
	if town==0 and trade: await capture("first-request")
	case_key(KEY_UP)
	assert(not cab.first_load.sheet.visible and not cab.first_load.button.visible)
	if town==2 or trade: case_key(KEY_W)
	var waved := false
	var decided := false
	for tick in 1600:
		if not game.driver: break
		game._process(.03)
		if not game.driver: break
		if town==2 and not trade and not waved and cab.metres-game.return_start>=4.:
			assert(cab.watching_wagon and game.return_car.raised==31)
			await capture("first-wave")
			waved = true
		if not decided:
			if cab.speed>=3. and cab.lever==cab.Lever.POWER: case_key(KEY_RIGHT)
			if not trade and town==2 and cab.first_load.requested and cab.first_load.coast>=2.:
				await process_frame
				await process_frame
				var tap := InputEventMouseButton.new()
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.position = cab.first_load.exchange.get_global_rect().get_center()
				for down in [true,false]:
					tap.pressed = down
					root.push_input(tap,true)
				assert(not cab.first_load.requested and cab.first_load.coast<4.)
			if cab.first_load.coast>=4. and not cab.first_load.requested:
				assert(cab.first_load.choice()==town and game.return_car.manifest==cab.first_load.contents(town))
				if trade: case_key(KEY_T)
				else:
					if town==0: await capture("first-keep")
					case_key(KEY_UP)
					decided = true
			if cab.first_load.choice()==3:
				assert(trade and not cab.first_load.exchange.visible)
				case_key(KEY_T)
				assert(cab.first_load.choice()==3)
				decided = true
				assert(game.return_car.manifest==[1,1,1] and cab.resistance>full)
				assert(cab.watching_wagon)
				await capture("first-exchange")
				case_key(KEY_W)
				assert("Mixed" in cab.wagon_button.text)
				case_key(KEY_UP)
		var gap: float = cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)
		if gap<=.16 and cab.lever!=cab.Lever.BRAKE:
			case_key(KEY_SPACE)
			case_key(KEY_T)
			assert(cab.first_load.requested==trade)
	assert(waved==(town==2 and not trade))
	assert(decided and s.first_load==(3 if trade else town))
	for tick in 300:
		if not game.moving: break
		game._process(.06)
	assert(not game.moving and not game.driver and not game.return_car)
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
	var probe = guide.get_script().new()
	for home in 3:
		probe.town = home
		for project in 3:
			if home==project: continue
			probe.target = project
			probe.route = probe.suggest(restored)
			var trial = probe.rehearsal(restored)
			assert(not trial.missing(project).max())
			var spares: int = trial.stock[0]+trial.stock[1]+trial.stock[2]-9
			var count := "1 train" if probe.route.size()==1 else "%d trains"%probe.route.size()
			assert(forecast.pop_front()==count+"    •    %d left"%spares)
		guide.prepare(ui,home)
		assert(guide.trial(s).stock==stock)
		var initial := (4 if home==2 else 1) if not trade and home==town else 0
		assert(guide.trial(s).charge==initial)
		if home==town:
			var copy = reload_game(s)
			while copy.stamps[home]<2:
				assert(copy.book_pair(home,home) and copy.serve(2) and copy.dispatch()>0)
			assert(copy.council.found(copy,home))
			var founded = reload_game(copy)
			assert(founded.council.charge==initial)
			var preview = guide.trial(s)
			for line in [[5],[4],[0,1]][home]:
				assert(preview.yield_for(line)==founded.council.yield_for(line))
				preview.arrive(s,preview.LINES[line],[])
				founded.council.arrive(founded,preview.LINES[line],[])
			assert(preview.stock==founded.council.stock)
			assert(reload_game(founded).council.charge==(3 if trade and home==2 else 0))
			if not trade:
				assert(preview.stock[0]>=5 if home==1 else preview.stock[1]>=4)
				if home==1:
					assert(not preview.missing(0).max() and not preview.missing(2).max())
	assert(not s.council.stock.max())
	# Complete ordinary local projects until a permanent home is possible.
	var home := (town+1)%3
	while s.stamps[home]<2:
		ui.update()
		assert(ui.chapter.council_button.visible)
		ui.chapter.council_button.pressed.emit()
		assert(ui.page=="council")
		if town==0 and not trade: await capture("shipment-homes")
		press(s.TOWNS[home])
		var before: int = s.stamps[home]
		var day: int = s.day
		assert(ui.page=="home_preview" and guide.project_ticket(s)>=0)
		case_key(KEY_H)
		assert(not s.done and s.day==day)
		if town==0 and not trade: await capture("shipment-project")
		assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
		if trade: ui.sheet.get_node("ProjectTrain").pressed.emit()
		else: case_key(KEY_D)
		if ui.page=="project_pair": case_key(KEY_1+home)
		assert(game.driver and not ui.page)
		case_key(KEY_ESCAPE)
		for step in 1200:
			if not game.driver and not game.moving: break
			game._process(.08)
		assert(not game.driver and not game.moving)
		assert(s.day==day+1 and s.stamps[home]==before+1 and s.council.home<0)
		assert(reload_game(s).first_load==s.first_load and not s.council.stock.max())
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
