extends "res://tests/early_services.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = start()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.stamps[0] = 3
	s.day = 11
	s.bluff_street.dates = [0,2,0,0,0]
	game.build_shop(2)
	game.refresh()
	var branch = game.bluff
	assert(branch.receipt_slots.size()==2)
	var p = s.council.plans
	p.partner = 1
	p.host = 0
	p.visit(ui)
	ui.hide()
	await capture("door-clock")
	ui.show()
	s.bluff_street.dates = [1,2,3,4,5]
	game.refresh()
	assert(branch.receipt_slots.size()==10)
	var batch = branch.yard_trim
	var gold: int = branch.receipt_slots[4]
	var blue: int = branch.receipt_slots[5]
	var dim: Color = batch.get_instance_color(gold)
	s.parcels.ledger = [[1,6,7,1],[1,8,0,0]]
	game.refresh()
	assert(batch==branch.yard_trim)
	if render:
		assert(batch.get_instance_color(blue)==dim and batch.get_instance_color(gold)!=dim)
	s.parcels.ledger[1] = [1,8,9,2]
	game.refresh()
	if render: assert(batch.get_instance_color(blue)!=dim and batch.get_instance_color(blue)!=batch.get_instance_color(gold))
	game.bluff_view(1)
	assert(batch.visible_instance_count==branch.front_count)
	ui.hide()
	await capture("door-front")
	ui.show()
	for i in [1,3,0,2,4]:
		s.bluff_street.read(ui,i)
		press("Delivery door    2/2" if i==1 else "Delivery door    0/2")
		assert(ui.page=="" and branch.shops.visible and batch.visible_instance_count==-1)
		ui.hide()
		await capture("door-%d"%i)
		if i==1:
			if render:
				var full = await stats()
				batch.visible_instance_count = branch.front_count
				var blank = await stats()
				batch.visible_instance_count = -1
				print("Door detail ",full," plain ",blank)
				assert(full[0]==blank[0] and full[2]==blank[2] and full[3]==blank[3])
			game.evening = 1.
			game.lighting()
			await capture("door-dusk")
			game.evening = 0.
			game.lighting()
		ui.show()
	game.whole_line()
	assert(not branch.open and branch.printer.visible)
	assert(batch.visible_instance_count==branch.front_count)
	s.bluff_street.read(ui,0)
	press("Collect trail maps")
	assert(ui.page=="planner" and ui.planner.selected==s.bluff_street.TRAINS[0])
	s.parcels.ledger = [[1,6,7,1],[0,8,9,1],[2,10,0,0]]
	s.bluff_street.read(ui,2)
	press("Return parcels    /    Send tin cups")
	assert(ui.page=="parcels")
	var forecast := false
	for label in ui.sheet.find_children("*","Label",true,false):
		if label.text.begins_with("Send this gift to Cottonwood to"): forecast = true
	assert(forecast)
	await capture("door-supper")
	s.parcels.ledger.pop_back()
	s.bluff_street.read(ui,1)
	press("Collect seed oats    /    Silver Bend")
	assert(ui.page=="planner" and ui.planner.selected==s.bluff_street.TRAINS[1])
	print("Rear parts ",batch.instance_count-branch.front_count)
	game.free()
	await create_timer(.35).timeout
	print("Delivery door tests passed")
	quit()

func stats():
	for j in 3: await RenderingServer.frame_post_draw
	var counts := []
	for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			counts.append(root.get_render_info(kind,metric))
	return counts
