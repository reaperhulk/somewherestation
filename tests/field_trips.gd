extends "res://tests/mixed_shift.gd"

func survey_classes():
	var changed := 0
	var cases := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.winter.supplied = [2,0,1]
			var market = c.markets
			for i in [0,1,3,4,6,7]: market.requests.append(c.built[i])
			market.books = 63
			market.supplier = path%3
			var m = market.mixed
			m.prepare(c)
			var base := []
			var at: Array = m.initial()
			for i in 8:
				base.append(m.solve(c,at)[1])
				at = m.step(c,at,base.back())
			for town in 3:
				m.pupils = m.roster(market,town)
				if not m.pupils: continue
				m.prepare(c)
				assert(m.lanes[2][0]==town and m.lanes[2][2]+m.lanes[3][0]+town==3)
				assert(m.lanes[3][0]!=town and m.lanes[2][2]!=town)
				if town!=market.supplier: assert(m.lanes[3][0]==market.supplier)
				at = m.initial()
				var target: int = m.solve(c,at)[0]
				if m.trace(c,base)[5]<target: changed += 1
				var seen := []
				for i in 8:
					var k: int = m.solve(c,at)[1]
					var key: int = m.pair(at,k)
					var after: Array = m.step(c,at,k)
					var slot: int = 2*at[k/2]+k/2
					var bonus := false
					if slot<6 and market.requests[slot]==town:
						assert(key/3==town)
						if key%3!=town and key%3 not in seen:
							bonus = true
							seen.append(key%3)
					var fare := 3 if key/3==key%3 else 2 if key/3!=1 and key%3!=1 else 1
					if m.relay(c,at[4],after[4]): fare += 2
					assert(after[5]-at[5]==fare+4*int(bonus))
					at = after
				assert(at[5]==target)
				cases += 1
	print("Class schedules ",cases," regular plan falls short ",changed)
	assert(cases==378 and changed>0)


# Two plans can tie for gold. Look for any sequence of eight pair
# choices that remains optimal under both sets of ticket rules.
func common(c,a,b,x,y,seen) -> bool:
	if x[0]+x[1]==8: return true
	var key=x+y
	if seen.has(key): return false
	seen[key]=true
	for k in 4:
		var xx=a.step(c,x,k)
		if not xx or xx[5]+a.solve(c,xx)[0]!=x[5]+a.solve(c,x)[0]: continue
		var yy=b.step(c,y,k)
		if yy[5]+b.solve(c,yy)[0]!=y[5]+b.solve(c,y)[0]: continue
		if common(c,a,b,xx,yy,seen): return true
	return false

func compare_strategies():
	var changed=0
	var total=0
	var distinct=0
	for home in 3:
		for path in 64:
			var c=preload("res://valley_council.gd").new()
			c.home=home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.winter.supplied=[2,0,1]
			var m=c.markets
			for i in [0,1,3,4,6,7]: m.requests.append(c.built[i])
			m.books=63
			var a=m.mixed
			a.prepare(c)
			for town in 3:
				if not a.roster(m,town): continue
				var prev=null
				var diff=false
				for warehouse in 3:
					m.supplier=warehouse
					var b=a.get_script().new()
					b.pupils=a.roster(m,town)
					b.prepare(c)
					total+=1
					if not common(c,a,b,a.initial(),b.initial(),{}): changed+=1
					if prev and not common(c,prev,b,prev.initial(),b.initial(),{}): diff=true
					prev=b
				if diff: distinct+=1
	print("Disjoint gold strategies ",changed," / ",total," warehouse changes ",distinct)
	assert(changed==817 and total==1134 and distinct==255)

