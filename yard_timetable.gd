extends "res://winter_board.gd"

const Guide = preload("res://engine_route.gd")
var worker := Thread.new()
var offers := []
var trade := {}
var choices := []
var choice := 0
var cursor := 0
var previous: Button
var following: Button
var commit: Button
var comparison: Label
var labels := []
var positions := []
var orders := []
var steps := []

# A solver can read the prepared graph without touching any live wagon,
# passenger, plan or credit. The lookup tables are immutable during the search.
func snapshot():
	var w = yard.get_script().new()
	for field in ["trade_stops","sister_slots","relay","reunion","bay","builders","stage_swaps","store_slots","sizes","goal","offsets","supplied","tracks","prices","distances"]:
		w.set(field,yard.get(field).duplicate())
	for field in ["reach","star_used","loading_stops","paired_bay","job","siding","engine_used","clock_used","credit","workshop_used","pact_partner","teamsters"]:
		w.set(field,yard.get(field))
	return {"built":c.built.duplicate(),"plans":{"partner":c.plans.partner,"host":c.plans.host},"winter":w}

static func solve(model) -> Array:
	var best := Guide.new()
	best.find(model,true)
	var result := [best]
	if model.winter.credit:
		var safe = best
		if not best.keep&Guide.GOLD:
			safe = Guide.new()
			safe.find(model,true,true)
		result.append(safe)
	return result

func begin(desk,preview := {}):
	name = "YardTimetable"
	ui = desk
	c = ui.s.council
	trade = preview
	yard = trade.yard if trade else c.winter
	start_tags()
	at = yard.tracks
	ui.sheet.add_theme_constant_override("separation",6)
	if trade:
		ui.heading("Trade routes    /    "+yard.TARGETS[yard.job])
		ui.copy("Try each partner before sending "+c.orders.shipment(yard.job,c.orders.sent[yard.job].size()).to_lower()+". Use the arrows to follow the wagons.").custom_minimum_size.x = 856
	else:
		ui.heading("All crews    /    "+yard.TARGETS[yard.job])
		ui.copy("Use the yard before sending trains. Only departures take a day or board passengers. The forecast counts freight only.").custom_minimum_size.x = 856
	comparison = ui.label(ui.sheet,"Comparing the sidings…",17,ui.GREEN,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for i in (2 if trade or yard.credit else 1):
		var b = ui.button(row,"Checking routes…",choose.bind(KEY_1+i),ui.GREEN)
		b.disabled = true
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		choices.append(b)
	custom_minimum_size = Vector2(856,181)
	ui.sheet.add_child(self)
	status = ui.label(ui.sheet,"",17,ui.INK,true)
	schedule = ui.label(ui.sheet,"",16,ui.GREEN,true)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	previous = ui.button(tools,"←    Previous",choose.bind(KEY_LEFT),ui.GREEN)
	following = ui.button(tools,"→    Next",choose.bind(KEY_RIGHT),ui.GREEN)
	commit = ui.button(tools,"First move",choose.bind(KEY_ENTER),ui.RED)
	commit.size_flags_horizontal = SIZE_EXPAND_FILL
	for b in [previous,following,commit]: b.disabled = true
	ui.button(tools,"Esc    Back",choose.bind(KEY_ESCAPE),ui.INK)
	if trade:
		ui.copy("This preview leaves the railway untouched. Return to the order to choose a partner. Press A in the winter yard to plan moves.")
		for partner in trade.partners: offers.append(trade.quotes[partner].guide)
		return
	ui.copy("Return applies only the first yard move or queues the first trains. Press A again after they run to update the route.")
	var model = snapshot()
	if worker.start(solve.bind(model))!=OK: offers = solve(model)

func _exit_tree():
	if worker.is_started(): worker.wait_to_finish()

func _process(_delta):
	if worker.is_started():
		if worker.is_alive(): return
		offers = worker.wait_to_finish()
	set_process(false)
	for i in choices.size():
		var g = offers[i]
		var label := "1    Fewest trains" if not i else "2    No gold shunt"
		if trade: label = str(i+1)+"    "+c.NAMES[trade.partners[i]]
		var n: int = g.route.size()-g.trains
		choices[i].text = label+"    /    %d %s    •    %d %s"%[g.trains,"train" if g.trains==1 else "trains",n,"yard move" if n==1 else "yard moves"]
		choices[i].disabled = false
	choice = 1 if yard.reserve_gold and yard.credit else 0
	replay()

func _input(event):
	if ui.page=="yard_timetable" and event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT] and not event.is_command_or_control_pressed() and not event.alt_pressed:
		get_viewport().set_input_as_handled()
		choose(event.keycode)

