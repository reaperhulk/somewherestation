extends RefCounted

const GUESTS := preload("res://garden_visitors.gd").PEOPLE
const STOPS := preload("res://water_trains.gd").NAMES
const TITLES := ["School supper","The foundry bell","Matinee","Peach auction","A new bridge","Lantern night","The songbook","Bells together","A missing star","The pie judges","Lantern arch","Windows alight",
	"The directory","Night supper","A brass bell","Harvest tables","Orchard moon","Across the ditch","River lights","The hand press","Front row","The first whistle","Peach stones","The travelling moon"]
const LETTERS := [
	"Nell brings the empty dishes back. Someone has tucked a spelling book inside.",
	"Tomás hears the new bell from the orchard. He sets his watch by it.",
	"Ada makes the last curtain call in her travelling coat.",
	"Three boxes of peaches pay for a winter of school lunches.",
	"Nell walks across before they take the scaffolding down.",
	"Ada leaves a lantern burning in every window along the bank.",
	"The children pass the songbooks down the aisle. Even the engineer gets a verse.",
	"For one long minute every bell is still. Then three towns strike together.",
	"The little star winks over the painted moon. A boy in the wings pulls the string.",
	"Each pie wins a ribbon. The judges ask for the recipe for the crust.",
	"The first lantern clears the bridge with a thumb’s breadth to spare.",
	"From the cab you can trace the whole line by the lights in the windows.",
	"Nell finds the forge listed under Home. She leaves it that way.",
	"The whistle blows for supper. Every hand on the night shift lifts a peach in salute.",
	"The smallest bell on stage rings clear to the foundry.",
	"They fold up the last table. There is a whole pie underneath it.",
	"Ada hangs the moon in a pear tree. The children find it there at breakfast.",
	"The bridge holds all three gardeners and a wheelbarrow full of windfalls.",
	"The singers lose their place when the river doubles every light.",
	"The press rattles through the first act. By the interval every seat has a playbill.",
	"Tomás stands up to applaud and spills a dozen peaches down the aisle.",
	"Nell fits the old whistle to the school boiler. The children ask for a second recess.",
	"Tomás sets out the first three stones beside the depot. He marks the spot with a broken crate.",
	"Ada takes her bow under the canvas moon. Three towns have signed the back."
]
# Each column is a passenger. The last stop is always their own town.
const ROUTES := [
	[[3,1,0],[3,1],[3,1,2]],
	[[3,0,2,0],[3,0,2,1],[3,0,2]],
	[[3,2,1,0],[3,1,2,1],[3,2,1,2]],
	[[3,1,2,3,0],[3,0,1,2,1],[3,1,2,3,2]],
	[[3,0,1,2,0],[3,0,2,0,1],[3,2,0,1,2]],
	[[3,2,0,3,1,0],[3,2,0,3,2,1],[3,2,1,0,3,2]],
	[[3,0,1,3,0],[3,1,0,3,1],[3,0,1,0,2]],
	[[3,2,1,2,0],[3,1,2,3,1],[3,2,3,1,2]],
	[[3,2,0,3,2,0],[3,0,2,0,1],[3,2,3,0,2]],
	[[3,1,2,1,3,0],[3,2,1,3,2,1],[3,1,3,2,1,2]],
	[[3,1,0,1,3,0],[3,0,3,1,0,1],[3,1,0,3,1,2]],
	[[3,2,1,0,2,3,0],[3,2,0,3,1,2,1],[3,0,1,2,3,0,2]],
	# Each group of three follows the buyer, then its two possible suppliers.
	[[3,1,0,2,3,0],[3,1,0,2,0,1],[3,2,0,1,0,2]],
	[[3,1,0,1,3,0],[3,1,0,2,0,1],[3,1,0,1,2]],
	[[3,0,2,1,0],[3,2,0,2,0,1],[3,0,2,0,3,2]],
	[[3,2,0,1,0],[3,0,1,2,3,1],[3,0,1,3,2]],
	[[3,2,1,0,1,0],[3,0,2,1,2,1],[3,2,1,0,3,2]],
	[[3,0,1,0,2,0],[3,0,1,0,2,1],[3,2,1,0,1,2]],
	[[3,0,2,1,3,0],[3,0,2,1,2,1],[3,0,2,1,3,2]],
	[[3,0,2,1,3,0],[3,1,2,0,1],[3,0,2,1,0,2]],
	[[3,1,2,1,0],[3,0,2,1,2,1],[3,1,0,2,1,2]],
	# The first workplace lends its own coach for a homecoming.
	[[3,0,1,2,0],[3,0,1,3,0,1],[3,1,0,2,1,2]],
	[[3,1,2,0,1,0],[3,2,0,3,1],[3,1,2,0,1,2]],
	[[3,2,0,1,0],[3,2,0,1,2,1],[3,2,1,0,2]]
]
var works := preload("res://works_evenings.gd").new()
const START := [3,0,0,0]
var best := [0,0,0,0,0,0]
var gold := [false,false,false,false,false,false]
# Fleet zero is the original service. Fleets one and two borrow a
# coach from the corresponding winter crew for a whole evening.
# Fleets 3–5 pair the main train with an automatic garden shuttle.
# Fleets 6–8 run a three-stop volunteer coach. Bit 5 sends it
# the other way. Bit 4 remains exclusive to relief coaches.
const REVERSE := 32
var fair := preload("res://lantern_fair.gd").new()
var shuttle := preload("res://garden_shuttle.gd").new()
var fleet := 0
var current := 0
var scores := []
var stars := []
var job := -1
var state := START.duplicate()
var history := []
var pending := -1
var plan := preload("res://coach_plan.gd").new()
var aboard := []
var lender := -1
var hint := -1
var par := 0

