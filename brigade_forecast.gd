extends Control

const ORDERS := preload("res://clock_routes.gd").Orders
const SHORT := ["Bluff","Cottonwood","Bend"]
var worker := Thread.new()
var cancel := Semaphore.new()
var ui
var forecast
var order := -1
var crew := 0
var records := []
var rows := []
var cells := []
var header := []
var explain: Label
var totals: Label
var pin: Button
var crews: Button
var dispatch: Button
var preferred := []
var volunteer := -1

# Work on a private railway. Once the express pair is fixed, reversing
# the first two deliveries only changes the route of the third crew.
static func compare(sites: Array,first: int,stop: Semaphore) -> Array:
	var model := preload("res://valley_council.gd").new()
	model.built = sites
	var coach = model.coach
	var cache := {}
	var results := []
	for seq in ORDERS:
		var counts := []
		results.append(counts)
		if first>=0 and seq[0]!=first: continue
		model.winter.supplied = seq
		for town in 3:
			var key := [seq[2],town,seq[0] if town==seq[2] else -1]
			if not cache.has(key):
				var evenings := []
				coach.fleet = 6+town
				for evening in 6:
					if stop.try_wait(): return []
					coach.begin(model,evening)
					evenings.append(coach.par)
				cache[key] = evenings
			counts.append(cache[key])
	return results

func begin(desk):
	name = "BrigadeForecast"
	ui = desk
	var c = ui.s.council
	var planner = ui.chapter.board.planner
	forecast = planner.express
	preferred = planner.winter_order if forecast.draft else c.winter.preferred
	volunteer = planner.volunteer if forecast.draft else c.winter.volunteer
	crew = maxi(0,volunteer)
	var first: int = c.winter.supplied.front() if c.winter.supplied else -1
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Winter order    /    Volunteer coaches")
	ui.copy("The first town keeps the brigade. Its coach serves the depot and the second town. Both other crews serve the depot and the first town.")
	ui.copy("Compare three mail jobs and six evenings with one crew. Each crew needs its summer drill. ✓ marks the fewest trains in each column.")
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",10)
	ui.sheet.add_child(grid)
	ui.label(grid,"Winter deliveries",17,ui.INK,true)
	ui.label(grid,"Mail",16,ui.INK,true)
	for town in 3:
		var seats := 2 if forecast.trial.built.count(town)>=3 else 1
		var title: String = c.NAMES[town]+"\n"+("Two seats" if seats==2 else "One seat")
		var button = ui.button(grid,title,choose_crew.bind(town),ui.INK)
		button.custom_minimum_size.x = 138
		header.append(button)
	var best_mail := 999
	for result in forecast.results:
		if result: best_mail = mini(best_mail,result.letters)
	for i in 6:
		var seq: Array = ORDERS[i]
		var b = ui.button(grid,"",key.bind(KEY_1+i),ui.GREEN)
		b.custom_minimum_size.x = 342
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = first>=0 and seq[0]!=first
		if not b.disabled and order==-1: order = i
		if not b.disabled and (seq==preferred or (not preferred and forecast.selected>=0 and seq[2]==2-forecast.selected and ORDERS[order][2]!=seq[2])):
			order = i
		rows.append(b)
		var mail := "—" if b.disabled else str(forecast.results[2-seq[2]].letters)
		var post := center(grid,mail)
		if mail==str(best_mail):
			post.text += " ✓"
			post.add_theme_color_override("font_color",Color(ui.GREEN))
		var line := []
		for j in 3: line.append(center(grid,"—" if b.disabled else "…"))
		cells.append(line)
	ui.sheet.add_child(self)
	explain = ui.label(ui.sheet,"",17,ui.GREEN,true)
	totals = ui.label(ui.sheet,"",16,ui.INK,true)
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	crews = ui.button(links,"",key.bind(KEY_B),ui.GREEN)
	pin = ui.button(links,"",key.bind(KEY_P),ui.RED)
	if not forecast.draft:
		dispatch = ui.button(links,"",key.bind(KEY_D),ui.INK)
	ui.button(links,"Esc    Back",key.bind(KEY_ESCAPE),ui.INK)
	for button in links.get_children(): button.size_flags_horizontal = SIZE_EXPAND_FILL
	display()
	var sites: Array = forecast.trial.built.duplicate()
	if worker.start(compare.bind(sites,first,cancel))!=OK: records = compare(sites,first,cancel)

