extends "res://tests/peddler.gd"

func shortage(c,town: int,supplies: Array) -> int:
	var cost: Array = c.price(town)
	var need := 0
	for j in 3: need += maxi(0,cost[j]-supplies[j])
	return need

func compare_trades():
	var immediate := [0,0,0]
	var wins := [0,0,0]
	var order_changes := 0
	var totals := 0
	for home_town in 3:
		for path in 64:
			var c = preload("res://valley_council.gd").new()
			c.home = home_town
			var draft := []
			for i in 6:
				draft.append((home_town+1+((path>>i)&1))%3)
				if i%2: draft.append(home_town)
			for target in draft:
				var p = c.peddler
				p.clear()
				var results := {}
				for row in p.circuit_routes(c):
					var a: int = row[0]
					var key: int = row[1]
					var b := key%3
					var d := 3-a-b
					var s := {"council":c,"done":0,"manifest":[a,b],"district":{"pledge":-1},"album":{"selected":-1},"parcels":{"handcar":-1}}
					c.stock = [2,2,2]
					var direct: Array = c.stock.duplicate()
					direct[a] -= 2
					direct[b] += p.amount(c,a)
					for leg in [[a,b],[b,d]]:
						s.manifest = leg
						p.sponsor = a
						p.pending = 3*leg[0]+leg[1]
						var line: int = c.orders.corridor(c,leg[0],leg[1])
						var gain: Array = c.yield_for(line)
						for j in 3: direct[j] += gain[j]
						p.arrive(s,line,gain,[])
						assert(p.aboard>=0 and p.used==1<<a)
						for j in 3: c.stock[j] += gain[j]
						if leg[0]==a:
							immediate[1+signi(shortage(c,target,c.stock)-shortage(c,target,direct))] += 1
					assert(p.waiting.max()==-1 and p.load_count==p.amount(c,a))
					var need := shortage(c,target,c.stock)
					wins[1+signi(need-shortage(c,target,direct))] += 1
					if results.has(a) and need!=results[a]: order_changes += 1
					results[a] = need
					totals += 1
					p.clear()
				c.built.append(target)
	print("First train smaller shortage / tied / direct ",immediate)
	print("Circuits ",totals," smaller shortage / tied / direct ",wins," order matters ",order_changes)
	assert(wins.min()>0 and order_changes>0)

func ride(p,owner: int,key: int,units: int,photo := ""):
	var c = ui.s.council
	var before: Array = c.stock.duplicate()
	var line: int = c.orders.corridor(c,key/3,key%3)
	var gain: Array = c.yield_for(line)
	if p.waiting[owner]<0: gain[owner] -= 1
	gain[key%3] += units
	var index: int = p.circuit_routes(c).find([owner,key])
	assert(index>=0)
	case_key(KEY_1+index)
	var cab = game.driver
	assert(cab)
	for tick in 300:
		if not cab.junction: break
		game._process(.05)
	assert(p.aboard==key and p.load_count==units and game.transfer_car.trade==key)
	assert(game.transfer_car.manifest[key%3]>=units)
	for j in 3: assert(c.stock[j]==before[j]+gain[j])
	if photo:
		case_key(KEY_W)
		for tick in 260:
			if cab.metres>6.: break
			game._process(.033)
		await capture(photo)
	case_key(KEY_ESCAPE)
	home()

func run():
	if not render: compare_trades()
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
	var p = c.peddler
	c.built = [0,0]
	c.stock = [0,0,0]
	game.build_shop(4)
	game.refresh()
	ui.open("council")
	case_key(KEY_J)
	case_key(KEY_R)
	case_key(KEY_1)
	assert(ui.page=="trade_circuit" and not game.driver)
	c.stock[0] = 1
	ui.open("trade_circuit")
	await capture("circuit-first")
	await ride(p,0,1,1)
	assert(p.waiting==[1,-1,-1] and p.used==1)
	var saved = reload_game(s)
	assert(saved.council.peddler.pack(saved.council)==p.pack(c))
	p.pending = 5
	p.sponsor = 0
	dispatch(s,0)
	assert(p.waiting[0]==1 and p.aboard==-1)
	ui.open("trade_circuit")
	await ride(p,0,5,3,"circuit-return")
	assert(p.waiting.max()==-1 and p.used==1 and not p.circuit_routes(c))
	p.clear()
	c.built = [0,1,2,0,1,2]
	c.stock = [2,2,2]
	game.build_shop(4)
	game.refresh()
	ui.open("peddler")
	await capture("circuit-link")
	case_key(KEY_R)
	await capture("circuit-six")
	await ride(p,0,2,2)
	ui.open("trade_circuit")
	await ride(p,1,3,2)
	ui.open("council")
	await capture("circuit-alert")
	case_key(KEY_J)
	case_key(KEY_R)
	await capture("circuit-waiting")
	assert(reload_game(s).council.peddler.waiting==[2,0,-1])
	p.restore(c,[6,3,true,[2,1,0]])
	assert(p.waiting==[2,-1,-1] and p.collected)
	ui.close()
	c.stock = [50,50,50]
	assert(c.invest(s,c.goal(),solve(c.goal(),1)))
	assert(p.waiting.max()==-1 and not p.used and not p.collected)
	DirAccess.remove_absolute(slot)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Trade circuit tests passed")
	quit()