func available(c) -> bool:
	return c.ditch.count()==9 and c.ditch.job<0 and c.midnight.available(c)

func line(c,a: int,b: int) -> int:
	return c.MASK.find(((1<<a)|(1<<b))&7)

func seats(c,a: int,b: int) -> int:
	var express: bool = a!=3 and b!=3 and a in c.winter.supplied.slice(0,2) and b in c.winter.supplied.slice(0,2)
	return mini(3,1+int(c.built.count(b)>=3)+int(c.built.count(a)>=4)+int(express))

# Low two bits select the stop. Higher bits select a boarding group
# when the line is oversubscribed. With three people, rotating the queue
# covers every one- or two-seat combination exactly once.
func choices(c,at: Array) -> Dictionary:
	var groups := {}
	add_choices(c,at,0,groups)
	if fleet>=6: add_choices(c,at,0,groups,true)
	if at.size()==5 and fleet in [1,2]: add_choices(c,at,4,groups)
	return groups

# Bit 4 identifies the relief coach. Old histories still identify the
# main coach and keep the same boarding order and passenger indices.
func add_choices(c,at: Array,coach: int,groups: Dictionary,back := false):
	var origin: int = at[coach]
	var bus := shuttle.boarding(ROUTES[job],at,back) if fleet>=3 else 0
	var base := at
	if fleet>=3:
		base = at.duplicate()
		base[4] = shuttle.other(at[4],back)
		for i in 3:
			if bus&(1<<i): base[i+1] += 1
	for to in 4:
		if to==origin: continue
		var queue := []
		for i in 3:
			var path: Array = ROUTES[job][i]
			var index: int = at[i+1]
			if not bus&(1<<i) and path[index]==origin and index+1<path.size() and path[index+1]==to:
				queue.append(i+1)
		var room := seats(c,origin,to) if coach==0 else relief_seats(c)
		if job>=works.FIRST: room = 3 if works.carries(job,at[4],origin,to) else 1
		for offset in (queue.size() if queue.size()>room else 1):
			var result := base.duplicate()
			result[coach] = to
			if job>=works.FIRST: result[4] = works.advance(job,at[4],origin,to)
			for j in mini(room,queue.size()):
				result[queue[(j+offset)%queue.size()]] += 1
			groups[to+4*offset+4*coach+(REVERSE if back else 0)] = result

func home(at: Array) -> bool:
	for i in 3:
		if at[i+1]+1<ROUTES[job][i].size(): return false
	return true

var planner

func solve(c,start: Array) -> Array:
	if not planner: planner = preload("res://coach_routes.gd").new()
	return planner.solve(c,self,start)

func relief_seats(c) -> int:
	return 3 if c.built.count(c.winter.supplied[fleet-1])>=3 else 2

