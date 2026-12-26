extends PanelContainer

var game
var swing
var winter
var dock
var frame: Transform3D
var hint: Label
var button: Button
var streak := 0
var latched := false
var running := false
var missed := false
var train := ""

func build(ui):
	game = ui.game
	winter = ui.s.council.winter
	swing = game.bluff.swing
	train = ui.s.council.NAMES[winter.swing_line]
	game.focus = swing.ANCHOR+Vector3(0,-1.29,0)
	game.yaw = -.47
	game.pitch = .16
	game.distance = 2.87
	game.update_view()
	frame = game.camera.global_transform
	game.swing_dock = self
	dock = ui.controls.get_node("StationDock")
	dock.hide()
	ui.controls.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f5",9))
	var column := VBoxContainer.new()
	add_child(column)
	hint = ui.label(column,"",17,ui.CREAM,true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	column.add_child(row)
	button = ui.button(row,"",push,ui.GREEN)
	ui.button(row,"Return    Winter freight",back,ui.INK)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	refresh()

func on_gold() -> bool:
	return running and not latched and swing.speed>0. and absf(swing.angle)<.067

func refresh():
	var cue := "Space    Push on gold" if on_gold() else "Wait for gold" if running else "Space    Start swing"
	if cue==button.text: return
	button.text = cue
	var gold := on_gold()
	for state in ["normal","hover"]:
		button.get_theme_stylebox(state).bg_color = Color("ffcb65") if gold else Color(game.desk.GREEN if state=="normal" else "34665a")
	for key in ["font_color","font_hover_color"]:
		button.add_theme_color_override(key,Color(game.desk.INK if gold else game.desk.CREAM))
	if winter.swing_ready:
		hint.text = train+"    •    When “Coast to gold” appears, press →. We’ll brake at the platform."
	elif not running:
		hint.text = "Three good pushes teach the "+train+" crew to brake for you while coasting."
	else:
		hint.text = "%d / 3    •    "%streak+("Push now as the seat swings out." if on_gold() else "Try the next pass. You keep your good pushes." if missed else "Watch the seat return. Push when the button turns gold.")

func push():
	if not running:
		running = true
		swing.speed = .27
		latched = true
	elif on_gold():
		streak = mini(3,streak+1)
		swing.speed = minf(.405,swing.speed+.093)
		latched = true
		missed = false
		if streak==3 and not winter.swing_ready:
			winter.swing_ready = true
			game.store_progress()
		game.desk_sound(preload("res://audio/atlas_bell.wav"),1.+.12*streak)
	else:
		missed = true
		button.text = ""
		refresh()
		return
	game.desk_sound(preload("res://audio/clack.wav"),1.)
	refresh()

func advance(delta: float):
	if not running: return
	swing.advance(delta)
	if swing.speed<0.:
		latched = false
		# Keep the practice moving after a long wait.
		if swing.angle<-.065: missed = false
	if absf(swing.angle)<.01 and absf(swing.speed)<.14:
		swing.speed = .22*signf(swing.speed)
	refresh()

func handle(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: push()
			KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE: back()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p: Vector2 = game.camera.unproject_position(swing.seat.global_position)
		var width: float = game.get_viewport().get_visible_rect().size.y
		if absf(event.position.x-p.x)<width*.31 and absf(event.position.y-p.y)<width*.16: push()

func back():
	game.desk.open("winter")

func dismiss():
	swing.rest()
	hide()
	dock.show()
	queue_free()
