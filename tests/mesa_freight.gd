extends "res://tests/town_plans.gd"

func survey():
	var layouts := {}
	var states := 0
	var targets := [[],[],[],[]]
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var f = c.cable
			var stops := preload("res://mesa_line.gd").itinerary(c.built)
			var key := [stops,stops.map(func(t): return c.built.count(t)>=4)]
			if layouts.has(key): continue
			layouts[key] = true
			for i in 4:
				f.setup(c,i)
				if i==3:
					assert(f.mail_open() and (f.sponsor in stops)==(stops.size()==3))
					for town in 3: assert(c.built.count(f.sponsor)<=c.built.count(town))
					var mail := 1+stops.find(f.sponsor)
					assert(f.sealed(f.stack(f.goal,mail)))
					for j in f.capacity.size(): assert(f.move(f.goal,j,mail)<0)
				states += f.distance.size()
				assert(f.target>0)
				targets[i].append(f.target)
				while f.state!=f.goal:
					var k: int = f.hint()
					assert(k>=0 and f.play(k))
					var after: int = f.state
					f.undo()
					assert(f.play(k) and f.state==after and f.cost+f.distance[f.state]==f.target)
				assert(f.cost==f.target)
				f.complete()
			assert(f.pay[0]+f.pay[1]+f.pay[2]==8)
	print("Mesa freight layouts ",layouts.size()," states ",states," spans ",targets.map(func(t):return [t.min(),t.max()]))

func run():
	if not render: survey()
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
	assert(c.found(s,2))
	c.built = [0,1,2,0,0,2,0,1,2]
	game.build_shop(4)
	game.refresh()
	var m = game.mesa_line
	var f = c.cable
	ui.open("works_ledger")
	case_key(KEY_M)
	await capture("cable-jobs")
	case_key(KEY_N)
	assert(not m.yard)
	for i in [0,1,2,0]:
		var before := []
		for t in 3: before.append(s.pair_quote(t,t))
		var old: int = f.best[i]
		var launch: int = [KEY_F,KEY_G,KEY_T][i]
		case_key(launch)
		assert(m.yard and f.job==i and not ui.visible)
		assert(f.capacity==[2,3,2,2])
		if i==2:
			await capture("cable-start")
			var k: int = f.hint()
			for i_stop in [k/4,k%4]:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.position = game.camera.unproject_position(m.to_global(m.yard.platform(i_stop,0)))
				for down in [true,false]:
					click.pressed = down
					game._unhandled_input(click)
			assert(m.yard.moving==k)
			game._process(.19+.064*(k/4)*m.STEP+.35+.5*m.yard.haul)
			await capture("cable-move")
			game._process(.5*m.yard.haul+.175)
			assert(m.yard.box.position.y>maxf(.309,m.yard.target.y))
			case_key(KEY_SPACE)
			assert(f.history.size()==1)
			case_key(KEY_Z)
			assert(not f.history and f.state==f.start)
			case_key(KEY_H)
			case_key(KEY_1+f.hint()%4)
			game._process(5.)
			case_key(KEY_ESCAPE)
			assert(ui.page=="mesa_line")
			await capture("cable-resume")
			var restored = reload_game(s)
			assert(restored.council.cable.pack()==f.pack() and restored.council.cable.state==f.state)
			case_key(launch)
			case_key(KEY_X)
			assert(f.state==f.start)
		for j in 48:
			if m.yard.finished: break
			case_key(KEY_H)
			if i==1 and j==1: await capture("cable-hint")
			case_key(KEY_1+f.hint()%4)
			game._process(6.)
		assert(m.yard.finished and f.cost==f.target and f.best[i]==f.target)
		for t in 3:
			var receipt := {}
			assert(s.pair_quote(t,t,receipt)==before[t]+(2 if not old and t==f.sponsor else 0))
			assert(receipt.get("High Mesa",0)==f.pay[t])
		if i==2: await capture("cable-gold")
		case_key(KEY_ESCAPE)
		assert(ui.visible and not m.yard and f.job==-1)
		assert(reload_game(s).council.cable.pay==f.pay)
	case_key(KEY_G)
	case_key(KEY_ESCAPE)
	case_key(KEY_X)
	assert(f.job<0 and f.pay==[2,2,2])
	await capture("cable-record")
	var checked = reload_game(s)
	for line in 3:
		dispatch(checked,line)
		assert(checked.register.entries[0].charges["High Mesa"]==2)
	var legacy = f.get_script().new()
	legacy.restore(c,[f.best.slice(0,3),-1,[]])
	assert(legacy.mail_open() and legacy.best==f.best)
	case_key(KEY_N)
	assert(f.job==3 and f.sponsor==1)
	await capture("last-mail")
	case_key(KEY_H)
	case_key(KEY_1+f.hint()%4)
	case_key(KEY_ESCAPE)
	assert(reload_game(s).council.cable.state==f.state)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	await capture("mail-resume")
	case_key(KEY_N)
	while not m.yard.finished:
		case_key(KEY_H)
		case_key(KEY_1+f.hint()%4)
		case_key(KEY_SPACE)
	assert(f.pay==[2,4,2] and reload_game(s).council.cable.pay==f.pay)
	await capture("mail-delivered")
	case_key(KEY_ESCAPE)
	for bad in [[[0,0,0,10],-1,[]],[[0,0,0],3,[]],[[1,0,0],-1,[]],[[0,0,0],2,[15]],[[0,0,0],-1,[1]],[[0,0,0],1,[false]]]:
		var trial = f.get_script().new()
		trial.restore(c,bad)
		assert(trial.job==-1 and trial.pay==[0,0,0])
	case_key(KEY_ESCAPE)
	ui.close()
	c.built = [0,0,2,0,0,2,0,0,2]
	c.cable = f.get_script().new()
	f = c.cable
	game.build_shop(4)
	game.refresh()
	ui.open("works_ledger")
	case_key(KEY_M)
	case_key(KEY_T)
	assert(f.capacity==[3,3,3])
	await capture("cable-short")
	case_key(KEY_ESCAPE)
	var first: int = f.hint()
	assert(f.play(first) and f.play(first%4*4+first/4))
	while f.state!=f.goal: assert(f.play(f.hint()))
	f.complete()
	assert(f.pay[0]==1 and f.best[2]>f.target)
	var saved = reload_game(s).council.cable
	assert(saved.best==f.best and saved.pay==f.pay)
	saved.setup(c,2)
	while saved.state!=saved.goal: assert(saved.play(saved.hint()))
	saved.complete()
	assert(saved.pay[0]==2)
	for i in 2:
		f.setup(c,i)
		while f.state!=f.goal: assert(f.play(f.hint()))
		f.complete()
	case_key(KEY_N)
	assert(f.sponsor==1 and game.mesa_line.yard and f.sealed(f.stack(f.goal,0)))
	await capture("mail-coach")
	case_key(KEY_ESCAPE)
	DirAccess.remove_absolute(slot)
	game.free()
	print("Mesa freight tests passed")
	quit()
