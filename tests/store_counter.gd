extends "res://tests/founders_shift.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,1))
	game.build_shop(4)
	for item in 3:
		c.home = 0 if item==0 else 1
		c.built = [1,2] if not item else [0,0]
		c.shift = preload("res://founders_shift.gd").new()
		var f = c.shift
		f.ticket = int(item==1)
		dispatch(s,f.next(c))
		f.shop.diverted = true
		var line: int = f.next(c)
		dispatch(s,line)
		assert(f.shop.owner>=0)
		dispatch(s,line)
		if item==0:
			for n in 2: dispatch(s,line)
		var saved = reload_game(s)
		var row = saved.register.entries.front()
		assert(row.charges.get("Company store")==3)
		var full: Dictionary = row.duplicate(true)
		full.charges = {"Passengers":8,"Freight":8,"Company store":3}
		for n in 13: full.charges["Route "+str(n)] = 2
		assert(saved.register.valid(full,saved.day))
		full.charges["Unknown"] = 1
		assert(not saved.register.valid(full,saved.day))
		row.charges["Company store"] = 4
		assert(not saved.register.valid(row,saved.day))
		game.quality = item
		game.refresh()
		ui.open("founders_shift")
		press("S    Visit store")
		assert(ui.page=="company_store")
		var shop = ui.sheet.get_node("StoreCounter")
		assert(shop.item==item and shop.back=="founders_shift")
		shop.clerk._process(.91)
		await capture("counter-%d"%item)
		fits()
		case_key(KEY_2)
		assert(shop.index==1 and shop.clerk.greeting<0)
		await capture("counter-stock-%d"%item)
		case_key(KEY_3)
		assert(shop.paid.size()>=1)
		shop._process(0.)
		assert(not shop.is_processing())
		assert(shop.index==2 and str(s.day-1) in shop.note.text)
		if item==0: await capture("counter-days")
		case_key(KEY_ESCAPE)
		assert(ui.page=="founders_shift")
		c.built = [1,2,0,1,1,0,1,1,0] if not item else [0,0,1,0,0,1,0,0,1]
		f.clear()
		ui.open("works_ledger")
		if item==1: await capture("counter-book")
		fits()
		case_key(KEY_S)
		assert(ui.page=="company_store")
		case_key(KEY_ESCAPE)
		assert(ui.page=="works_ledger")
		ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Store counter tests passed")
	quit()
