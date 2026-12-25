extends RefCounted

const NAMES := ["Red Bluff","Cottonwood","Silver Bend","Depot"]
const JOBS := ["The night shift","Orchard catalogue","A touring bill"]
const REQUESTS := [
	"Marta needs signatures for a night crew. Take her roster over every line before it goes to press.",
	"Inés is collecting seed orders. Each conductor wants a copy for the families on his line.",
	"Mr. Bell wants a full house. Carry his playbill on every train and gather the players’ signatures."
]
const REPLIES := [
	"Marta hung a second lamp in the shop. The new hands can read their names from the platform.",
	"Inés kept the envelopes. By spring each one will hold a different kind of seed.",
	"Mr. Bell printed the conductors’ names on the bill. They take their bows from the aisle."
]
const DEPOT := 3
# Low two bits hold the bag location, then six stamps, then signature count.
const START := 3
const END := (4<<8)|255
var delivered := []
var best := [0,0,0]
var gold := [false,false,false]
var job := -1
var state := START
var runs := 0
var target := 0
var signatures := []
var office := -1
var routes := []
var pending := -1
var hint := -1
const LIMIT := 16
var planning := false
var plan := []
# Dispatch authority lasts only for this play session. A reload always
# leaves the remaining timetable in the player's hands.
var crew: Button
var expected := 0
var total_legs := 0

func unlocked(c) -> bool:
	return c.water.served.size()==3 and c.outings.sponsor>=0 and c.winter.supplied.size()==3 and c.built.size()==9

func prepare(c,town: int):
	job = town
	planning = false
	plan = []
	state = START
	runs = 0
	pending = -1
	hint = -1
	office = delivered[0] if delivered and delivered[0]!=town else -1
	signatures = []
	# One workplace from each building round, then the requesting town.
	for round_index in 3: signatures.append(c.built[3*round_index+(town+round_index)%3])
	signatures.append(town)
	routes = [[],[],[],[]]
	for a in 4:
		for b in 4:
			if a==b: continue
			if a==DEPOT and b not in [c.water.served[0],c.outings.sponsor]: continue
			if a!=DEPOT and b!=DEPOT and b!=(a+1)%3 and c.winter.supplied[2] in [a,b]: continue
			var line: int = c.MASK.find(((1<<a)|(1<<b))&7)
			routes[a].append([b,line])
	target = search(START)[0]

func step(at: int,edge: Array) -> int:
	var town: int = edge[0]
	var stamp: int = 1<<(2+edge[1])
	if town==office: stamp |= 1<<(2+town)
	var next := (at & ~3)|town|stamp
	var index := at>>8
	if index<4 and signatures[index]==town: next += 256
	return next

# A state has at most three outgoing services. Keep the first train on
# each shortest path so detours can still get a useful suggestion.
func search(start: int,goal := END) -> Array:
	if start==goal: return [0,-1]
	var seen := {start:true}
	var queue := [[start,0,-1]]
	for item in queue:
		if item[0]==END: continue
		for edge in routes[item[0]&3]:
			var next := step(item[0],edge)
			if seen.has(next): continue
			var first: int = edge[1] if item[2]<0 else item[2]
			if next==goal: return [item[1]+1,first]
			seen[next] = true
			queue.append([next,item[1]+1,first])
	return [-1,-1]

func forecast(c,town: int) -> int:
	var trial = get_script().new()
	trial.delivered = [town]
	var total := 0
	for i in 3:
		trial.prepare(c,i)
		total += trial.target
	return total

func fee(a: int,b: int) -> int:
	if not delivered or a==b or delivered.front() not in [a,b]: return 0
	var other: int = b if a==delivered.front() else a
	if other not in delivered: return 0
	return 4+2*int(gold[delivered.front()])+2*int(gold[other])

func pack() -> Array:
	return [delivered,best,job,state,runs,plan]

func restore(c,data: Variant):
	if not unlocked(c) or not data is Array or data.size() not in [5,6]: return
	if not data[0] is Array or data[0].size()>3 or not data[1] is Array or data[1].size()!=3: return
	var check = get_script().new()
	for town in data[0]:
		if not town is int or town not in range(3) or town in check.delivered: return
		check.delivered.append(town)
	for town in 3:
		var score = data[1][town]
		if not score is int: return
		if town not in check.delivered:
			if score!=0: return
			continue
		check.prepare(c,town)
		if score<check.target: return
		check.gold[town] = score==check.target
	delivered = check.delivered
	best = data[1].duplicate()
	gold = check.gold
	if not data[2] is int or data[2] not in range(3): return
	if not data[3] is int or data[3]<START or data[3]>=END or not data[4] is int or data[4]<0: return
	check.prepare(c,data[2])
	var distance: int = check.search(START,data[3])[0]
	if distance<0 or distance>data[4]: return
	prepare(c,data[2])
	state = data[3]
	runs = data[4]
	# Discard only the penciled route if it no longer fits the saved bag.
	if data.size()==6 and data[5] is Array and data[5] and trace(data[5]):
		plan = data[5].duplicate()
		planning = true

