extends "res://tests/town_plans.gd"

const Snow = preload("res://snow_train.gd")

func survey():
	var tables := {}
	var spans := []
	var cuts := [0,0,0]
	var helped := [0,0,0]
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			for first in 3:
				for offset in [1,2]:
					var done := []
					var total := 0
					for stage in 3:
						var town: int = (first+offset*stage)%3
						var key := [c.built.count(0),c.built.count(1),stage,town if stage==2 else -1]
						if not tables.has(key):
							var yard = c.winter.get_script().new()
							yard.supplied = done.duplicate()
							yard.prepare(c)
							tables[key] = yard
						var w = tables[key]
						w.supplied = done.duplicate()
						w.snow = first
						var at: Array = w.initial(c,town)
						var cost: int = w.distances[at]
						assert(cost>0)
						if stage:
							var saved: int = 5+stage*2-cost
							assert(saved>=0 and saved<=[4,3,2][first])
							cuts[first] += saved
							if saved: helped[first] += 1
						else:
							assert(cost==4+Snow.premium(c,first))
						total += cost
						while at!=w.goal: at = w.step(at,w.suggest(at))
						done.append(town)
					spans.append(total)
	print(spans.size()," rescue routes ",spans.min()," to ",spans.max()," moves. Saved ",cuts," across ",helped," deliveries")
	assert(spans.size()==1152 and spans.min()==14 and spans.max()==24)
	# Every crew should help on at least four out of five later loads.
	assert(helped.min()*5>=4*768)

func shot(label: String):
	await process_frame
	await process_frame
	await capture(label)
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)

func railway(first: int,side := 0):
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	var c = s.council
	assert(c.found(s,0))
	c.built = [1,1,0,1,1,0,1,2,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	ui.open("winter")
	var w = c.winter
	var prior: Array = w.pack().duplicate(true)
	case_key(KEY_N)
	assert(ui.page=="snow_train")
	await shot("snow-offer")
	case_key(KEY_ESCAPE)
	assert(ui.page=="winter" and prior==w.pack() and w.snow<0)
	case_key(KEY_N)
	var row: Array = Snow.compare(c)[first]
	case_key(KEY_1+first)
	assert(ui.page=="winter" and w.job==first and w.snow==first)
	await shot("snow-yard")
	var route: Array = row[1][side]
	for i in 3:
		var town: int = [first,route[0],route[1]][i]
		if i:
			ui.open("winter")
			if i==1: await shot("snow-earned")
			var forecast = preload("res://trade_forecast.gd").yard_for(c,town)
			w.accept(ui,town)
			assert(w.tracks==forecast.winter.tracks)
		var saved = reload_game(s).council.winter
		assert(saved.snow==first and saved.tracks==w.tracks)
		assert(w.distances[w.tracks]==[row[0],route[2],route[3]][i])
		ui.close()
		var receipt := {}
		s.pair_quote(0,first,receipt)
		assert(receipt.get("Snow rescue",0)==(Snow.premium(c,first) if i else 0))
		receipt.clear()
		s.pair_quote(0,(first+1)%3,receipt)
		assert(not receipt.has("Snow rescue"))
		while w.job>=0:
			var line: int = w.suggest(w.tracks)
			w.plan = [line]
			dispatch(s,line)
		assert(reload_game(s).council.winter.snow==first)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	for bad in [3,"1",(first+1)%3]:
		data.set_value("station","snow_train",bad)
		assert(data.save(slot)==OK)
		var clean := Service.new()
		assert(clean.try_restore(slot)==1 and clean.council.winter.snow<0)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame

func run():
	if not render: survey()
	for town in ([2] if render else [0,1,2]):
		await railway(town)
		if not render: await railway(town,1)
	DirAccess.remove_absolute(slot)
	print("Snow train tests passed")
	quit()