func allowed(c,mode: int) -> bool:
	if mode in range(6,9): return c.winter.supplied.size()==3 and c.water.drills[mode-6]>0
	if mode in range(3,6): return c.ditch.night.best[mode-3]>0
	return mode==0 or (mode in [1,2] and c.winter.supplied.size()==3 and c.winter.trials.medals&(1<<(mode-1))!=0)

func reunion_ready(c) -> bool:
	return job<0 and available(c) and c.markets.job<0 and not c.winter.plan

func origin_for(action: int) -> int:
	return state[4 if action&16 else 0]

func departures(c) -> Dictionary:
	var groups := {}
	add_choices(c,state,current,groups,shuttle.reverse)
	return groups

func begin(c,index: int):
	plan.clear()
	shuttle.reverse = false
	if job>=works.FIRST: fleet = works.previous_fleet
	job = index
	current = 0
	state = START.duplicate()
	if job>=works.FIRST:
		works.previous_fleet = fleet
		fleet = 0
		state.append(works.initial(job))
	elif job>=0 and fleet>=3:
		shuttle.configure(c,fleet-3)
		state.append(shuttle.route[0])
	elif job>=0 and fleet: state.append(c.winter.supplied[fleet-1])
	history = []
	hint = -1
	pending = -1
	if job>=0: par = solve(c,state)[0]

func separate_records():
	if scores: return
	scores = [best.duplicate()]
	stars = [gold.duplicate()]
	for i in 8:
		scores.append([0,0,0,0,0,0])
		stars.append([false,false,false,false,false,false])

func record(n: int):
	if scores:
		if not scores[fleet][job] or n<scores[fleet][job]: scores[fleet][job] = n
		stars[fleet][job] = scores[fleet][job]==par
	if not best[job] or n<best[job]: best[job] = n
	if n==par: gold[job] = true

func pack() -> Array:
	var active := job>=works.FIRST
	var base := pack_regular(-1 if active else job,[] if active else history,works.previous_fleet if active else fleet)
	if active or works.best.max(): return [base,job if active else -1,history if active else [],works.best]
	return base

func pack_regular(evening: int,runs: Array,mode: int) -> Array:
	if not scores: return [best,evening,runs]
	var data := [scores[0],evening,runs,mode,scores[1],scores[2],current]
	var festival: bool = evening>=6 or fair.nights or fair.best
	var extra: bool = festival or mode>=6 or scores[6].max() or scores[7].max() or scores[8].max()
	if extra or mode>=3 or scores[3].max() or scores[4].max() or scores[5].max():
		data.append_array(scores.slice(3,6))
	if extra: data.append_array(scores.slice(6))
	if festival: data.append(fair.pack())
	return data

func restore(c,data):
	if not data is Array or c.ditch.count()!=9: return
	if data.size()==4:
		works.restore(c,self,data[3])
		restore_regular(c,data[0])
		if job<0 and data[1] is int and works.unlocked(c,data[1]) and data[2] is Array:
			begin(c,data[1])
			replay(c,data[2])
	else: restore_regular(c,data)

func restore_regular(c,data):
	if c.ditch.count()!=9 or not data is Array or data.size() not in [3,7,10,13,14]: return
	if not data[1] is int or data[1] not in range(-1,12 if data.size()==14 else 6) or not data[2] is Array: return
	var extended: bool = data.size()>=7
	if extended and (not data[3] is int or not allowed(c,data[3]) or (data[3]>=3 and data.size()<10) or (data[3]>=6 and data.size()<13)): return
	var slots := [0,4,5,7,8,9,10,11,12].slice(0,1 if not extended else mini(9,data.size()-4))
	for slot in slots:
		if not data[slot] is Array or data[slot].size()!=6: return
		for score in data[slot]:
			if not score is int or score<0: return
	if extended: separate_records()
	for mode in slots.size():
		if not allowed(c,mode): continue
		fleet = mode
		var results: Array = data[slots[mode]]
		for i in 6:
			if not results[i]: continue
			begin(c,i)
			if results[i]>=par: record(results[i])
	fleet = data[3] if extended else 0
	if data.size()==14:
		var valid := fair.restore(c,data[13])
		if data[1]>=6 and (not valid or not fair.permits(c,data[1],fleet)):
			begin(c,-1)
			return
	begin(c,data[1])
	if job<0: return
	if fleet in [1,2] and data[6] is int and data[6]==4: current = 4
	replay(c,data[2])