# A line and the current bag location determine a unique destination.
# Build the preview with the very same stamps and signatures as dispatch.
func trace(lines: Array) -> Array:
	if lines.size()>LIMIT or job<0: return []
	var path := [state]
	for line in lines:
		var at: int = path.back()
		if not line is int or at==END: return []
		for edge in routes[at&3]:
			if edge[1]==line:
				path.append(step(at,edge))
				break
		if path.back()==at: return []
	return path

func revise(ui,keep: int):
	if keep<0 or keep>plan.size(): return
	plan.resize(keep)
	hint = -1
	ui.game.store_progress()
	ui.open("autumn_mail")

func send(ui,line: int):
	if job<0 or ui.s.done&3 or pending>=0 or not trace([line]): return
	pending = line
	ui.chapter.board.choose(ui,line)
	if not ui.game.driver: pending = -1

func cancel():
	if not crew: return
	crew.hide()
	crew.queue_free()
	crew = null
	expected = 0

func run_crew(ui):
	if crew or not plan or trace(plan).back()!=END: return
	total_legs = plan.size()
	crew = ui.button(ui,"",cancel,ui.INK)
	crew.focus_mode = Control.FOCUS_NONE
	crew.set_anchors_preset(Control.PRESET_CENTER_TOP)
	crew.offset_top = 89
	crew.offset_bottom = 133
	crew.offset_left = -255
	crew.offset_right = 255
	next_leg(ui)

func next_leg(ui):
	if not crew: return
	var s = ui.s
	# Never repeat a dispatch if the player switched to a different
	# branch. Stop on arrival for new stories and other outstanding jobs.
	if not plan or (expected and plan.size()!=expected-1) or ui.page not in ["","autumn_mail"] or s.done&3 or s.reminder()>=0 or s.parcels.handcar>=0 or s.district.pledge>=0 or s.album.selected>=0:
		cancel()
		return
	expected = plan.size()
	var line: int = plan.front()
	crew.text = "%d/%d    %s    •    3×    /    Esc   Stop after this trip"%[total_legs-expected+1,total_legs,s.council.NAMES[line]]
	send(ui,line)
	if ui.game.driver: ui.game.driver.delegate()
	else: cancel()

func arrive(c,line: int,notes: Array):
	if job<0 or pending<0: return
	var booked := pending
	pending = -1
	if line!=booked: return
	for edge in routes[state&3]:
		if edge[1]!=line: continue
		if plan:
			if plan.front()==line: plan.pop_front()
			else: plan.clear()
		planning = not plan.is_empty()
		state = step(state,edge)
		runs += 1
		hint = -1
		c.report = "Mail at "+NAMES[state&3]+"    •    %d/4 signed"%(state>>8)
		if state==END:
			if job not in delivered: delivered.append(job)
			if not best[job] or best[job]>runs: best[job] = runs
			gold[job] = best[job]==target
			c.report = JOBS[job]+"    •    %d trains"%runs+("    •    Gold" if runs==target else "")
			if job==delivered[0]: c.report += "    •    Night office at "+NAMES[job]
			notes.append(REPLIES[job])
			job = -1
			state = START
			runs = 0
		notes.append(c.report)
		return

func start(ui,town: int):
	var c = ui.s.council
	if job>=0 or not c.finished() or not unlocked(c) or town not in range(3): return
	prepare(c,town)
	ui.game.store_progress()
	ui.open("autumn_mail")

func key(ui,code: int):
	if job<0: return
	if code==KEY_C:
		run_crew(ui)
		return
	if code==KEY_P:
		if plan: return
		planning = not planning
		hint = -1
		ui.open("autumn_mail")
		return
	if code==KEY_Z:
		if plan: revise(ui,plan.size()-1)
		return
	if code==KEY_D:
		if plan: send(ui,plan.front())
		return
	var at: int = trace(plan).back()
	if at==END or plan.size()==LIMIT: return
	if code==KEY_H:
		hint = search(at)[1]
		ui.open("autumn_mail")
		return
	var i := code-KEY_1
	if i<0 or i>=routes[at&3].size(): return
	var line: int = routes[at&3][i][1]
	if planning:
		plan.append(line)
		revise(ui,plan.size())
	else: send(ui,line)

