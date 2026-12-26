extends "res://tests/town_plans.gd"

func audit(s):
	var changed := 0
	var cases := 0
	var c = s.council
	for home in 3:
		c.home = home
		for path in 64:
			c.built = []
			for i in 9:
				var town := home if i%3==2 else (home+1+((path>>(i-i/3))&1))%3
				c.prioritize(town)
				c.stock = c.price(town)
				for k in 3: c.stock[k] -= 1
				var normal: int = c.suggestions(s).front()
				for who in 6:
					for n in range(1,7):
						var bill: Array = c.Bids.bill(c,town,who,n)
						if not bill: continue
						var preview: int = c.suggestions(s,c.Bids.need(c,bill)).front()
						c.pin_bill([i,town,who,n])
						assert(c.planned_price(town)==bill and c.missing(town).max()>0)
						assert(c.suggestions(s).front()==preview)
						if c.suggestions(s).front()!=normal: changed += 1
						cases += 1
						c.bid_pin.clear()
				c.built.append(town)
	print("One short of each supply, pinning changed the first suggestion on ",changed," of ",cases," bills")
	assert(changed>0)

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,1))
	c.built = [0,0]
	c.stock = [4,5,3]
	for bad in [[],[2,1,3,2],[2,1,9,1],[1,1,3,1],[2,2,3,1],[2,1,3,false]]:
		c.pin_bill(bad)
		assert(not c.bid_pin)
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	ui.open("council")
	press("Neighbours")
	case_key(KEY_4)
	assert(ui.chapter.board.bids.source==3)
	await shot("pin-guild")
	case_key(KEY_P)
	assert(ui.page=="" and c.bid_pin==[2,1,3,1] and c.missing(1)==[3,0,0])
	assert(c.stock==[4,5,3] and c.price(1)==[5,6,4])
	await capture("pin-depot")
	var copy = reload_game(s).council
	assert(copy.bid_pin==c.bid_pin and copy.missing(1)==[3,0,0])
	ui.open("council")
	press("Review pinned")
	press("P    Unpin")
	assert(not c.bid_pin and c.missing(1)==[1,1,1])
	ui.open("council")
	press("Neighbours")
	case_key(KEY_4)
	case_key(KEY_P)
	for trip in 5:
		if not c.missing(1).max(): break
		dispatch(s,c.suggestions(s).front())
	game.refresh()
	assert(ui.chapter.keys.front()==-10)
	case_key(KEY_1)
	assert(ui.page=="works_bids" and ui.chapter.board.bids.source==3)
	await shot("pin-ready")
	press(ui.chapter.board.job.TITLES[1])
	assert(ui.page=="works_job" and ui.chapter.board.job.supplier==3)
	press("Later")
	assert(c.bid_pin)
	var before: Array = c.stock.duplicate()
	assert(c.invest(s,1,solve(1,0),3,1))
	assert(not c.bid_pin and c.stock==[before[0]-7,before[1]-5,before[2]-3])
	c.prioritize(0)
	c.pin_bill([3,0,0,2])
	assert(c.bid_pin)
	c.prioritize(2)
	assert(not c.bid_pin)
	c.built = [0,0,1,2,0,1,0,2]
	ui.open("council")
	press("Neighbours")
	case_key(KEY_6)
	await shot("pin-exchange")
	case_key(KEY_P)
	assert(c.bid_pin==[8,1,5,1])
	if not render: audit(opening())
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Pinned bill tests passed")
	quit()

func shot(title: String):
	await capture(title)
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)
