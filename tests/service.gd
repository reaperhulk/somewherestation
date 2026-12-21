extends SceneTree

func _init():
	check_printer()
	check_skiff()
	check_ferry()
	check_charter_map()
	check_line_plans()
	check_fare_changes()
	check_bird_orders()
	check_notes(1,preload("res://cottonwood_line.gd"))
	check_notes(2,preload("res://silver_bend.gd"))
	check_project_trains()
	check_cab_routes()
	check_star_relay()
	var s = preload("res://service.gd").new()
	s.town_lamps = false # Replay the pre-lamp local charter.
	assert(not s.improve())
	for trip in 10:
		assert(s.dispatch() == 0)
		for task in 3:
			assert(s.serve(task))
			assert(not s.serve(task))
		assert(s.dispatch() > 0)
		s.improve()
	assert(s.level == 4 and s.day == 11 and not s.improve())
	var slot := "user://test-station.cfg"
	assert(s.serve(2))
	assert(s.save_game(slot,2)==OK)
	assert(s.register.entries.size()==7 and s.register.entries[0].day==10)
	assert(s.register.entries[-1].day==4)
	var records: Array = s.register.entries.duplicate(true)
	var saved_funds = s.funds
	s = preload("res://service.gd").new()
	assert(s.restore(slot)==2)
	assert(s.day==11 and s.level==4 and s.funds==saved_funds and s.done==4)
	assert(s.save_game(slot,0)==OK)
	assert(s.restore(slot)==0)
	assert(s.register.entries==records)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	assert(s.register.punches=={"local":1} and records[-1].train=="local")
	var legacy: Array = records.duplicate(true)
	for row in legacy: row.erase("train")
	data.erase_section_key("station","route_pass")
	data.set_value("station","register",legacy)
	assert(data.save(slot)==OK and s.restore(slot)==0)
	assert(s.register.entries==legacy and s.register.punches.is_empty())
	legacy[0].train = "unknown"
	legacy[0].errands = ["duplicate","duplicate"]
	legacy[1].errands = "missing list"
	legacy[2].errands = [123]
	legacy[3].errands = ["valid"]
	data.set_value("station","route_pass",{"west":11,"east":-1,"bend":false,"halt":2,"local":2})
	assert(data.save(slot)==OK and s.restore(slot)==0)
	assert(s.register.entries.size()==7 and not s.register.entries[0].has("train"))
	for i in 3: assert(not s.register.entries[i].has("errands"))
	assert(s.register.entries[3].errands==["valid"])
	assert(s.register.punches=={"local":2})
	data.erase_section_key("station","route_pass")
	var invalid: Dictionary = records[0].duplicate(true)
	invalid.pair = [1,3]
	data.set_value("station","register",[false,invalid,records[1],records[1],records[0],records[2]])
	assert(data.save(slot)==OK and s.restore(slot)==0)
	assert(s.register.entries==[records[1],records[2]] and s.funds==saved_funds)
	data.erase_section_key("station","register")
	assert(data.save(slot)==OK and s.restore(slot)==0 and s.register.entries.is_empty())
	assert(s.dispatch()==0 and s.register.entries.is_empty())
	assert(s.register.leaves.count(0)==9)
	s.celebrated = true
	for leaf in 9:
		var p := leaf/3
		var f := leaf%3
		assert(s.book_pair(p,f))
		if s.done!=7: assert(s.serve(2))
		assert(s.dispatch()>0)
		assert(s.save_game(slot,0)==OK)
		s = preload("res://service.gd").new()
		assert(s.restore(slot)==0 and s.register.opening(s.day)==leaf)
		assert(s.register.reply(s.day+1,f,p)==-1)
		assert(s.register.reply(s.day,(f+1)%3,p)==-1)
		var first: int = s.register.leaves[leaf]
		assert(s.register.reply(s.day,f,p)==(leaf if first==0 else -1))
		assert(s.book_pair(f,p))
		if s.done!=7: assert(s.serve(2))
		assert(s.dispatch()>0)
		assert(s.register.leaves[leaf]==(s.day-1 if first==0 else first))
		if not first: assert(s.register.entries[0].notes.has("Cab notebook    •    "+s.register.LEAVES[leaf][0]))
	assert(s.register.leaves.count(0)==0 and s.register.entries.size()==7)
	assert(not s.register.pips.has(0))
	assert(s.register.pips.min()>s.register.leaves[s.register.WINDFALL])
	var completed: Array = s.register.leaves.duplicate()
	assert(s.save_game(slot,0)==OK and s.restore(slot)==0 and s.register.leaves==completed)
	for first in 2:
		s.register.pips = [0,0]
		var start: int = s.day
		for i in [first,first,1-first]:
			var key: int = s.register.PIP_ROUTES[i]
			var fresh: bool = s.register.pips[i]==0
			assert(s.register.seed_for(key/3,key%3)==(i if fresh else -1))
			assert(s.book_pair(key/3,key%3))
			if s.done!=7: assert(s.serve(2))
			var quoted: int = s.quote()
			assert(s.dispatch()==quoted)
			var notes: Array = s.register.entries[0].notes
			assert(notes.any(func(note): return "Windfall" in note)==fresh)
			var saved: Array = s.register.pips.duplicate()
			assert(s.save_game(slot,0)==OK)
			s = preload("res://service.gd").new()
			assert(s.restore(slot)==0 and s.register.pips==saved)
		assert(s.register.pips[first]==start and s.register.pips[1-first]==start+2)
	check_basket(s,slot)
	s.register.restore_pips([s.register.leaves[3],s.day],s.day)
	assert(s.register.pips==[0,0])
	s.register.restore_pips([s.day-1,s.day-1],s.day)
	assert(s.register.pips==[s.day-1,0])
	s.register.restore_leaves([2,2,1,s.day,"bad",null,[],3,-1],s.day)
	assert(s.register.leaves==[2,0,0,0,0,0,0,3,0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	print("Service tests passed")
	quit()

func check_cab_routes():
	var s = preload("res://service.gd").new()
	s.day = 20
	s.celebrated = true
	var book = s.register
	assert(book.trips_left(-1)==15)
	# Check every completion mask and previous route, including no history.
	# No legal step can cut the estimate by more than one. The suggested
	# step must always cut it by exactly one until all pages are filled.
	for mask in 512:
		for i in 9: book.leaves[i] = (i+2) if mask&(1<<i) else 0
		for last in range(-1,9):
			book.entries = [] if last<0 else [{"day":19,"pair":[last/3,last%3]}]
			var remaining: int = book.trips_left(last)
			var pick: int = book.suggestion(s)
			if mask==511:
				assert(remaining==0 and pick==-1)
				continue
			assert(remaining>0 and pick>=0 and book.leaves[pick]==0)
			var suggested: int = book.reverse_route(pick) if pick==last else pick
			for key in 9:
				var reply: int = book.reply(s.day,key/3,key%3)
				if reply>=0: book.leaves[reply] = s.day
				var after: int = book.trips_left(key)
				assert(after>=remaining-1)
				if key==suggested: assert(after==remaining-1)
				if reply>=0: book.leaves[reply] = 0
	book.entries.clear()
	book.leaves.fill(0)
	s.manifest = [2,1]
	assert(book.suggestion(s)==7)
	s.manifest = [-1,-1]
	s.seats.choices[5] = 1
	assert(book.suggestion(s)==5)

func check_project_trains():
	for first in 9:
		var s = preload("res://service.gd").new()
		assert(s.project_train()==5)
		for trip in 14:
			if s.ready_to_build():
				assert(s.project_train()==-1 and s.improve())
				if s.level==4: break
			var key: int = first if trip==0 else s.project_train()
			assert(key in range(9))
			var forecast := s.pair_quote(key/3,key%3)
			assert(s.book_pair(key/3,key%3))
			assert(s.project_train()==key)
			assert(s.serve(2) and preload("res://tests/lamp_routes.gd").send(s)==forecast)
		assert(s.level==4 and s.project_train()==-1)
	var partial = preload("res://service.gd").new()
	partial.penciled = [1,8]
	assert(partial.project_train()==8)
	for kind in 2:
		partial.manifest = [-1,-1]
		partial.done = 0
		for town in 3:
			partial.select(kind,town)
			var key: int = partial.project_train()
			assert([key/3,key%3][kind]==town and partial.penciled==[1,8])

func check_notes(town: int, line):
	var s = preload("res://service.gd").new()
	var variants := {}
	for stage in 3:
		s.stamps[town] = stage
		for held in 3:
			s.charter.held[town] = held
			for p in range(-1,3):
				for f in range(-1,3):
					s.manifest = [p,f]
					s.done = int(p>=0)+2*int(f>=0)
					var offer = line.invitation(s)
					var can_send: bool = (held!=s.charter.PEOPLE and p in [-1,town]) or (held!=s.charter.GOODS and f in [-1,town])
					assert(offer.is_empty()!=can_send)
					assert(s.manifest==[p,f] and s.charter.held[town]==held)
					if not can_send: continue
					assert(p in [-1,offer.key/3] and f in [-1,offer.key%3])
					assert(s.charter.after(s,town,offer.key/3,offer.key%3)!=held)
					variants[offer.note] = true
	assert(variants.size()==9)

func check_basket(s, slot: String):
	assert(s.basket.unlocked(s))
	s.orchard.dates = [10,11,12,12,13,14]
	s.orchard.order = s.orchard.harvest_order()
	var expected := []
	for i in [3,1,0,2,5,4]:
		s.basket.request = i
		var key: int = s.orchard.TRAINS[i]
		assert(s.book_pair(key/3,key%3))
		if s.done!=7: assert(s.serve(2))
		assert(s.basket.ready(s))
		if not expected.size():
			assert(s.dispatch()>0 and s.basket.request==i)
			assert(s.book_pair(1,2) and s.serve(2))
			assert(s.dispatch(false,true)>0 and s.basket.request==i)
			assert(s.book_pair(key/3,key%3) and s.serve(2))
		assert(s.save_game(slot,1)==OK and s.restore(slot)==1)
		assert(s.basket.ready(s) and s.basket.request==i)
		var fare: int = s.quote()
		assert(s.dispatch(false,true)==fare)
		expected.append(i)
		assert(s.register.entries[0].notes.back().contains(s.orchard.FRUIT[i]))
		assert(s.save_game(slot,1)==OK and s.restore(slot)==1)
		assert(s.basket.fruit==expected and s.basket.days.back()==s.day-1 and s.basket.request==-1)
	for invalid in [false,[[3,3],[s.day-2,s.day-1],-1],[[0],[s.day],-1],[[7],[s.day-1],0],[[0],[1],-1]]:
		s.basket.restore(s,invalid)
		assert(s.basket.fruit.is_empty() and s.basket.request==-1)

func check_star_relay():
	var errands = preload("res://errand_trains.gd").new()
	var suite: AudioStreamWAV = load("res://audio/mirror.wav")
	var music := suite.data
	var length := music.size()/4
	assert(length==suite.mix_rate*4*4)
	for section in 4:
		for channel in 2:
			assert(music.decode_s16(section*length+channel*2)==0)
			assert(music.decode_s16((section+1)*length-4+channel*2)==0)
	var slot := "user://test-tender-%d.cfg"%OS.get_process_id()
	for first in [1,2,3,5,6,7]:
		var s = preload("res://service.gd").new()
		s.celebrated = true
		s.day = 15
		s.level = 4
		s.stamps = [3,3,3]
		s.relay.restore(s,[first,[],0])
		assert(s.relay.first==-1)
		s.register.leaves[3] = 12
		s.register.leaves[6] = 14
		s.relay.first = first
		var towns := [first/3,first%3,3-first/3-first%3]
		for step in 3:
			var key: int = towns[step]*3+towns[(step+1)%3]
			assert(s.relay.next()==key)
			var jobs: Array = errands.errands(s,key/3,key%3)
			assert(s.relay.GLASS[key/3]+" tender star" in jobs)
			if key in [5,7]: assert(s.register.PIP_NAMES[int(key==7)] in jobs)
			assert(s.book_pair(0,0) and s.serve(2))
			assert(s.dispatch()>0 and s.relay.days.size()==step)
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			assert(s.save_game(slot,1)==OK)
			s = preload("res://service.gd").new()
			assert(s.try_restore(slot)==1 and s.relay.next()==key)
			var fare: int = s.quote()
			assert(s.dispatch()==fare and s.relay.days[step]==s.day-1)
			assert("A borrowed star" in s.register.entries[0].notes.back())
			assert(s.relay.inlays()[step]==towns[step]+1)
			var tune: AudioStreamWAV = s.relay.score()
			assert(tune.get_length()==(step+2)*4.)
			var notes := tune.data
			for part in step+1:
				var start: int = towns[part]*length
				assert(notes.slice(part*length,(part+1)*length)==music.slice(start,start+length))
			assert(notes.slice((step+1)*length)==music.slice(3*length))
		assert(s.relay.next()==-1)
		var arrangements := []
		for index in 6:
			s.relay.display = index
			assert(not arrangements.has(s.relay.inlays()))
			arrangements.append(s.relay.inlays())
		for j in 8:
			assert(s.book_pair(first/3,first%3) and s.serve(2) and s.dispatch()>0)
		assert(s.save_game(slot,1)==OK and s.try_restore(slot)==1)
		assert(s.relay.inlays()==arrangements[5] and s.relay.days==[16,18,20])
		for bad in [null,[0,[],0],[first,[14],0],[first,[16,16],0],[first,[s.day],0],[first,["15"],0],[first,[s.day-2,s.day-1],0]]:
			s.relay.restore(s,bad)
			assert(s.relay.first==-1 and s.relay.inlays()==Vector3.ZERO)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))

