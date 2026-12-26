extends RefCounted

# The draft remembers two sites and a workplace destination. Resolve
# the second timetable only once the first bill has actually been paid.
var draft := []
var offers := []
var approach := []
var before := []
var preview := false
var wagons := false
var store := false
var base

static func valid(c,data) -> bool:
	return not c.built and c.home>=0 and data is Array and data.size() in [3,4] and (data.size()==3 or data[3] in [0,1]) and data.all(func(i): return i is int and i in range(3)) and data[0]==c.goal() and data[1]!=c.home and data[2]!=data[0] and (not c.sites or c.sites[1]==data[1])

static func copy(c):
	var v = c.get_script().new()
	v.home = c.home
	v.built = c.built.duplicate()
	v.stock = c.stock.duplicate()
	v.charge = c.charge
	v.contract = c.contract
	v.contract_source = c.contract_source
	v.plans.partner = c.plans.partner
	v.plans.loaded = c.plans.loaded
	v.plans.copy_roads(c.plans)
	v.plans.visits = c.plans.visits.duplicate()
	v.plans.host = c.plans.host
	v.first.restore(v,[c.first.target,c.first.reserve,c.first.last,c.first.seals])
	v.orders.sent = c.orders.sent.duplicate(true)
	v.orders.returns = c.orders.returns.duplicate()
	v.feeders = c.feeders.duplicate()
	v.letters.choices = c.letters.choices.duplicate(true)
	v.market.trees = c.market.trees.duplicate()
	v.market.water = c.market.water.duplicate()
	v.market.ribbons = c.market.ribbons
	v.troupe.shows = c.troupe.shows.duplicate(true)
	return v

static func state(v) -> Array:
	return [v.stock,v.charge,v.plans.loaded,v.plans.visits,v.plans.host,v.first.reserve,v.first.last,v.market.water,v.market.ribbons]

static func apply_state(v,a: Array):
	v.stock = a[0].duplicate()
	v.charge = a[1]
	v.plans.loaded = a[2]
	v.plans.visits = a[3].duplicate()
	v.plans.host = a[4]
	v.first.reserve = a[5]
	v.first.last = a[6]
	v.market.water = a[7]
	v.market.ribbons = a[8]

# One stop of each local type supplies at least two units. Six runs
# always suffice for the second bill of 6 / 3 / 3 with a home bonus.
static func schedule(c,second: int,destination: int) -> Dictionary:
	var v = copy(c)
	v.first.assign(v,destination)
	var queue := [[state(v),[]]]
	var seen := {}
	var preferred := [v.first.trial_line(v),v.built[0],second,0,1,2,3,4,5]
	var lines := []
	for line in preferred:
		if line not in lines: lines.append(line)
	for item in queue:
		apply_state(v,item[0])
		var key: Array = item[0].duplicate()
		key[0] = v.missing(second)
		if not key[0].max():
			var left: Array = v.stock.duplicate()
			var bill: Array = v.price(second)
			for i in 3: left[i] -= bill[i]
			return {"path":item[1],"left":left}
		if seen.has(key) or item[1].size()==6: continue
		seen[key] = true
		for line in lines:
			apply_state(v,item[0])
			v.arrive({"celebrated":true},v.LINES[line],[])
			if v.home==1: v.market.arrive(v,line,[])
			queue.append([state(v),item[1]+[line]])
	return {}

static func install(c,choice: Array):
	c.prioritize(choice[1])
	c.first.assign(c,choice[2])
	c.shift.future = choice[3] if choice.size()==4 else -1
	c.opening = schedule(c,choice[1],choice[2]).path
	c.report = c.name_for(c.goal())+" next    •    "+c.first.TITLES[choice[0]]+" serves "+c.NAMES[c.first.target]

func open(ui):
	var g = ui.chapter.board.guide
	var s = ui.s
	preview = ui.page=="home_preview"
	var v
	if preview:
		if s.council.home>=0: return
		var plan = g.get_script().new()
		plan.town = g.town
		plan.target = g.target
		plan.route = g.route.duplicate() if not g.today else []
		v = plan.rehearsal(s)
		if v.missing(g.target).max():
			plan.route = plan.suggest(s)
			v = plan.rehearsal(s)
		approach = plan.route
		var cost: Array = v.price(g.target)
		for i in 3: v.stock[i] -= cost[i]
		v.built.append(g.target)
	else:
		if s.council.built.size()!=1: return
		v = s.council
	wagons = false
	store = false
	base = copy(v)
	before = v.stock.duplicate()
	offers.clear()
	var first: int = v.built[0]
	for second in [first,3-first-v.home]:
		for destination in [v.home,3-first-v.home]:
			var offer := schedule(v,second,destination)
			offer.choice = [first,second,destination]
			offers.append(offer)
	ui.open("opening_pair")

func key(ui,code: int):
	if ui.page!="opening_pair": return
	var g = ui.chapter.board.guide
	var c = ui.s.council
	if code==KEY_F or (wagons and code==KEY_ESCAPE):
		wagons = not wagons
		store = false
		ui.open("opening_pair")
		return
	if wagons and code==KEY_R:
		store = not store
		ui.open("opening_pair")
		return
	if code==KEY_ESCAPE:
		ui.open("home_preview" if preview else "council")
		return
	var i := code-KEY_1
	if i not in range(8 if wagons else 4): return
	var choice: Array = offers[i%4].choice.duplicate()
	if wagons: choice.append(i/4)
	if preview:
		g.today = false
		g.route = approach.duplicate()
		draft = choice.duplicate()
		if g.sites: g.sites[1] = draft[1]
		ui.open("home_preview")
	else:
		install(c,choice)
		ui.game.store_progress()
		ui.game.refresh()
		ui.close()