func center(grid,title: String) -> Label:
	var cell = ui.label(grid,title,17,ui.INK,true)
	cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return cell

func _exit_tree():
	if worker.is_started():
		cancel.post()
		worker.wait_to_finish()

func _process(_delta):
	if worker.is_started():
		if worker.is_alive(): return
		records = worker.wait_to_finish()
	set_process(false)
	for town in 3:
		var best := 999
		for i in 6:
			if not records[i]: continue
			var n: int = records[i][town].reduce(func(a,b):return a+b)
			best = mini(best,n)
			cells[i][town].text = str(n)
		for i in 6:
			if records[i] and cells[i][town].text==str(best):
				cells[i][town].text += "  ✓"
	display()

func display():
	var c = ui.s.council
	for i in 6:
		var names := []
		for t in ORDERS[i]: names.append(SHORT[t])
		rows[i].text = "%d   "%(i+1)+("★ " if ORDERS[i]==preferred else "")+" → ".join(names)
		rows[i].get_theme_stylebox("normal").bg_color = Color(ui.RED if order==i else ui.GREEN)
	for i in 3:
		header[i].get_theme_stylebox("normal").bg_color = Color(ui.RED if i==crew else ui.INK)
	if records:
		for i in 6:
			for j in 3:
				var cell: Label = cells[i][j]
				var paint = ui.RED if i==order and j==crew else ui.GREEN if cell.text.ends_with("✓") else ui.INK
				cell.add_theme_color_override("font_color",Color(paint))
	var seq: Array = ORDERS[order]
	var other: int = seq[1] if crew==seq[0] else seq[0]
	explain.text = c.NAMES[crew]+" drill    •    "+c.water.JOBS[crew+3]+"    /    "+c.NAMES[crew]+"  •  Depot  •  "+c.NAMES[other]
	totals.text = "Checking the six evenings…"
	if records:
		var counts: Array = records[order][crew]
		var alone: int = forecast.results[2-seq[2]].trains
		var n: int = counts.reduce(func(a,b):return a+b)
		totals.text = "Evenings 1–6    /    "+"  •  ".join(counts)+"    /    %d trains    •    %d fewer than the train alone"%[n,alone-n]
	crews.text = "B    "+c.NAMES[crew]+" crew"
	var marked: bool = seq==preferred and crew==volunteer
	pin.text = "P    Clear plan" if marked else "P    Add to draft" if forecast.draft else "P    Save plan"
	if dispatch: dispatch.text = "D    Start "+c.NAMES[seq[c.winter.supplied.size()]]

func choose_crew(town: int):
	crew = town
	display()

func key(code: int):
	if ui.page!="brigade_forecast": return
	var c = ui.s.council
	if code==KEY_ESCAPE:
		ui.open("express_forecast")
		return
	if code in range(KEY_1,KEY_7):
		if rows[code-KEY_1].disabled: return
		order = code-KEY_1
	elif code==KEY_B: crew = (crew+1)%3
	elif code==KEY_P:
		var clear: bool = preferred==ORDERS[order] and volunteer==crew
		preferred = [] if clear else ORDERS[order].duplicate()
		volunteer = -1 if clear else crew
		if forecast.draft:
			var planner = ui.chapter.board.planner
			planner.winter_order = preferred
			planner.volunteer = volunteer
		else:
			c.winter.preferred = preferred
			c.winter.volunteer = volunteer
			ui.game.store_progress()
	elif code==KEY_D and dispatch:
		c.winter.accept(ui,ORDERS[order][c.winter.supplied.size()])
		return
	display()
