extends "res://tests/opening_roads.gd"

func alternate(a: int,ranch := false):
	var s := Service.new()
	var flags := Flags.new()
	var passenger := 1 if ranch else 0
	flags.calls = Flags.offers(s,[passenger,2]).slice(int(a==2))
	assert(s.book_pair(passenger,2) and s.serve(2) and s.dispatch()>0 and flags.collect(s))
	assert(Flags.sponsor(s)==a)
	return reload_game(s)

func verify_music(a: int,ranch := false):
	var tickets := ([6,7] if a==1 else [1,7]) if ranch else ([7,6] if not a else [3,6])
	for key in tickets:
		var missed = alternate(a,ranch)
		var calls: Array = Flags.offers(missed,[key/3,key%3])
		assert(calls.size()==1 and missed.book_pair(key/3,key%3) and missed.serve(2) and missed.dispatch()>0)
		missed.relief = 1<<calls[0].side
		missed = reload_game(missed)
		assert(Flags.unfinished(missed)==calls)
		var rescue := Flags.new()
		rescue.calls = calls
		assert(rescue.collect(missed) and not missed.relief)
	var choices := Survey.opening(a,true,ranch)
	assert(choices.size()==6)
	for id in choices:
		var s = alternate(a,ranch)
		s.council.plans.road_pin = id
		var legs: Array = choices[id].duplicate()
		while legs:
			s = reload_game(s)
			assert(s.council.plans.road_pin==id)
			if s.day>2:
				var routes := []
				for i in 3:
					if i!=a: routes.append(3*i+3-i-a if Flags.last_road(s) else 3*a+i)
				assert(Survey.paths(s,routes)[id]==legs)
			var ticket: int = legs.pop_front()
			var flags := Flags.new()
			flags.calls = Flags.offers(s,[ticket/3,ticket%3])
			flags.second_bay = Flags.double_call(s,flags.calls)
			assert(flags.second_bay==(s.day>2))
			assert(s.book_pair(ticket/3,ticket%3) and s.serve(2) and s.dispatch()>0)
			assert(flags.collect(s))
			if flags.second_bay: assert(flags.collect(s))
		s = reload_game(s)
		var plans = s.council.plans
		for home in 3:
			assert(preload("res://early_services.gd").has_flyer(s,home)==(home==1 or (ranch and plans.links&1)))
		assert(plans.road_pin<0 and "Pinned route complete" in str(s.register.entries[0].notes))
		if id>=6: assert(plans.express_from==a and plans.express_to==id%3)
		elif id>=3: assert(plans.double_stage==(1<<(3-a-id%3)))
		else: assert(plans.stage_hub==id and plans.links==7)

func run():
	if not render:
		for a in [0,2]: verify_music(a)
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	ui.cover.show_cover()
	await capture("music-start")
	if render: assert(root.get_visible_rect().encloses(ui.cover.column.get_global_rect()))
	ui.cover.music_button.pressed.emit()
	var cab = game.driver
	assert(cab and cab.guided and cab.band_first)
	for tick in 1500:
		game._process(.04)
		if cab.lesson_hold: break
	assert(cab.lesson_hold and "Mr. Bell" in cab.pass_button.text)
	await capture("music-choice")
	case_key(KEY_V)
	await capture("music-lookout")
	case_key(KEY_SPACE)
	for tick in 1400:
		game._process(.04)
		if cab.flags.transfer>=0: break
	assert(cab.flags.transfer==6)
	case_key(KEY_UP)
	for tick in 1800:
		game._process(.04)
		if cab.lesson_hold: break
	case_key(KEY_SPACE)
	for tick in 1800:
		game._process(.04)
		if not game.moving: break
	print("After band ",s.stamps," sponsor ",Flags.sponsor(s)," keys ",ui.chapter.keys)
	assert(not game.moving and ui.chapter.crossroads() and Flags.sponsor(s)==2)
	await capture("music-arrive")
	case_key(KEY_1,true)
	await shot("music-fork")
	case_key(KEY_M)
	await shot("music-roads")
	case_key(KEY_6)
	case_key(KEY_ESCAPE)
	assert(Survey.pinned(ui)==6)
	case_key(KEY_1+ui.chapter.keys.find(6))
	cab = game.driver
	assert(cab.rehearsal)
	case_key(KEY_2)
	for i in 1200:
		game._process(.04)
		if cab.flags.picked: break
	assert(cab.flags.picked)
	case_key(KEY_ESCAPE)
	game._process(30.)
	assert(Survey.pinned(ui)==7)
	case_key(KEY_2)
	cab = game.driver
	assert(cab.flags.second_bay)
	await stop_at(cab,0)
	await stop_at(cab,1)
	var plans = reload_game(s).council.plans
	assert(plans.express_from==2 and plans.express_to==1)
	DirAccess.remove_absolute(slot)
	if render:
		for frame in 12: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Music opening tests passed")
	quit()
