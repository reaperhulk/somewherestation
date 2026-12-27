extends "res://tests/engine_route.gd"

# Price all legal moves from scratch, without the planner's tariff table,
# heuristic bound or ordinary-route shortcuts.
static func departures(c,save: bool) -> int:
	var w = c.winter
	var home: int = w.engine_home(c.built)
	var queue := [[w.tracks,not w.engine_used,w.credit and not save,w.clock_ready(c),not w.workshop_used]]
	var seen := {}
	for cost in 20:
		var later := []
		for item in queue:
			if seen.has(item): continue
			seen[item] = true
			var pos: Array = item[0]
			if pos==w.goal: return cost
			for line in 6:
				var next: Array = w.step(pos,line)
				if line==c.plans.partner: queue.append([next,item[1],item[2],item[3],item[4]])
				else:
					later.append([next,item[1],item[2],item[3],item[4]])
					if line<3 and item[2]: queue.append([next,item[1],false,item[3],item[4]])
			if item[4] and c.plans.loan_from>=0 and c.plans.partner>=0:
				var source: int = c.plans.loan_from
				var partner: int = c.plans.partner
				var third := 3-source-partner
				for n in ([1,2] if c.built.count(source)>=3 else [1]):
					var next := pos.duplicate()
					for i in n:
						var src: int = w.goal.rfind(source)-i
						var dst: int = w.goal.find(partner)+n-1-i
						var end: int = w.goal.rfind(third)-i
						next[dst] = pos[src]
						next[end] = pos[dst]
						next[src] = pos[end]
					queue.append([next,item[1],item[2],item[3],false])
			if item[4] and w.sister_line>=3:
				var pair: Array = w.PAIRS[w.sister_line-3]
				var next := pos.duplicate()
				var slots := [0,-1]
				var six: bool = c.built.count(pair[0])>=3 and c.built.count(pair[1])>=3
				for slot in slots:
					var a: int = w.goal.rfind(pair[0]) if slot<0 else w.goal.find(pair[0])+slot
					var b: int = w.goal.rfind(pair[1]) if slot==0 else w.goal.find(pair[1])+maxi(slot,0)
					next[a] = pos[b]
					next[b] = pos[a]
				queue.append([next,item[1],item[2],item[3],false])
				if six:
					var full := next.duplicate()
					for side in 2: full[w.goal.find(pair[side])+1] = pos[w.goal.find(pair[1-side])+1]
					queue.append([full,item[1],item[2],item[3],false])
			if item[4] and w.relay:
				for width in range(1,4):
					var next := []
					for town in 3:
						var src: int = w.relay[w.relay.find(town)-1]
						next.append_array(pos.slice(3*src,3*src+width))
						next.append_array(pos.slice(3*town+width,3*town+3))
					queue.append([next,item[1],item[2],item[3],false])
			if item[4] and w.reunion:
				var next: Array = pos.duplicate()
				var src: int = w.reunion[0]
				var rear: int = w.goal.rfind(src)
				var order := [[rear-2,rear-1,rear],[rear,rear-1,rear-2],[rear-1,rear,rear-2]]
				for i in 3:
					var a: int = w.goal.find(c.home)+i
					var b: int = order[src][i]
					next[a] = pos[b]
					next[b] = pos[a]
				queue.append([next,item[1],item[2],item[3],false])
			if item[4] and w.teamsters>=0:
				var next := pos.duplicate()
				var hub: int = w.sizes.find(4)
				for i in 2:
					var a: int = w.goal.find(w.teamsters)+i
					var b: int = w.goal.find(hub)+i+1
					next[a] = pos[b]
					next[b] = pos[a]
				queue.append([next,item[1],item[2],item[3],false])
			if item[4] and c.plans.driver_badges:
				for line in 6:
					if not c.plans.driver_badges & (1<<line): continue
					var town: int = c.plans.stage_source(line)
					if town<0: continue
					var a: int = w.goal.rfind(town)
					var b: int = w.goal.find(line)
					var next := pos.duplicate()
					if line<3:
						next[a-1] = pos[b]
						next[a] = pos[b+1]
						next[b] = pos[a-1]
						next[b+1] = pos[a]
					else:
						var other := [0,1,2]
						other.erase(town)
						for i in 2:
							var x: int = a if i else w.goal.find(town)
							var y: int = w.goal.rfind(other[i])
							next[x] = pos[y]
							next[y] = pos[x]
					queue.append([next,item[1],item[2],item[3],false])
			if item[4] and w.store_slots:
				var next := pos.duplicate()
				var prev: int = w.store_slots.back()
				for slot in w.store_slots:
					var a: int = w.goal.rfind(prev%3) if prev>=3 else w.goal.find(prev)
					var b: int = w.goal.rfind(slot%3) if slot>=3 else w.goal.find(slot)
					next[b] = pos[a]
					prev = slot
				queue.append([next,item[1],item[2],item[3],false])
			if item[4] and w.pact_partner>=0:
				var next := pos.duplicate()
				var a: int = w.goal.rfind(w.job)
				var b: int = w.goal.rfind(w.pact_partner)
				next[a] = pos[b]
				next[b] = pos[a]
				queue.append([next,item[1],item[2],item[3],false])
			for town in 3:
				if item[4]:
					var next: Array = w.workshop_move(c.built[0],town,pos)
					if next: queue.append([next,item[1],item[2],item[3],false])
				var loan: bool = (town==home or w.reach&(1<<town)) and item[1] and not (w.reach and town==c.plans.host and item[3])
				var clock: bool = not loan and town==c.plans.host and item[3]
				if not (loan or clock or (item[2] and c.built.count(town)>=3)): continue
				for slot in range(1,w.sizes[town]):
					var next: Array = w.front(pos,town,slot)
					if next: queue.append([next,item[1] and not loan,item[2] and (loan or clock),item[3] and not clock,item[4]])
		queue = later
	return -1