func check_charter_map():
	var inset = preload("res://charter_map.gd").new()
	var s = preload("res://service.gd").new()
	for stage in 4:
		s.level = stage
		s.stamps = [stage,stage,stage]
		s.charter.held = [0,1,2] if stage<3 else [0,0,0]
		for first in 9:
			var tomorrow = s.next_day(first)
			for second in range(-1,9):
				var key: int = first if second<0 else second
				var plan = s if second<0 else tomorrow
				inset.project(s,plan,key/3,key%3,second>=0)
				var delivered = tomorrow if second<0 else tomorrow.next_day(second)
				assert(inset.routes[0]==(inset.OPEN if stage>=2 else inset.PLANNED))
				for town in [1,2]:
					var required := 2 if town==1 else 1
					var expected = inset.NEW if delivered.stamps[town]>=required else inset.PLANNED
					assert(inset.routes[town]==(inset.OPEN if stage>=required else expected))
	inset.free()

func check_ferry():
	var slot := "user://ferry-test.cfg"
	for first in [1,2]:
		var s = preload("res://service.gd").new()
		s.level = 3
		s.stamps = [2,2,2]
		var other: int = 3-first
		var dates := []
		for pair in [[first,0],[first,other],[0,other],[other,first]]:
			var west: bool = 0 in pair
			assert(s.ferry.matches(pair,west) and not s.ferry.matches(pair,not west))
			assert(s.book_pair(pair[0],pair[1]) and s.serve(2))
			assert(s.dispatch(west)>0 and s.ferry.dates==dates)
			assert(s.book_pair(pair[0],pair[1]) and s.serve(2))
			s.ferry.signing = true
			dates.append(s.day)
			assert(s.dispatch(west)>0 and not s.ferry.signing)
			assert(s.ferry.dates==dates and s.ferry.foundry==first)
			assert(s.register.entries[0].notes[0].contains("Ferry Bell"))
			assert(s.save_game(slot,1)==OK)
			s = preload("res://service.gd").new()
			assert(s.restore(slot)==1)
			assert(s.ferry.dates==dates and s.ferry.foundry==first)
		assert(not s.ferry.matches([first,0],true))
		for bad in [[1],[0,1],[1,1,1],[1,2,1],[1,s.day],[1,"1"],[1,1,2,3,4,5],{}]:
			var book = preload("res://ferry_bell.gd").new()
			book.restore(s,bad)
			assert(book.dates.is_empty() and not book.foundry)
	DirAccess.remove_absolute(slot)