func choose(code: int):
	if ui.page!="yard_timetable": return
	if code==KEY_ESCAPE:
		ui.open("order_offer" if trade else "winter")
		return
	if not labels: return
	if code==KEY_F: follow_tag()
	if code-KEY_1 in range(offers.size()):
		choice = code-KEY_1
		replay()
	elif code in [KEY_LEFT,KEY_RIGHT]:
		cursor = clampi(cursor+(1 if code==KEY_RIGHT else -1),0,labels.size()-1)
		display()
	elif code in [KEY_ENTER,KEY_KP_ENTER]: apply_first()

func replay():
	cursor = 0
	labels = []
	positions = [yard.tracks]
	orders = [yard.ids]
	steps = []
	var g = offers[choice]
	if trade: yard.trade_stops[yard.job] = trade.base | (1<<trade.partners[choice])
	var left: int = yard.free_pulls(c)
	var gold := false
	var stops: int = yard.engine_stops(c.built)
	for move in g.route:
		var pos: Array = positions.back()
		if move>=Guide.WORK:
			var other: int = move-Guide.WORK
			orders.append(yard.crew_order(c.built[0],other,orders.back()))
			positions.append(yard.workshop_move(c.built[0],other,pos))
			if other in [yard.SISTERS,yard.SIX]:
				labels.append("Sister towns    /    "+yard.sister_route(c,other))
				steps.append("Sisters ×6" if other==yard.SIX else "Sisters ×4")
				continue
			if other>=yard.RELAY:
				var title := "Relay ×%d"%[3*(other-yard.RELAY+1)]
				labels.append(title+"    /    "+yard.relay_route(c))
				steps.append(title)
				continue
			if other==yard.REUNION:
				labels.append(yard.reunion_route(c))
				steps.append("Reunion")
				continue
			if other in [yard.BAY,yard.DOUBLE_BAY]:
				var number := "6" if other==yard.DOUBLE_BAY else "3"
				labels.append("Bay ×"+number+"    /    "+yard.bay_route(c))
				steps.append("Bay ×"+number)
				continue
			if other==yard.TEAMSTERS:
				labels.append("Teamsters    /    "+yard.team_route(c))
				steps.append("Team")
				continue
			if other==yard.BUILDERS:
				labels.append("Builders    /    "+yard.builders_route(c))
				steps.append("Builders")
				continue
			if other>=yard.STAGE:
				labels.append("Stage    /    "+yard.stage_route(c,other))
				steps.append("Stage")
				continue
			if other==yard.STORE:
				labels.append("Store crew    /    "+yard.store_route(c))
				steps.append("Store")
				continue
			if other==yard.PACT:
				labels.append("Pact with "+c.NAMES[yard.pact_partner]+"    /    Swap rear wagons with "+c.NAMES[yard.job])
				steps.append("Pact")
				continue
			labels.append(c.WORKS[c.built[0]][0]+" with "+c.NAMES[other]+"    /    "+c.first.WINTER[c.built[0]])
			steps.append("Crew")
		elif move>=Guide.PULL:
			var slot: int = move-Guide.PULL
			var town: int = yard.goal[slot]
			var token: int = yard.pull_source(left,stops,town,c.plans.host)
			left &= ~token
			var source: String = {Guide.LOAN:"Engine",Guide.STAR:"★ Loading crew",Guide.CLOCK:"Clock",Guide.GOLD:"Gold"}[token]
			if token==Guide.GOLD: gold = true
			orders.append(yard.pull_order(orders.back(),town,slot-yard.offsets[town]))
			positions.append(yard.front(pos,town,slot-yard.offsets[town]))
			labels.append(source+" pull at "+c.NAMES[town]+"    /    Bring "+yard.LOADS[yard.job][pos[slot]].to_lower()+" to the front")
			steps.append("★ Crew" if token==Guide.STAR else source)
		else:
			var line: int = move%Guide.SHUNT
			orders.append(yard.step(orders.back(),line))
			positions.append(yard.step(pos,line))
			if move>=Guide.SHUNT:
				var free: bool = line==yard.siding
				if not free: gold = true
				labels.append(("Partner" if free else "Gold")+" shunt at "+c.NAMES[line]+"    /    Lead wagon to the rear")
				steps.append("Shunt" if free else "Gold")
			else:
				labels.append("Drive "+c.NAMES[line]+"    /    "+("Lead wagon to the rear" if line<3 else "Swap two pairs" if yard.width(line)==2 else "Swap the leads"))
				steps.append(str(line+1))
	comparison.text = "Trains with partner shunts    %d    /    With all crews    %d"%[g.ordinary,g.trains]
	if trade: comparison.text = "Engine alone    %d    /    All crews    %d    •    Engine sidings    %s"%[trade.quotes[trade.partners[choice]].engine,g.trains,yard.engine_names(c)]
	if yard.credit: comparison.text += "    •    "+("Uses gold" if gold else "No gold spent")
	for i in choices.size():
		choices[i].get_theme_stylebox("normal").bg_color = Color(ui.RED if i==choice else ui.GREEN)
	commit.text = "Return    Review order" if trade else "Return    "+first_action()
	commit.disabled = false
	display()
	commit.grab_focus()