func visit(ui):
	var game = ui.game
	game.build_night_office()
	var booth = game.night_office
	if not booth: return
	ui.close()
	game.leave_porch()
	game.reset_view()
	game.focus = booth.to_global(booth.TARGET)
	game.yaw = booth.ANGLE[booth.host]
	game.pitch = .19
	game.distance = 4.22
	game.update_view()
	ui.chapter.sync()

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",5)
	if job<0:
		ui.heading("Autumn mail    /    %d of 3"%delivered.size())
		ui.copy("Your first town opens a night office. Arrive there on any line to collect its local stamp on the other two jobs." if not delivered else NAMES[delivered[0]]+" stamps its local on any arrival. Replay the first job under its original rules.")
		ui.copy("Through bookings between the office and a finished town earn $4 plus $2 per gold end. Totals show the shortest three-job route." if not delivered else "Through bookings from the office to a finished town earn $4 plus $2 per gold end.")
		for town in 3:
			ui.copy(REPLIES[town] if best[town] else REQUESTS[town])
			var title: String = NAMES[town]+"    /    "+JOBS[town]
			if not delivered: title += "    •    %d trains total"%forecast(c,town)
			if best[town]: title += "    •    Replay    /    Best %d"%best[town]+("    •    Gold" if gold[town] else "")
			ui.button(ui.sheet,title,start.bind(ui,town),ui.INK if best[town] else ui.GREEN)
	else:
		var path := trace(plan)
		var at: int = path.back()
		var complete := at==END
		var editable := not complete and plan.size()<LIMIT
		if planning:
			ui.heading("Plan    /    "+JOBS[job])
			var remaining: int = search(at)[0]
			var total: int = runs+plan.size()+remaining
			var score := "On gold" if total==target else "%d over gold"%(total-target)
			ui.label(ui.sheet,"%d run    +    %d planned    +    %d to go    •    %s    /    Gold in %d"%[runs,plan.size(),remaining,score,target],17,ui.RED,true)
			ui.copy("Route complete. Drive one train or let the crew run the plan at 3× speed. Esc stops the crew after the current trip." if complete else ("Plan full. Drive or shorten your route." if not editable else "Click a station or press its number to add a leg. Click a stop below the chart to undo from there. Only driving moves the bag."))
		else:
			ui.heading(JOBS[job]+"    /    %d trains    •    Gold in %d"%[runs,target])
			ui.copy("Follow the arrows. Ride all six lines, sign in order once per arrival and return the bag to the depot. Repeated names need separate visits.")
			ui.label(ui.sheet,"Depot to "+NAMES[c.outings.sponsor]+(" and "+NAMES[c.water.served[0]] if c.water.served[0]!=c.outings.sponsor else " only")+"    •    Winter express both ways",16,ui.RED,true)
		var chart := preload("res://mail_chart.gd").new()
		chart.setup(ui,self,path)
		ui.sheet.add_child(chart)
		if editable:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			var i := 0
			for edge in routes[at&3]:
				var line: int = edge[1]
				var title := "%d    %s %s\n%s"%[i+1,"Add" if planning else "To",NAMES[edge[0]],c.NAMES[line]+" local" if line<3 else c.NAMES[line]]
				var b: Button = ui.button(row,title,key.bind(ui,KEY_1+i),ui.RED if hint==line else ui.GREEN)
				if line==hint: b.name = "MailHint"
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				i += 1
		var actions := HBoxContainer.new()
		ui.sheet.add_child(actions)
		if editable:
			ui.button(actions,"H    Suggest a train" if hint<0 else "Try "+c.NAMES[hint],key.bind(ui,KEY_H),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if complete:
			ui.button(actions,"C    Crew 3×",key.bind(ui,KEY_C),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if plan:
			ui.button(actions,"Z    Undo",key.bind(ui,KEY_Z),ui.INK)
			ui.button(actions,"Clear",revise.bind(ui,0),ui.INK)
			ui.button(actions,"D    Drive "+c.NAMES[plan.front()],key.bind(ui,KEY_D),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			ui.button(actions,"P    Direct drive" if planning else "P    Plan a route",key.bind(ui,KEY_P),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	if delivered: ui.button(tools,"Visit "+NAMES[delivered[0]]+" night office",visit.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(tools,"Back to council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
