extends "res://tests/night_stage.gd"

func run():
	open_shift(true)
	var s = ui.s
	var c = s.council
	var m = c.markets.mixed
	assert(not m.lanterns)
	var base = game.headgate.toys.cutoff.duplicate()
	var batches = game.headgate.batches.size()
	case_key(KEY_V)
	case_key(KEY_T)
	await shot("lamps-goal")
	for i in 8:
		case_key(KEY_F)
		root.gui_get_focus_owner().pressed.emit()
	assert(not m.lanterns and not reload_game(s).council.markets.mixed.lanterns)
	case_key(KEY_C)
	for tick in 24000:
		if not game.driver and not game.moving and not c.dispatcher.banner: break
		game._process(.06)
		if m.history.size()<8: assert(not m.lanterns)
	assert(m.history.size()==8 and m.visits(c)==4 and m.lanterns==31 and not m.gold)
	assert(game.headgate.toys.house.lanterns==31)
	assert(game.headgate.toys.cutoff==base and game.headgate.batches.size()==batches)
	assert(reload_game(s).council.markets.mixed.lanterns==31)
	await shot("lamps-report")
	case_key(KEY_L)
	var house = game.headgate.toys.house
	assert(house.here(game))
	await capture("lamps-house")
	if render:
		for tier in 3:
			game.quality = tier
			game.configure()
			await capture("lamps-tier%d"%tier)
			print("Lantern preset ",tier," camera ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," shadows ",root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	case_key(KEY_ESCAPE)
	assert(ui.page=="mixed_shift")
	case_key(KEY_N)
	case_key(KEY_V)
	assert(not m.visiting and m.number==2 and reload_game(s).council.markets.mixed.lanterns==31)
	for bad in [-1,16,29,32,"31",false,[]]:
		var trial = m.get_script().new()
		trial.number = 2
		trial.restore_lanterns(c,bad)
		assert(not trial.lanterns)
	# Different evenings can fill every window without earning the bell.
	var trial = m.get_script().new()
	trial.visiting = true
	trial.prepare(c)
	var pending := [[]]
	for actions in pending:
		if actions.size()<8:
			for k in 4:
				if trial.trace(c,actions+[k]): pending.append(actions+[k])
			continue
		trial.history = actions
		if trial.visits(c)==4: continue
		trial.award(c)
		if trial.lanterns==15: break
	assert(trial.lanterns==15)
	m.lanterns = 9
	game.refresh()
	assert(game.headgate.toys.house.lanterns==9)
	game.headgate.toys.house.visit(ui)
	await capture("lamps-partial")
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Hospital lights tests passed")
	quit()
