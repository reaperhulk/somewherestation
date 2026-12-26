extends "res://tests/night_stage.gd"

# Check both objectives against every possible remaining schedule,
# including from a state where the player already chose three trains.
func check_plans(c,m,at: Array):
	var queue := [[at,0]]
	var most := -1
	var fare := -1
	var richest := -1
	for item in queue:
		for k in 4:
			var next: Array = m.step(c,item[0],k)
			if not next: continue
			var count: int = item[1]+int(m.escort(c,item[0],k,next[4]))
			if next[0]+next[1]<8:
				queue.append([next,count])
				continue
			richest = maxi(richest,next[5])
			if count>most or (count==most and next[5]>fare):
				most = count
				fare = next[5]
	var result: Array = m.solve(c,at)
	assert(result[0]==richest-at[5] and result[3]==most and result[4]==fare-at[5])

func compare_visits():
	var changed := 0
	var worse := 0
	var total := 0
	var same := 0
	for home in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.winter.supplied = [0,1,2]
			var h = c.markets.hospital
			h.hosts = [c.built[4],c.built[7]]
			var m = c.markets.mixed
			m.visiting = true
			m.prepare(c)
			var base: int = m.solve(c,m.initial())[0]
			var plan := []
			for i in 8: plan.append(m.solve(c,m.trace(c,plan))[1])
			for owner in 2:
				total += 1
				var sponsor: int = c.shift.shop.goods(c,owner)
				h.hosts[1] = sponsor
				m.prepare(c)
				var at: Array = m.initial()
				var goal: int = m.solve(c,at)[0]
				if path==0:
					check_plans(c,m,at)
					check_plans(c,m,m.trace(c,[1,2,0]))
				if sponsor==c.built[7]:
					assert(base==goal)
					same += 1
				if goal!=base: changed += 1
				if m.trace(c,plan)[5]<goal: worse += 1
				for j in 8:
					var k: int = m.solve(c,at)[1]
					var row := k/2
					var next: Array = m.step(c,at,k)
					var line: int = next[4]
					var fare := 3 if line<3 else 2 if line==3 else 1
					if m.relay(c,at[4],line): fare += 2
					if at[row]%2:
						assert(m.pair(at,k)/3==h.hosts[row])
						if at[4]>=0 and line!=at[4] and c.MASK[at[4]]&(1<<h.hosts[row]): fare += 5
					assert(next[5]==at[5]+fare)
					at = next
				assert(at[5]==goal)
	print("Visiting hours ",total," comparisons, same sponsor ",same,", target changes ",changed,", previous plan misses gold ",worse)
	assert(worse>0 and changed>0)

func run():
	if not render: compare_visits()
	open_shift(true)
	var s = ui.s
	var c = s.council
	var m = c.markets.mixed
	case_key(KEY_G)
	var original: Array = m.lanes.duplicate(true)
	case_key(KEY_V)
	assert(m.visiting and reload_game(s).council.markets.mixed.visiting)
	assert(c.markets.hospital.hosts==[1,0] and m.lanes[1][3]==0)
	var saved = reload_game(s).council
	saved.markets.mixed.prepare(saved)
	assert(saved.markets.mixed.lanes==m.lanes)
	await shot("visits-start")
	case_key(KEY_V)
	assert(not m.visiting and m.lanes==original)
	case_key(KEY_V)
	case_key(KEY_S)
	assert(m.pupils and not m.visiting)
	press("V    Visiting hours")
	assert(not m.pupils and m.visiting)
	case_key(KEY_T)
	case_key(KEY_G)
	await shot("visits-sidings")
	var goal: Array = m.solve(c,m.initial())
	for i in 8:
		case_key(KEY_F)
		assert(m.hint>=0)
		root.gui_get_focus_owner().pressed.emit()
		if i==2: await shot("visits-families")
	var planned: Array = m.plan.duplicate()
	assert(m.trace(c,planned)[5]==goal[4])
	var met := 0
	var at: Array = m.initial()
	for k in planned:
		var after: Array = m.step(c,at,k)
		if m.escort(c,at,k,after[4]): met += 1
		at = after
	assert(met==goal[3])
	print("Family plan ",met," fare ",goal[4]," compared with ",goal[0])
	case_key(KEY_X)
	var count := 0
	for i in 8:
		case_key(KEY_H)
		var choice = root.gui_get_focus_owner()
		assert(choice.name=="NextChapter")
		if "Family" in choice.text:
			if not count: await shot("visits-change")
			count += 1
		choice.pressed.emit()
		case_key(KEY_V)
		assert(m.visiting and m.plan.size()==i+1)
	assert(count>0)
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	var fare := 0
	case_key(KEY_C)
	var paid := 0
	for tick in 24000:
		if not game.driver and not game.moving and not c.dispatcher.banner: break
		game._process(.06)
		if m.history.size()>paid:
			paid += 1
			fare += int(s.register.entries[0].charges["Mixed shift"])
	assert(paid==8 and m.gold==1 and m.visits(c)==count and m.solve(c,m.initial())[0]==fare)
	assert(reload_game(s).council.markets.mixed.pack()==m.pack())
	await shot("visits-report")
	case_key(KEY_N)
	assert(m.visiting and m.number==2)
	case_key(KEY_V)
	assert(not m.visiting and m.pack().size()==7)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Visiting hours tests passed")
	quit()
