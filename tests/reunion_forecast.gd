extends "res://tests/reunion_train.gd"

func census():
	var faster := 0
	var longer := 0
	var split := 0
	var total := 0
	var verified := 0
	for home in 3:
		for path in 64:
			if "--exhaustive" not in OS.get_cmdline_user_args() and path not in [0,6,13,21,42,63]: continue
			var c = preload("res://valley_council.gd").new()
			c.home = home
			for i in 6:
				c.built.append((home+1+((path>>i)&1))%3)
				if i%2: c.built.append(home)
			c.yard.host = c.built.front()
			c.shift.school.restore(c,7)
			var t = c.tour
			t.prepare(c)
			var r = t.reunions
			for kind in 2:
				t.select_schedule(bool(kind))
				r.paths = r.routes(t,[0,0],{})
				r.compare(c)
				var fast: Array = r.best(0,false)
				var many: Array = r.best(0,true)
				for host in 3:
					var choice: Array = r.best(0,false,host)
					var best: int = r.estimates[choice[1]][host]
					for mask in r.paths:
						var cost: int = r.estimates[mask][host]
						assert(cost>best or (cost==best and r.paths[mask].size()>=choice[0].size()))
					if best<r.estimates[fast[1]][host]: faster += 1
					if best<r.estimates[many[1]][host]:
						if not split: print("More useful seats ",c.built," charter ",kind," host ",host," many ",many," best ",choice)
						split += 1
					if choice[0].size()>fast[0].size(): longer += 1
					if home==0 and path in [0,21,42,63]:
						var sample = c.outings.get_script().new()
						sample.prepare(c,host,r.BASE+choice[1] if choice[1] else -1)
						assert(sample.target==best)
						verified += 1
					total += 1
			if home==0 and path==0:
				# While a first outing is in progress it will determine the sponsor.
				c.outings.host = 2
				r.prefix = 1
				r.compare(c)
				var check = c.outings.get_script().new()
				check.sponsor = 2
				for host in 3:
					var reserved: int = r.best(0,false,host)[1]
					assert(reserved&1)
					check.prepare(c,host,r.BASE+reserved)
					assert(r.estimates[reserved][host]==check.target)
				assert(c.outings.host==2 and c.outings.sponsor==-1)
	print("Host targets ",total,", improved on fastest ",faster,", improved on most guests ",split,", longer tour ",longer,", replays ",verified)
	assert(faster and split and longer)
	if "--exhaustive" in OS.get_cmdline_user_args():
		assert([total,faster,split,longer]==[1152,135,84,126])

func run():
	if not render: census()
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
	assert(c.found(s,0))
	c.built = [2,1,0,1,1,0,1,1,0]
	c.yard.host = 2
	c.shift.school.restore(c,7)
	game.build_shop(4)
	game.refresh()
	var t = c.tour
	var r = t.reunions
	ui.open("council")
	case_key(KEY_R)
	assert(r.priority<0)
	await shot("spring-priorities")
	case_key(KEY_B)
	assert(r.priority==1)
	await shot("spring-priority")
	case_key(KEY_B)
	assert(r.priority<0)
	case_key(KEY_H)
	for i in 9:
		if r.chosen[1]&(1<<i):
			case_key(KEY_1+i)
			break
	case_key(KEY_B)
	assert(r.pins and r.priority==1 and r.pins&r.chosen[1])
	case_key(KEY_ESCAPE)
	assert(not t.plan and not t.reunions.earned)
	case_key(KEY_1)
	var prefix: Array = t.plan.duplicate()
	case_key(KEY_R)
	case_key(KEY_C)
	assert(r.priority==2)
	var expected: int = r.estimates[r.chosen[1]][2]
	case_key(KEY_ENTER)
	assert(t.plan.slice(0,prefix.size())==prefix and t.replay(t.plan)==[9,9])
	ui.close()
	while not c.finished(): dispatch(s,t.plan.front())
	var saved = reload_game(s).council
	saved.outings.begin(saved,2,r.BASE+r.earned if r.earned else -1)
	assert(saved.outings.target==expected and saved.outings.host==2)
	if render:
		while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	DirAccess.remove_absolute(slot)
	print("Reunion forecast tests passed")
	quit()
