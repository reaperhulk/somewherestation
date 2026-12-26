extends "res://tests/home_guide.gd"

func sweep(s):
	var cases := 0
	var fresh := 0
	var jobs := {}
	for home in 3:
		for path in 64:
			var sites := []
			for i in 6:
				sites.append((home+1+((path>>i)&1))%3)
				if i%2: sites.append(home)
			for n in range(4,9):
				var c = s.council.get_script().new()
				c.home = home
				c.built = sites.slice(0,n)
				var town: int = sites[n]
				var base: Array = c.price(town)
				for who in [4,5]:
					var cap := 0
					if who==4 and n>=5: cap = 4 if n==8 and sites[4]==sites[7] else 2
					if who==5 and n==8 and sites[4]!=sites[7]: cap = 2
					assert(not c.Bids.bill(c,town,who,cap+1))
					for count in range(1,cap+1):
						var src: int = sites[4 if who==4 else 7]
						c.stock = base.duplicate()
						c.stock[src] += count
						c.stock[(src+1)%3] -= count
						assert(c.Bids.offer(c,town)==who and c.Bids.bill(c,town,who,count)==c.stock)
						var pact: Array = c.Bids.bill(c,town,3,1)
						if c.Bids.need(c,pact).max() and c.Bids.local_offer(c,town,c.missing(town))<0: fresh += 1
						var key := [town,c.built.count(town)/2]
						if not jobs.has(key): jobs[key] = solve(town,key[1])
						assert(c.invest(s,town,jobs[key],who,count) and c.stock==[0,0,0])
						c.built.pop_back()
						cases += 1
	print("Exchange bills ",cases," newly affordable ",fresh)
	assert(cases==1920 and fresh==cases)

func run():
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	if not render: sweep(s)
	var c = s.council
	assert(c.found(s,1))
	game.build_shop(4)
	ui.chapter.enabled = true
	var b = ui.chapter.board.bids
	for split in [true,false]:
		var sites := [0,2,1,0,2,1,2,0 if split else 2,1]
		c.built = sites.slice(0,7)
		c.prioritize(sites[7])
		c.sites = sites.duplicate()
		game.refresh()
		ui.open("council")
		await capture("barter-choice")
		fits()
		ui.chapter.board.planner.begin(ui)
		await capture("barter-plan" if split else "barter-double")
		fits()
		ui.close()
		c.built.append(sites[7])
		c.prioritize(1)
		var who := 5 if split else 4
		var count := 2 if split else 4
		c.stock = c.Bids.bill(c,1,who,count)
		var before: Array = c.stock.duplicate()
		game.refresh()
		assert(ui.chapter.keys[0]==-10)
		case_key(KEY_1)
		assert(ui.page=="works_bids" and b.source==who and b.units==count)
		await capture("barter-split" if split else "barter-pair")
		fits()
		case_key(KEY_X)
		assert(b.source==-1)
		for i in count: case_key(KEY_6 if split else KEY_5)
		assert(b.source==who and b.units==count)
		b.accept(ui)
		assert(ui.page=="works_job" and ui.chapter.board.job.supplier==who)
		press("Later")
		assert(c.stock==before)
		ui.close()
		c.sites.clear()
	game.free()
	await create_timer(.4).timeout
	print("Barter tests passed")
	quit()
