extends "res://winter_board.gd"

var town := -1
var slot := -1
var cards := []

func show_yard(desk):
	name = "SwitchEngine"
	ui = desk
	c = ui.s.council
	yard = c.winter
	yard.tariff(c.plans.partner)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Switch engine    /    "+yard.TARGETS[yard.job])
	var home: String = c.NAMES[yard.engine_home(c.built)]
	var offer := home+" opened three works first. Its first pull each job is free."
	if yard.engine_used: offer = home+" already made its free pull for this job."
	ui.copy(offer+" A gold shunt buys another pull at any town with three works.")
	custom_minimum_size = Vector2(856,181)
	at = yard.tracks
	ui.sheet.add_child(self)
	for i in 3:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		var price := "Free pull" if yard.courtesy(c,i) else "Gold shunt"
		if c.built.count(i)<3: price = "Needs three works"
		elif not yard.credit and not yard.courtesy(c,i): price = "Needs gold shunt"
		ui.label(row,c.NAMES[i]+"\n"+price,16,ui.INK,true).custom_minimum_size.x = 184
		for k in yard.sizes[i]:
			var index: int = yard.offsets[i]+k
			var load_name: String = yard.LOADS[yard.job][yard.tracks[index]]
			var b = ui.button(row,"%d    %s"%[index+1,load_name],select.bind(index),ui.GREEN)
			b.custom_minimum_size.x = 146
			b.disabled = yard.pull_preview(c,i,k).is_empty()
			cards.append([i,k,b])
	status = ui.label(ui.sheet,"Pick a wagon by number to preview it at the front. The other wagons keep their order.",16,ui.GREEN,true)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	drive = ui.button(tools,"Select a wagon",confirm,ui.RED)
	drive.disabled = true
	drive.size_flags_horizontal = SIZE_EXPAND_FILL
	ui.button(tools,"Esc    Back to sidings",ui.open.bind("winter"),ui.INK)

func select(index: int):
	if index not in range(cards.size()) or cards[index][2].disabled: return
	town = cards[index][0]
	slot = cards[index][1]
	at = yard.pull_preview(c,town,slot)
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

func confirm():
	if ui.page!="switch_engine" or not yard.pull(c,town,slot): return
	ui.game.play_effect(preload("res://audio/clack.wav"))
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("winter")

func input_key(code: int):
	if code==KEY_ESCAPE: ui.open("winter")
	elif code in range(KEY_1,KEY_9+1): select(code-KEY_1)
	elif code in [KEY_ENTER,KEY_KP_ENTER]: confirm()
