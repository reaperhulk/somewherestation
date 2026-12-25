extends "res://tests/platform_letters.gd"

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	game.build_shop(4)
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	assert(c.found(s,0))
	ui.acknowledge()
	c.built = [1,1,0]
	assert(c.letters.shared(c,0) and not c.letters.shared(c,1))
	assert(not c.letters.shared(c,3) and not c.letters.shared(c,6))
	c.letters.restore(s,[[2,2],[2],[2]])
	assert(c.letters.choices==[[],[],[]])
	assert(c.letters.links(c,2)==["Red Bluff","Cottonwood"])
	assert(c.letters.links(c,1)==[])
	c.built = [1,2,0]
	for i in 20:
		for town in 3:
			if s.fair.can_build(town,s.funds): ui.build_venue(town)
		if s.fair.ready():
			s.fair.opened = true
			break
		dispatch(s,c.suggestions(s).front())
	assert(s.fair.opened)
	game.refresh()
	c.built = [1,1,0]
	ui.open("council")
	await capture("shared-council")
	if render: assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
	ui.close()
	c.built = [1,2,0]
	ui.chapter.platform_button.pressed.emit()
	await capture("shared-letters")
	ui.close()
	await run_line(0,2,false,"whistle")
	await run_line(0,2,false,"coast")
	for stage in 3:
		if stage: c.built.append_array([1,2,0])
		for route in 3:
			var index: int = route*3+stage
			assert(c.letters.shared(c,index) and c.letters.request(c,route)==index)
			if stage: assert(c.letters.intro(index)==c.letters.JOINT_FOLLOW[route*2+stage-1])
			await run_line(route,2,true)
			assert(c.letters.bonus(route)==([0,stage+1,stage+1] if route==2 else [stage+1,0,stage+1]))
		assert(s.save_game(slot,1)==OK)
		var loaded := Service.new()
		assert(loaded.try_restore(slot)==1 and loaded.council.letters.choices==c.letters.choices)
	ui.open("past_letters")
	await capture("shared-archive")
	ui.close()
	game.free()
	await create_timer(.35).timeout
	print("Shared coach tests passed")
	quit()
