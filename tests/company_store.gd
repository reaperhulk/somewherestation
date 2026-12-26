extends "res://tests/founders_shift.gd"

var jobs := {}

# Keep the opening two works, reservation, and dispatch policy fixed.
# After that first shift, follow depot suggestions to the ninth opening.
func timetable(s,home: int,sites: Array,ticket: int,divert: bool) -> int:
	var c = s.council.get_script().new()
	c.home = home
	c.built = sites.slice(0,2)
	c.shift.ticket = ticket
	c.arrive(s,c.LINES[c.shift.next(c)],[])
	c.shift.shop.diverted = divert
	c.arrive(s,c.LINES[c.shift.next(c)],[])
	var trips := 2
	for town in sites.slice(2):
		c.prioritize(town)
		while c.missing(town).max():
			c.arrive(s,c.LINES[c.suggestions(s).front()],[])
			trips += 1
			assert(trips<90)
		var key := [town,c.built.count(town)/2]
		if not jobs.has(key): jobs[key] = solve(town,key[1])
		assert(c.invest(s,town,jobs[key]))
	if divert:
		var cargo := [0,0,0]
		c.shift.shop.apply(c,c.shift.shop.line(c,ticket),cargo)
		assert(not cargo.max())
	return trips

func audit(s):
	var saved := []
	var sides := 0
	var total := 0
	var changed := 0
	var balance := [0,0,0]
	for home in 3:
		for path in 64:
			var sites := []
			for i in 6:
				sites.append((home+1+((path>>i)&1))%3)
				if i%2: sites.append(home)
			var routes := []
			for choice in 2:
				var trips := timetable(s,home,sites,choice,true)
				saved.append(timetable(s,home,sites,choice,false)-trips)
				routes.append(trips)
			if routes[0]!=routes[1]: sides += 1
			for n in range(2,9):
				for ticket in 2:
					var c = s.council.get_script().new()
					c.home = home
					c.built = sites.slice(0,n)
					var f = c.shift
					var shop = f.shop
					f.ticket = ticket
					c.arrive(s,c.LINES[f.next(c)],[])
					var normal: int = f.next(c)
					var route: int = shop.line(c,ticket)
					var kind: int = shop.goods(c,ticket)
					var base: Array = c.yield_for(route)
					var load: Array = f.payload(c)
					var missed: Array = c.missing(sites[n])
					var regular: Array = c.yield_for(normal)
					shop.diverted = true
					assert(normal!=route and f.next(c)==route)
					load[kind] -= 1
					assert(f.payload(c)==load and load.min()>=0)
					var gain: Array = c.yield_for(route)
					var delta := 0
					var different := false
					for k in 3:
						assert(gain[k]==base[k]+load[k])
						var diff := mini(missed[k],gain[k])-mini(missed[k],regular[k])
						delta += diff
						if diff: different = true
					if different: changed += 1
					balance[1+signi(delta)] += 1
					c.arrive(s,c.LINES[normal],[])
					assert(shop.owner<0 and f.step==1)
					var before: Array = c.stock.duplicate()
					gain = c.yield_for(route)
					c.arrive(s,c.LINES[route],[])
					assert(shop.owner==ticket and f.step==2 and f.payload(c)==load)
					for k in 3: assert(c.stock[k]==before[k]+gain[k])
					f.clear()
					assert(not shop.diverted and not shop.eligible(c,1-ticket))
					for line in 6:
						var bonus := [0,0,0]
						shop.apply(c,line,bonus)
						assert(bonus[kind]==int(line==route) and bonus.count(0)>=2)
					total += 1
	print("Company store trips saved ",saved.min()," to ",saved.max()," changed ",384-saved.count(0)," of 384. Different store routes ",sides," of 192")
	assert(sides>0 and saved.max()>0)
	print("Company stores ",total," changed useful cargo ",changed," fewer/equal/more ",balance)
	assert(total==2688 and changed>0 and balance.min()>0)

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
	if not render: audit(s)
	var c = s.council
	assert(c.found(s,1))
	game.build_shop(4)
	for second in [0,2]:
		c.built = [0,second]
		c.shift = preload("res://founders_shift.gd").new()
		var f = c.shift
		var shop = f.shop
		for bad in [null,[0,2,true],[1,1,false],[0,8,true],[1,2,0]]:
			shop.restore(c,bad)
			assert(shop.owner==-1 and not shop.diverted)
		c.stock = [0,0,0]
		game.refresh()
		ui.open("council")
		case_key(KEY_F)
		await capture("store-options-%d"%second)
		fits()
		case_key(KEY_1)
		case_key(KEY_F)
		finish_trip(0)
		ui.open("council")
		case_key(KEY_F)
		await capture("store-offer-%d"%second)
		fits()
		press("R    Open store")
		var route := 1 if not second else 5
		assert(f.next(c)==route and shop.owner<0)
		assert(reload_game(s).council.shift.next(c)==route)
		case_key(KEY_R)
		assert(f.next(c)!=route and not shop.diverted)
		case_key(KEY_R)
		await capture("store-route-%d"%second)
		fits()
		finish_trip(route)
		assert(shop.owner==0 and shop.opened==2)
		var saved = reload_game(s)
		assert(saved.council.shift.shop.owner==0)
		for a in 3:
			for b in 3:
				var receipt := {}
				saved.pair_quote(a,b,receipt)
				assert(receipt.get("Company store",0)==(3 if ((1<<a)|(1<<b))==c.MASK[route] else 0))
		c.stock = c.price(1)
		assert(c.invest(s,1,solve(1,0)))
		assert(reload_game(s).council.shift.shop.owner==0)
		f.ticket = 1
		dispatch(s,2 if second else 0)
		shop.toggle(ui)
		assert(not shop.diverted)
		f.clear()
		f.ticket = 0
		dispatch(s,0)
		game.refresh()
		ui.open("council")
		case_key(KEY_F)
		case_key(KEY_R)
		assert(shop.diverted and not shop.cost(c) and f.payload(c)==f.load_for(c,c.built,0))
		await capture("store-return-%d"%second)
		fits()
		ui.close()
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Company store tests passed")
	quit()
