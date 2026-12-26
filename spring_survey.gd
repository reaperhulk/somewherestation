extends Node

# A sample railway. Never award a licence or mutate a live outing.
const Map = preload("res://road_survey.gd")
var ui
var c
var sponsor := -1
var routes := []
var pattern := 0
var home_button: Button
var growth: Button
var totals: Label
var detail: Label
var cells := []
var notes := []
var times := []
var selected := 0
var forecasts := {}
var pioneer_times := {}

func begin(desk):
	name = "SpringSurvey"
	ui = desk
	ui.sheet.add_child(self)
	c = ui.s.council.get_script().new()
	sponsor = Map.Flags.sponsor(ui.s)
	c.home = sponsor
	routes = Map.options(ui).keys()
	routes.sort()
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Spring forecast    /    Choose a road")
	ui.copy("Fewest trains for each first outing    /    Road coach, licensed Overland, then Pioneer. Link your first two towns to earn Pioneer.").custom_minimum_size.x = 854
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	home_button = ui.button(row,"",key.bind(KEY_F),ui.INK)
	growth = ui.button(row,"",key.bind(KEY_G),ui.INK)
	growth.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	totals = ui.label(ui.sheet,"",16,ui.GREEN,true)
	var grid := GridContainer.new()
	grid.columns = 4
	ui.sheet.add_child(grid)
	for title in ["Road to pin"]+c.outings.EVENTS:
		var label = ui.label(grid,title,17,ui.INK,true)
		if title!="Road to pin": label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in routes.size():
		var button = ui.button(grid,str(i+1)+"    "+Map.goal(ui.s,routes[i]),Map.pin.bind(ui,i),ui.RED if routes[i]==c.plans.road_pin else ui.INK)
		button.custom_minimum_size.x = 293
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for host in 3:
			var index := cells.size()
			var cell = ui.button(grid,"",inspect.bind(index),ui.GREEN)
			cell.custom_minimum_size.x = 196
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.mouse_entered.connect(inspect.bind(index))
			cell.focus_entered.connect(inspect.bind(index))
			cells.append(cell)
	detail = ui.label(ui.sheet,"",16,ui.INK,true)
	ui.button(ui.sheet,"Esc    Back to map",key.bind(KEY_ESCAPE),ui.INK)
	refresh()

func layout():
	var a: int = (c.home+1)%3
	var b: int = (c.home+2)%3
	c.built = []
	for i in 3:
		c.built.append_array([b if pattern==2 else a,a if pattern==1 else b,c.home])

func timetable(id: int,host: int) -> Array:
	var p = c.plans
	var town := id%3
	p.stage_hub = town if id<3 else -1
	p.double_stage = 1<<(3-town-sponsor) if id in range(3,6) else 0
	p.express_from = sponsor if id>=6 else -1
	p.express_to = town if id>=6 else -1
	p.links = 7 if id<3 else 1<<(3-town-sponsor)
	if ui: p.read_pioneer(ui.s)
	var o = c.outings
	o.prepare(c,host,o.road_service(c))
	var initial: int = o.target
	o.prepare(c,host,o.OVERLAND)
	var pos: Array = o.at
	var description := "No stage needed on this route.\nAll groups travel by rail."
	for trip in o.target:
		var line: int = o.suggest_from(c,pos)
		var seats: Array = o.riders(c,pos,line)
		var stop: int = o.transfer(pos,line,seats)
		if stop>=0:
			var parties := []
			for row in seats:
				if o.stops[6*row+pos[row]]==stop: parties.append(o.parties[3*row+pos[row]/2])
			description = "Departure %d    /    %s    •    %s → %s\n%s change to the stage."%[trip+1,c.NAMES[line],c.NAMES[o.road_stops[stop]],c.NAMES[stop]," + ".join(parties)]
			break
		pos = o.step(pos,seats)
	var licensed: int = o.target
	var pioneer := -1
	if p.pioneer>=0:
		# All qualifying roads share the first train and the same works.
		if not pioneer_times.has(host):
			o.prepare(c,host,o.PIONEER)
			pioneer_times[host] = o.target
		pioneer = pioneer_times[host]
	return [initial,licensed,description,pioneer]

func refresh():
	layout()
	home_button.text = "F    Home    /    "+c.NAMES[c.home]
	growth.text = "G    " + ("Three works in each town" if pattern==0 else "Six works in "+c.NAMES[c.built[0]]+", three in "+c.NAMES[c.home])
	var page: int = c.home*3+pattern
	if not forecasts.has(page): forecasts[page] = calculate()
	var data: Dictionary = forecasts[page]
	times = data.times
	notes = data.notes
	totals.text = "Ordinary trains    /    Picnic  %d      Blossom  %d      Dance  %d        •        Select counts for an Overland transfer."%data.regular
	for i in cells.size():
		cells[i].text = "%d    /    %d    /    %s"%[times[i][0],times[i][1],str(times[i][2]) if times[i][2]>=0 else "–"]
		cells[i].tooltip_text = notes[i]
	inspect(selected)

func calculate() -> Dictionary:
	pioneer_times.clear()
	var regular := []
	var counts := []
	var transfers := []
	for host in 3:
		c.outings.prepare(c,host)
		regular.append(c.outings.target)
	for id in routes:
		for host in 3:
			var result := timetable(id,host)
			counts.append([result[0],result[1],result[3]])
			transfers.append(result[2])
	return {"times":counts,"notes":transfers,"regular":regular}

func inspect(index: int):
	if index>=notes.size(): return
	selected = index
	for i in cells.size():
		for state in ["normal","hover"]:
			var paint: String = ui.RED if i==selected else ("34665a" if state=="hover" else ui.GREEN)
			cells[i].get_theme_stylebox(state).bg_color = Color(paint)
	detail.text = notes[index]

func key(code: int):
	if ui.page!="spring_survey": return
	match code:
		KEY_F: c.home = (c.home+1)%3
		KEY_G: pattern = (pattern+1)%3
		KEY_ESCAPE:
			ui.open("road_survey")
			return
		_:
			if code in range(KEY_1,KEY_6+1): Map.pin(ui,code-KEY_1)
			return
	refresh()
