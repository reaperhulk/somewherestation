extends "res://winter_board.gd"

var town := -1
var slot := -1
var cards := []
var forecast: Label
var tip: Label
var next := -1
var guide
var held_wagon := -1

func hit(p: Vector2) -> int:
	var row := floori((p.y-29)/51.)
	var index := floori((p.x-196)/80.)
	if row not in range(3) or index not in range(yard.sizes[row]): return -1
	if p.y-29-row*51>44 or p.x-196-index*80>76: return -1
	return yard.offsets[row]+index

func grippable(column: int,row: int,index: int) -> bool:
	return column==0 and not cards[yard.offsets[row]+index][2].disabled

func highlighted(column: int,row: int,index: int) -> bool:
	if held_wagon>=0:
		return column==0 and row==cards[held_wagon][0] and index in [0,cards[held_wagon][1]]
	return next<0 and row==town and index==(slot if not column else 0)

func cancel_pull():
	held_wagon = -1
	mouse_default_cursor_shape = CURSOR_ARROW
	queue_redraw()

func _gui_input(event):
	if tag_input(event): return
	if event is InputEventMouseMotion:
		var index := hit(event.position)
		mouse_default_cursor_shape = CURSOR_DRAG if held_wagon>=0 or (index>=0 and not cards[index][2].disabled) else CURSOR_ARROW
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var index := hit(event.position)
		if event.pressed:
			if index<0 or cards[index][2].disabled: return
			held_wagon = index
			queue_redraw()
		elif held_wagon>=0:
			var pick := held_wagon
			cancel_pull()
			if index==pick or index==yard.offsets[cards[pick][0]]: select(pick)
		accept_event()


func show_yard(desk):
	name = "SwitchEngine"
	desk.get_window().focus_exited.connect(cancel_pull)
	right_title = "After this move"
	ui = desk
	c = ui.s.council
	yard = c.winter
	start_tags()
	yard.tariff(c.plans.partner)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Switch engine    /    "+yard.TARGETS[yard.job])
	var home: String = c.NAMES[yard.engine_home(c.built)]
	var offer := home+" opened three works first. Its first pull each job is free."
	if yard.shared_stops(): offer = "Crews share one free pull per delivery. Choose "+yard.engine_names(c)+"."
	if yard.engine_used: offer = "The engine loan is used for this job."
	if c.plans.host>=0:
		offer += " "+c.NAMES[c.plans.host]+(" used its clock pull." if yard.clock_used else " has an extra free clock pull.")
	if yard.loading_stops:
		offer += " ★ Loading crew pull used." if yard.star_used else " ★ One extra pull at "+yard.stop_names(c,yard.loading_stops)+"."
	ui.copy(offer+" A gold shunt buys another pull at any town with three works.").custom_minimum_size.x = 856
	custom_minimum_size = Vector2(856,181)
	at = yard.tracks
	ui.sheet.add_child(self)
	for i in 3:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		var price := "Free pull" if yard.courtesy(c,i) else "Gold shunt"
		if i==c.plans.host and yard.clock_ready(c):
			price = "Two free pulls" if not yard.engine_used and yard.engine_stops(c.built)&(1<<i) else "Free clock pull"
		elif c.built.count(i)<3 and not yard.courtesy(c,i): price = "Needs three works"
		elif not yard.credit and not yard.courtesy(c,i): price = "Needs gold shunt"
		if yard.star_ready() and yard.loading_stops&(1<<i):
			var count := 1+int(bool(not yard.engine_used and yard.engine_stops(c.built)&(1<<i)))+int(i==c.plans.host and yard.clock_ready(c))
			price = ["","★ Free crew pull","★ Two free pulls","★ Three free pulls"][count]
		ui.label(row,c.NAMES[i]+"\n"+price,16,ui.INK,true).custom_minimum_size.x = 184
		for k in yard.sizes[i]:
			var index: int = yard.offsets[i]+k
			var load_name: String = yard.LOADS[yard.job][yard.tracks[index]]
			var b = ui.button(row,"%d    %s"%[yard.ids[index]+1,load_name],select.bind(index),ui.GREEN)
			b.custom_minimum_size.x = 146
			b.disabled = yard.pull_preview(c,i,k).is_empty()
			cards.append([i,k,b])
	status = ui.label(ui.sheet,"Click a marked wagon or drag it to the front on the left. Press Return to confirm.",16,ui.GREEN,true)
	forecast = ui.label(ui.sheet,"",16,ui.RED,true)
	tip = ui.label(ui.sheet,"",16,ui.INK)
	forecast.hide()
	tip.hide()
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	ui.button(tools,"H    Freight route",advise,ui.GREEN)
	drive = ui.button(tools,"Select a wagon",confirm,ui.RED)
	drive.disabled = true
	drive.size_flags_horizontal = SIZE_EXPAND_FILL
	ui.button(tools,"Esc    Back to sidings",ui.open.bind("winter"),ui.INK)

