extends "res://site_work.gd"

var sheet := preload("res://survey_sheet.gd").new()
var result: Label
var advice: Label
var save: Button
var hint: Button

func begin(g, i: int):
	game = g
	index = i
	var ui = game.desk
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425fa",10,14))
	var spread := HBoxContainer.new()
	add_child(spread)
	spread.add_theme_constant_override("separation",21)
	sheet.title = ui.title_font
	sheet.revised.connect(refresh)
	spread.add_child(sheet)
	var stack := VBoxContainer.new()
	spread.add_child(stack)
	stack.custom_minimum_size.x = 360
	stack.add_theme_constant_override("separation",8)
	ui.label(stack,"Marta’s road",22,ui.HONEY,true)
	var rules = ui.label(stack,"Move the five stakes to connect camp to the bluff. Rise or fall at most 10 feet per step.",17,ui.CREAM)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.label(stack,"Click or drag    •    ← → select    ↑ ↓ move",15,ui.CREAM)
	result = ui.label(stack,"",19,ui.HONEY,true)
	advice = ui.label(stack,"",16,ui.CREAM)
	advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	advice.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",8)
	hint = ui.button(row,"H   Hint",help,ui.GREEN)
	save = ui.button(row,"Return   Ink route",leave.bind(true),ui.RED)
	ui.button(row,"Esc   Later",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -522
	offset_right = 522
	offset_top = -340
	offset_bottom = -19
	game.show_first_site(0)
	game.update_view()
	refresh()

func refresh():
	pick = sheet.route()
	save.visible = pick>=0
	hint.visible = pick<0
	if pick<0:
		result.text = "%d steep stretches"%sheet.errors() if sheet.errors()>1 else "One steep stretch"
		advice.text = "Fix the dashed stretches. The ridge gives early warning. The wash signals when to brake."
	else:
		result.text = "Ridge    /    Trace the skyline" if pick==0 else "Wash    /    Fold the map"
		var signal_name := "ring the bell" if game.service.tags.choices[0]==0 else "raise the white flag"
		var when := "before the braking zone" if pick==0 else "when it’s time to brake"
		advice.text = "On drives into Red Bluff I’ll %s %s.    — Marta"%[signal_name,when]
		game.desk_sound(game.CHECK_MARK)

func help():
	advice.text = "Try 60 feet on either side of the middle stake for the ridge, or 20 on both sides for the wash."

func handle(event):
	if not event is InputEventKey or not event.pressed: return
	var col: int = sheet.cursor
	var row: int = sheet.rows[col]
	match event.keycode:
		KEY_LEFT,KEY_RIGHT:
			col = wrapi(col+(1 if event.keycode==KEY_RIGHT else -1),0,5)
			sheet.move_pin(col,sheet.rows[col])
		KEY_UP,KEY_DOWN: sheet.move_pin(col,clampi(row+(1 if event.keycode==KEY_DOWN else -1),0,2))
		KEY_H: help()
		KEY_ESCAPE: leave(false)
		KEY_ENTER,KEY_KP_ENTER:
			if not event.echo and pick>=0: leave(true)

func leave(keep: bool):
	if not game.site_work: return
	var ui = game.desk
	if keep:
		if not ui.s.seats.choose(ui.s,index,pick): return
		game.store_progress()
		game.desk_sound(game.TAG)
	game.site_work = null
	hide()
	queue_free()
	ui.controls.show()
	game.show_first_site(0)
	ui.update()
	game.update_view()
	if keep:
		ui.tag_index = index
		ui.open("home_note")
