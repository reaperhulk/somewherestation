extends "res://tests/desk.gd"

const Wire = preload("res://creek_wire.gd")

func run():
	if not "--integration" in OS.get_cmdline_user_args():
		quit(1)
		return
	for day in 8:
		for side in 2:
			var panel := Wire.new()
			panel.prepare([{"side":side}],day)
			assert(panel.outlet<0)
			connect_line(panel,1-side,false)
			assert(panel.outlet==-1)
			connect_line(panel,side,false)
			assert(panel.outlet==side)
			panel.free()
	for trial in 4:
		await crossing(trial)
	for i in [2,5,7,8]: await later_visit(i)
	print("Creek wire tests passed")
	quit()

func connect_line(panel, side: int, interactive: bool):
	var route: Array = panel.path(side)
	for i in route.size():
		var wanted: Array = panel.ports(route,i)
		var cell: int = route[i]
		for turn in 4:
			if wanted[0] in panel.ends_at(cell) and wanted[1] in panel.ends_at(cell): break
			if not interactive:
				panel.turns[cell] = (panel.turns[cell]+1)%4
			elif i%2:
				var tap := InputEventMouseButton.new()
				tap.pressed = true
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.position = panel.ORIGIN+Vector2(cell%5+.5,cell/5+.5)*panel.PITCH
				panel.board.gui_input.emit(tap)
			else:
				for j in 6:
					if panel.cursor==cell: break
					if panel.cursor/5!=cell/5: case_key(KEY_UP if panel.cursor>cell else KEY_DOWN)
					else: case_key(KEY_LEFT if panel.cursor>cell else KEY_RIGHT)
				assert(panel.cursor==cell)
				case_key(KEY_SPACE)
	panel.trace()

func drag_line(panel, side: int):
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(32,123)
	panel.board.gui_input.emit(tap)
	assert(panel.trail.size()==2)
	var route: Array = panel.path(side)
	var move := InputEventMouseMotion.new()
	for cell in route:
		move.position = panel.ORIGIN+Vector2(cell%5+.5,cell/5+.5)*panel.PITCH
		panel.board.gui_input.emit(move)
		assert(panel.cursor==cell)
		if cell==route[1]:
			panel.pull(Vector2(153,123))
			assert(panel.cursor==5)
			panel.board.gui_input.emit(move)
	tap.pressed = false
	tap.position = Vector2(518,49+side*148)
	panel.board.gui_input.emit(tap)
	assert(panel.trail.is_empty())