func select(index: int):
	if index not in range(cards.size()) or cards[index][2].disabled: return
	next = -1
	forecast.hide()
	tip.hide()
	town = cards[index][0]
	slot = cards[index][1]
	at = yard.pull_preview(c,town,slot)
	tags[1] = yard.pull_order(tags[0],town,slot)
	var before: int = yard.distances[yard.tracks]
	var after: int = yard.distances[at]
	status.text = "Minimum moves    %d → %d"%[before,after]
	if yard.siding>=0:
		status.text += "    •    Trains with partner    %d → %d"%[yard.prices[yard.tracks]/yard.TRAIN,yard.prices[at]/yard.TRAIN]
	status.text += "    •    No passengers board"
	drive.text = "Return    Pull "+yard.LOADS[yard.job][yard.tracks[index]]+" at "+c.NAMES[town]+(" for free" if yard.courtesy(c,town) else " with gold shunt")
	for card in cards:
		card[2].add_theme_color_override("font_color",Color("ffce72") if card[2]==cards[index][2] else CREAM)
	drive.disabled = false
	drive.grab_focus()
	queue_redraw()

func advise():
	if not guide:
		guide = preload("res://engine_route.gd").new()
		guide.find(c)
	var move: int = guide.route.front()
	if move>=guide.PULL:
		select(move-guide.PULL)
	else:
		town = -1
		next = move%guide.SHUNT
		at = yard.step(yard.tracks,next)
		tags[1] = yard.step(tags[0],next)
		for card in cards: card[2].add_theme_color_override("font_color",CREAM)
		status.text = "Save the engine for later." if guide.route.any(func(n): return n>=guide.PULL) else "No pull needed for the fewest trains."
		if move>=guide.SHUNT: status.text += "    •    Press S on the sidings after queuing."
		drive.text = "Return    Queue "+c.NAMES[next]+(" for a shunt" if move>=guide.SHUNT else "")
		drive.disabled = false
		drive.grab_focus()
		queue_redraw()
	forecast.text = guide.summary()
	tip.text = "Freight estimate    •    1–6 drive trains. S1 means plan 1 then shunt. W5 pulls wagon 5."
	forecast.show()
	tip.show()

func confirm():
	if ui.page!="switch_engine" or yard.plan: return
	if next>=0:
		if not yard.legal(yard.tracks,next): return
		yard.plan.append(next)
	elif not yard.pull(c,town,slot): return
	ui.game.play_effect(preload("res://audio/clack.wav"))
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("winter")

func input_key(code: int):
	cancel_pull()
	if code==KEY_F: follow_tag()
	elif code==KEY_H: advise()
	elif code==KEY_ESCAPE: ui.open("winter")
	elif code in range(KEY_1,KEY_9+1): select(yard.ids.find(code-KEY_1))
	elif code in [KEY_ENTER,KEY_KP_ENTER]: confirm()
