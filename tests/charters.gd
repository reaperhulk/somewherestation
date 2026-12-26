extends "res://tests/excursions.gd"

func survey():
	var improved := {}
	var reductions := {}
	var combinations := 0
	var checked := 0
	var timed := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var o = c.outings
			var start := Time.get_ticks_usec()
			for town in 3:
				o.prepare(c,town)
				var n: int = o.target
				for line in o.routes(c).slice(1):
					o.prepare(c,town,line)
					combinations += 1
					var diff: int = n-o.target
					reductions[diff] = reductions.get(diff,0)+1
					if diff>0: improved[c.built] = true
					var seen := {}
					assert(exhaustive(c,o,o.at,seen)==o.target)
					checked += seen.size()
					var legs := 0
					while o.at!=o.END:
						var next: int = o.suggest(c)
						assert(next>=0 and legs<18)
						o.at = o.step(o.at,o.riders(c,o.at,next))
						legs += 1
					assert(legs==o.target)
			timed += Time.get_ticks_usec()-start
	print("Charter forecasts ",combinations," improved railways ",improved.size()," reductions ",reductions," reference positions ",checked," usec ",timed)
	assert(combinations==972 and improved.size()==165 and reductions=={0:489,1:426,2:57})

func run():
	if not render: survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	game.build_shop(4)
	game.refresh()
	var c = s.council
	var o = c.outings
	ui.open("council")
	press("Red Bluff")
	press("Nine works")
	case_key(KEY_L)
	case_key(KEY_C)
	assert(ui.page=="coach_forecast" and not c.built and o.host<0)
	await capture("charter-plan")
	press("Red Bluff first")
	assert(ui.chapter.board.planner.preview_host==0 and o.sponsor==-1)
	await capture("charter-host")
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_plan" and ui.chapter.board.planner.draft.count(1)==6)
	ui.close()
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,1,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.refresh()
	o.begin(c,0,4)
	assert(o.host<0)
	o.begin(c,0)
	while o.host>=0: dispatch(s,o.suggest(c))
	var legacy = o.get_script().new()
	legacy.restore(c,o.pack().slice(0,4))
	assert(legacy.pack().size()==4 and legacy.gold[0] and not legacy.tickets.earned)
	assert(reload_game(s).council.outings.gold[0])
	ui.open("excursions")
	press("C    Assign")
	assert(ui.page=="spring_coaches")
	await capture("charter-choose")
	var buttons = ui.sheet.find_children("*","Button",true,false)
	assert(buttons.size()==13 and o.coach_options(c).back()==o.Pass.ID)
	buttons[4].pressed.emit()
	assert(o.host==1 and o.charter==3 and o.works==6)
	var pictured := false
	var invalid = o.pack().duplicate(true)
	invalid[4][3] = 4
	var repaired = o.get_script().new()
	repaired.restore(c,invalid)
	assert(repaired.charter==-1 and repaired.gold[0])
	while o.host>=0:
		var loaded = reload_game(s).council.outings
		assert(loaded.pack()==o.pack() and loaded.at==o.at)
		var line: int = o.suggest(c)
		var seats: Array = o.riders(c,o.at,line)
		var next: Dictionary = o.forecast(c,[line])
		assert(o.forecast(c,[line],1).pos==o.at)
		if seats.size()==3 and not pictured:
			pictured = true
			ui.open("excursions")
			case_key(KEY_H)
			await capture("charter-three")
			press("See passengers")
			assert(game.party.badges.size()==3)
			ui.hide()
			await capture("charter-ribbons")
			ui.show()
			game.reset_view()
			ui.open("excursions")
			case_key(KEY_1+line)
			assert(game.driver and game.party.badges.size()==3)
			var cab = game.driver
			for i in 500:
				if not cab.junction: break
				game._process(.03)
			var near: float = game.camera.near
			var pos: float = cab.metres
			case_key(KEY_P)
			assert(cab.spring_view and cab.spring_seats.size()==3)
			var view = cab.spring_view
			assert(view.get_child_count()==4 and not cab.buttons.visible)
			for batch in view.get_children(): assert(batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			if cab.dairy: assert(not cab.dairy.visible)
			if render:
				view.hide()
				await capture("excursion-empty")
				view.show()
			await capture("excursion-party")
			if render:
				var tier: int = game.quality
				for mode in [0,2]:
					game.quality = mode
					game.configure()
					await capture("excursion-eco" if mode==0 else "excursion-ultra")
				game.quality = tier
				game.configure()
			for i in 22: game._process(.04)
			assert(cab.metres==pos and view.phase>0.)
			case_key(KEY_2)
			assert(view.chosen==1)
			await capture("excursion-seat")
			case_key(KEY_RIGHT)
			assert(view.chosen==2)
			case_key(KEY_ESCAPE)
			assert(not cab.spring_view and game.camera.near==near and cab.buttons.visible)
			if cab.dairy: assert(cab.dairy.visible)
			case_key(KEY_P)
			assert(cab.spring_view)
			case_key(KEY_P)
			assert(not cab.spring_view and cab.metres==pos)
			for tick in 1800:
				game._process(.06)
				if not game.driver and not game.moving: break
			assert(not game.driver and not game.moving)
		else:
			ui.close()
			dispatch(s,line)
		assert(o.at==next.pos and o.boarded.size()==seats.size())
		assert(reload_game(s).register.entries[0].notes==s.register.entries[0].notes)
	assert(pictured and o.records[1]==3 and o.gold[1])
	var copy = reload_game(s).council.outings
	assert(copy.records==o.records and copy.gold==[true,true,false])
	o.begin(c,2,5)
	while o.host>=0: dispatch(s,o.suggest(c))
	assert(reload_game(s).council.outings.records==[-1,3,5])
	ui.open("excursions")
	await capture("charter-tickets")
	DirAccess.remove_absolute(slot)
	if render: await process_frame
	game.free()
	await create_timer(.35).timeout
	print("Charter tests passed")
	quit()