func replay(c,runs: Array):
	for to in runs:
		var groups := choices(c,state)
		if not to is int or not groups.has(to):
			begin(c,-1)
			return
		state = groups[to]
		if home(state):
			begin(c,-1)
			return
		history.append(to)

func riders(after: Array,before := state) -> String:
	var names := []
	var back: bool = fleet>=6 and after[4]!=shuttle.other(before[4])
	var bus := shuttle.boarding(ROUTES[job],before,back) if fleet>=3 else 0
	for i in 3:
		if not bus&(1<<i) and after[i+1]!=before[i+1]: names.append(GUESTS[i])
	return ", ".join(names) if names else "Empty coach"

func arrive(c,actual: int,notes: Array):
	if job<0 or pending<0: return
	var to := pending
	pending = -1
	if actual!=line(c,origin_for(to),to%4): return
	if plan.steps:
		if plan.steps.front()==to: plan.steps.pop_front()
		else: plan.clear()
		if not plan.steps: plan.editing = false
	if to&16: lender = c.winter.supplied[fleet-1]
	var after: Array = choices(c,state)[to]
	c.report = riders(after)+"    •    "+STOPS[origin_for(to)]+" to "+STOPS[to%4]
	var back := bool(to&REVERSE)
	var bus := shuttle.boarding(ROUTES[job],state,back) if fleet>=3 else 0
	if fleet>=3:
		shuttle.leg = [state[4],after[4],shuttle.roster(self,bus)]
		notes.append(shuttle.describe(self,state,back))
		shuttle.reverse = false
	# Capture the leg before the evening resets, including its last rider.
	for i in 3:
		var index: int = after[i+1]
		if bus&(1<<i) or index==state[i+1]: continue
		var path: Array = ROUTES[job][i]
		aboard.append([i,job,to%4,path[index+1] if index+1<path.size() else -1])
	state = after
	history.append(to)
	hint = -1
	if home(state):
		if job>=works.FOUNDERS:
			works.record(job,history.size(),par)
			notes.append("Last coach → Keepsake cabinet    /    7 for a reunion trip")
			notes.append(STOPS[job-works.FOUNDERS]+" local    •    +$%d when both bookings go here"%works.local_fee(job-works.FOUNDERS))
		elif job>=works.FIRST:
			works.record(job,history.size(),par)
			var buyer := (job-works.FIRST)/3
			var host: int = buyer if buyer in c.built else c.outings.terminal(c)
			var carving: String = preload("res://evening_carving.gd").NAMES[job-works.FIRST]
			notes.append(carving+"    •    Visit "+STOPS[host]+" and press Shift E")
			var extra := works.premium(job-works.FIRST)
			notes.append("Season tickets    •    +$%d "%extra+("on the partner line" if job%3 else "on each partner line"))
		elif job>=6: fair.record(fleet-6,history.size())
		else: record(history.size())
		notes.append(LETTERS[job])
		c.report = TITLES[job]+"    /    %d trains    •    "%history.size()+("Gold" if history.size()==par else "All home")
		if job in range(6,works.FIRST):
			c.report += "    /    Fair %d of 6"%fair.nights.size()
			if fair.nights.size()==6: notes.append("Lantern Fair    /    %d trains    •    +$%d passenger fares"%[fair.total(),fair.fee()])
		begin(c,-1)
	notes.append(c.report)

func start(ui,index: int):
	if not available(ui.s.council): return
	if index>=works.FIRST and not works.unlocked(ui.s.council,index): return
	if index in range(6,works.FIRST) and not fair.permits(ui.s.council,index,fleet): return
	var leaving := job in range(6,works.FIRST) and index<0
	var leaving_works := job>=works.FIRST and index<0
	begin(ui.s.council,index)
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("works_evenings" if leaving_works else "lantern_fair" if leaving else "last_coach")

func send(ui,action: int):
	var c = ui.s.council
	if job<0 or not available(c) or ui.s.done&3 or pending>=0 or not choices(c,state).has(action): return
	pending = action
	ui.chapter.board.choose(ui,line(c,origin_for(action),action%4))
	if not ui.game.driver: pending = -1

func orient(action: int):
	current = 4 if action&16 else 0
	shuttle.reverse = bool(action&REVERSE)