func run():
	if "--strategies" in OS.get_cmdline_user_args():
		compare_strategies()
		quit()
		return
	if not render: survey_classes()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	prepare_year(s,true)
	var c = s.council
	var market = c.markets
	market.prepare(c)
	market.supplier = 2
	market.books = 63
	market.best = market.targets[2].duplicate()
	market.week.prepare(c,market)
	market.week.best = market.week.targets.duplicate()
	market.hospital.prepare(c,market)
	market.hospital.best = market.hospital.targets.duplicate()
	game.build_shop(4)
	game.refresh()
	var m = market.mixed
	ui.open("night_register")

	case_key(KEY_M)
	assert(ui.page=="mixed_shift")
	case_key(KEY_S)
	assert(m.pupils==61)
	assert(reload_game(s).council.markets.mixed.pupils==61)
	await shot("class-start")
	case_key(KEY_S)
	assert(m.pupils==2)
	await shot("class-bend")
	case_key(KEY_S)
	assert(not m.pupils)
	case_key(KEY_S)
	case_key(KEY_1)
	case_key(KEY_S)
	assert(m.pupils==61)
	case_key(KEY_Z)
	assert(not m.plan)
	case_key(KEY_2)
	case_key(KEY_X)
	assert(not m.plan)
	for i in 8:
		case_key(KEY_H)
		var b = root.gui_get_focus_owner()
		assert(b.name=="NextChapter")
		b.pressed.emit()
		assert(m.plan.size()==i+1)
		if i==3: await shot("class-links")
	await shot("class-plan")
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	var before: Array = m.plan.duplicate()
	var route: int = m.line(c,m.pair(m.initial(),m.plan[0]))
	m.pending = m.plan[0]
	dispatch(s,(route+1)%6)
	assert(m.riding==-1)
	assert(m.plan==before and not m.history and not s.register.entries[0].charges.has("Mixed shift"))
	var ticket: int = m.pair(m.initial(),m.plan[0])
	assert(s.book_pair(ticket/3,ticket%3))
	var restored = reload_game(s)
	assert(not m.blocked(restored,ticket) and m.blocked(restored,(ticket+1)%9))
	var fares := 0
	var boarded := 0
	var shared: Mesh
	for i in 8:
		var pos: Array = m.trace(c,m.history)
		var platform: int = m.plan.front()/2
		var expected: bool = m.pupil(platform,pos[platform])
		case_key(KEY_D)
		assert(game.driver)
		for tick in 20:
			if not game.driver.junction: break
			game._process(.06)
		assert((game.class_windows!=null)==expected)
		if expected:
			boarded += 1
			assert(game.party.badges==[1,1,1])
			if not shared: shared = game.class_windows.mesh
			assert(shared==game.class_windows.mesh and shared.get_surface_count()==1)
			assert(shared.surface_get_array_index_len(0)<30000)
			if i==1:
				case_key(KEY_F,true)
				await capture("class-coach")
				case_key(KEY_F,true)
				case_key(KEY_F,true)
				assert(game.coach_shot==2)
				await capture("class-wave")
				if render:
					for quality in [0,2,1]:
						game.quality = quality
						game.configure()
						await capture("windows-class-"+str(quality))
				case_key(KEY_F)
		for tick in 3000:
			if game.driver: game.driver.delegate()
			game._process(.06)
			if game.class_windows and game.loading[0].landed>=game.loading[0].EMPTY_AT: assert(not game.class_windows.visible)
			if not game.driver and not game.moving: break
		assert(not game.class_windows)
		assert(m.history.size()==i+1,str(i," ",s.register.entries[0]))
		assert(ui.chapter.keys[0]==-25)
		fares += s.register.entries[0].charges["Mixed shift"]
		if i==2:
			assert(reload_game(s).council.markets.mixed.pack()==m.pack())
			await capture("class-return")
		case_key(KEY_1)
		assert(ui.page=="mixed_shift")
	assert(boarded==5)
	assert(m.gold==1 and fares==m.solve(c,m.initial())[0])
	await shot("class-gold")
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	var first: Array = m.lanes.duplicate(true)
	case_key(KEY_N)
	assert(m.gold==1 and m.number==2 and not m.history and first!=m.lanes)
	assert(not m.pupils)
	market.books = 1
	case_key(KEY_S)
	case_key(KEY_1)
	market.books = 63
	assert(reload_game(s).council.markets.mixed.pupils==1)
	case_key(KEY_X)
	for i in 8:
		case_key(KEY_H)
		case_key(KEY_1+m.hint)
	case_key(KEY_C)
	assert(c.dispatcher.banner)
	for tick in 24000:
		if not game.driver and not game.moving and not c.dispatcher.banner: break
		game._process(.06)
	assert(m.history.size()==8 and m.gold==2 and m.pupils==1 and ui.page=="mixed_shift")
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	for bad in [3,0,64,-1,"1"]:
		var trial = m.get_script().new()
		trial.restore(c,[1,0,[],[],bad],s.day)
		assert(trial.pack()==[1,0,[],[]])
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Field trip tests passed")
	quit()
