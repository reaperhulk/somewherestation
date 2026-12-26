extends RefCounted

# Preview the same set of works for every candidate. A preview home
# never counts as founding a railway or changes the player's works plan.
var home := 0
var selected := 0
var rows := []

func begin(ui):
	var c = ui.s.council
	rows.clear()
	home = maxi(0,c.home)
	selected = 0
	for i in 3:
		if c.plans.focus==i or (c.plans.focus<0 and ui.s.stamps[i]<3):
			selected = 2*i
			if c.plans.target==(i+2)%3: selected += 1
			break
	ui.open("freight_choices")

func calculate(c):
	rows.clear()
	var plan = preload("res://works_plan.gd").new()
	var model
	if c.home<0:
		plan.base = home
		plan.fill(0)
		model = plan.forecast(c)
	else:
		model = plan.projected(c)
	model.plans.links = c.plans.links
	for i in 6:
		var source := i/2
		var town := (source+1+i%2)%3
		model.plans.partner = source
		var route: Array = model.plans.route_to(town)
		var times: Array = model.plans.schedule(model,town)
		rows.append([source,town,route,times])

func pick(ui,i: int):
	selected = i
	ui.open("freight_choices")

func next_home(ui):
	if ui.s.council.home>=0: return
	rows.clear()
	home = (home+1)%3
	ui.open("freight_choices")

func pin(ui):
	var s = ui.s
	var p = s.council.plans
	var source: int = rows[selected][0]
	var town: int = rows[selected][1]
	if p.partner>=0: return
	if s.stamps.min()==3:
		p.confirm(ui,source,town)
	elif s.stamps[source]<3:
		p.focus = source
		p.target = town
		ui.close()
		ui.game.store_progress()

func key(ui,code: int):
	if code in range(KEY_1,KEY_7): pick(ui,code-KEY_1)
	elif code==KEY_H: next_home(ui)
	elif code==KEY_P: pin(ui)
	elif code==KEY_ESCAPE: ui.open("town_plans")

func page(ui):
	var s = ui.s
	var c = s.council
	if not rows: calculate(c)
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Freight partner    /    The race for the clock")
	if c.home<0:
		ui.button(ui.sheet,"H    Try another home    /    "+c.NAMES[home]+" with three works per town",next_home.bind(ui),ui.INK)
	else:
		ui.copy("Home    /    "+c.NAMES[home]+"    •    "+("Saved nine works" if c.sites else "Next work, then balanced sites"))
	ui.copy("Pick a route to see the trains. The clock town gets a free winter pull on every job. Tour and charter show the fewest trains with current orders.")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",3)
	ui.sheet.add_child(grid)
	for title in ["Partner    →    Clock town","Race","Tour","Charter"]:
		ui.label(grid,title,17,ui.RED,true)
	for i in 6:
		var row: Array = rows[i]
		var title := "%d    "%(i+1)+str(c.NAMES[row[0]])+"    →    "+str(c.NAMES[row[1]])
		var b = ui.button(grid,title,pick.bind(ui,i),ui.GREEN if selected==i else ui.INK)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 36
		for n in [row[2].size(),row[3][0],row[3][1]]:
			var number = ui.label(grid,str(n),19,ui.GREEN if selected==i else ui.INK,true)
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var option: Array = rows[selected]
	var source: int = option[0]
	var town: int = option[1]
	var names := []
	for line in option[2]: names.append(c.NAMES[line])
	ui.label(ui.sheet,"    →    ".join(names),17,ui.RED,true)
	var pair: int = c.orders.corridor(c,source,town)
	var reload_note := "Free reload on the first delivery." if option[2].size()==3 else "Collect a fresh load for each delivery."
	ui.copy(reload_note+" The pair shares the "+c.NAMES[pair]+" on tour. Finish before work nine.")
	var hiring: bool = s.stamps.min()==3
	var available: bool = s.stamps[source]<3
	var action: String = "P    Prioritize "+c.NAMES[source]+" and aim for "+c.NAMES[town]
	if hiring: action = "P    Review $%d contract with "%c.plans.PRICE+c.NAMES[source]
	elif not available: action = "Already complete    /    Hire after all towns finish"
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	var commit = ui.button(footer,action,pin.bind(ui))
	commit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	commit.disabled = not (hiring or available)
	ui.button(footer,"Esc    Back to town plans",ui.open.bind("town_plans"),ui.INK)