func key(ui,code: int):
	var c = ui.s.council
	if not available(c): return
	if code==KEY_T and job<0:
		ui.open("works_evenings")
		return
	if code==KEY_F and job<0:
		ui.open("lantern_fair")
		return
	if code==KEY_B:
		if job<0: ui.open("brigade_coach")
		elif fleet>=6:
			shuttle.reverse = not shuttle.reverse
			hint = -1
			ui.open("last_coach")
		return
	if code==KEY_G and job<0 and c.ditch.night.best.max():
		ui.open("garden_shuttle")
		return
	if code==KEY_R:
		if job<0:
			if not c.winter.trials.medals:
				if c.winter.supplied.size()==3: ui.open("express_trials")
				return
			separate_records()
			fleet = 1 if fleet>=3 else (fleet+1)%3
			while not allowed(c,fleet): fleet = (fleet+1)%3
		elif fleet in [1,2]:
			current = 4-current
			hint = -1
		ui.open("last_coach")
		return
	var to := code-KEY_1
	if job<0:
		if to in range(6): start(ui,to)
	elif plan.editing or code==KEY_P:
		plan.key(ui,code)
	elif code==KEY_H:
		hint = solve(c,state)[1]
		orient(hint)
		ui.open("last_coach")
	elif to>=0 and not ui.s.done&3:
		var options := departures(c).keys()
		if to>=options.size(): return
		send(ui,options[to])

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading(("Works evening    /    " if job>=works.FIRST else "Lantern Fair    /    "+STOPS[fleet-6]+"    /    " if job>=6 else "Last coach    /    ")+("Six evenings" if job<0 else TITLES[job]))
	if not available(c):
		ui.copy("Finish the garden and any active service to take the visitors home.")
	elif job<0:
		ui.copy("Bring the gardeners home after their errands. Each fleet keeps its own records. The first finish each evening adds $1 to passenger fares.")
		var tools := HBoxContainer.new()
		ui.sheet.add_child(tools)
		if c.ditch.night.best.max():
			var name := "Garden shuttles"
			if fleet in range(3,6):
				shuttle.configure(c,fleet-3)
				name = "Shuttle    /    "+STOPS[shuttle.route[0]]+" ⇄ "+STOPS[shuttle.route[1]]
			ui.button(tools,"G    "+name,key.bind(ui,KEY_G),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var base: String = "Brigade" if fleet<6 else STOPS[fleet-6]+" brigade"
		ui.button(tools,"B    "+base,key.bind(ui,KEY_B),ui.RED if fleet>=6 else ui.GREEN)
		if c.winter.trials.medals:
			var loan := "Switch to a relief coach" if fleet>=3 else "One coach    /    Add a relief coach"
			if fleet in [1,2]:
				loan = STOPS[c.winter.supplied[fleet-1]]+" relief    /    "+("%d seats"%relief_seats(c))+"    •    Change fleet"
			ui.button(tools,"R    "+loan,key.bind(ui,KEY_R),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif c.winter.supplied.size()==3:
			ui.button(tools,"R    Earn a relief coach    /    Express trials",key.bind(ui,KEY_R),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var runs: Array = scores[fleet] if scores else best
		var awards: Array = stars[fleet] if stars else gold
		for i in 6:
			var result := "New fleet" if best[i] else "New"
			if runs[i]:
				result = ("Gold" if awards[i] else "Best")+"    %d trains"%runs[i]
			ui.button(ui.sheet,"%d    %s    /    %s"%[i+1,TITLES[i],result],start.bind(ui,i),ui.RED if i==runs.find(0) else ui.GREEN)
		if not 0 in best:
			ui.sheet.add_theme_constant_override("separation",4)
			ui.button(ui.sheet,"F    Lantern Fair    /    "+("%d of 6 nights"%fair.nights.size() if fair.ready(c) else "Finish the brigade drills"),key.bind(ui,KEY_F),ui.RED)
	elif plan.editing:
		plan.page(ui)
	else:
		show_tickets(ui,state,true)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,"P    Plan trips",key.bind(ui,KEY_P),ui.GREEN)
		ui.button(row,"H    Hint",key.bind(ui,KEY_H),ui.INK)
		ui.button(row,"Restart evening",start.bind(ui,job),ui.INK)
		ui.button(row,"Abandon evening",start.bind(ui,-1),ui.INK)
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	if job<0 and available(c): ui.button(links,"T    Works evenings",key.bind(ui,KEY_T),ui.GREEN)
	if c.markets.available(c):
		ui.button(links,"Market days",ui.open.bind("market_days"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ui.game.headgate and ui.game.headgate.cabinet.selected>=0:
		ui.button(links,ui.game.headgate.cabinet.invitation(),ui.game.headgate.cabinet.visit.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(links,"Valley council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func show_tickets(ui,at: Array,editable: bool):
	var c = ui.s.council
	var origin: int = at[current]
	if not plan.editing: ui.label(ui.sheet,("Relief at " if current else "Main at " if fleet else "Coach at ")+STOPS[origin]+"    •    %d trains run    /    Gold in %d"%[history.size(),par],20,ui.GREEN,true)
	if editable and fleet>=6:
		var other := shuttle.other(at[4],not shuttle.reverse)
		var riders_next := shuttle.roster(self,shuttle.boarding(ROUTES[job],at,not shuttle.reverse))
		var split := HBoxContainer.new()
		ui.sheet.add_child(split)
		ui.label(split,shuttle.describe(self,at,shuttle.reverse),17,ui.GREEN,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(split,"B    Switch to "+STOPS[other]+"    /    "+riders_next,key.bind(ui,KEY_B),ui.INK)
	elif editable and fleet>=3:
		ui.label(ui.sheet,shuttle.describe(self,at),17,ui.GREEN,true)
	elif editable and fleet:
		var other: String = "Main" if current else "Relief"
		ui.button(ui.sheet,(("Relief" if current else "Main")+" at "+STOPS[origin]+"    /    " if plan.editing else "")+"R    Switch to "+other+" at "+STOPS[at[4-current]],key.bind(ui,KEY_R),ui.INK)
	elif job>=works.FIRST:
		ui.label(ui.sheet,works.rule(self,at[4]),17,ui.GREEN,true)
	elif not plan.editing:
		ui.copy("Each ticket starts where its owner waits. Choose who boards for the next stop or run empty to fetch someone.")
	for i in 3:
		var path: Array = ROUTES[job][i]
		var stops := []
		for town in path.slice(at[i+1]): stops.append(STOPS[town])
		var waiting: bool = path[at[i+1]]==origin and stops.size()>1
		ui.label(ui.sheet,GUESTS[i]+"    /    "+"   →   ".join(stops)+("    •    Home" if stops.size()==1 else ""),18,ui.RED if waiting else ui.INK,true)
	if not editable: return
	if plan.editing:
		if not fleet or fleet>=3: ui.label(ui.sheet,"Add a train from "+STOPS[origin],17,ui.GREEN,true)
	elif job>=works.FOUNDERS: ui.copy(works.RULES[job-works.FOUNDERS])
	elif job>=works.FIRST: ui.copy("Other trips seat one. "+("The timetable advances even when you run empty." if job%3==0 else "The extra coach moves only when you drive it between the partners."))
	elif fleet>=6: ui.copy("The brigade boards first. Choose your train below. Both leave at once.")
	elif fleet>=3: ui.copy("The shuttle boards first and reverses each trip. Choose the train’s destination below.")
	elif fleet: ui.copy("Both coaches stay where you leave them. Three works in the lending town give the relief coach a third seat.")
	else: ui.copy("Three works add a seat on arrivals, four on departures. The winter express adds one each way. Three seats maximum.")
	var groups := {}
	add_choices(c,at,current,groups,shuttle.reverse)
	var options := groups.keys()
	var focus := hint
	if focus<0:
		for option in options:
			if riders(groups[option],at)!="Empty coach":
				focus = option
				break
	for to in 4:
		if to==origin: continue
		var count := relief_seats(c) if current else seats(c,origin,to)
		if job>=works.FIRST: count = 3 if works.carries(job,at[4],origin,to) else 1
		var line_row := HBoxContainer.new()
		ui.sheet.add_child(line_row)
		var title = ui.label(line_row,STOPS[to]+"   /   %d "%count+("seat" if count==1 else "seats"),16,ui.INK)
		title.custom_minimum_size.x = 210
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		for action in options:
			if action%4!=to: continue
			var n := options.find(action)
			var text := "%d    "%(n+1)+riders(groups[action],at)
			var b = ui.button(line_row,text,key.bind(ui,KEY_1+n),ui.RED if hint==action else ui.GREEN)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if focus==action: b.name = "CoachHint"
