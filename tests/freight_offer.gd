extends "res://tests/spare_bay.gd"

func survey(h,s):
	var held: Array = s.charter.held
	var level: int = s.level
	var totals := [0,0,0]
	var visible: bool = h.bay_button.visible
	h.bay_button.hide()
	for stage in 4:
		s.level = stage
		for ticket in 9:
			h.keys = [ticket]
			var pair := [ticket/3,ticket%3]
			for mask in 9:
				s.charter.held = [0,0,0]
				s.charter.held[pair[0]] = mask/3
				s.charter.held[pair[1]] = mask%3
				h.offer.collect(h)
				for opt in h.offer.options:
					var trial = s.charter_copy()
					trial.council.plans.focus = opt.town
					var flags := Flags.new()
					flags.calls = Flags.offers(trial,pair)
					assert(trial.book_pair(pair[0],pair[1]) and trial.serve(2) and trial.dispatch()>0)
					if trial.council.plans.partner<0:
						assert("Brake" in opt.note or "brake" in opt.note)
						assert(trial.council.plans.focus==opt.town)
						if flags.calls.front().town!=opt.town: flags.calls.pop_front()
						assert(flags.collect(trial))
						totals[2] += 1
					else:
						totals[int(pair[0]!=pair[1])] += 1
					assert(trial.council.plans.partner==opt.town)
	s.charter.held = held
	s.level = level
	h.bay_button.visible = visible
	h.sync()
	print("Contract offers by direct, waiting and flag ",totals)
	assert(totals.min()>0)

func run():
	var s = opening_trip(1)
	for town in 3:
		assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
	s.funds = 140
	assert(s.improve() and s.improve())
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	game.refresh()
	ui.update()
	var h = ui.chapter
	var plans = s.council.plans
	if not render: survey(h,s)
	assert(h.keys==[0,3] and h.offer_button.is_visible_in_tree())
	assert(h.offer.options.size()==3)
	await capture("partner-today")
	case_key(KEY_5,true)
	assert(ui.page=="freight_offer")
	case_key(KEY_ENTER)
	assert(not game.driver and plans.focus==-1)
	case_key(KEY_3)
	assert(h.offer.selected==2)
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and plans.focus==-1 and h.keys==[0,3])
	h.offer_button.pressed.emit()
	case_key(KEY_2)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	await capture("partner-bids")
	assert(h.offer.options[1].town==0 and h.offer.options[1].ticket==3)
	case_key(KEY_ENTER)
	var cab = game.driver
	assert(cab and plans.focus==0 and s.manifest==[1,0] and plans.partner==-1)
	if cab.junction: case_key(KEY_1)
	for tick in 30:
		if not cab.junction: break
		game._process(.05)
	assert(cab.flags.second_bay and cab.flags.calls.size()==2)
	await stop_at(cab,0)
	assert(s.stamps[1]==3 and plans.partner<0 and reload_game(s).council.plans.focus==0)
	await stop_at(cab,1)
	assert(s.stamps==[3,3,2] and plans.partner==0 and plans.focus<0)
	assert(reload_game(s).council.plans.partner==0)
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(not h.offer_button.visible)
	ui.open("town_plans")
	await capture("partner-road-signed")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	DirAccess.remove_absolute(slot)
	print("Freight offer tests passed")
	quit()
