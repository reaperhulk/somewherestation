extends HBoxContainer

const Spring = preload("res://spring_sites.gd")
var desk
var towns := []
var picks := []
var selected := -1
var build: Button
var note: Label

static func funded(s) -> Array:
	var c = s.council
	if not s.celebrated or c.needs_fair(s) or c.home<0 or c.built.size()>=9: return []
	var available := []
	for town in c.options():
		if not c.missing(town).max(): available.append(town)
	return available

static func reward(c,town: int) -> String:
	match c.built.size():
		0: return c.first.PROMISE[town]
		1: return ("Guild" if town==c.built[0] else "Co-op")+"    /    "+c.Bids.terms(c.built+[town])
		3,6: return "Night watch    /    "+c.midnight.TOOLS[town]
		4,7: return c.Bids.promise(c.built+[town])
	return ""

static func perk(c,town: int) -> String:
	var supply: String = c.GOODS[town]
	return [
		"Local trains here bring 1 more "+supply+".",
		"Two-stop trains here bring 1 more "+supply+".",
		"Other towns’ locals bring 1 "+supply+" here.",
		"Every train here brings 1 more "+supply+".",
		"All two-stop trains bring 1 more "+supply+".",
		"Every train brings 1 more "+supply+"."
	][c.built.count(town)]

func page(ui):
	desk = ui
	var c = ui.s.council
	name = "WorksChoice"
	towns = c.options()
	ui.heading("Where shall we build?")
	ui.label(ui.sheet,"Work %d of 9    /    In store    •    "%(c.built.size()+1)+ui.chapter.board.inventory(c),17,ui.RED,true)
	ui.sheet.add_child(self)
	add_theme_constant_override("separation",12)
	var available := funded(ui.s)
	for town in towns:
		var panel = ui.panel(self,ui.INK,16)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := VBoxContainer.new()
		panel.add_child(col)
		col.add_theme_constant_override("separation",9)
		var planned: bool = town==c.goal()
		var status := ("    /    Pinned bill" if c.bid_pin else "    /    Planned") if planned else ""
		ui.label(col,c.NAMES[town].to_upper()+status,15,ui.HONEY)
		ui.label(col,c.name_for(town),23,ui.CREAM,true)
		var cost: Array = c.planned_price(town)
		ui.label(col,"Cost    •    "+c.quantities(cost),16)
		ui.label(col,perk(c,town),16,ui.HONEY)
		if not c.built:
			ui.label(col,"Last coach    /    "+c.coach.TITLES[c.coach.works.FOUNDERS+town],16,ui.HONEY)
			var rule = ui.label(col,c.coach.works.RULES[town],15)
			rule.custom_minimum_size.x = 398
			rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if c.built.count(town)==1:
			var mesa = preload("res://mesa_line.gd")
			var gain := [0,0,0]
			gain[town] = mesa.itinerary(c.built).size()+1
			ui.label(col,"New stop    •    "+mesa.NAMES[town]+"    /    +"+c.quantities(gain),16,ui.HONEY)
		elif c.built.count(town)==2 and c.built.size()<8:
			var route := preload("res://mesa_line.gd").itinerary(c.built)
			if route.back()!=town:
				ui.label(col,"Return local    •    Double trade at "+preload("res://mesa_line.gd").NAMES[town],16,ui.HONEY)
		ui.label(col,"Spring    /    "+Spring.consequence(c,town),16,ui.HONEY)
		var benefit = ui.label(col,reward(c,town),16)
		benefit.custom_minimum_size.x = 398
		benefit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		benefit.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if town in available:
			var left := []
			for i in 3: left.append(c.stock[i]-cost[i])
			ui.label(col,"Left over    •    "+(c.quantities(left) if left.max() else "Nothing"),16)
			ui.label(col,"Next bill    /    Still needed",15,ui.HONEY)
			ui.label(col,c.Bids.next_work(c,cost,town),16)
		else:
			ui.label(col,"Short    •    "+c.quantities(c.missing(town)),16)
		var b = ui.button(col,str(picks.size()+1)+"    "+("Select "+c.NAMES[town] if town in available else "Needs supplies"),select.bind(town))
		b.disabled = town not in available
		b.focus_mode = Control.FOCUS_NONE
		picks.append(b)
	note = ui.copy("")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	build = ui.button(row,"",confirm,ui.RED)
	build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"P    Plan spring train",spring,ui.GREEN).disabled = available.is_empty()
	ui.button(row,"Esc    Keep running",ui.close,ui.INK)
	if available: select(c.goal() if c.goal() in available else available.front())
	else: build.disabled = true

func select(town: int):
	if town not in funded(desk.s): return
	selected = town
	var c = desk.s.council
	for i in picks.size():
		picks[i].modulate = Color("ffca81") if towns[i]==town else Color.WHITE
	build.text = "B    "+(desk.chapter.board.job.TITLES[town] if c.needs_job(town) else "Build")+"    /    "+c.name_for(town)
	var warning := ""
	if town!=c.goal():
		warning = "Build here instead of "+c.name_for(c.goal())+"."
		if c.bid_pin: warning += " The pinned bill will clear."
		elif c.partnership or c.opening or c.shift.future>=0: warning += " The opening plan will clear."
	note.text = warning+(" " if warning else "")+("Solve the job before paying." if c.needs_job(town) else "Pay now to build.")

func confirm():
	if desk.page!="works_choice" or selected not in funded(desk.s): return
	var c = desk.s.council
	var board = desk.chapter.board
	var pinned: bool = not c.bid_pin.is_empty() and selected==c.goal()
	var source: int = c.bid_pin[2] if pinned else -1
	var units: int = c.bid_pin[3] if pinned else 0
	if c.needs_job(selected):
		board.job.start(selected,c.built.count(selected)/2,source,units)
		desk.open("works_job")
	else: board.complete(desk,source,units,selected)

func spring():
	if selected in funded(desk.s): desk.open("spring_sites",{"town":selected})

func key(code: int):
	if code==KEY_ESCAPE: desk.close()
	elif code in [KEY_1,KEY_2] and code-KEY_1<towns.size(): select(towns[code-KEY_1])
	elif code==KEY_P: spring()
	elif code==KEY_B: confirm()
