extends "res://tests/last_road.gd"

const Map = preload("res://road_survey.gd")

func check_paths(a: int):
	var routes := [3*a+1-a,3*a+2]
	var choices := Map.paths(opening_trip(a),routes)
	assert(choices.size()==4)
	for id in choices:
		var s = opening_trip(a)
		s.council.plans.road_pin = id
		var legs: Array = choices[id].duplicate()
		while legs:
			var available: Array = routes if not Flags.last_road(s) else [3*(1-a)+2,6+(1-a)]
			assert(Map.paths(s,available)[id]==legs)
			var key: int = legs.pop_front()
			var flags = Flags.new()
			flags.calls = Flags.offers(s,[key/3,key%3])
			flags.second_bay = Flags.double_call(s,flags.calls)
			assert(flags.second_bay and s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
			assert(flags.collect(s) and flags.collect(s))
			s = reload_game(s)
			assert(s.council.plans.road_pin==(id if legs else -1))
			if not legs: assert("Pinned route complete" in str(s.register.entries[0].notes))
		var plans = s.council.plans
		if id<3: assert(plans.stage_hub==id and plans.links==7)
		else: assert(plans.double_stage==(1<<(3-a-id%3)))
	var alternate = opening_trip(a)
	joint(alternate,a,1-a)
	var revised := Map.paths(alternate,routes)
	assert(revised.size()==3 and revised[2]==[3*a+2,3*(1-a)+2] and not revised.has(5))

func run():
	if not render:
		for a in 2: check_paths(a)
	var s = opening_trip(0)
	for leg in 3:
		game = preload("res://station.tscn").instantiate()
		game.service = s
		root.add_child(game)
		game.set_process(false)
		ui = game.desk
		ui.chapter.enabled = true
		game.refresh()
		ui.update()
		if leg: assert("Large stage at Silver Bend" in ui.instruction.text and str(3-leg)+" trip" in ui.instruction.text)
		case_key(KEY_1,true)
		assert(ui.page=="spare_bay")
		case_key(KEY_M)
		assert(ui.page=="road_survey" and Map.options(ui).size()==4-leg)
		await shot("road-plans-%d"%leg)
		if render:
			for diagram in ui.sheet.find_children("*","Control",true,false):
				if diagram.get_script()!=Map: continue
				for text in diagram.get_children():
					assert(diagram.get_global_rect().encloses(text.get_global_rect()),text.text)
		case_key(KEY_ESCAPE)
		assert(ui.page=="spare_bay")
		if not leg:
			case_key(KEY_M)
			case_key(KEY_4)
			assert(s.council.plans.road_pin==5)
			case_key(KEY_M)
			case_key(KEY_X)
			assert(Map.pinned(ui)<0)
			case_key(KEY_M)
			case_key(KEY_2)
		assert(ui.page=="spare_bay" and s.council.plans.road_pin==2)
		await shot("road-mark-%d"%leg)
		var index: int = ui.chapter.bay_routes().find(Map.pinned(ui))
		assert(index==[1,0,0][leg])
		if leg:
			case_key(KEY_ESCAPE)
			assert(ui.chapter.keys[1]==Map.pinned(ui) and "◆" in ui.chapter.trains[1].text)
			case_key(KEY_2)
		else: case_key(KEY_1+index)
		var cab = game.driver
		assert(cab and cab.flags.second_bay)
		await stop_at(cab,0)
		assert(reload_game(s).council.plans.road_pin==2)
		await stop_at(cab,1)
		case_key(KEY_ESCAPE)
		game._process(35.)
		assert(not game.moving)
		if leg==1: await capture("road-pinned")
		s = reload_game(s)
		game.free()
		await process_frame
	assert(s.council.plans.stage_hub==2 and s.council.plans.road_pin<0)
	DirAccess.remove_absolute(slot)
	print("Road survey tests passed")
	quit()
