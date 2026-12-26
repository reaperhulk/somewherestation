extends "res://tests/town_plans.gd"

func fits():
	assert(ui.sheet.get_parent().size.y<=720 and ui.sheet.get_parent().size.x<=1280)

func survey(s):
	var checked := 0
	var largest := [0,0]
	var jobs := {}
	for home in 3:
		for path in 64:
			var sites := []
			for i in 6:
				sites.append((home+1+((path>>i)&1))%3)
				if i%2: sites.append(home)
			for size in range(2,9):
				for choice in 2:
					var c = s.council.get_script().new()
					c.home = home
					c.built = sites.slice(0,size)
					var f = c.shift
					f.ticket = choice
					var lines: Array = f.run(c,c.built,choice)
					var expected := [0,0,0]
					if sites[0]==sites[1]:
						assert(lines[0]==sites[0] and lines[1]>=3 and c.MASK[lines[1]]&(1<<lines[0]))
						var skipped: int = c.MASK.find(7^c.MASK[lines[1]])
						expected[skipped] = 1+c.built.count(sites[0])
						largest[0] = maxi(largest[0],expected[skipped])
					else:
						assert(lines==[sites[choice],sites[1-choice]])
						expected[home] = 2
						expected[lines[0]] = c.built.count(lines[0])
						largest[1] = maxi(largest[1],expected[lines[0]]+2)
					c.arrive(s,c.LINES[lines[0]],[])
					c.arrive(s,c.LINES[home],[])
					assert(f.step==1 and f.next(c)==lines[1])
					var gain: Array = c.yield_for(lines[1])
					f.clear()
					var plain: Array = c.yield_for(lines[1])
					f.restore(c,[size,choice,1])
					var before: Array = c.stock.duplicate()
					c.arrive(s,c.LINES[lines[1]],[])
					assert(f.step==2 and f.next(c)==-1)
					for i in 3: assert(gain[i]==plain[i]+expected[i] and c.stock[i]==before[i]+gain[i])
					for line in lines: c.arrive(s,c.LINES[line],[])
					assert(f.step==2)
					var town: int = sites[size]
					c.stock = c.price(town)
					var key := [town,c.built.count(town)/2]
					if not jobs.has(key): jobs[key] = solve(town,key[1])
					assert(c.invest(s,town,jobs[key]) and f.ticket==-1 and f.step==0)
					f.restore(c,[size,choice,1])
					assert(f.ticket==-1)
					checked += 1
	print("Founders’ shifts ",checked," largest loads ",largest)
	assert(checked==2688 and largest==[7,7])

func finish_trip(line: int):
	var s = ui.s
	var c = s.council
	var before: Array = c.stock.duplicate()
	var gain: Array = c.yield_for(line)
	case_key(KEY_D)
	assert(game.driver)
	case_key(KEY_ESCAPE)
	for tick in 1800:
		game._process(.06)
		if not game.driver and not game.moving: break
	assert(not game.driver and not game.moving and s.register.entries[0].train==c.LINES[line])
	for i in 3: assert(c.stock[i]==before[i]+gain[i])
	var saved = reload_game(s).council
	assert(saved.shift.step==c.shift.step and saved.shift.ticket==c.shift.ticket and saved.stock==c.stock)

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
	if not render: survey(s)
	var c = s.council
	assert(c.found(s,1))
	game.build_shop(4)
	var f = c.shift
	for second in [0,2]:
		var title := "guild" if second==0 else "coop"
		c.built = [0]
		c.stock = [0,0,0]
		f.clear()
		game.refresh()
		ui.open("council")
		if not second: await capture("shift-council")
		press("F    Compare shifts")
		assert(ui.page=="founders_shift")
		if not second: await capture("shift-compare")
		fits()
		case_key(KEY_1+c.options().find(second))
		assert(c.goal()==second and c.built==[0])
		c.stock = c.price(second)
		var surplus := [1,4,1] if second else [0,5,1]
		for i in 3: c.stock[i] += surplus[i]
		assert(c.invest(s,second,solve(second,0)))
		game.refresh()
		ui.open("council")
		case_key(KEY_F)
		await capture("shift-"+title)
		fits()
		for bad in [null,[1,0,0],[2,2,1],[2,1,3],[2,"0",1],[2,1,-1]]:
			f.restore(c,bad)
			assert(f.ticket==-1)
		case_key(KEY_2)
		assert(f.ticket==1 and f.step==0 and reload_game(s).council.shift.ticket==1)
		case_key(KEY_F)
		case_key(KEY_X)
		assert(f.ticket==-1)
		case_key(KEY_F)
		case_key(KEY_1)
		var lines: Array = f.run(c,c.built,0)
		assert(c.suggestions(s).front()==lines[0])
		case_key(KEY_F)
		assert(f.after(c).begins_with("Still needed"))
		finish_trip(lines[0])
		assert(f.step==1 and f.next(c)==lines[1])
		ui.open("council")
		case_key(KEY_F)
		case_key(KEY_2)
		case_key(KEY_X)
		assert(f.ticket==0 and f.step==1)
		await capture("shift-"+title+"-loaded")
		fits()
		assert(f.after(c).ends_with("Packing shed supplies ready"))
		finish_trip(lines[1])
		assert(c.stock==c.price(c.goal()) and f.after(c)=="")
		assert(f.step==2)
		ui.open("council")
		case_key(KEY_F)
		case_key(KEY_1)
		assert(f.step==2)
		case_key(KEY_ESCAPE)
		ui.close()
	DirAccess.remove_absolute(slot)
	game.free()
	print("Founders shift tests passed")
	quit()
