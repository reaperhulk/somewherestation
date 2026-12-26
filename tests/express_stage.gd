extends "res://tests/stage_freight.gd"

func choice(a: int):
	var s := Service.new()
	var flags := Flags.new()
	flags.calls = flags.offers(s,[0,1]).slice(a)
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	return reload_game(s)

func take_express(s,a: int):
	var flags := Flags.new()
	flags.calls = flags.offers(s,[1,0])
	assert(flags.calls.size()==1 and s.book_pair(1,0) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	assert(s.council.plans.express_offer(s.charter)==a)
	return reload_game(s)

func network(a: int,b: int):
	var s = take_express(choice(a),a)
	s.council.plans.focus = a
	joint(s,a,b)
	return finish_opening(reload_game(s),a,a)

func rewards(a: int,b: int):
	var s = network(a,b)
	var c = s.council
	assert(c.plans.express_from==a and c.plans.express_to==b and c.plans.linked(a,b))
	for i in 6: assert(c.plans.stage_source(i)==(a if i==b else -1))
	var guide = c.plans.Guide.new()
	guide.town = a
	guide.target = b
	guide.route = [b]
	var forecast = guide.rehearsal(s)
	assert(forecast.plans.stage_source(b)==a)
	assert(c.plans.stage_load(c,b)[a]==2)
	dispatch(s,b)
	assert(c.stock==forecast.stock)
	assert(c.plans.stage_note(c,b) in s.register.entries[0].notes)
	c.built = [a,a,0,1,2,2,0,1,0]
	c.winter.supplied = [0,1,2]
	var m = c.markets.mixed
	m.night_stage = true
	m.prepare(c)
	assert(m.road==[a,b] and m.stage_fare(a,b)==8 and not m.stage_fare(b,a))
	c.built = [2,2,2,2,2,2,0,1,2]
	m.prepare(c)
	assert(m.stage_fare(a,b)==6 and not m.stage_fare(b,a))
	c.markets.hospital.best.fill(1)
	var restored = m.get_script().new()
	restored.restore(c,m.pack(),s.day)
	assert(restored.night_stage)

func run():
	if "--exhaustive" in OS.get_cmdline_user_args():
		survey_construction()
		DirAccess.remove_absolute(slot)
		quit()
		return
	for a in 2:
		if not render:
			for b in [1-a,2]: rewards(a,b)
		game = preload("res://station.tscn").instantiate()
		game.service = choice(a)
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		var s = ui.s
		var k: int = ui.chapter.keys.find(3)
		assert(k>=0 and "Express stage" in ui.chapter.trains[k].text)
		await capture("express-choice-%d"%a)
		case_key(KEY_1,true)
		assert(ui.page=="spare_bay" and ui.chapter.crossroads())
		await shot("express-compare-%d"%a)
		case_key(KEY_ESCAPE)
		assert(ui.page=="" and not s.done)
		ui.chapter.bay_button.pressed.emit()
		case_key(KEY_1+k)
		var cab = game.driver
		assert(cab.rehearsal)
		case_key(KEY_2)
		for i in 1200:
			game._process(.04)
			if cab.flags.picked: break
		assert(cab.flags.picked and s.stamps[a]==2)
		case_key(KEY_ESCAPE)
		game._process(30.)
		assert(ui.chapter.bay_button.visible and "Express stage" in ui.chapter.bay_button.text)
		await capture("express-town-%d"%a)
		case_key(KEY_1,true)
		assert(ui.page=="spare_bay")
		await shot("express-routes-%d"%a)
		case_key(KEY_2)
		cab = game.driver
		await stop_at(cab,0)
		assert(reload_game(s).council.plans.express_from<0)
		await stop_at(cab,1)
		assert(cab.flags.express==a and "Express stage" in cab.label.text)
		assert(reload_game(s).council.plans.express_to==2)
		await capture("express-earned-%d"%a)
		case_key(KEY_ESCAPE)
		game._process(30.)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Express stage tests passed")
	quit()