func check_skiff():
	var slot := "user://test-skiff.cfg"
	var s = preload("res://service.gd").new()
	s.level = 3
	s.day = 5
	s.stamps = [2,2,2]
	s.ferry.restore(s,[2,1,2,3,4])
	s.select(0,2)
	for chapter in 3:
		var book = s.ferry.crossing
		book.restart(chapter)
		# Breadth first over (bank contents, ferryman's side) proves
		# the printed goal and supplies a legal path to reload at each stop.
		var queue := [[]]
		var seen := {}
		while queue:
			var path = queue.pop_front()
			book.restart(chapter)
			for move in path: assert(book.row(move))
			if book.won(): break
			var state := Vector2i(book.far,int(book.returning()))
			if seen.has(state): continue
			seen[state] = true
			for move in book.full()+1:
				if book.problem(move)=="": queue.append(path+[move])
		assert(book.won() and book.history.size()==book.PAR[chapter])
		var steps: Array = book.history
		book.restart(chapter)
		for step in book.PAR[chapter]:
			var suggestion: int = book.hint()
			assert(book.history.size()==step and book.row(suggestion))
		assert(book.won() and book.hint()==-1)
		book.restart(chapter)
		for move in steps:
			assert(book.row(move))
			var expected: Array = book.pack().duplicate(true)
			assert(s.save_game(slot,2)==OK)
			s = preload("res://service.gd").new()
			assert(s.restore(slot)==2 and s.manifest==[2,-1] and s.day==5)
			book = s.ferry.crossing
			assert(book.pack()==expected)
		assert(book.won())
		book.undo()
		assert(not book.won() and book.best.size()==chapter+1)
	for invalid in [[[],1,[]],[[],0,[-1]],[[],0,[2,1]],[[[2,0]],0,[]],[[],0,["2"]],[[],0,[3]],[[],0,[8]],null]:
		var test = preload("res://last_ferry.gd").new()
		test.restore(invalid)
		assert(test.pack()==[])
	# Only departures from the market desk sign a receipt.
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch(true)>0)
	assert(not s.ferry.market.slips)
	for pair in [[2,1],[1,0],[0,1],[1,2],[2,0],[0,2]]:
		assert(s.book_pair(pair[0],pair[1]) and s.serve(2))
		var expected: Array = s.ferry.market.slips+[[s.day]+pair]
		s.ferry.market.signing = true
		assert(s.dispatch(pair[0]==0,pair[0]==1,false,false,false,pair[0]==2)>0)
		assert(s.ferry.market.slips==expected)
		assert(s.save_game(slot,2)==OK)
		s = preload("res://service.gd").new()
		assert(s.restore(slot)==2 and s.ferry.market.slips==expected)
	for bad in [null,[[4,0,1]],[[s.day,1,2]],[[5,0,3]],[[5,0,0]],[[5,"1",0]],[[5,0,1],[5,1,0]],
			[[5,0,1],[6,2,0]],[[5,0,1],[6,1,0],[7,0,1]],[[5,0,1],[6,1,0],[7,0,2],[8,2,0]]]:
		var market = preload("res://market_day.gd").new()
		market.restore(s,bad)
		assert(market.slips.is_empty())
	assert(check_trades(preload("res://market_day.gd").new())==18)
	DirAccess.remove_absolute(slot)

