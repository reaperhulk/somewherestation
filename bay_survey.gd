extends Node

# A possible railway, before either flag has been visited.
const SITES = preload("res://service_plans.gd").SITES
var ui
var home := -1
var sites := []
var routes := []
var slots := []
var columns := []
var foundation: Button
var title: Label
var first_runs := {}
var settled := false

func begin(desk):
	name = "BaySurvey"
	ui = desk
	ui.sheet.add_child(self)
	var plans = ui.s.council.plans
	routes = ui.chapter.bay_routes()
	settled = ui.s.council.home>=0
	home = ui.s.council.home if settled else plans.partner
	if plans.bay_draft and (not settled or plans.bay_draft[3]==home):
		home = plans.bay_draft[3]
		sites = plans.bay_draft.slice(1)
	elif settled and ui.s.council.sites:
		sites = ui.s.council.sites.duplicate()
	else: balance()
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Which town should supply the railway?")
	ui.copy("Change the numbered works to try a building order. Green marks fewer trains or more capacity.").custom_minimum_size.x = 854
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	foundation = ui.button(row,"",key.bind(KEY_H),ui.GREEN)
	foundation.disabled = settled
	foundation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"R    Balance towns",key.bind(KEY_R),ui.INK)
	ui.button(row,"X    Clear pin",key.bind(KEY_X),ui.INK)
	var order := HBoxContainer.new()
	ui.sheet.add_child(order)
	for i in 9:
		var n: int = SITES.find(i)
		var b: Button = ui.button(order,"",key.bind(KEY_1+n),ui.INK if n<0 else ui.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if n<0:
			b.disabled = true
			b.focus_mode = Control.FOCUS_NONE
		slots.append(b)
	title = ui.label(ui.sheet,"",17,ui.RED,true)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation",26)
	ui.sheet.add_child(cards)
	for i in routes.size():
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(col)
		var pin = ui.button(col,"",key.bind(KEY_A if i==0 else KEY_B),ui.GREEN if i==0 else "73472f")
		col.add_theme_constant_override("separation",2)
		var info := []
		for j in 7: info.append(ui.label(col,"",16,ui.INK,true))
		columns.append([pin,info])
	var note := "Pin a ticket to mark it at the depot. Your existing works plan stays in place." if settled else "Finish both stops on the pinned ticket to keep this order in the chosen home’s preview."
	ui.copy("Each spring outing goes first in its forecast. "+note)
	ui.button(ui.sheet,"Esc    Back to the tickets",key.bind(KEY_ESCAPE),ui.INK)
	refresh()

func balance():
	sites = []
	for i in 9: sites.append((home+i+1)%3)

func forecast(s,sender: int) -> Dictionary:
	var c = s.council.get_script().new()
	c.home = home
	c.built = sites.duplicate()
	c.plans.partner = s.council.plans.partner
	c.plans.loan_from = sender
	c.winter.fit_bay(c)
	var key := [home,sites[0],sender]
	if not first_runs.has(key):
		var guide = c.plans.Guide.new()
		guide.town = home
		guide.target = sites[0]
		first_runs[key] = guide.suggest(s,sender)
	var o = c.outings
	var trains := []
	for host in 3:
		o.prepare(c,host,o.Bay.ID if o.Bay.available(c) else -1)
		trains.append(o.target)
	return {"lines":first_runs[key],"winter":c.winter.bay,"wagons":6 if c.winter.paired_bay else 3,
		"groups":o.Bay.capacity(c) if o.Bay.available(c) else 0,"trains":trains}

func refresh():
	var c = ui.s.council
	foundation.text = ("Home    /    " if settled else "H    Home    /    ")+c.NAMES[home]+"    •    "+c.HOMES[home]
	for i in 9:
		var n: int = SITES.find(i)
		slots[i].text = ("Home" if n<0 else str(n+1))+"\n"+c.tour.ABBR[sites[i]]
		slots[i].tooltip_text = c.NAMES[sites[i]]+"    /    "+c.WORKS[sites[i]][sites.slice(0,i).count(sites[i])]
	title.text = ("First bill from current stock    /    " if settled else "First bill from empty stores after the night train    /    ")+c.WORKS[sites[0]][0]+" in "+c.NAMES[sites[0]]
	var scores := []
	for i in routes.size():
		var town: int = routes[i]%3
		var sample := forecast(ui.s,town)
		scores.append([0,sample.lines.size(),-sample.wagons,-sample.groups]+sample.trains)
		var stops := []
		for stop in sample.winter: stops.append(c.tour.ABBR[stop])
		var names := []
		for line in sample.lines: names.append(c.tour.ABBR[line])
		columns[i][0].text = ("A" if i==0 else "B")+"    Pin "+c.NAMES[town]+"    /    "+("%d works"%sites.count(town) if sites.count(town)!=1 else "1 work")
		var lines := [
			c.NAMES[5-town]+"    +2 "+c.GOODS[town],
			"Ready to build" if not names else ("1 train" if names.size()==1 else "%d trains"%names.size())+"   •   "+" → ".join(names),
			"Winter   %d wagons   •   "%sample.wagons+" → ".join(stops),
			"Spring    /    "+["Ordinary seats","One reserved place","Two reserved places"][sample.groups]]
		for host in 3: lines.append("%d trains    •    "%sample.trains[host]+c.outings.EVENTS[host])
		for j in 7: columns[i][1][j].text = lines[j]
	for i in scores.size():
		for j in 7:
			var ahead: bool = scores.size()==2 and scores[i][j]<scores[1-i][j]
			columns[i][1][j].add_theme_color_override("font_color",Color(ui.GREEN if ahead else ui.INK))

func key(code: int):
	if ui.page!="bay_survey": return
	match code:
		KEY_ESCAPE: ui.open("spare_bay")
		KEY_H:
			if settled: return
			home = (home+1)%3
			for i in 9: sites[i] = (sites[i]+1)%3
			refresh()
		KEY_R:
			balance()
			refresh()
		KEY_A,KEY_B,KEY_X:
			var i := [KEY_A,KEY_B,KEY_X].find(code)
			if i<2 and (i>=routes.size() or routes!=ui.chapter.bay_routes()): return
			ui.s.council.plans.bay_draft = [routes[i]%3]+sites if i<2 else []
			ui.chapter.sync()
			ui.game.store_progress()
			ui.open("spare_bay")
		_:
			if code-KEY_1 in range(6):
				var index: int = SITES[code-KEY_1]
				sites[index] = 3-home-sites[index]
				refresh()
