extends "res://tests/works_choice.gd"

const Spring = preload("res://spring_sites.gd")

func survey():
	var checks := 0
	for home in 3:
		var c = preload("res://valley_council.gd").new()
		c.home = home
		var plans := []
		for mask in 64:
			var plan := []
			for i in 6:
				plan.append((home+1+((mask>>i)&1))%3)
				if i%2: plan.append(home)
			plans.append(plan)
		for order in plans:
			for index in Spring.Slots:
				c.built = order.slice(0,index)
				for town in c.options():
					var prefix: Array = c.built+[town]
					var best := {}
					for other in plans:
						if other.slice(0,index+1)!=prefix: continue
						var kind := Spring.Special.kind({"built":other})
						var changes := 0
						for i in 9: changes += int(other[i]!=order[i])
						best[kind] = mini(changes,best.get(kind,10))
					for city in 4:
						var result := Spring.closest(c,town,city,order)
						assert(best.has(city)==(not result.is_empty()))
						if not result: continue
						assert(result.slice(0,index+1)==prefix and result in plans)
						assert(Spring.Special.kind({"built":result})==city)
						var cost := 0
						for i in 9: cost += int(result[i]!=order[i])
						assert(cost==best[city])
						checks += 1
	print(checks," shortest spring plans")

func run():
	if not render: survey()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	s.celebrated = true
	s.fair.opened = true
	assert(c.found(s,0))
	game.build_shop(4)
	c.built = [1,1,0,2]
	var order := [1,1,0,2,2,0,1,1,0]
	c.sites = order.duplicate()
	c.focus = 2
	ui.open("council")
	case_key(KEY_B)
	await fits()
	await capture("spring-builders")
	for button in [KEY_A,KEY_D]:
		case_key(button)
		assert(ui.page=="spring_sites" and ui.sheet.get_node("SpringSites").next_town==(1 if button==KEY_A else 2))
		case_key(KEY_ESCAPE)
		assert(ui.page=="builders_train" and c.sites==order and c.goal()==2)
	ui.close()
	c.stock = [14,14,14]
	game.refresh()
	case_key(KEY_B,true)
	case_key(KEY_1)
	await fits()
	await capture("spring-crossroads")
	case_key(KEY_P)
	assert(ui.page=="spring_sites")
	await fits()
	await capture("spring-options")
	case_key(KEY_2)
	assert(ui.page=="spring_sites")
	case_key(KEY_ESCAPE)
	assert(ui.sheet.get_node("WorksChoice").selected==1 and c.sites==order)
	case_key(KEY_P)
	case_key(KEY_3)
	var planner = ui.chapter.board.planner
	assert(ui.page=="works_plan" and planner.draft==[1,1,0,2,1,0,2,2,0])
	await fits()
	await capture("spring-order")
	case_key(KEY_Z)
	assert(planner.draft==order)
	case_key(KEY_ESCAPE)
	assert(c.sites==order and c.goal()==2)
	ui.close()
	case_key(KEY_B,true)
	case_key(KEY_1)
	press("P    Plan spring")
	press("3    Valley fair")
	press("Save building order")
	assert(c.goal()==1 and c.built==[1,1,0,2] and c.stock==[14,14,14])
	assert(reload_game(s).council.sites==[1,1,0,2,1,0,2,2,0])
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Spring sites tests passed")
	quit()
