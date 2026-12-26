extends "res://tests/home_guide.gd"

func survey():
	var forecasts := preload("res://express_forecast.gd").new()
	var model := preload("res://valley_council.gd").new()
	var varied := 0
	var tradeoffs := 0
	var checked := 0
	for base in 3:
		for path in 64:
			var v = model.get_script().new()
			v.home = base
			for n in 6:
				v.built.append((base+1+((path>>n)&1))%3)
				if n%2: v.built.append(base)
			forecasts.trial = v
			forecasts.towns = [v.built[0],base,v.built[1]]
			forecasts.compare(model)
			var totals := []
			var split := false
			for index in 3:
				var item: Dictionary = forecasts.results[index]
				var pair: Array = v.winter.PAIRS[index]
				v.winter.supplied = [pair[1],pair[0],3-pair[0]-pair[1]]
				assert(v.mail.forecast(v,v.built[1])==item.letters)
				assert(item.seats==[v.coach.seats(v,pair[0],pair[1]),v.coach.seats(v,pair[1],pair[0])])
				if path in [0,1,3,7,15,31,63]:
					for mode in 3:
						var estimates := forecasts.schedule(pair,mode)
						# The live winter order here is the reverse of the
						# comparison columns. Verify both lenders by town.
						assert(v.winter.supplied.front()==pair[1])
						v.coach.fleet = 3-mode if mode else 0
						for i in 6:
							v.coach.begin(v,i)
							assert(v.coach.par==estimates[i] and estimates[i]<=item.coach[i])
						v.coach.fleet = 0
				for prior in forecasts.results:
					if prior.letters<item.letters and prior.trains>item.trains: split = true
				totals.append(item.letters+item.trains)
				checked += 1
			if totals.min()!=totals.max(): varied += 1
			if split: tradeoffs += 1
	print("Express forecasts ",checked," varied ",varied," tradeoffs ",tradeoffs)
	assert(checked==576 and varied>0 and tradeoffs>0)

func run():
	if not render: survey()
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
	var p = ui.chapter.board.planner
	var f = p.express
	ui.open("council")
	press("Red Bluff")
	press("Nine works")
	case_key(KEY_L)
	case_key(KEY_1)
	await capture("express-plan")
	fits()
	var draft: Array = p.draft.duplicate()
	case_key(KEY_E)
	assert(ui.page=="express_forecast" and f.draft and f.results.size()==3)
	assert(f.results[0].letters==25 and f.results[0].trains==54)
	assert(f.results[2].letters==24 and f.results[2].trains==55)
	await capture("express-draft")
	fits()
	var before: Array = f.towns.duplicate()
	for key in [KEY_S,KEY_W,KEY_N]: case_key(key)
	for i in 3: assert(f.towns[i]==(before[i]+1)%3)
	case_key(KEY_2)
	assert(f.selected==1)
	await capture("express-breakdown")
	fits()
	case_key(KEY_R)
	assert(f.loans and f.selected==1)
	await capture("coach-loans")
	fits()
	case_key(KEY_1)
	assert(f.loans and f.selected==0)
	case_key(KEY_ESCAPE)
	assert(not f.loans and f.selected==0)
	fits()
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_plan" and p.draft==draft and c.home<0 and not c.winter.supplied)
	press("Keep for practice")
	press("Confirm permanent home")
	c.built = draft
	c.sites = []
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	c.outings.begin(c,1)
	while c.outings.host>=0: dispatch(s,c.outings.suggest(c))
	game.refresh()
	ui.open("winter")
	press("E    Compare")
	case_key(KEY_S)
	assert(f.towns[0]==1 and f.fixed[0] and not f.draft)
	case_key(KEY_1)
	press("Start freight    /    Cottonwood")
	var w = c.winter
	assert(w.job==1)
	ui.close()
	while w.job>=0:
		w.plan.append(w.suggest(w.tracks))
		dispatch(s,w.plan.front())
	ui.open("winter")
	case_key(KEY_E)
	case_key(KEY_2)
	assert(f.selected<0 and not f.results[1])
	await capture("express-first")
	fits()
	case_key(KEY_3)
	await capture("express-second")
	fits()
	press("R    Compare relief")
	case_key(KEY_2)
	assert(f.loans and f.selected==2 and w.supplied==[1] and w.job<0)
	await capture("coach-loans-winter")
	case_key(KEY_R)
	fits()
	press("Next freight")
	assert(w.job==2 and ui.page=="winter")
	ui.close()
	while w.job>=0:
		w.plan.append(w.suggest(w.tracks))
		dispatch(s,w.plan.front())
	assert(w.supplied==[1,2] and w.width(5)==2)
	ui.open("winter")
	case_key(KEY_E)
	assert(ui.page=="winter")
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Express forecast tests passed")
	quit()
