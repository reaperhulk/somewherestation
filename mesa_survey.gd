extends RefCounted

const Line = preload("res://mesa_line.gd")
const FLEX := preload("res://service_plans.gd").SITES
var choices := []
var selected := -1
var origin := ""

# Group the remaining building orders first by the physical line and
# then by the extra freight bay. Keep earlier promises when edits tie.
func compare(base: int,draft: Array,locked: int):
	choices.clear()
	selected = -1
	var grouped := {}
	for edits in 64:
		var sites := draft.duplicate()
		var changes := []
		for i in 6:
			if edits&(32>>i):
				var slot: int = FLEX[i]
				if slot<locked:
					sites.clear()
					break
				sites[slot] = 3-base-sites[slot]
				changes.append(str(i+1))
		if not sites: continue
		var order := Line.itinerary(sites)
		var rack := -1
		var dates := []
		for town in order:
			if sites.count(town)>=4: rack = town
			dates.append(1+sites.find(town,sites.find(town)+1))
		if not grouped.has(order):
			grouped[order] = {}
			choices.append({"stops":order,"plans":[]})
		var group: Dictionary = grouped[order]
		if not group.has(rack) or group[rack].changes.size()>changes.size():
			group[rack] = {"sites":sites,"changes":changes,"rack":rack,"dates":dates}
	for row in choices:
		row.plans = grouped[row.stops].values()
		row.plans.sort_custom(func(a,b): return a.changes.size()<b.changes.size())

func open(ui):
	var p = ui.chapter.board.planner
	origin = ui.page
	var c = ui.s.council
	if origin=="atlas":
		if c.home<0 or c.built.size()>=9: return
		p.prepare(ui)
		p.from_map = true
	compare(p.base,p.draft,c.built.size())
	ui.open("mesa_survey")

func key(ui,code: int):
	if code==KEY_ESCAPE:
		if selected<0: ui.open(origin)
		else:
			selected = -1
			ui.open("mesa_survey")
		return
	var i := code-KEY_1
	if selected<0:
		if i in range(choices.size()):
			selected = i
			ui.open("mesa_survey")
		return
	var options: Array = choices[selected].plans
	if i not in range(options.size()): return
	var p = ui.chapter.board.planner
	if options[i].changes:
		p.remember()
		p.draft = options[i].sites.duplicate()
		p.service_edits = options[i].changes.duplicate()
	ui.open("works_plan")

func route(stops: Array) -> String:
	var names := []
	for town in stops: names.append(Line.NAMES[town])
	return "  →  ".join(names)

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	if selected<0:
		ui.heading("High Mesa    /    Choose a route")
		ui.copy("A town’s second work adds its stop. Collect one supply at the first stop, two at the second or three at the third. Open works stay put.").custom_minimum_size.x = 745
		for i in choices.size():
			var row: Dictionary = choices[i]
			var loadout := []
			for j in row.stops.size():
				var town: int = row.stops[j]
				loadout.append("%d "%(j+1)+("hand" if town==2 and not j else c.GOODS[town]))
			var current: bool = not row.plans[0].changes
			var note := "Current draft" if current else ("One layout" if row.plans.size()==1 else "%d layouts"%row.plans.size())
			ui.button(ui.sheet,"%d    "%(i+1)+route(row.stops)+"\n"+"    /    ".join(loadout)+"    •    "+note,key.bind(ui,KEY_1+i),ui.RED if current else ui.GREEN)
		ui.button(ui.sheet,"Esc    "+("Map" if origin=="atlas" else "Nine works"),key.bind(ui,KEY_ESCAPE),ui.INK)
		return
	var row: Dictionary = choices[selected]
	ui.heading("High Mesa    /    Freight platforms")
	ui.label(ui.sheet,route(row.stops),18,ui.GREEN,true)
	ui.copy("Four works give a town room for a third crate. The town with the fewest works gets Last mail. Ties go to the last stop. Each gold job adds $2 to freight.").custom_minimum_size.x = 768
	for i in row.plans.size():
		var plan: Dictionary = row.plans[i]
		var info: String = "Standard platforms" if plan.rack<0 else "Extra space at "+Line.NAMES[plan.rack]
		info += "    •    Mail to "+c.NAMES[c.cable.post_office(plan.sites)]
		var change := "Current draft" if not plan.changes else "Change "+("site " if plan.changes.size()==1 else "sites ")+", ".join(plan.changes)
		var openings := []
		for j in row.stops.size():
			openings.append(Line.NAMES[row.stops[j]]+" at work %d"%plan.dates[j])
		ui.button(ui.sheet,"%d    "%(i+1)+info+"    /    "+change+"\n"+"   •   ".join(openings),key.bind(ui,KEY_1+i),ui.GREEN if plan.changes else ui.RED)
	var sponsors := []
	for j in row.stops.size():
		sponsors.append(c.NAMES[row.stops[j]]+" +$"+("4" if j==0 and row.stops.size()==2 else "2"))
	ui.label(ui.sheet,"First three gold jobs    /    "+"    •    ".join(sponsors),16,ui.GREEN,true)
	ui.button(ui.sheet,"Esc    Compare routes",key.bind(ui,KEY_ESCAPE),ui.INK)
