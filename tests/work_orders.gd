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
	assert(c.found(s,1))
	game.refresh()
	ui.chapter.orders.pressed.emit()
	assert(ui.page=="work_orders")
	await capture("compare-works")
	press("Red Bluff")
	assert(ui.page=="council" and c.goal()==0 and not c.built)
	await capture("work-investment")
	ui.close()
	c.focus = -1
	c.built = [0,2,1]
	game.build_shop(4)
	game.refresh()
	for town in 3:
		await ride(town,false)
		await ride(town,true)
	assert(c.orders.sent==[[1],[2],[0]])
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.council.orders.sent==c.orders.sent)
	var bad = preload("res://work_orders.gd").new()
	bad.restore(c,[[0],[0,0],["2"]])
	assert(bad.sent==[[],[],[]])
	c.built.append_array([0,2,1])
	game.refresh()
	ui.chapter.orders.pressed.emit()
	await capture("trading-links")
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
	ui.close()
	c.built.append_array([0,2])
	s.fair.opened = true
	c.stock = c.price(1)
	assert(c.invest(s,1,solve(1,1)))
	game.refresh()
	ui.chapter.council_button.pressed.emit()
	await capture("partner-tour")
	var t = c.tour
	assert(t.linked==[1,1,1] and t.queues[0][0][0]==3 and t.queues[0][1][0]==4 and t.queues[0][2][0]==5)
	var board = ui.sheet.get_node("TourBoard")
	assert("Cottonwood" in board._get_tooltip(Vector2(125,15)))
	board.edit(0)
	var booked: Array = t.queues.duplicate(true)
	ui.close()
	dispatch(s,0)
	assert(c.orders.settle(s,0,2,1)!="")
	assert(s.save_game(slot,1)==OK)
	assert(copy.try_restore(slot)==1 and copy.council.tour.queues==booked and copy.council.tour.plan==[3])
	assert(copy.council.orders.sent[0]==[1,2])
	var old = preload("res://closing_tour.gd").new()
	old.restore(c,[[],[],[0]])
	assert(old.queues[0][0][0]==0 and old.plan==[0])
	ui.chapter.orders.pressed.emit()
	await capture("orders-book")
	ui.close()
	var receipt := {}
	s.pair_quote(0,1,receipt)
	assert(receipt["Work orders"]==2)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await create_timer(.35).timeout
	print("Work orders tests passed")
	quit()

func ride(town: int,good: bool):
	var s = ui.s
	var c = s.council
	var other := (town+1)%3
	var line: int = c.orders.corridor(c,town,other)
	var gain: Array = c.yield_for(town)
	var before: Array = c.stock.duplicate()
	ui.chapter.orders.pressed.emit()
	assert(ui.page=="work_orders")
	press(c.WORKS[town][0])
	if town==0 and good: await capture("order-choice")
	press("Send to "+c.NAMES[other])
	assert(game.driver)
	var cab = game.driver
	var shown := false
	var dt: float = 1./[12.,30.,60.][town]
	for tick in 4500:
		if not game.driver: break
		if cab.junction:
			game._process(.06)
			continue
		var job = cab.order
		assert(job)
		if good and not job.complete():
			if not shown and job.position_at>job.marks[0]-2.:
				await capture(["steam-test","orchard-pickup","band-signals"][town])
				shown = true
			match town:
				0:
					if cab.lever!=job.required(job.hit) and (job.required(job.hit)==0 or job.marks[job.hit]-job.position_at<1.4): case_key(KEY_RIGHT if not cab.lever else KEY_UP)
				1:
					if job.position_at>=job.marks[0]-.35 and cab.lever!=2: case_key(KEY_SPACE)
				2:
					if job.position_at>=job.marks[job.hit]-.65: case_key(KEY_X)
		if good and job.complete() and cab.speed==0. and cab.target-cab.metres>3.: case_key(KEY_UP)
		if cab.lever!=2 and cab.target-cab.metres-cab.speed*cab.speed/(2.*cab.resistance)<=.19: case_key(KEY_SPACE)
		game._process(dt)
	for tick in 900:
		if not game.moving: break
		game._process(.08)
	assert(not game.moving and not game.driver)
	assert(c.orders.sent[town].size()==int(good))
	assert(c.orders.bonus(c,line)[other]==int(good))
	for i in 3: assert(c.stock[i]==before[i]+gain[i]+(2 if i==other and good else 0))
	if good: assert(not c.orders.settle(s,town,other,0))
