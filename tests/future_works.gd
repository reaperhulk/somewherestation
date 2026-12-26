extends "res://tests/home_guide.gd"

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
	s.celebrated = true
	s.fair.opened = true
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	var c = s.council
	var guide = ui.chapter.board.guide
	var planner = ui.chapter.board.planner
	var original: Array = c.pack().duplicate(true)
	var day: int = s.day
	ui.open("council")
	for home in [1,2,0]:
		press(c.NAMES[home])
		case_key(KEY_H)
		var view: Array = game.view_book.snapshot(game)
		await capture("future-home-"+str(home))
		fits()
		case_key(KEY_I)
		var panel = game.site_work
		assert(panel and not ui.shade.visible and panel.index==(home+1)%3)
		case_key(KEY_SPACE)
		await capture(["future-granary","future-stage","future-forge"][home])
		if render: assert(root.get_visible_rect().encloses(panel.get_global_rect()))
		for i in 6:
			assert(panel.sample.level==6-i)
			case_key(KEY_1+i)
			if i==2 and not home: await capture("future-plan")
		assert(panel.sample.level==0)
		case_key(KEY_TAB)
		assert(panel.sample.level==6 and panel.index==(home+2)%3)
		case_key(KEY_B)
		assert(panel.sample.level==3)
		case_key(KEY_ESCAPE)
		assert(not game.site_work and ui.shade.visible and guide.route and not guide.sites)
		assert(game.view_book.snapshot(game)==view and c.pack()==original and s.day==day)
		if home: case_key(KEY_ESCAPE)
	press("I    3D view")
	case_key(KEY_1)
	case_key(KEY_ENTER)
	assert(not guide.route and guide.target==2 and c.home<0 and guide.sites[0]==2)
	press("Confirm permanent home")
	ui.close()
	c.stock = c.price(2)
	assert(c.invest(s,2,solve(2,0)))
	game.fit_works()
	var site = game.landmarks[2]
	planner.begin(ui)
	var saved: Array = planner.draft.duplicate()
	await capture("future-editor")
	fits()
	case_key(KEY_I)
	assert(not site.visible)
	case_key(KEY_1)
	assert(game.site_work.plan.draft==saved)
	case_key(KEY_2)
	case_key(KEY_ENTER)
	assert(site.visible and planner.draft!=saved and c.sites==saved)
	case_key(KEY_Z)
	assert(planner.draft==saved)
	case_key(KEY_I)
	case_key(KEY_SPACE)
	case_key(KEY_ENTER)
	press("Save building order")
	assert(c.sites.count(2)==6)
	assert(s.save_game(slot,1)==OK)
	var resume := Service.new()
	assert(resume.try_restore(slot)==1 and resume.council.sites==c.sites)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Future works tests passed")
	quit()