func check_trades(market) -> int:
	if market.slips.size()==6:
		assert(market.slips.front()[1]==market.slips.back()[2])
		var waltz = preload("res://market_waltz.gd").new(market.slips)
		assert(waltz.tune.get_length()==21. and waltz.order.size()==7)
		assert(waltz.order.back()==market.slips.front()[1]*4)
		var pcm: PackedByteArray = waltz.tune.data
		var stride := 3*24000*4
		for i in 7:
			assert(pcm.decode_u32(i*stride)==0 and pcm.decode_u32((i+1)*stride-4)==0)
			if i<6:
				assert(waltz.order[i]/3==market.slips[i][1])
				assert(waltz.order[i]%3==market.slips[i][2])
		return 1
	var paths := 0
	for a in 3:
		for b in 3:
			if market.problem([a,b])!="": continue
			market.slips.append([market.slips.size()+5,a,b])
			paths += check_trades(market)
			market.slips.pop_back()
	assert(paths>0)
	return paths

# Replay proposals through normal dispatch, including a split opening train,
# each possible single ticket and a pencil note carried across a purchase.
func check_line_plans():
	var plan = preload("res://line_plan.gd").new()
	var checked := 0
	for opening in range(-1,9):
		for town in 3:
			for fixed in range(-1,8):
				var s = preload("res://service.gd").new()
				if opening>=0:
					assert(s.book_pair(opening/3,opening%3) and s.serve(2) and s.dispatch())
				if plan.opened(s)[town]: continue
				if fixed==6:
					s.penciled = [s.day,5]
				elif fixed==7:
					assert(s.book_pair(0,1))
					s.penciled = [s.day+1,6]
				elif fixed>=0:
					assert(s.select(fixed/3,fixed%3))
				var before := [s.day,s.level,s.funds,s.stamps,s.charter.held,s.manifest,s.done,s.penciled].duplicate(true)
				plan.town = town
				var projected = plan.project(s)
				assert(before==[s.day,s.level,s.funds,s.stamps,s.charter.held,s.manifest,s.done,s.penciled])
				assert(plan.keys.size()<=5 and plan.opened(projected)[town])
				if fixed==6: assert(plan.keys.front()==5)
				if fixed==7 and plan.keys.size()>1: assert(plan.keys[1]==6)
				var trip := 0
				for row in plan.steps:
					assert(row[0]==s.day)
					if row[2]<0: assert(s.improve())
					else:
						var key: int = plan.keys[trip]
						assert(s.manifest[0] in [-1,key/3] and s.manifest[1] in [-1,key%3])
						assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()==row[2])
						trip += 1
					assert(row[3]==s.funds)
				assert(s.stamps==projected.stamps and s.level==projected.level)
				checked += 1
	print("Replayed %d branch opening plans"%checked)

