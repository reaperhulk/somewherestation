extends "res://winter_board.gd"

const Routes = preload("res://clock_routes.gd")
const Guide = Routes.Guide
const SHORT := ["Bluff","Cottonwood","Bend"]
var book := Routes.new()
var worker := Thread.new()
var cancel := Semaphore.new()
var back := "exchange"
var order := 0
var choice := 1
var stage := 0
var cursor := 0
var hosts := []
var jobs := []
var orders := []
var pin: Button
var prev_step: Button
var next_step: Button
var ready_to_view := false
var route := []

func group() -> HBoxContainer:
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	return row

func option(row,title: String,code: int):
	var b = ui.button(row,title,input_key.bind(code),ui.GREEN)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	return b

func begin(desk,previous: String):
	back = previous
	name = "ClockStudy"
	right_title = "After this move"
	ui = desk
	c = ui.s.council
	book.prepare(c)
	if c.plans.host>=0 or c.built.size()==9: choice = book.hosts.find(c.plans.host)
	var preferred: Array = c.winter.preferred
	if preferred: order = Routes.Orders.find(preferred)
	ui.sheet.add_theme_constant_override("separation",4)
	ui.heading("Winter freight    /    Compare clock towns")
	ui.copy(("Nine works built." if c.built.size()==9 else "Saved works." if c.sites else "Next work, then balanced sites.")+" Fewest trains with "+c.NAMES[c.plans.partner]+" shunts and free pulls. Excludes gold stops and passengers.")
	var row := group()
	for i in 3: hosts.append(option(row,"Calculating…",KEY_1+i))
	for i in 6:
		if i%3==0: row = group()
		var towns := []
		for town in Routes.Orders[i]: towns.append(SHORT[town])
		orders.append(option(row," → ".join(towns),KEY_A+i))
	schedule = ui.label(ui.sheet,"Preparing the sidings…",16,ui.INK,true)
	row = group()
	for i in 3: jobs.append(option(row,"Delivery %d"%(i+1),KEY_4+i))
	custom_minimum_size = Vector2(856,181)
	ui.sheet.add_child(self)
	status = ui.label(ui.sheet,"",17,ui.RED,true)
	row = group()
	prev_step = option(row,"←    Back",KEY_LEFT)
	next_step = option(row,"→    Next",KEY_RIGHT)
	pin = option(row,"P    Save order",KEY_P)
	ui.button(row,"Esc    Back",ui.open.bind(back),ui.INK)
	for b in hosts+orders+jobs+[pin,prev_step,next_step]: b.disabled = true

	# No worker reads the scene or the live save. Finish the current
	# shipment on cancellation, even on a very slow renderer.
	if worker.start(book.solve.bind(cancel))!=OK: book.solve(cancel)

func _process(_delta):
	if ready_to_view: return
	if worker.is_started():
		if worker.is_alive(): return
		worker.wait_to_finish()
	ready_to_view = true
	for b in hosts+orders+jobs+[pin]: b.disabled = false
	display()
	if is_visible_in_tree(): hosts[choice].grab_focus()
	set_process(false)

func _exit_tree():
	if worker.is_started():
		cancel.post()
		worker.wait_to_finish()

func _input(event):
	if ui.page!="clock_study" or not event is InputEventKey or not event.pressed: return
	if event.keycode in [KEY_LEFT,KEY_RIGHT] and not event.is_command_or_control_pressed() and not event.alt_pressed:
		get_viewport().set_input_as_handled()
		input_key(event.keycode)

