extends PanelContainer

var game
var caption: Label
var mask := Control.new()
var exposing := false
var had_controls := true
var previous_dusk := false

func build(station):
	game = station
	var ui = game.desk
	# The album has a fixed mount. Show the actual crop on taller Mac displays.
	ui.add_child(mask)
	ui.move_child(mask,get_index())
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.draw.connect(show_crop)
	visibility_changed.connect(func(): mask.visible = visible)
	var row := HBoxContainer.new()
	add_theme_stylebox_override("panel",ui.box(ui.INK,7,12))
	add_child(row)
	row.add_theme_constant_override("separation",12)
	caption = ui.label(row,"",16,ui.HONEY)
	ui.button(row,"Day or dusk   ·   L",light)
	ui.button(row,"Reframe   ·   R",frame)
	ui.button(row,"Take photo   ·   Return",expose,ui.RED)
	ui.button(row,"Skip   ·   Esc",skip)
	for item in row.get_children():
		if item is Button:
			item.focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM,true)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_top = -22
	offset_bottom = -22
	hide()

func show_crop():
	var size := mask.size
	var frame := Vector2(16,9)*minf(size.x/16.0,size.y/9.0)
	var edge := (size-frame)*0.5
	var shadow := Color("0e1114bc")
	if edge.y>0.1:
		mask.draw_rect(Rect2(0,0,size.x,edge.y),shadow)
		mask.draw_rect(Rect2(0,size.y-edge.y,size.x,edge.y),shadow)
	if edge.x>0.1:
		mask.draw_rect(Rect2(0,0,edge.x,size.y),shadow)
		mask.draw_rect(Rect2(size.x-edge.x,0,edge.x,size.y),shadow)

func begin():
	had_controls = game.desk.controls.visible
	game.desk.controls.hide()
	previous_dusk = game.sunset
	caption.text = "Orbit  Arrows    /    Pan  Shift + arrows    /    Zoom  + −"
	show()
	frame()

func frame():
	match game.service.album.selected:
		0: game.engine_view()
		1: game.bridge_view()
		2: game.tunnel_view()
	game.update_view()

func light():
	game.sunset = not game.sunset
	game.evening = float(game.sunset)
	game.lighting()

func expose():
	if exposing or not visible:
		return
	exposing = true
	hide()
	# Keep travel frozen until the frame without any interface has rendered.
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	develop(image)

func develop(image: Image):
	exposing = false
	var album = game.service.album
	var slot: int = album.selected
	if not album.develop(image):
		caption.text = "No print. Try again or skip."
		show()
		return
	game.service.register.photo(game.service.day-1,album.SCENE[slot])
	game.service.last_report = "New photograph    •    "+album.SCENE[slot]+". See it at the Copper Hotel."
	game.play_effect(preload("res://audio/clack.wav"))
	finish()

func skip():
	game.service.plan_photo(-1)
	finish()

func finish():
	hide()
	game.sunset = previous_dusk
	game.desk.controls.visible = had_controls
	game.reset_view()
	game.update_view()
	game.refresh()
	game.store_progress()
