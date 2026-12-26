extends "res://tests/midnight_wire.gd"

# Walk every legal loading detour, then work backwards from all
# successful manifests. No pickup can leave a market impossible.
func audit(m,day: int,source: int,par: int) -> int:
	var queue := [[0]]
	var parents := {[0]:[]}
	var distance := {}
	var goals := []
	for loadout in queue:
		for line in 6:
			var next: Array = m.step(day,source,loadout,line)
			if not next: continue
			if not parents.has(next):
				parents[next] = []
				if next[0]==7:
					goals.append(next)
					distance[next] = 0
				else: queue.append(next)
			parents[next].append(loadout)
	for at in goals:
		for earlier in parents[at]:
			if distance.has(earlier): continue
			distance[earlier] = distance[at]+1
			goals.append(earlier)
	assert(distance.size()==parents.size() and distance[[0]]==par)
	return distance.size()

func survey():
	var checked := 0
	var totals := []
	var changed := 0
	var checks := 0
	for home in 3:
		for size in 7:
			var c = preload("res://valley_council.gd").new()
			c.built = [home,home,home]
			for i in 6: c.built.append((home+1+int(i>=size))%3)
			var m = c.markets
			m.prepare(c)
			var network := []
			for source in 3:
				var total := 0
				for day in 6:
					var n: int = m.targets[source][day]
					assert(n>3 and n<=18)
					checked += audit(m,day,source,n)
					m.supplier = source
					m.begin(day)
					for i in n:
						var at: Array = m.forecast(m.plan)
						var next: Array = m.search(day,source,at)
						assert(next[0]==n-i)
						m.plan.append(next[1])
					assert(m.solved() and m.state==[0] and not m.runs)
					total += n
					checks += 1
				network.append(total)
				totals.append(total)
			assert(network==preload("res://market_forecast.gd").TOTALS[home][size])
			if network.min()!=network.max(): changed += 1
	print("Market loads ",checked," states")
	print("Market days ",checks," days, ",totals.min()," to ",totals.max()," trains. Supplier changes ",changed," networks")
	assert(changed>0)

func test_granary(c):
	var ordinary = c.markets
	c.built[6] = 1
	var m = ordinary.get_script().new()
	c.markets = m
	ui.open("market_days")
	assert(m.direct==1 and m.targets[2].reduce(func(x,y):return x+y)==47)
	await capture("granary-terms")
	m.supplier = 2
	m.begin(1)
	m.editing = true
	ui.open("market_days")
	case_key(KEY_1)
	assert(m.forecast(m.plan)==[0,0,0])
	assert(not m.step(0,2,[0,0,0],3))
	assert(m.step(1,2,[0,0,0,1],3)==[1,2])
	assert(m.covers(1,[0,0,0],3))
	assert(not m.covers(1,[0,0,0,1],3))
	assert(m.step(1,2,[0,0,0],3)==[1,2])
	for b in ui.sheet.find_children("*","Button",true,false):
		if b.text.contains("Preserves"):
			assert(not b.disabled and b.text.contains("★"))
			b.grab_focus()
	assert(ui.sheet.get_node("MarketWagon").after==[1,2])
	await capture("granary-supply")
	case_key(KEY_4)
	var restored = m.get_script().new()
	restored.restore(c,m.pack())
	assert(restored.plan==[0,3] and restored.direct==1)
	for i in 8: case_key(KEY_1+i%2)
	assert(m.plan.size()==10)
	await capture("granary-draft")
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	var legacy = m.get_script().new()
	legacy.restore(c,m.pack().slice(0,7)+[[0]])
	assert(legacy.direct==-1 and legacy.plan==[0] and not legacy.step(1,2,[0,0,0],3))
	assert(legacy.targets[2].reduce(func(x,y):return x+y)==53)
	var again = m.get_script().new()
	again.restore(c,legacy.pack())
	assert(again.direct==-1 and legacy.targets==again.targets)
	c.built[6] = 2
	c.markets = ordinary
	ui.close()
	game.refresh()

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
	ui.chapter.enabled = true
	setup_year(s)
	var c = s.council
	var m = c.markets
	c.midnight.visits = [0,1,2,2,1,0,1,2,0]
	assert(c.ditch.buy(s,1))
	c.ditch.best = c.ditch.depths.duplicate()
	for i in 6:
		assert(not m.available(c))
		c.coach.begin(c,i)
		c.coach.record(c.coach.par)
	c.coach.begin(c,-1)
	assert(m.available(c))
	game.build_shop(4)
	game.refresh()
	await test_granary(c)
	assert(ui.chapter.keys.front()==-19)
	case_key(KEY_1)
	assert(ui.page=="market_days")
	await capture("market-warehouse")
	case_key(KEY_3)
	assert(m.supplier==2 and reload_game(s).council.markets.supplier==2)
	assert(m.sizes==[2,3,1])
	assert(m.step(0,2,[0,0,2,0,1],1)==[0,0,1,1,1,1])
	assert(m.step(0,2,[0,1,0,1,2],3)==[1,2,2])
	assert(not m.step(0,2,[1,1,0,1,2],3))
	var fares := {}
	s.pair_quote(0,2,fares)
	assert(not fares.has("Market days"))
	for day in 6:
		case_key(KEY_1+day)
		assert(m.job==day)
		var target: int = m.targets[2][day]
		if not day:
			m.pending = 0
			dispatch(s,1)
			assert(not m.runs and m.state==[0] and m.pending==-1)
			await capture("market-board")
			case_key(KEY_P)
			case_key(KEY_1)
			ui.open("council")
			assert(root.gui_get_focus_owner().text.begins_with("Market days"))
			await capture("year-market")
			assert(c.season_title().contains("School picnic"))
			case_key(KEY_8)
			assert(ui.page=="market_days" and m.plan==[0])
			case_key(KEY_X)
			case_key(KEY_P)
		for i in target:
			case_key(KEY_H)
			assert(root.gui_get_focus_owner().name=="MarketHint")
			var line: int = m.hint
			var next: Array = m.step(day,2,m.state,line)
			var wagon = ui.sheet.get_node("MarketWagon")
			assert(wagon.after==next and wagon.before==m.state)
			if day==1 and i==2: await capture("market-load")
			if day==4 and line>=3 and m.state[0]==0: await capture("market-order")
			if i==0 or i==target-1:
				case_key(KEY_1+line)
				assert(game.driver)
				for tick in 2000:
					if game.driver: game.driver.delegate()
					game._process(.06)
					if not game.moving and not game.driver: break
				assert(not game.moving and not game.driver)
			else:
				ui.close()
				m.pending = line
				dispatch(s,line)
			if i<target-1: assert(m.state==next and m.runs==i+1)
			else: assert(m.job==-1 and m.best[day]==target)
			if i==2 or i==target-1:
				assert(reload_game(s).council.markets.pack()==m.pack())
			ui.open("market_days")
		s.pair_quote(0,2,fares)
		assert(fares["Market days"]==day+1)
		if not day:
			press("Toy train")
			case_key(KEY_3)
			assert(game.at_toys() and game.headgate.toys.selected==0)
			await capture("toy-first")
			ui.open("market_days")
	await capture("market-finale")
	assert(c.season_title().contains("Sunday book"))
	ui.close()
	assert(ui.chapter.keys.front()==-20)
	case_key(KEY_1)
	assert(ui.page=="sunday_book" and root.gui_get_focus_owner().text.begins_with("F    Founders’ Week"))
	press("Back to Council")
	case_key(KEY_8)
	await toys(c)
	ui.open("council")
	await capture("market-council")
	assert(root.gui_get_focus_owner().text.contains("42 / 54"))
	press("Milestones")
	assert(ui.page=="sunday_book")
	await capture("sunday-gold")
	press("Coach cabinet")
	assert(game.at_cabinet())
	ui.open("council")
	press("Milestones")
	press("Toy train")
	assert(game.at_toys())
	ui.open("council")
	press("Market days")
	case_key(KEY_2)
	press("Leave day")
	assert(m.job==-1 and m.supplier==2 and m.best.count(0)==0)
	for bad in [[3,m.best,-1,[0],0,-1],[0,[1,0,0,0,0,0],-1,[0],0,-1],[1,m.best,4,[7],0,-1]]:
		var other = m.get_script().new()
		other.restore(c,bad)
		assert(other.job==-1)
	await book(c)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.35).timeout
	print("Market days tests passed")
	quit()