func route(c,path: Array) -> String:
	var names := []
	for line in path: names.append(c.NAMES[line])
	return " → ".join(names) if path else "Supplies ready"

func page(ui):
	if wagons:
		forecast(ui)
		return
	var c = ui.s.council
	var first: int = offers[0].choice[0]
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Two works    /    "+c.WORKS[first][0]+" first")
	if preview: ui.copy("After the night train    •    "+route(c,approach))
	var stores: String = c.quantities(before) if before.max() else "Empty stores"
	ui.label(ui.sheet,("After the first bill" if preview else "In store now")+"    /    "+stores,17,ui.GREEN,true)
	var both: bool = base.first.paired(base)
	ui.copy(c.first.BOTH[first] if both else c.first.STORY[first]).custom_minimum_size.x = 824
	for group in 2:
		var second: int = offers[2*group].choice[1]
		var name: String = c.WORKS[second][1-group]
		var title := "Guild    /    " if not group else "Co-op    /    "
		var change: String = "Opens "+preload("res://mesa_line.gd").NAMES[first] if not group else "Both towns share spring seats"
		ui.label(ui.sheet,title+name+" in "+c.NAMES[second]+"    •    "+change,18,ui.GREEN,true)
		ui.label(ui.sheet,"Trade    •    "+c.Bids.terms([first,second])+"    /    "+c.water.promise([first,second])+("    •    One crew for both wagons" if not group else "    •    Train both crews for +2"),15,ui.INK)
		for j in 2:
			var i := 2*group+j
			var row: Dictionary = offers[i]
			var chosen: bool = draft.slice(0,3)==row.choice if preview else c.goal()==second and c.first.target==row.choice[2]
			var label: String = "%d    "%(i+1)+("Priority " if both else "Serve ")+c.NAMES[row.choice[2]]+"    /    "+route(c,row.path)
			var leftover: String = c.quantities(row.left) if row.left.max() else "Empty"
			label += "    •    Left    "+leftover
			var b = ui.button(ui.sheet,label,key.bind(ui,KEY_1+i),ui.RED if chosen else ui.GREEN)
			b.add_theme_font_size_override("font_size",16)
	ui.copy("Pick a draft to review. The second route updates when the first work opens." if preview else "Choose a route to assign the workplace and plan the second work. No trains leave yet.")
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	ui.button(footer,"F    Compare wagons for work 3",key.bind(ui,KEY_F),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Esc    Back",key.bind(ui,KEY_ESCAPE),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Carry charge, stage, clock and reserve changes across both bills.
# The forecast uses ordinary departures, without optional packing bonuses.
func deliver(v,line: int):
	v.arrive({"celebrated":true},v.LINES[line],[])
	if v.home==1: v.market.arrive(v,line,[])

func wagon_run(row: Dictionary,ticket: int,divert: bool) -> Dictionary:
	var v = copy(base)
	v.first.assign(v,row.choice[2])
	for line in row.path: deliver(v,line)
	v.stock = row.left.duplicate()
	v.built.append(row.choice[1])
	v.shift.ticket = ticket
	var path := [v.shift.next(v)]
	deliver(v,path[0])
	v.shift.shop.diverted = divert
	path.append(v.shift.next(v))
	deliver(v,path[1])
	return {"path":path,"need":v.missing(v.home),"stock":v.stock}

func forecast(ui):
	var c = base
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Work 3    /    "+c.WORKS[c.home][0]+" in "+c.NAMES[c.home])
	ui.copy("Choose 1–8 to reserve a wagon. Compare supplies still needed after both trains. The estimate uses regular bills and no packing bonus.").custom_minimum_size.x = 800
	var grid := GridContainer.new()
	grid.columns = 3
	ui.sheet.add_child(grid)
	var both: bool = c.first.paired(c)
	for label in ["Work 2    /    Priority" if both else "Work 2    /    Serve","First wagon","Second wagon"]:
		ui.label(grid,label,17,ui.GREEN,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 4:
		var offer: Dictionary = offers[i]
		var choice: Array = offer.choice
		var project: String = ("Guild" if i<2 else "Co-op")+"    /    "+c.NAMES[choice[1]]
		ui.label(grid,project+("\nPriority " if both else "\nServe ")+c.NAMES[choice[2]],16,ui.INK,true)
		for ticket in 2:
			var run := wagon_run(offer,ticket,store)
			var number := 1+i+4*ticket
			var chosen: bool = draft==choice+[ticket] if preview else c.goal()==choice[1] and c.first.target==choice[2] and c.shift.future==ticket
			var need: String = "Need "+c.quantities(run.need) if run.need.max() else "Ready to build"
			var b = ui.button(grid,"%d    "%number+route(c,run.path)+"\n"+need,key.bind(ui,KEY_1+number-1),ui.RED if chosen else ui.GREEN)
			b.add_theme_font_size_override("font_size",16)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.tooltip_text = route(c,offer.path)+" before work 2. After the wagon, "+c.quantities(run.stock)+" in store."
	ui.copy("Store preview only. After loading, press R in the shift to spend one supply and open the store. Booking here reserves the normal run." if store else "Press R to compare opening the company store on the second train. You can change or cancel a reservation in Council → F before loading.")
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	ui.button(footer,"R    "+("Regular deliveries" if store else "Preview store runs"),key.bind(ui,KEY_R),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Esc    Two works",key.bind(ui,KEY_ESCAPE),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