func check_fare_changes():
	var first = preload("res://first_rides.gd")
	var lines := [preload("res://red_bluff.gd"),preload("res://cottonwood_line.gd"),preload("res://silver_bend.gd")]
	var s = preload("res://service.gd").new()
	s.stamps = [2,2,2]
	var checked := 0
	for level in [2,3]:
		s.level = level
		for town in 3:
			for code in range(25):
				s.penciled = []
				var held := [code/4-1,code%4-1]
				if code>=16:
					s.penciled = [s.day,code-16]
					held = [(code-16)/3,(code-16)%3]
				s.manifest = held.duplicate() if code<16 else [-1,-1]
				s.done = int(s.manifest[0]>=0)+2*int(s.manifest[1]>=0)
				var options: Array = first.alternatives(s,town)
				var required := 2
				for key in 9:
					var trip := {"album":s.album,"stamps":s.stamps,"done":7,"level":level,"manifest":[key/3,key%3]}
					if not lines[town].eligible(trip):
						assert(not options.has(key))
						continue
					var changes := int(held[0] not in [-1,key/3])+int(held[1] not in [-1,key%3])
					required = mini(required,changes)
					if options.has(key): assert(changes==1)
				assert((required==0)==options.is_empty())
				if required:
					assert(required==1 and options.size()==(1 if town==0 and level==2 else 2))
				checked += 1
	print("Checked %d first ride ticket combinations"%checked)

