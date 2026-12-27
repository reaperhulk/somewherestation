extends "res://tests/town_plans.gd"

const Choice = preload("res://works_choice.gd")

func fits():
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	s.celebrated = true
	assert(c.found(s,0))
	game.build_shop(4)
	c.stock = [2,2,3]
	game.refresh()
	assert(not ui.chapter.review.visible and c.goal()==1)
	ui.chapter.board.choose(ui,2)
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 1500:
		if not game.driver and not game.moving: break
		game._process(.06)
	assert(not game.driver and not game.moving and s.register.entries[0].train=="bend")
	assert(c.stock==[2,2,5] and Choice.funded(s)==[2])
	assert(ui.chapter.review.is_visible_in_tree())
	await capture("works-arrival")
	case_key(KEY_B,true)
	assert(ui.page=="works_choice")
	var menu = ui.sheet.get_node("WorksChoice")
	assert(menu.selected==2 and menu.picks[0].disabled)
	case_key(KEY_1)
	assert(menu.selected==2)
	await fits()
	await capture("works-switch")
	case_key(KEY_B)
	var job = ui.chapter.board.job
	assert(ui.page=="works_job" and job.town==2 and c.goal()==1)
	press("Later")
	ui.close()
	assert(c.stock==[2,2,5] and c.goal()==1 and not c.built)
	ui.chapter.review.pressed.emit()
	press("B    Set the playbill")
	for turn in 5:
		if job.solved(): break
		for step in job.hint(): case_key(KEY_1+step)
	assert(job.solved())
	job.accept.pressed.emit()
	assert(c.built==[2] and c.stock==[0,0,0] and game.visiting==2)
	assert(reload_game(s).council.built==[2])
	c.stock = [5,6,8]
	c.pin_bill([1,1,2,1])
	game.refresh()
	assert(Choice.funded(s)==[1,2])
	case_key(KEY_B,true)
	menu = ui.sheet.get_node("WorksChoice")
	assert(menu.selected==1)
	case_key(KEY_B)
	assert(job.supplier==2 and job.trades==1 and job.town==1)
	press("Later")
	ui.close()
	assert(c.bid_pin and c.built==[2])
	case_key(KEY_B,true)
	case_key(KEY_2)
	await fits()
	await capture("works-crossroads")
	case_key(KEY_ESCAPE)
	assert(c.bid_pin and c.goal()==1 and c.stock==[5,6,8])
	case_key(KEY_B,true)
	case_key(KEY_2)
	var next: String = c.Bids.next_work(c,c.price(2),2)
	case_key(KEY_B)
	assert(c.built==[2,2] and not c.bid_pin and c.stock==[2,3,2])
	assert(next==c.name_for(0)+"    •    "+c.quantities(c.missing(0)))
	assert(not ui.chapter.review.visible)
	assert(reload_game(s).council.built==[2,2])
	assert(ui.chapter.mesa.is_visible_in_tree() and "Players’ Rest" in ui.chapter.mesa.text)
	await capture("works-new-stop")
	var muted: bool = game.muted
	case_key(KEY_M,true)
	assert(ui.page=="mesa_line" and muted==game.muted)
	case_key(KEY_ESCAPE)
	assert(not ui.page and not c.peddler.collected)
	ui.chapter.mesa.pressed.emit()
	case_key(KEY_1)
	assert(game.mesa_line.trip==0)
	game._process(game.mesa_line.duration*.52+.9)
	await capture("works-first-car")
	case_key(KEY_ESCAPE)
	assert(c.stock==[2,3,3] and c.peddler.collected)
	press("Esc    Back to the railway")
	assert(ui.page=="" and not ui.chapter.mesa.visible)
	c.built.append(0)
	c.stock = [12,12,12]
	assert(not Choice.funded(s))
	s.fair.opened = true
	for site in [2,1,0,1,2]:
		if c.options().size()==2:
			game.refresh()
			case_key(KEY_B,true)
			await fits()
			case_key(KEY_ESCAPE)
		c.built.append(site)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Works choice tests passed")
	quit()
