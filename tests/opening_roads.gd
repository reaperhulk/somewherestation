extends "res://tests/express_stage.gd"

const Survey = preload("res://road_survey.gd")

func verify_routes(a: int):
	var choices := Survey.opening(a)
	assert(choices.size()==6)
	for id in choices:
		var s = choice(a)
		s.council.plans.road_pin = id
		var legs: Array = choices[id].duplicate()
		while legs:
			s = reload_game(s)
			assert(s.council.plans.road_pin==id)
			if s.day>2:
				var routes := [3*a+1-a,3*a+2] if not Flags.last_road(s) else [3*(1-a)+2,6+1-a]
				assert(Survey.paths(s,routes)[id]==legs)
			var ticket: int = legs.pop_front()
			var flags := Flags.new()
			flags.calls = Flags.offers(s,[ticket/3,ticket%3])
			flags.second_bay = Flags.double_call(s,flags.calls)
			assert(flags.second_bay==(s.day>2))
			assert(s.book_pair(ticket/3,ticket%3) and s.serve(2) and s.dispatch()>0)
			assert(flags.collect(s))
			if flags.second_bay: assert(flags.collect(s))
		var plans = reload_game(s).council.plans
		assert(plans.road_pin<0 and "Pinned route complete" in str(s.register.entries[0].notes))
		if id>=6: assert(plans.express_from==a and plans.express_to==id%3)
		elif id>=3: assert(plans.double_stage==(1<<(3-a-id%3)))
		else: assert(plans.stage_hub==id and plans.links==7)
	var changed = choice(a)
	changed.council.plans.road_pin = 2
	assert(take_express(changed,a).council.plans.road_pin<0)

func run():
	for a in 2:
		if not render: verify_routes(a)
		game = preload("res://station.tscn").instantiate()
		game.service = choice(a)
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		var s = ui.s
		case_key(KEY_1,true)
		await shot("opening-fork-%d"%a)
		case_key(KEY_M)
		assert(ui.page=="road_survey" and Survey.options(ui).size()==6)
		await shot("opening-roads-%d"%a)
		for i in 6:
			case_key(KEY_1+i)
			assert(ui.page=="spare_bay" and Survey.pinned(ui)==(5+a if i<4 else 3))
			case_key(KEY_M)
			if i==5: await shot("opening-pin-%d"%a)
			if render and i==5:
				for diagram in ui.sheet.find_children("*","Control",true,false):
					if diagram.get_script()!=Survey: continue
					for text in diagram.get_children():
						assert(diagram.get_global_rect().encloses(text.get_global_rect()),text.text)
		case_key(KEY_X)
		assert(Survey.pinned(ui)<0)
		case_key(KEY_M)
		case_key(KEY_6)
		case_key(KEY_ESCAPE)
		assert(reload_game(s).council.plans.road_pin==8)
		var index: int = ui.chapter.keys.find(3)
		assert(index>=0 and "◆" in ui.chapter.trains[index].text)
		case_key(KEY_1+index)
		var cab = game.driver
		assert(cab.rehearsal)
		case_key(KEY_2)
		for i in 1200:
			game._process(.04)
			if cab.flags.picked: break
		assert(cab.flags.picked)
		case_key(KEY_ESCAPE)
		game._process(30.)
		assert(ui.chapter.keys[1]==3*a+2 and "Express stage to Silver Bend" in ui.instruction.text)
		await capture("opening-next-%d"%a)
		case_key(KEY_2)
		cab = game.driver
		assert(cab.flags.second_bay)
		await stop_at(cab,0)
		await stop_at(cab,1)
		assert(reload_game(s).council.plans.road_pin<0 and s.council.plans.express_to==2)
		case_key(KEY_ESCAPE)
		game._process(30.)
		game.free()
		await process_frame
	DirAccess.remove_absolute(slot)
	print("Opening roads tests passed")
	quit()