func tap_toy(pos: Vector3):
	var pixel: Vector2 = game.camera.unproject_position(game.headgate.to_global(pos))
	for down in [true,false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = pixel
		tap.pressed = down
		game._unhandled_input(tap)

func toys(c):
	var m = c.markets
	var gate = game.headgate
	var train = gate.toys
	assert(train.records==m.best and train.selected==5)
	var counts := []
	for close in [true,false,true]:
		train.detail(gate,close)
		var count := 0
		for batch in gate.batches.values():
			var n: int = batch.visible_instance_count
			count += (batch.instance_count if n<0 else n)*batch.mesh.get_faces().size()/3
		counts.append(count)
	print("Garden with train ",gate.batches.size()," batches, triangles ",counts)
	assert(counts[0]==counts[2] and counts[0]>counts[1] and gate.batches.size()==5)
	press("Toy train")
	assert(game.at_toys() and game.at_garden())
	await capture("toy-all")
	for i in 6:
		tap_toy(train.slot(i))
		assert(train.selected==i and game.at_toys())
		await capture("toy-"+str(i))
		tap_toy(train.slot(i))
		assert(ui.page=="market_story")
		if not i: await capture("toy-story")
		case_key(KEY_RIGHT)
		assert(train.selected==(i+1)%6 and ui.page=="market_story")
		case_key(KEY_LEFT)
		assert(train.selected==i)
		case_key(KEY_ESCAPE)
		assert(game.at_toys() and ui.page=="")
		case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(game.at_garden() and not game.at_toys())
	await capture("toy-garden")
	tap_toy(train.slot(2))
	assert(game.at_toys())
	case_key(KEY_3)
	assert(train.selected==2)
	case_key(KEY_ENTER)
	press("Market days")
	assert(ui.page=="market_days")

func book(c):
	const Year = preload("res://railway_year.gd")
	const Book = preload("res://sunday_book.gd")
	assert(Year.progress(c)==Year.LIMIT and Book.complete(reload_game(ui.s).council))
	c.markets.best[3] += 2
	c.coach.gold[2] = false
	c.coach.best[2] += 1
	c.ditch.best[0] += 1
	game.refresh()
	for i in 3:
		ui.open("council")
		assert(Year.priority(c)==-1)
		press("Milestones")
		if not i:
			await capture("sunday-book")
			if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
			case_key(KEY_ESCAPE)
			assert(ui.page=="council")
			press("Milestones")
		press("Replay    /    "+["The brick kiln","Matinee","The county show"][i])
		assert(Year.priority(c)==5+i and Year.progress(c)==Year.LIMIT)
		assert(not Book.complete(c))
		assert(Year.priority(reload_game(ui.s).council)==5+i)
		ui.open("council")
		assert(root.gui_get_focus_owner().text.begins_with(Year.TITLES[5+i]))
		match i:
			0: c.ditch.job = -1
			1: c.coach.begin(c,-1)
			2: c.markets.begin(-1)