func first_action() -> String:
	var n := 0
	for move in offers[choice].route:
		if move>=Guide.SHUNT: break
		n += 1
	if n: return "Queue %d "%n+("train" if n==1 else "trains")
	return labels[0].split("    /")[0]

func display():
	tags = [orders[cursor],orders[cursor+1]]
	prior_rows = positions[cursor]
	at = positions[cursor+1]
	left_title = "Before move %d"%(cursor+1)
	right_title = "After move %d"%(cursor+1)
	status.text = "Move %d of %d    •    "%[cursor+1,labels.size()]+labels[cursor]
	var parts := []
	for i in steps.size():
		if absi(i-cursor)<=4: parts.append("[ "+steps[i]+" ]" if i==cursor else steps[i])
	schedule.text = ("…   " if cursor>4 else "")+"  →  ".join(parts)+("   …" if cursor+5<steps.size() else "")
	previous.disabled = cursor==0
	following.disabled = cursor==labels.size()-1
	queue_redraw()

func highlighted(_column: int,row: int,index: int) -> bool:
	var i: int = yard.offsets[row]+index
	return prior_rows and prior_rows[i]!=at[i]

func apply_first():
	if trade:
		var partner: int = trade.partners[choice]
		ui.open("order_offer")
		ui.sheet.get_node("TradeForecast").buttons[partner].grab_focus()
		return
	if yard.job<0 or yard.plan or not c.finished() or yard.tracks!=positions.front(): return
	var moves: Array = offers[choice].route
	var first: int = moves.front()
	if first>=Guide.WORK:
		if not yard.call_workshop(c,first-Guide.WORK): return
	elif first>=Guide.PULL:
		var slot := first-Guide.PULL
		var town: int = yard.goal[slot]
		if not yard.pull(c,town,slot-yard.offsets[town]): return
	elif first>=Guide.SHUNT:
		yard.plan = [first-Guide.SHUNT]
		if not yard.shunt(c):
			yard.plan.clear()
			return
	else:
		for line in moves:
			if line>=Guide.SHUNT: break
			yard.plan.append(line)
	if first>=Guide.SHUNT: ui.game.play_effect(preload("res://audio/clack.wav"))
	yard.reserve_gold = choice==1 and yard.job>=0 and yard.credit
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("winter")
