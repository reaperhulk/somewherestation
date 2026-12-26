extends RefCounted

const SITES = preload("res://service_plans.gd").SITES
const Contract = preload("res://home_contract.gd")
var order := []
var undo := []

func open(ui):
	order = ui.chapter.board.planner.draft.duplicate()
	undo.clear()
	ui.open("supply_plan")

# Compare one contracted run immediately before each remaining opening.
# A newly built workshop can affect only subsequent deliveries.
static func timeline(sites: Array,town: int,first: int) -> Array:
	var loads := []
	var total := 0
	var count := 0
	for i in 9:
		var rate := Contract.load_for_count(count) if i>=first else 0
		loads.append(rate)
		total += rate
		if sites[i]==town: count += 1
	return [total,loads]

static func earliest(c,town: int) -> int:
	if c.contract and c.Contract.supplier(c)!=town and not c.Contract.can_sign(c):
		return 3*(c.contract_round+1)
	return c.built.size()

# Search at most 64 orders with identical town totals. Break ties by
# fewest moves, then preserve earlier sites (high bits) on equal scores.
static func improve(sites: Array,base: int,town: int,locked: int,first: int) -> Array:
	var best := sites
	var score: int = timeline(sites,town,first)[0]
	var edits := 0
	for mask in range(1,64):
		var candidate := sites.duplicate()
		var changes := 0
		for j in 6:
			if not mask&(32>>j): continue
			var slot: int = SITES[j]
			if slot<locked:
				candidate.clear()
				break
			candidate[slot] = 3-base-candidate[slot]
			changes += 1
		if not candidate or candidate.count(town)!=sites.count(town): continue
		var value: int = timeline(candidate,town,first)[0]
		if value>score or (value==score and changes<edits):
			score = value
			edits = changes
			best = candidate
	return best

func key(ui,code: int):
	var p = ui.chapter.board.planner
	var c = ui.s.council
	var revised := order.duplicate()
	if code in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
		if code!=KEY_ESCAPE and order!=p.draft:
			p.remember()
			for j in 6:
				if p.draft[SITES[j]]!=order[SITES[j]]: p.service_edits.append(str(j+1))
			p.draft = order.duplicate()
		ui.open("works_plan")
		return
	if code==KEY_Z:
		if undo.is_empty(): return
		order = undo.pop_back()
	elif code in [KEY_L,KEY_R]:
		var town: int = (p.base+(1 if code==KEY_L else 2))%3
		revised = improve(order,p.base,town,c.built.size(),earliest(c,town))
	elif code in range(KEY_1,KEY_7):
		var slot: int = SITES[code-KEY_1]
		if slot<c.built.size(): return
		revised[slot] = 3-p.base-revised[slot]
	else: return
	if code!=KEY_Z:
		if revised==order: return
		undo.append(order)
		order = revised
	ui.open("supply_plan")

func page(ui):
	var p = ui.chapter.board.planner
	var c = ui.s.council
	var locked: int = c.built.size()
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Supply runs    /    "+c.NAMES[p.base])
	ui.copy("Each row assumes one bonus load before each opening, starting as soon as that supplier is available. Compare the totals separately. A dash means built or locked.")
	var grid := GridContainer.new()
	grid.columns = 11
	grid.add_theme_constant_override("h_separation",4)
	ui.sheet.add_child(grid)
	for text in ["Before work","1","2","3","4","5","6","7","8","9","Total"]:
		var label = ui.label(grid,text,16,ui.INK,true)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 46
	ui.label(grid,"Build in",16,ui.INK,true)
	for i in 9:
		var j: int = SITES.find(i)
		var town: int = order[i]
		var color: String = ui.INK if town==p.base else (ui.GREEN if town==(p.base+1)%3 else ui.RED)
		var title: String = ["RB","CW","SB"][town]
		if j>=0 and i>=locked: title += "\n"+str(j+1)
		var b = ui.button(grid,title,key.bind(ui,KEY_1+j),color)
		b.disabled = j<0 or i<locked
		b.tooltip_text = c.NAMES[town]+"    /    "+c.WORKS[town][order.slice(0,i).count(town)]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.label(grid,"",16)
	var options := []
	var gains := []
	for j in 2:
		var town: int = (p.base+1+j)%3
		var first := earliest(c,town)
		var row := timeline(order,town,first)
		var best := improve(order,p.base,town,locked,first)
		var plus: int = timeline(best,town,first)[0]-row[0]
		var title: String = c.NAMES[town]+("  ✓" if c.contract and Contract.supplier(c)==town else "")
		ui.label(grid,title,16,ui.INK,true)
		for i in 9:
			var amount: int = row[1][i]
			var cell = ui.panel(grid,("325c53" if not j else "8e422c") if amount else "786d5b",8)
			var label = ui.label(cell,"+%d"%amount if amount else "–",16,ui.HONEY if amount>1 else ui.CREAM,true)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ui.label(grid,str(row[0]),18,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var line: String = c.NAMES[Contract.line_for(town)]
		gains.append(plus)
		var goods: String = "hand" if town==2 and plus==1 else c.GOODS[town]
		options.append(["L","R"][j]+"    "+c.NAMES[town]+"    •    "+line+"\n"+("Gain %d "%plus+goods if plus else "Best order at this split"))
	ui.copy("1–6 change towns. L or R reorders future sites for more supplies with the same town totals. Check the first workplace and trade before keeping changes.")
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	for i in 2:
		var b = ui.button(tools,options[i],key.bind(ui,[KEY_L,KEY_R][i]),ui.RED if i else ui.GREEN)
		b.disabled = not gains[i]
		b.add_theme_color_override("font_disabled_color",Color(ui.CREAM))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.label(ui.sheet,"RB   Red Bluff    •    CW   Cottonwood    •    SB   Silver Bend    /    "+c.Bids.terms(order),15,ui.GREEN,true)
	var actions := HBoxContainer.new()
	ui.sheet.add_child(actions)
	for i in 3:
		var b = ui.button(actions,["Z    Undo","Esc    Cancel","Return    Keep in draft"][i],key.bind(ui,[KEY_Z,KEY_ESCAPE,KEY_ENTER][i]),ui.GREEN if i==2 else ui.INK)
		b.disabled = i==0 and undo.is_empty()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