func compare_crews():
	var checked := 0
	var faster := 0
	var both := 0
	var exhaustive := "--exhaustive" in OS.get_cmdline_user_args()
	for sites in [[1,1,0,1,1,0,2,1,0],[2,1,0,1,1,0,2,2,0],[0,0,2,1,1,2,1,0,2]]:
		var c := preload("res://valley_council.gd").new()
		c.home = sites[2]
		c.built = sites
		c.tour.cursor = [9,9]
		var w = c.winter
		for stage in 3:
			for partner in ([-1,0,1,2] if exhaustive else [0]):
				c.plans.partner = partner
				c.plans.host = (partner+1)%3 if partner>=0 else -1
				for save in [false,true]:
					w.supplied = [0,1,2].slice(0,stage)
					assert(w.begin(c,stage))
					w.credit = true
					var g := Guide.new()
					g.find(c,true,save)
					assert(g.trains==departures(c,save))
					var base := Guide.new()
					base.find(c,false,save)
					if g.trains<base.trains: faster += 1
					var work := false
					var pull := false
					var paid := 0
					for move in g.route:
						if move>=Guide.WORK:
							assert(not work and w.call_workshop(c,move-Guide.WORK))
							work = true
						elif move>=Guide.PULL:
							var i: int = move-Guide.PULL
							var town: int = w.goal[i]
							assert(w.pull(c,town,i-w.offsets[town]))
							pull = true
						elif move>=Guide.SHUNT:
							w.plan = [move-Guide.SHUNT]
							assert(w.shunt(c))
						else:
							w.plan = [move]
							w.arrive(c,move,[])
							paid += 1
						if save and w.job>=0: assert(w.credit)
					if work and pull: both += 1
					assert(w.job<0 and paid==g.trains)
					checked += 1
	print("Combined routes ",checked," fewer trains than engine only ",faster," combined pulls and workshops ",both)
	assert(both>0 and faster>0)

func timetable():
	case_key(KEY_A)
	assert(ui.page=="yard_timetable")
	var board = ui.sheet.get_node("YardTimetable")
	while not board.labels: await process_frame
	await process_frame
	assert(board.positions.back()==board.yard.goal)
	return board

func shot(title: String):
	await capture(title)
	await process_frame
	await process_frame
	assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))

func run():
	if not render: compare_crews()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	ui.chapter.enabled = true
	var c = s.council
	assert(c.found(s,0))
	c.plans.partner = 0
	for line in [0,1,0,1]: dispatch(s,line)
	assert(c.plans.host==1)
	c.built = [1,1,0,1,1,0,2,1,0]
	c.tour.prepare(c)
	while not c.finished(): dispatch(s,c.tour.recommended())
	game.build_shop(4)
	game.refresh()
	var w = c.winter
	w.supplied = [0,1]
	assert(w.begin(c,2))
	w.credit = true
	ui.open("winter")
	await shot("all-crews")
	var saved: Array = w.pack().duplicate(true)
	case_key(KEY_A)
	case_key(KEY_ESCAPE)
	assert(ui.page=="winter" and w.pack()==saved)
	var board = await timetable()
	assert(board.offers[0].trains==2 and board.offers[1].trains==3)
	await shot("all-fast")
	case_key(KEY_RIGHT)
	assert(board.cursor==1)
	await shot("all-pull")
	case_key(KEY_2)
	assert(board.choice==1 and board.cursor==0 and board.positions.back()==w.goal)
	await shot("all-save")
	case_key(KEY_ESCAPE)
	assert(w.pack()==saved)
	board = await timetable()
	case_key(KEY_2)
	case_key(KEY_ENTER)
	assert(w.reserve_gold and w.credit and w.workshop_used)
	assert(reload_game(s).council.winter.pack()==w.pack())
	board = await timetable()
	assert(board.choice==1)
	case_key(KEY_ESCAPE)
	c.winter = w.get_script().new()
	w = c.winter
	w.restore(c,saved)
	game.refresh()
	ui.open("winter")
	var day: int = s.day
	var paid := 0
	for i in 20:
		if w.job<0: break
		board = await timetable()
		var next: Array = board.positions[1]
		case_key(KEY_ENTER)
		assert(ui.page=="winter")
		if w.plan:
			ui.close()
			while w.plan:
				dispatch(s,w.plan.front())
				paid += 1
			ui.open("winter")
		elif w.job>=0: assert(w.tracks==next)
		assert(reload_game(s).council.winter.pack()==w.pack())
	assert(w.job<0 and paid==2 and s.day==day+2)
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("Yard timetable tests passed")
	quit()