func input_key(code: int):
	if code==KEY_ESCAPE:
		ui.open(back)
		return
	if not ready_to_view: return
	if code in range(KEY_1,KEY_4):
		choice = code-KEY_1
		cursor = 0
	elif code in range(KEY_A,KEY_G):
		order = code-KEY_A
		cursor = 0
	elif code in range(KEY_4,KEY_7):
		stage = code-KEY_4
		cursor = 0
	elif code==KEY_LEFT: cursor = maxi(0,cursor-1)
	elif code==KEY_RIGHT: cursor = mini(route.size()-1,cursor+1)
	elif code==KEY_P:
		c.winter.preferred = [] if c.winter.preferred==Routes.Orders[order] else Routes.Orders[order].duplicate()
		ui.game.store_progress()
	else: return
	display()
	if code in range(KEY_1,KEY_4): hosts[choice].grab_focus()
	if code in range(KEY_4,KEY_7): jobs[stage].grab_focus()
	if code in range(KEY_A,KEY_G): orders[order].grab_focus()

func mark(list: Array,index: int):
	for i in list.size():
		var b: Button = list[i]
		b.get_theme_stylebox("normal").bg_color = Color(ui.RED if i==index else ui.GREEN)
		b.add_theme_color_override("font_color",Color(ui.CREAM))

func display():
	var selected: Array = Routes.Orders[order]
	for i in 3:
		var town: int = book.hosts[i]
		var nameplate: String = c.NAMES[town] if town>=0 else "No clock"
		hosts[i].text = "%d    %s    /    %d trains"%[i+1,nameplate,book.total(order,i)]
		var n: int = book.job_at(order,i)[1][choice][0]
		jobs[i].text = "%d    %s    /    %d trains"%[i+4,c.winter.TARGETS[selected[i]],n]
	for i in 6:
		var towns := []
		for town in Routes.Orders[i]: towns.append(SHORT[town])
		orders[i].text = String.chr(KEY_A+i)+"   "+("★ " if c.winter.preferred==Routes.Orders[i] else "")+" → ".join(towns)+"    /    %d"%book.total(i,choice)
	mark(hosts,choice)
	mark(orders,order)
	mark(jobs,stage)
	var express: int = c.orders.corridor(c,selected[0],selected[1])
	var detail := "Saving the order keeps the clock undecided."
	if c.plans.host>=0 or c.built.size()==9:
		detail = "Your clock is in "+c.NAMES[c.plans.host]+"." if c.plans.host>=0 else "Your railway has no clock."
	schedule.text = c.NAMES[express]+" express    •    Select a delivery to step through it. "+detail
	var data := book.job_at(order,stage)
	route = data[1][choice][1]
	yard = book.graphs[data[2]]
	yard.job = selected[stage]
	yard.supplied = selected.slice(0,stage)
	yard.tracks = data[0]
	var loan := false
	var clock: int = book.hosts[choice]
	var stops: int = yard.engine_stops(book.model.built)
	for i in cursor:
		if route[i]>=Guide.PULL:
			if not loan and yard.use_loan(stops,yard.goal[route[i]-Guide.PULL],clock): loan = true
			else: clock = -1
		yard.tracks = Routes.next(yard,yard.tracks,route[i])
	var move: int = route[cursor]
	at = Routes.next(yard,yard.tracks,move)
	var note: String
	if move>=Guide.PULL:
		var pos := move-Guide.PULL
		var town: int = yard.goal[pos]
		var crew := "Engine loan" if not loan and yard.use_loan(stops,town,clock) else "Clock pull"
		note = crew+" at "+c.NAMES[town]+"    /    Bring wagon %d to the front for free"%(pos+1)
	elif move>=Guide.SHUNT: note = c.NAMES[move-Guide.SHUNT]+" crew moves the first wagon to the back for free"
	else: note = "Drive "+c.NAMES[move]+"    /    "+("Front wagon to the back" if move<3 else "Swap the first two wagons" if yard.width(move)==2 else "Swap the first wagons")
	status.text = "Move %d / %d    •    "%[cursor+1,route.size()]+note
	prev_step.disabled = cursor==0
	next_step.disabled = cursor==route.size()-1
	pin.text = "P    Clear order" if c.winter.preferred==selected else "P    Save order"
	queue_redraw()

func _draw():
	if ready_to_view: super._draw()