func check_bird_orders():
	var s = preload("res://service.gd").new()
	var orders := []
	for a in 4:
		for b in 4:
			for c in 4:
				for d in 4:
					var row := [a,b,c,d]
					if row.count(a)==1 and row.count(b)==1 and row.count(c)==1: orders.append(row)
	assert(orders.size()==24)
	var solutions := []
	for row in orders:
		s.birds.order = row
		if s.birds.balanced(): solutions.append(row)
	assert(solutions==[[0,3,2,1],[1,2,3,0]])
	for trips in orders:
		s = preload("res://service.gd").new()
		s.stamps[2] = 3
		var birds = s.birds
		assert(not birds.unlocked(s))
		assert(s.book_pair(2,0) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
		assert(birds.unlocked(s) and not birds.count())
		for i in trips:
			var key: int = birds.KEYS[i]
			for line in [false,true,true]:
				var before: int = birds.count()
				var expected := int(line and not birds.dates[i])
				assert(s.book_pair(key/3,key%3) and s.serve(2))
				assert(s.dispatch(false,false,false,false,false,line))
				assert(birds.count()==before+expected)
		assert(birds.count()==4)
		assert(s.book_pair(2,2) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
		assert(not birds.dates[4])
		birds.order = solutions[trips[0]%2]
		assert(s.book_pair(2,2) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
		assert(birds.count()==5)
		var recovered = preload("res://little_birds.gd").new()
		for bad in [[],[birds.dates,[0,1,2,3]],[birds.dates,[0,1,1,3]],[[1,2,3,4,5],birds.order],[[0,2,3,4,5],birds.order],[[2,3,4,4,0],birds.order]]:
			recovered.restore(s,bad)
			assert(not recovered.count())
		recovered.restore(s,[birds.dates,birds.order])
		assert(recovered.dates==birds.dates and recovered.order==birds.order)
		var pia = birds.pia
		var keys := [2,6,5,7] if birds.order[0]==0 else [5,7,2,6]
		for i in 4:
			var key: int = keys[i]
			assert(pia.key(birds,i)==key)
			if i==0:
				assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
				assert(not pia.days)
				pia.solved = true
				assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch())
				assert(s.book_pair(2,2) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
				assert(not pia.days and pia.solved)
			pia.solved = true
			assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
			assert(pia.days.size()==i+1 and pia.days.back()==s.day-1 and not pia.solved)
		var copy = preload("res://window_trains.gd").new()
		for bad in [null,[[],1],[pia.days,true],[[birds.dates[4]],false],[[s.day],true],[[s.day-1],false],[[s.day-4,s.day-4],false]]:
			copy.restore(s,bad)
			assert(not copy.days and not copy.solved)
		copy.restore(s,[pia.days,false])
		assert(copy.days==pia.days)
	print("Pia’s Railway checked both timetables and unrelated journeys")
	print("Four Little Birds checked 24 delivery orders and both balanced rails")

func count_sheets(proof,key: int) -> int:
	if key==9:
		assert(proof.ready())
		return 1
	var count := 0
	for train in proof.SERVICES:
		if key not in proof.SERVICES[train] or train in proof.lines: continue
		proof.lines[key] = train
		count += count_sheets(proof,key+1)
		proof.lines[key] = ""
	return count

func check_printer():
	var s = preload("res://service.gd").new()
	var proof = s.register.proof
	var jobs = preload("res://branch_jobs.gd").new()
	s.stamps = [3,3,3]
	s.celebrated = true
	s.level = 4
	s.bluff_street.dates = [1,2,3,4,5]
	for i in 10: s.parcels.ledger.append([i/2,6+2*i,7+2*i,1+i%2])
	for key in 9:
		s.manifest = [key/3,key%3]
		s.done = 7
		var options: Dictionary = jobs.stops(s,true)
		for train in s.register.LINES:
			assert(options.has(train)==(key in proof.SERVICES[train]))
	assert(count_sheets(proof,0)==192)
	proof.lines.fill("local")
	var solution: Array = proof.closest()
	assert(solution.count("local")==1)
	proof.lines = solution
	assert(proof.closest()==solution and proof.ready())
	s.register.crossings = [27,28,29,30,31,32,33,34,35]
	s.day = 50
	var days := [36,37,38,39,40,41,42,43,44]
	var saved = preload("res://printers_nine.gd").new()
	var repeated := solution.duplicate()
	repeated[0] = repeated[1]
	var flipped := solution.duplicate()
	flipped.reverse()
	for corrupt in [[],[solution,true,[]],[solution,false,days],[repeated,true,days],[flipped,true,days],[solution,true,[35,0,0,0,0,0,0,0,0]],[solution,true,[36,36,0,0,0,0,0,0,0]],[solution,true,[50,0,0,0,0,0,0,0,0]]]:
		saved.restore(s,corrupt)
		assert(not saved.printed and saved.lines.count("")==9)
	saved.restore(s,[solution,true,days])
	assert(saved.printed and saved.count()==9 and saved.selected==8)
	print("Checked 192 complete timetables against all nine departure rules")
	s.register.proof = saved
	var press = saved.press
	for invalid in [[],[null,true],[[45],"yes"],[[44],true],[[50],false],[[45,45],false],[[46,45],true],[[45,46,47],true],[[45,46,47,48],false]]:
		press.restore(s,invalid)
		assert(not press.dates and not press.solved)
	s.register.entries = [{"day":45,"pair":[0,0]}]
	press.restore(s,[[45],false])
	assert(not press.dates)
	s.register.entries.clear()
	press.restore(s,[[45,46],true])
	assert(press.dates==[45,46] and press.due(saved,press.ticket(saved,2)))
	# Check both directions of the missing-ticket clues, including
	# nonconsecutive dates and a different service in every square.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887
	var patterns := {}
	for i in 512:
		var order := range(9)
		var coaches := []
		var freight := []
		for j in 9:
			var slot: int = order.pop_at(rng.randi_range(0,order.size()-1))
			saved.days[slot] = j*3+36
		for j in 3:
			var result: int = press.ticket(saved,j)
			assert(result/3 not in coaches and result%3 not in freight)
			coaches.append(result/3)
			freight.append(result%3)
		assert(coaches!=freight)
		patterns[[coaches,freight]] = true
	assert(patterns.size()==30)
	print("The Traveling Press checked all 30 itineraries and damaged tickets")
	var seen := {}
	var replies := {}
	for pattern in patterns:
		# Recreate the coach order independently of freight. Each route
		# must close, with three distinct senders and three replies.
		for town in 3:
			for parcel in 3: saved.days[town*3+parcel] = 36+3*pattern[0].find(town)+parcel
		if seen.has(pattern[0]): continue
		seen[pattern[0]] = true
		press.dates = [45,46,47]
		press.solved = false
		for choice in 6:
			var circuit = preload("res://copy_61.gd").new()
			press.copy_61 = circuit
			s.day = 48
			circuit.restore(s,[choice,[]])
			var senders := []
			for step in 3:
				var key: int = circuit.key_at(step,choice)
				assert(circuit.due(key) and key/3 not in senders)
				assert(key%3==circuit.key_at((step+1)%3,choice)/3)
				senders.append(key/3)
				var story: int = circuit.column(saved,key/3)
				assert(pattern[0][story]==key/3)
				replies[circuit.LETTERS[key][story]] = true
				s.manifest = [key/3,key%3]
				var line: String = circuit.TRAINS[key]
				assert(key in saved.SERVICES[line])
				assert(preload("res://departure_map.gd").CALLS[line].size()==2)
				saved.deliver(s,"local",[])
				assert(circuit.days.size()==step)
				saved.deliver(s,line,[])
				assert(circuit.days.back()==s.day)
				s.day += 1
			assert(not circuit.due(circuit.key_at(0,choice)))
			assert(circuit.days==[48,49,50])
	assert(replies.size()==18 and seen.size()==6)
	var damaged = preload("res://copy_61.gd").new()
	for invalid in [[],[-1,[]],[6,[]],[0,[47]],[0,[48,48]],[0,[51]],[0,[48,49,50,51]],[0,"oops"],["0",[]]]:
		damaged.restore(s,invalid)
		assert(damaged.route==-1)
	s.register.entries = [{"day":48,"pair":[0,1],"train":"local"}]
	damaged.restore(s,[0,[48]])
	assert(damaged.route==-1)
	print("Copy No. 61 checked all six circuits, 18 replies and damaged postmarks")
	assert(check_reading_rooms())

func check_reading_rooms() -> bool:
	var s = preload("res://service.gd").new()
	var proof = s.register.proof
	var book = proof.press.copy_61
	s.day = 54
	var room_type = preload("res://reading_room.gd")
	for invalid in [[0,[]],["1",[]],[0,[50,52]],[0,[51,51]],[-1,[]],[3,[]],[0,[54]],[1,[50,51,52,53]]]:
		book.room.restore(s,invalid)
		assert(book.room.host<0)
	book.days = [48,49,50]
	book.route = 0
	for invalid in [[],[1,1],["1",[]],[0,[50,52]],[0,[51,51]],[-1,[]],[3,[]],[0,[54]],[1,[50,51,52,53]]]:
		book.room.restore(s,invalid)
		assert(book.room.host<0)
	s.register.entries = [{"day":51,"pair":[1,0],"train":"local"}]
	book.room.restore(s,[0,[51]])
	assert(book.room.host<0)
	s.register.entries.clear()
	for route in 6:
		book.route = route
		for host in 3:
			var room = room_type.new()
			book.room = room
			room.restore(s,[host,[]])
			s.day = 51
			for i in 3:
				var key: int = room.today(book,s.day)
				var train: String = room.LINES[key]
				assert(key%3==host and key/3==book.ROUTES[route][(i+1)%3])
				assert(key in proof.SERVICES[train])
				s.manifest = [key/3,key%3]
				room.deliver(s,"local",[])
				s.album.selected = 0
				room.deliver(s,train,[])
				s.album.selected = -1
				assert(room.days.size()==i)
				book.deliver(s,train,[])
				assert(room.days.back()==s.day)
				s.day += 1
			var copy = room_type.new()
			copy.restore(s,[host,room.days])
			assert(copy.host==host and copy.days==[51,52,53])
			for day in range(54,60):
				s.day = day
				var total := 0
				for key in 9:
					var charges := {}
					s.pair_quote(key/3,key%3,charges)
					total += charges.get("Reading room",0)
					assert(charges.has("Reading room")==(key==room.ticket(book,day%3)))
				assert(total==room.FEE)
				var key: int = room.today(book,day)
				s.album.selected = 0
				assert(not s.room_pay(key/3,key%3))
				s.album.selected = -1
				s.district.pledge = 0
				assert(not s.room_pay(key/3,key%3))
				s.district.pledge = -1
	print("Reading rooms checked 18 opening orders and two rounds of fares")
	return true
