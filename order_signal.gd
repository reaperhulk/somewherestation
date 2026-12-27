extends Control

# One moving enamel sign per work order. Its foot tracks the same baked
# rail point as the locomotive, even when the player orbits the train.
const POWER := 0
const COAST := 1
const BRAKE := 2
const WHISTLE := 3
const KEYS := ["↑","→","Space","X"]
const NAMES := ["Power","Coast","Brake","Whistle"]
const INK := Color("152a2b")
const CREAM := Color("fff1ce")
const GOLD := Color("ffca79")
const READY := Color("8fdfbb")
var cab
var job
var action := -1
var urgent := false
var held := false
var foot := Vector2.ZERO
var gap := 0.
var rail := Vector3.ZERO
var last := -1.
var on_screen := false
var plate := StyleBoxFlat.new()

func setup(driver,order):
	cab = driver
	job = order
	size = Vector2(184,56)
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plate.bg_color = INK
	plate.set_corner_radius_all(8)
	plate.set_border_width_all(2)
	plate.shadow_color = Color(0,0,0,.42)
	plate.shadow_size = 4
	plate.shadow_offset = Vector2(1,3)
	sync()

func _process(_delta):
	if job.missed or (job.complete() and (job.receiving or not job.payment)):
		hide()
		set_process(false)
		return
	sync()

func sync():
	visible = cab.game.order_signals and not job.missed and not job.complete() and not cab.window_busy() and cab.game.desk.page==""
	if not visible: return
	var game = cab.game
	var mark: float = job.marks[job.hit]
	if mark!=last:
		last = mark
		var line: Curve3D = cab.line.route if cab.line else game.path
		rail = line.sample_baked(fposmod(game.PARKED+mark,line.get_baked_length()),true)
	gap = mark-job.position_at
	action = job.required(job.hit) if job.town==0 else BRAKE if job.town==1 else WHISTLE
	urgent = absf(gap)<=job.radius
	if job.town==0:
		urgent = gap<=2.25
		if job.build_speed():
			action = POWER
			urgent = cab.lever!=POWER
	if cab.speed==0. and cab.lever!=POWER:
		action = POWER
		urgent = true
	held = action!=WHISTLE and cab.lever==action
	var viewport := get_viewport_rect().size
	var camera: Camera3D = game.camera
	var tip := rail+Vector3.UP*1.94
	var point := camera.unproject_position(tip)
	on_screen = not camera.is_position_behind(tip) and Rect2(Vector2.ZERO,viewport).has_point(point)
	if not on_screen: point = Vector2(viewport.x*.5,viewport.y*.23)
	var top := clampf(point.y-size.y-40.,24.,maxf(24.,viewport.y*.23))
	var left := clampf(point.x-size.x*.5,16.,viewport.x-size.x-16.)
	var corner := Vector2(left,top).round()
	global_position = corner
	foot = point-corner
	plate.border_color = READY if held else GOLD if urgent else Color("83c2da")
	queue_redraw()

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if not event.pressed or not is_visible_in_tree(): return
		if action==WHISTLE: cab.sound_call()
		else: cab.set_lever(action)
		sync()

func _draw():
	var accent := plate.border_color
	var mid := size.x*.5
	if on_screen and foot.y>size.y+10.:
		var pin := Vector2(mid,size.y)
		var tip := pin+(foot-pin).limit_length(86.)
		draw_line(pin,tip,INK,4.,true)
		draw_line(pin,tip,accent,2.,true)
		draw_circle(tip,5.,INK)
		draw_circle(tip,3.,accent)
	draw_style_box(plate,Rect2(Vector2.ZERO,size))
	var font := get_theme_default_font()
	draw_rect(Rect2(7,7,59,42),accent)
	draw_string(font,Vector2(7,34 if action==BRAKE else 36),KEYS[action],HORIZONTAL_ALIGNMENT_CENTER,59,16 if action==BRAKE else 23,INK)
	draw_string(font,Vector2(77,25),NAMES[action],HORIZONTAL_ALIGNMENT_LEFT,102,18,CREAM)
	var status := "Hold" if held else "Now" if urgent else "%.1f yd"%maxf(0.,gap)
	draw_string(font,Vector2(77,45),status,HORIZONTAL_ALIGNMENT_LEFT,102,15,accent)
