extends "res://site_work.gd"

const Table = preload("res://rain_table.gd")
var table: Table
var rain
var title: Label
var message: Label
var undo: Button
var tip: Button
var accept: Button
var source := -1
var destination := -1
var before := []
var elapsed := 0.

func begin(g, i: int):
	game = g
	index = i
	rain = g.service.rain
	var ui = g.desk
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425fa",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",7)
	title = ui.label(stack,"",19,ui.HONEY,true)
	message = ui.label(stack,"",17,ui.CREAM,true)
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",10)
	for j in 3: options.append(ui.button(row,"",select.bind(j)))
	undo = ui.button(row,"Z   Undo",back,ui.INK)
	tip = ui.button(row,"H   Hint",hint,ui.INK)
	accept = ui.button(row,"Return   Plant",leave.bind(true),ui.RED)
	ui.button(row,"Esc   Later",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 24
	offset_right = -24
	offset_bottom = -17
	offset_top = -164
	table = Table.new()
	game.add_child(table)
	table.build()
	game.reset_view()
	game.focus = Table.AT+Vector3.UP*.458
	game.distance = 3.35
	game.yaw = 0.
	game.pitch = .52
	game.update_view()
	refresh()

func refresh():
	table.rest(rain.levels,source)
	title.text = "Elena’s rainwater    /    Leave exactly 4 quarts in pail 1 for the peach tree."
	message.text = "Choose a pail to lift, then one to fill. Each pour stops when the first empties or the second fills."
	if source>=0: message.text = "Pour from pail %d into which pail?    •    Choose it again to put it down."%(source+1)
	for j in 3:
		options[j].text = "%d     %d / %d qt"%[j+1,rain.levels[j],rain.SIZE[j]]
		options[j].modulate = Color("ffd078") if source==j else Color.WHITE
		options[j].disabled = (not rain.levels[j] if source<0 else (j!=source and rain.levels[j]==rain.SIZE[j]))
	undo.disabled = not rain.trail and source<0
	accept.visible = rain.crop()>0 and source<0
	tip.visible = not accept.visible
	if accept.visible:
		var flowers := "sunflowers" if rain.crop()==1 else "poppies"
		message.text = "Four for the peach tree!    •    Plant "+flowers+" or pour between the two smaller pails to change the flowers."

func select(n: int):
	if destination>=0 or options[n].disabled: return
	if source<0 or n==source:
		source = -1 if source==n else n
		game.desk_sound(preload("res://audio/clack.wav"),1.+.14*n)
		refresh()
		return
	before = rain.levels
	if not rain.move(source,n): return
	destination = n
	elapsed = 0.
	for b in options+[undo,tip,accept]: b.disabled = true
	message.text = "Pouring %d qt    /    Pail %d to pail %d"%[before[source]-rain.levels[source],source+1,n+1]
	game.store_progress()

func _process(delta):
	if destination<0: return
	if elapsed<.26 and elapsed+delta>=.26:
		game.desk_sound(preload("res://audio/pail.wav"),.91+.09*destination)
	elapsed += delta
	if elapsed<.96:
		table.transfer(before,rain.levels,source,destination,elapsed/.96)
		return
	source = -1
	destination = -1
	tip.disabled = false
	accept.disabled = false
	refresh()
	if rain.crop(): game.desk_sound(game.CHECK_MARK)

func back():
	if destination>=0: return
	if source<0:
		rain.undo()
		game.store_progress()
	source = -1
	refresh()

func hint():
	if destination>=0: return
	source = -1
	refresh()
	if rain.crop(): return
	var move: int = rain.hint()
	message.text = "Elena suggests pouring from pail %d into pail %d."%[move/3+1,move%3+1]

func handle(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var origin: Vector3 = game.camera.project_ray_origin(event.position)
		var dir: Vector3 = game.camera.project_ray_normal(event.position)
		for i in 3:
			var p: Vector3 = table.tubs[i].global_position
			var box := AABB(p-Vector3(.297,0,.292),Vector3(.594,table.TOP[i],.584))
			if box.intersects_ray(origin,dir)!=null:
				select(i)
				return
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_1,KEY_2,KEY_3: select(event.keycode-KEY_1)
		KEY_H: hint()
		KEY_Z: back()
		KEY_ESCAPE: leave(false)
		KEY_ENTER,KEY_KP_ENTER: leave(true)

func leave(keep: bool):
	if not game.site_work: return
	if keep:
		if destination>=0 or source>=0 or not rain.crop(): return
		rain.planted = rain.crop()
		game.west_land().settle_home(game.service,game.evening)
		game.desk_sound(game.CHECK_MARK)
		game.store_progress()
	game.site_work = null
	table.free()
	hide()
	queue_free()
	game.desk.controls.show()
	game.ortega_view()
	game.distance = 8.7
	game.update_view()
	game.desk.update()
