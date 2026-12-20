extends PanelContainer

# Optional dispatch desk. Route selection is a preview until departure.
var ui
var detail := false
var inspect: Button
var caption: Label
var send: Button
var previous := preload("res://view_book.gd").new()

func show_switch(desk):
	ui = desk
	var g = ui.game
	previous.slots[0] = previous.snapshot(g)
	ui.close()
	ui.page = "creek_switch"
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f5",9,16))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",12)
	add_child(stack)
	var top := HBoxContainer.new()
	stack.add_child(top)
	caption = ui.label(top,"",18,ui.HONEY,true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspect = ui.button(top,"Points    /    Space",toggle_view)
	inspect.focus_mode = Control.FOCUS_NONE
	var keys := HBoxContainer.new()
	stack.add_child(keys)
	keys.add_theme_constant_override("separation",10)
	ui.button(keys,"1    Local curve",choose.bind(false))
	ui.button(keys,"2    Red Bluff",choose.bind(true))
	send = ui.button(keys,"",depart,ui.RED)
	send.custom_minimum_size.x = 303
	ui.button(keys,"Esc    Back",cancel,ui.INK)
	for key in keys.get_children(): key.focus_mode = Control.FOCUS_NONE
	choose(false)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_MINSIZE)
	offset_top -= 24.
	offset_bottom -= 24.
	g.reset_view()
	frame()

func toggle_view():
	detail = not detail
	inspect.text = "Stand    /    Space" if detail else "Points    /    Space"
	frame()

func frame():
	var g = ui.game
	if detail:
		var stand = g.bluff.stand
		g.focus = stand.transform*Vector3(-.09,.12,.07)
		g.distance = 2.49
		g.yaw = stand.rotation.y+.32
		g.pitch = 1.08
		g.update_view()
		return
	g.focus = g.bluff.stand.transform*Vector3(-.24,.54,-.54)
	g.distance = 5.75
	g.yaw = -1.82
	g.pitch = .58
	g.update_view()

func choose(west: bool):
	var g = ui.game
	if g.bluff.stand.west!=west:
		g.bluff.stand.west = west
		g.desk_sound(preload("res://audio/clack.wav"))
	caption.text = "Creek switch    /    "+("Red Bluff    •    26½ seconds" if west else "Local curve    •    14 seconds")
	send.disabled = ui.s.done!=7 or (west and not g.Bluff.eligible(ui.s))
	if ui.s.done!=7: send.text = "Finish booking first"
	elif west and ui.s.album.selected>=0: send.text = "Photo requires local train"
	elif send.disabled: send.text = "Needs Red Bluff booking"
	else: send.text = "Return    Depart    +$%d"%ui.s.quote()

func leave():
	ui.switch_panel = null
	ui.controls.show()
	ui.close()
	queue_free()

func cancel():
	ui.game.bluff.stand.west = false
	leave()
	previous.recall(0,ui.game)
	ui.open("west")

func depart():
	if send.disabled: return
	var west: bool = ui.game.bluff.stand.west
	if detail: toggle_view()
	leave()
	if west: ui.game.run_west(false)
	else: ui.game.act(3)

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_1,KEY_LEFT: choose(false)
		KEY_2,KEY_RIGHT: choose(true)
		KEY_ENTER,KEY_KP_ENTER: depart()
		KEY_ESCAPE: cancel()
		KEY_SPACE: toggle_view()
		KEY_M: ui.game.toggle_sound()