func crossing(trial: int):
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	for key in [5,6,1]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		s.improve()
	assert(s.level==2 and s.stamps==[1,1,1])
	game.build_shop(2)
	game.refresh()
	ui.reserve(0,1)
	ui.reserve(1,0)
	case_key(KEY_4)
	var cab = game.driver
	assert(cab.junction and cab.offers.size()==2)
	game._process(1.)
	if trial==0: await capture("wire-switch")
	case_key(KEY_4)
	var at: float = cab.metres
	game._process(4.)
	case_key(KEY_ENTER)
	assert(cab.wire and cab.metres==at and s.day==4 and not s.bluff_street.count())
	assert(root.get_visible_rect().encloses(cab.wire.get_global_rect()))
	if trial==0: await capture("wire-board")
	case_key(KEY_H)
	assert("green tile" in cab.wire.status.text)
	case_key(KEY_ESCAPE)
	assert(not cab.wire and cab.visible and cab.selected<0)
	case_key(KEY_4)
	var side := trial%2
	if trial==0:
		var original: Array = cab.wire.turns.duplicate()
		for map in Wire.ROUTES.size():
			for end in 2:
				cab.wire.prepare(cab.offers,map)
				drag_line(cab.wire,end)
				assert(cab.wire.outlet==end)
		case_key(KEY_ESCAPE)
		case_key(KEY_4)
		assert(cab.wire.turns==original)
	if trial<2: drag_line(cab.wire,side)
	else: connect_line(cab.wire,side,true)
	assert(cab.wire.outlet==side and not cab.wire.send.disabled)
	if trial<2: await capture("wire-linked-%d"%side)
	case_key(KEY_ENTER)
	case_key(KEY_1)
	assert(not cab.wire and cab.selected==1 and cab.connection.side==side)
	for frame in 120:
		game._process(.05)
		if not cab.junction: break
	assert(game.moving and s.day==5 and s.bluff_street.dates[1]==4)
	assert(s.stamps==[1,1,1] and s.charter.held==[2,1,0])
	if trial==3: case_key(KEY_ESCAPE)
	var braked := false
	for frame in 1200:
		if not game.driver: break
		if trial<2 and not braked and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<.23:
			braked = true
			if trial==0: await capture("wire-brake")
			case_key(KEY_SPACE)
		game._process(.04)
	assert(not game.driver)
	var expected := [1,1,1]
	if trial==2: assert("Missed pickup" in game.stop_report)
	if trial<2:
		expected[1-side] += 1
		assert(braked and "stamp" in game.stop_report)
		assert(s.charter.dates[4 if side==0 else 1]==4)
		assert(s.register.entries[0].charges.get("Smooth stop")==4)
		if side==1: assert(s.seats.days[1]==4 and s.seats.days[4]==4)
	assert(s.stamps==expected)
	game._process(45.)
	assert(not game.moving and s.stamps==expected)
	assert(ui.site_button.visible==(trial<2))
	if trial==0: await capture("wire-return")
	if trial<2:
		var i := 4 if trial==0 else 1
		case_key(KEY_V,true)
		assert(game.site_work and game.site_work.index==i)
		if not trial: await capture("wire-class")
		else: await capture("wire-step")
		case_key(KEY_2)
		if trial: await capture("wire-stove")
		case_key(KEY_ENTER)
		assert(game.site_work.question==1 and s.seats.choices[i]<0)
		if not trial: await capture("wire-slate")
		case_key(KEY_2)
		await capture("wire-bird" if not trial else "wire-rooster")
		case_key(KEY_ESCAPE)
		assert(not game.site_work and s.tags.choices[i]<0 and s.seats.choices[i]<0)
		ui.site_button.pressed.emit()
		case_key(KEY_ENTER)
		case_key(KEY_2)
		case_key(KEY_ENTER)
		assert(s.seats.choices[i]==0 and s.tags.choices[i]==1)
		assert(game.site_work.question<0)
		if not trial: await capture("wire-note")
		game.site_work.keep_button.pressed.emit()
		assert(not game.site_work and ui.controls.visible)
		if trial: assert(game.bluff.home.tile==0 and game.bluff.home.tinwork==1)
		else: assert(game.cottonwood.school_choice==Vector2i(1,0))
	var slot := "user://creek-wire-%d.cfg"%OS.get_process_id()
	assert(s.save_game(slot,1)==OK)
	var saved = preload("res://service.gd").new()
	assert(saved.try_restore(slot)==1 and saved.stamps==s.stamps and saved.charter.held==s.charter.held)
	assert(saved.charter.dates==s.charter.dates and saved.seats.days==s.seats.days and saved.bluff_street.dates==s.bluff_street.dates)
	assert(saved.tags.choices==s.tags.choices and saved.seats.choices==s.seats.choices)
	assert(ui.WireVisit.latest(saved)==ui.WireVisit.latest(s))
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame

func later_visit(index: int):
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	var town := index/3
	var bookings := [5,6,1]
	if index%3==2: bookings += [0,4,8]
	for key in bookings:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		if s.level<2: s.improve()
	assert(s.level==2 and s.stamps[town]==index%3)
	game.build_shop(2)
	var pair := [town if town else 1,0]
	assert(s.book_pair(pair[0],pair[1]) and s.serve(2))
	var flags = preload("res://flag_stops.gd").new()
	flags.calls = flags.offers(s,pair).filter(func(c): return c.index==index)
	assert(flags.calls.size()==1 and s.dispatch(true)>0 and flags.collect(s,true))
	if town: assert(s.seats.choose(s,index,1))
	else: assert(s.tags.choose(s,index,0))
	if index==2: s.bluff_street.dates = [1,2,3,4,5]
	game.refresh()
	assert(ui.WireVisit.latest(s)==index)
	assert((game.bluff.printer!=null)==(index==2))
	ui.fit_tag()
	assert(game.site_work.question==(1 if town else 0))
	if index==2:
		assert(game.bluff.shops and not game.bluff.shops.visible)
		assert(game.bluff.stroke and game.bluff.platen.size()==3)
		var part: Array = game.bluff.platen[0]
		game.bluff.set_platen(.093)
		var moved: Transform3D = game.bluff.platen_pose(0,.093)
		if render: assert(game.bluff.printer.batches[part[0]].get_instance_transform(part[1]).is_equal_approx(moved))
		assert(is_equal_approx(moved.origin.y,part[2].origin.y-.093))
		game.bluff.set_platen(0.)
	await capture("wire-visit-%d"%index)
	case_key(KEY_ENTER)
	assert(game.site_work.question==-1 and ui.HomeNote.ready(s,index))
	case_key(KEY_ENTER)
	assert(not game.site_work and (s.seats.choices[index]==1 if town else s.tags.choices[index]==0))
	if index==2:
		game.west_view()
		assert(game.bluff.shops.visible)
	if index==8:
		assert(game.porch_music.playing)
		game.porch_music.silence()
	ui.fit_tag()
	assert(game.site_work.question==-1)
	case_key(KEY_ESCAPE)
	if index==8:
		assert(not game.porch_music.playing)
		# Let the audio mixer release the clinic's Vorbis playback before exit.
		await create_timer(.25).timeout
	game.free()
	await process_frame
