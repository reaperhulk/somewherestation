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

func stage_only():
	var s = Service.new()
	for town in [1,1,2,2]:
		assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
	s.council.plans.focus = 2
	game = preload("res://station.tscn").instantiate()
	game.service = s
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	game.refresh()
	ui.reserve(0,1)
	ui.reserve(1,2)
	case_key(KEY_4)
	var cab = game.driver
	assert(cab.fork and "Take local 3" in cab.contract_sign.text)
	cab.contract_sign.pressed.emit()
	game._process(.05)
	assert(not cab.flags.second_bay and cab.contract_index()==1 and "Pass the wagon" in cab.contract_sign.text)
	case_key(KEY_V)
	assert(cab.preview_index==0 and "One stop only" in cab.contract_sign.text)
	case_key(KEY_C)
	assert(cab.preview_index==1)
	case_key(KEY_SPACE)
	assert(cab.flags.calls.size()==1 and cab.assist)
	for tick in 800:
		game._process(.05)
		if cab.flags.picked: break
	assert(s.stamps==[0,2,3] and s.council.plans.partner==2 and "signed" in cab.contract_sign.text)
	assert(s.charter.held[1]==s.charter.PEOPLE and reload_game(s).council.plans.partner==2)
	case_key(KEY_ESCAPE)
	game._process(35.)
	game.free()
	await process_frame

func check_returns():
	for partner in 3:
		for town in 3:
			if partner==town: continue
			var s = Service.new()
			s.council.plans.focus = partner
			for trip in 3:
				assert(s.book_pair(partner,partner) and s.serve(2) and s.dispatch()>0)
			var pair := [town,partner]
			var flags := Flags.new()
			flags.calls = Flags.offers(s,pair)
			assert(s.council.plans.return_load(s,pair))
			assert(s.book_pair(town,partner) and s.serve(2) and s.dispatch()>0)
			var skipped = reload_game(s)
			assert(not skipped.council.plans.loaded and not skipped.council.plans.return_load(skipped,pair))
			assert(flags.collect(s) and flags.return_goods)
			s = reload_game(s)
			var c = s.council
			assert(c.plans.loaded and not c.plans.return_load(s,pair))
			assert(c.found(s,partner))
			var line: int = town+4 if partner==2 else town
			assert(c.plans.route_to(town).front()==line)
			var supplies: Array = c.yield_for(line)
			c.plans.loaded = false
			var base: Array = c.yield_for(line)
			base[partner] += 2
			base[town] += 2
			assert(supplies==base)
			c.plans.loaded = true
			c.plans.arrive(c,line,[])
			assert(not c.plans.loaded and c.plans.visits[town]==1)

func run():
	if not render: check_returns()
	if not render: await stage_only()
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
	assert(cab.junction and "Take local 1" in cab.contract_sign.text)
	await capture("contract-points")
	case_key(KEY_C)
	assert(cab.selected==0)
	for tick in 30:
		if not cab.junction: break
		game._process(.05)
	assert(cab.flags.second_bay and cab.flags.calls.size()==2)
	assert(cab.contract_index()==1 and "Second stop" in cab.contract_sign.text)
	var start: float = cab.metres
	var driving_range: int = game.shadow_range
	case_key(KEY_C)
	assert(cab.at_stage() and cab.preview_index==1 and "Space skips the wagon" in cab.contract_sign.text)
	assert(game.shadow_range==game.ShadowRange.PLATFORM)
	game._process(.2)
	assert(is_equal_approx(start,cab.metres))
	await capture("contract-flag")
	if render and "--profile-stops" in OS.get_cmdline_user_args(): await profile_stop("stage")
	case_key(KEY_LEFT)
	assert(cab.preview_index==0 and "Both stops" in cab.contract_sign.text)
	assert(game.shadow_range==game.ShadowRange.PLATFORM)
	if render and "--profile-stops" in OS.get_cmdline_user_args(): await profile_stop("wagon")
	cab.contract_sign.pressed.emit()
	assert(cab.preview_index==1)
	case_key(KEY_C)
	assert(cab.preview_index<0 and cab.flags.calls.size()==2)
	assert(game.shadow_range==driving_range)
	await stop_at(cab,0)
	assert(cab.contract_index()==0 and "Next stop" in cab.contract_sign.text)
	await capture("contract-next")
	assert(s.stamps[1]==3 and plans.partner<0 and reload_game(s).council.plans.focus==0)
	await stop_at(cab,1)
	assert(s.stamps==[3,3,2] and plans.partner==0 and plans.focus<0)
	assert(reload_game(s).council.plans.partner==0)
	assert(cab.contract_sign.disabled and "Red Bluff signed" in cab.contract_sign.text)
	await capture("contract-earned")
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(h.offer_button.visible and "Return load" in h.offer_button.text)
	ui.open("town_plans")
	await capture("partner-road-signed")
	ui.close()
	case_key(KEY_5,true)
	assert(ui.page=="freight_offer" and h.offer.options.size()==1)
	case_key(KEY_1)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	await capture("return-offer")
	case_key(KEY_ESCAPE)
	assert(not s.done and not plans.loaded)
	h.offer_button.pressed.emit()
	case_key(KEY_1)
	case_key(KEY_ENTER)
	cab = game.driver
	assert(cab and not cab.junction and cab.flags.calls.size()==1 and not plans.loaded)
	case_key(KEY_V)
	assert("Bring back iron" in cab.report.text)
	await capture("return-wagon")
	case_key(KEY_SPACE)
	for tick in 800:
		game._process(.05)
		if cab.flags.picked: break
	assert(cab.flags.return_goods=="iron" and plans.loaded and s.stamps==[3,3,3])
	assert("iron aboard" in cab.label.text)
	assert(reload_game(s).council.plans.loaded)
	await capture("return-aboard")
	case_key(KEY_ESCAPE)
	game._process(35.)
	assert(h.offer_button.visible and "Deliver" in h.offer_button.text)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	DirAccess.remove_absolute(slot)
	print("Freight offer tests passed")
	quit()

func profile_stop(place: String):
	var saved: int = game.quality
	for tier in 3:
		game.quality = tier
		game.configure()
		game.update_view()
		for step in 4: await RenderingServer.frame_post_draw
		var counts := []
		for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
			for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
				counts.append(root.get_render_info(kind,metric))
		print(place," tier ",tier," shadow range ",game.sun.directional_shadow_max_distance," ",counts)
		assert(root.get_texture().get_image().save_png("build/%s-%d.png"%[place,tier])==OK)
	game.quality = saved
	game.configure()
	game.update_view()
