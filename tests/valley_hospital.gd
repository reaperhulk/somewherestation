extends "res://tests/founders_week.gd"

func compare():
	var seen := {}
	var grouped := {}
	var lengths := []
	var states := 0
	for home in 3:
		for path in 64:
			var c := preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			var m = c.markets
			m.supplier = home
			m.best.fill(1)
			m.week.best.fill(1)
			for i in 3:
				var count: int = c.built.count(i)
				m.sizes.append(1+int(count>=2)+int(count>=5))
				if count==6: m.direct = i
			var key := [m.sizes,m.direct,c.built[4],c.built[7]]
			if seen.has(key): continue
			var h = m.hospital
			h.prepare(c,m)
			seen[key] = h.targets
			var same := [m.sizes,m.direct]
			if not grouped.has(same): grouped[same] = []
			if h.targets not in grouped[same]: grouped[same].append(h.targets)
			var total := 0
			for i in 6:
				var day := 12+i
				var n: int = h.targets[i]
				assert(n in range(4,m.LIMIT+1))
				total += n
				states += audit(m,day,home,n)
				var at: Array = m.opening
				for j in n:
					var route: Array = m.search(day,home,at)
					assert(route[0]==n-j)
					var line: int = route[1]
					assert((line==h.final_line(day))==(j==n-1))
					var after: Array = m.step(day,home,at,line)
					assert(after and after.size()<=6)
					if line>=3 and j<n-1:
						var crates := []
						for slot in [4,7]:
							var town: int = c.built[slot]
							crates.append(town if town==5-line else (town+1)%3)
						assert(after.slice(-2)==crates)
					at = after
				assert(at[0]==7)
			lengths.append(total)
			h.best = h.targets.duplicate()
			for town in 3: assert(h.fee(town)==6*h.hosts.count(town))
	var changed := 0
	for k in grouped:
		if grouped[k].size()>1: changed += 1
	print("Hospital schedules ",seen.size()," rules across 192 paths, ",lengths.min(),"–",lengths.max()," trains. Exchange changes ",changed," of ",grouped.size()," capacity groups.")
	assert(changed>0)
	print("Reachable manifests ",states)
	print("Hospital routes tests passed")

func run():
	if "--routes" in OS.get_cmdline_user_args():
		compare()
		quit()
		return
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
	var h = m.hospital
	assert(not h.unlocked(m))
	m.week.best = m.week.targets.duplicate()
	var old: Array = m.pack().duplicate(true)
	game.refresh()
	ui.open("founders_week")
	await shot("ward-invite")
	case_key(KEY_V)
	assert(ui.page=="valley_hospital")
	case_key(KEY_6)
	assert(m.job<0)
	await shot("ward-start")
	for day in 6:
		case_key(KEY_1+day)
		assert(m.job==12+day and m.state==m.opening)
		if not day: await shot("ward-board")
		case_key(KEY_P)
		for i in h.targets[day]:
			case_key(KEY_H)
			assert(m.hint in range(6))
			case_key(KEY_1+m.hint)
			if not day and i==2: await shot("ward-load")
		assert(m.solved() and m.plan.back()==h.final_line(m.job))
		if not day:
			await shot("ward-plan")
			assert(reload_game(s).council.markets.pack()==m.pack())
			case_key(KEY_C)
			for tick in 20000:
				if not c.dispatcher.banner and not game.driver and not game.moving: break
				game._process(.06)
			assert(m.job<0)
		else:
			ui.close()
			while m.job>=0:
				m.pending = m.plan.front()
				dispatch(s,m.pending)
				if day==1 and m.gift:
					game.park_market()
					assert(game.market_car.double_band)
					assert(reload_game(s).council.markets.pack()==m.pack())
					ui.open("market_days")
					case_key(KEY_W)
					await capture("ward-backhaul")
					game.reset_view()
		assert(h.best[day]==h.targets[day] and h.fee(1)==2*(day+1))
		ui.open("market_days")
		if day==0: await shot("ward-next")
		case_key(KEY_V)
		assert(ui.page=="valley_hospital")
	await shot("ward-finish")
	var receipt := {}
	s.pair_quote(1,0,receipt)
	assert(receipt["Valley Hospital"]==12 and reload_game(s).council.markets.pack()==m.pack())
	var legacy = m.get_script().new()
	legacy.restore(c,old)
	assert(legacy.pack()==old and not legacy.hospital.hosts)
	case_key(KEY_ESCAPE)
	assert(ui.page=="founders_week")
	ui.open("sunday_book")
	await shot("ward-book")
	case_key(KEY_V)
	assert(ui.page=="valley_hospital")
	DirAccess.remove_absolute(slot)
	game.free()
	print("Hospital tests passed")
	quit()
