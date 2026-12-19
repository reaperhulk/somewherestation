extends Control

# Project the hooks from the ticket window so hit testing follows the
# window size, camera offset and zoom. Leave orbit gestures to the station.
var ui
# A saved camera can enter either display before the first guided visit.
var selected := 0
var pressed := -1
var origin := Vector2.ZERO
var reading := false

func setup(desk):
	ui = desk
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func at_tiles() -> bool:
	return ui.game.focus==ui.game.Tiles.FOCUS

func available() -> bool:
	var game = ui.game
	var display: bool = (at_tiles() and game.scenery.tiles!=null) or (game.focus==game.PinCase.FOCUS and game.scenery.pins!=null)
	return display and not game.moving and not game.special and ui.controls.visible and ui.page=="" and game.distance<=2.5 and absf(angle_difference(game.yaw,-PI/2))<0.8 and game.pitch<0.5

func sync():
	visible = available()
	if visible:
		queue_redraw()
	else:
		pressed = -1

func select(index: int):
	selected = index
	queue_redraw()

func hook(index: int, y := 0.0) -> Vector2:
	var g = ui.game
	if at_tiles():
		return g.camera.unproject_position(g.scenery.tiles.to_global(Vector3((index-4)*g.Tiles.WIDTH,y,0)))
	var point := Vector3(g.PinCase.offset(index),y,0.035)
	return g.camera.unproject_position(g.scenery.pins.to_global(point))

func slot(point: Vector2) -> int:
	var g = ui.game
	var camera: Camera3D = g.camera
	var display: Node3D = g.scenery.tiles if at_tiles() else g.scenery.pins
	var from := display.to_local(camera.project_ray_origin(point))
	var ray := display.global_basis.inverse()*camera.project_ray_normal(point)
	if ray.z>=0: return -1
	var plane := 0.0 if at_tiles() else 0.035
	var hit := from+ray*((plane-from.z)/ray.z)
	if at_tiles():
		var index := floori(hit.x/g.Tiles.WIDTH+4.5)
		return index if index in range(9) and absf(hit.y)<=g.Tiles.WIDTH/2 else -1
	if absf(hit.y)>0.132: return -1
	for i in 9:
		if absf(hit.x-g.PinCase.offset(i))<=0.0605:
			return i
	return -1

func visit(index: int):
	select(index)
	if at_tiles():
		ui.open("tile")
		return
	reading = true
	if ui.s.stamps[index/3]>index%3:
		ui.read_letter(index)
	else:
		ui.read_waybill(index/3)

func handle(event: InputEvent) -> bool:
	if not visible or not available(): return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			select(posmod(selected+(-1 if event.keycode==KEY_LEFT else 1),9))
			return true
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			visit(selected)
			return true
	if event is InputEventMouseMotion:
		if event.button_mask:
			if event.position.distance_to(origin)>5:
				pressed = -1
		else:
			pressed = -1
			var index := slot(event.position)
			if index>=0 and index!=selected:
				select(index)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var index := slot(event.position)
		if event.pressed:
			pressed = index
			origin = event.position
		elif index>=0 and index==pressed and event.position.distance_to(origin)<=5:
			pressed = -1
			visit(index)
			return true
		else:
			pressed = -1
	return false

func _draw():
	if selected<0 or not available(): return
	var mail = ui.s.letters
	var town := selected/3
	var nameplate: String = ui.s.TOWNS[town]+"   /   "+mail.WRITERS[selected]
	var action := "Answer letter"
	if at_tiles():
		if ui.s.charter.tiles & (1<<selected):
			action = "Read the tile"
		elif ui.s.seats.choices[selected]<0:
			action = "Take a window seat"
		else:
			action = "Invite to light the lamp"
	elif mail.dates[selected]:
		action = "Read reply from day %d"%absi(mail.dates[selected])
	elif ui.s.stamps[town]<=selected%3:
		action = "View waybill No. %03d"%(town*3+ui.s.stamps[town]+1)
	elif mail.draft>=0:
		action = "Waiting reply" if mail.draft/2==selected else "Read letter"
	var gold := Color(ui.HONEY)
	var tip := hook(selected,-0.076 if at_tiles() else -0.10)
	var triangle := PackedVector2Array([tip,tip+Vector2(-9,12),tip+Vector2(9,12)])
	draw_colored_polygon(triangle,gold)
	var line := "‹    "+nameplate+"    ›      •      "+action+"      /      Return"
	var font := get_theme_default_font()
	var width := font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var pos := Vector2((size.x-width)*0.5,size.y-178).round()
	draw_style_box(ui.box(ui.INK,7,0),Rect2(pos-Vector2(18,27),Vector2(width+36,42)))
	draw_string(font,pos,line,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(ui.CREAM))
