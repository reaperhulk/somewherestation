extends "res://tests/founders_week.gd"

func measure() -> Array:
	var gate = game.headgate
	var counts := []
	for near in [true,false,true]:
		gate.toys.detail(gate,near)
		var total := 0
		for batch in gate.batches.values():
			var count: int = batch.visible_instance_count
			total += (batch.instance_count if count<0 else count)*batch.mesh.get_faces().size()/3
		counts.append(total)
	assert(counts[0]==counts[2] and gate.batches.size()==5)
	print("Garden triangles ",counts)
	return counts

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	prepare_year(s,false)
	var c = s.council
	var m = c.markets
	game.build_shop(4)
	m.prepare(c)
	m.supplier = 2
	m.best = m.targets[2].duplicate()
	m.week.prepare(c,m)
	m.week.best = m.week.targets.duplicate()
	var h = m.hospital
	h.prepare(c,m)
	game.refresh()
	var base := measure()
	assert(game.headgate.toys.house.selected<0)
	for i in 6:
		h.best[i] = h.targets[i]
		h.last = i
		game.refresh()
		assert(game.headgate.toys.house.selected==i)
		if i in [0,2,5]:
			ui.open("valley_hospital")
			if i==5: await shot("house-visit")
			case_key(KEY_T)
			assert(game.at_toys())
			await capture("house-stage"+str(i))
			case_key(KEY_ESCAPE)
			assert(ui.page=="valley_hospital")
			ui.close()
	var full := measure()
	assert(full[1]-base[1]<1500)
	var house = game.headgate.toys.house
	if render:
		house.visit(ui)
		var previous: int = game.quality
		for tier in [0,1,2]:
			game.quality = tier
			game.configure()
			await capture("house-tier"+str(tier))
			print("Hospital preset ",tier," camera ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," shadows ",root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		game.quality = previous
		game.configure()
	house.visit(ui)
	for i in 6:
		tap_toy(house.lot(i))
		assert(house.selected==i and house.here(game))
		await capture("house-room"+str(i))
		tap_toy(house.lot(i))
		assert(ui.page=="market_story")
		if i==3: await shot("house-letter")
		case_key(KEY_RIGHT)
		assert(house.selected==(i+1)%6 and ui.page=="market_story")
		case_key(KEY_ESCAPE)
		case_key(KEY_ESCAPE)
		assert(game.focus.is_equal_approx(game.headgate.position+house.MID))
	case_key(KEY_4)
	assert(house.selected==3)
	case_key(KEY_ENTER)
	assert(ui.page=="market_story")
	ui.close()
	game.headgate.toys.village.visit(ui)
	await capture("house-street")
	game.free()
	print("Hospital house tests passed")
	quit()
