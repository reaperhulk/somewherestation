extends "res://tests/council.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	game.build_shop(4)
	ui.chapter.enabled = true
	s.celebrated = true
	var c = s.council
	assert(c.found(s,2))
	var t = c.troupe
	game.refresh()
	ui.chapter.band.pressed.emit()
	assert(ui.page=="troupe")
	await capture("curtain-company")
	press("Drive Red Bluff")
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 800:
		game._process(.06)
		if not game.moving and not game.driver: break
	assert(t.cast==[0])
	dispatch(s,0)
	dispatch(s,5)
	assert(t.cast==[0])
	dispatch(s,2)
	dispatch(s,1)
	game.refresh()
	await capture("curtain-railway")
	if render: assert(ui.menu.get_global_rect().end.x<=1280 and ui.chapter.band.get_global_rect().end.x<=1280)
	ui.chapter.band.pressed.emit()
	press("Take the stage")
	assert(game.curtain_call)
	case_key(KEY_ENTER)
	assert(not t.shows)
	case_key(KEY_1)
	case_key(KEY_Q)
	case_key(KEY_H)
	await capture("curtain-stage")
	if render: assert(game.curtain_call.get_global_rect().end.y<=720)
	case_key(KEY_ESCAPE)
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.council.troupe.cast==[4,1,2])
	ui.chapter.band.pressed.emit()
	press("Take the stage")
	case_key(KEY_3)
	case_key(KEY_ENTER)
	assert(t.shows==[[4,1,3]] and not t.cast and not t.available(c))
	game.curtain_call._process(1.1)
	await capture("curtain-bow")
	case_key(KEY_ESCAPE)
	assert(s.save_game(slot,1)==OK and copy.try_restore(slot)==1 and copy.council.troupe.shows==t.shows)
	ui.chapter.band.pressed.emit()
	press("Recast")
	case_key(KEY_Q)
	case_key(KEY_E)
	case_key(KEY_ENTER)
	case_key(KEY_ESCAPE)
	assert(t.bonus(1)==2 and t.bonus(0)==0)
	c.charge = 3
	assert(c.yield_for(2)==[4,6,6])
	for act in 3:
		var leads := []
		for l in 6:
			for m in 6:
				for r in 6:
					var a := [l,m,r]
					if not t.valid(a,3): continue
					if not false in t.checks(act,a) and m/2 not in leads: leads.append(m/2)
					for step in 6:
						var move: int = t.hint(act,a)
						if move<0: break
						a = t.change(a,move)
					assert(not false in t.checks(act,a))
		assert(leads.size()==3)
		if act:
			c.built.append_array([0,1,2])
			for i in 3: t.arrive(c,i,[])
			while false in t.checks(act,t.cast): t.cast = t.change(t.cast,t.hint(act,t.cast))
			assert(t.perform(c,act,t.cast))
	assert(not t.available(c))
	var fresh := preload("res://traveling_company.gd").new()
	for bad in [false, [[],[[0,1,2]]], [[0,0],[]], [[],[[0,2,4]]], [[1,2,5],[["bad"]]]]:
		fresh.restore(s,bad)
		assert(not fresh.shows and not fresh.cast)
	fresh.restore(s,[[],t.shows])
	assert(fresh.shows==t.shows and fresh.bonus(0)+fresh.bonus(1)+fresh.bonus(2)==6)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Curtain tests passed")
	quit()
