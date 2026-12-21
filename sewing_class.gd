extends "res://site_work.gd"

const Cloth = preload("res://school_shades.gd")
const Quilt = preload("res://school_quilt.gd")
const STEP := Cloth.WIDTH*.92/4.
var frame: Cloth
var numbers := []
var bits := 0
var cursor := 0
var pair := [-1,-1]
var undo := []
var hint: Label
var finish: Button
var dye: Button

static func open(g):
	if g.moving or g.site_work or g.service.stamps[1]<2: return
	g.site_work = new()
	g.site_work.begin(g,4)

func begin(g, i: int):
	game = g
	index = i
	var ui = g.desk
	ui.close()
	ui.controls.hide()
	ui.add_child(self)
	var work = ui.s.shades
	bits = work.draft if work.draft else (work.hung if work.hung else Quilt.START)
	g.school_view()
	if g.cottonwood.shades: g.cottonwood.shades.hide()
	frame = Cloth.new()
	g.add_child(frame)
	frame.build(true)
	for j in 8:
		var digit := Label3D.new()
		digit.position = Vector3((j-1.5)*STEP,.416,.02) if j<4 else Vector3(.403,(5.5-j)*STEP,.02)
		digit.font_size = 58
		digit.pixel_size = .00117
		digit.outline_size = 10
		digit.outline_modulate = Color("13252a")
		numbers.append(digit)
		frame.add_child(digit)
	game.focus = Cloth.CENTER+Vector3(.027,.04,0)
	game.distance = 1.73
	game.yaw = 0.
	game.pitch = 0.
	game.update_view()
	add_theme_stylebox_override("panel",ui.box("142425fa",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",8)
	hint = ui.label(stack,"",18,ui.HONEY,true)
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",8)
	ui.button(row,"Space    Pick / swap",choose)
	dye = ui.button(row,"",tint)
	ui.button(row,"H    Hint",help)
	ui.button(row,"Z    Undo",back)
	finish = ui.button(row,"Return    Hang shades",hang,ui.RED)
	ui.button(row,"Esc    Save for later",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_top = -134
	offset_bottom = -18
	refresh()

func refresh():
	frame.paint(bits)
	frame.cloth.set_shader_parameter("picked",pick)
	frame.cloth.set_shader_parameter("cursor",cursor if pair[0]<0 else -1)
	frame.cloth.set_shader_parameter("suggestion",Vector2(pair[0],pair[1]))
	for i in 8:
		var n := Quilt.line(bits,(i+4)%8)
		numbers[i].text = str(n)
		numbers[i].modulate = Color("8affcd") if n==2 else Color("ffdfac")
	dye.text = "D    "+Quilt.COLORS[bits>>16]
	finish.disabled = not Quilt.balanced(bits)
	hint.text = "Shade the slates    /    Swap patches. Leave two cream squares in each row and column.    ← ↑ ↓ →    Move"
	if not finish.disabled: hint.text = "“Now we can see the slate in the afternoon.”    /    Hang the shades or try another design."
	elif pair[0]>=0: hint.text = "Swap the outlined squares. Press Space twice or click both."
	elif pick>=0: hint.text = "Choose the other color to swap.    /    Each number counts the cream squares in that line."

func choose():
	if pick<0:
		pick = cursor
		if pair.has(cursor): cursor = pair[1-pair.find(cursor)]
		else: pair = [-1,-1]
	elif pick==cursor:
		pick = -1
		pair = [-1,-1]
	elif ((bits>>pick)^(bits>>cursor))&1:
		undo.append(bits)
		bits ^= (1<<pick)|(1<<cursor)
		pick = -1
		pair = [-1,-1]
	else:
		pick = cursor
		pair = [-1,-1]
	game.desk_sound(game.CHECK_MARK if Quilt.balanced(bits) else game.TAG)
	refresh()

func tint():
	undo.append(bits)
	bits = (bits+65536)%(3<<16)
	refresh()

func help():
	if Quilt.balanced(bits): return
	pick = -1
	pair = Quilt.hint(bits)
	cursor = pair[0]
	refresh()

func back():
	if pick<0 and undo: bits = undo.pop_back()
	pick = -1
	pair = [-1,-1]
	refresh()

func hang():
	if Quilt.balanced(bits): leave(true)

func handle(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var cam = game.camera
		var origin: Vector3 = cam.project_ray_origin(event.position)
		var ray: Vector3 = cam.project_ray_normal(event.position)
		var p := origin+ray*((Cloth.CENTER.z-origin.z)/ray.z)-Cloth.CENTER
		# Invert the sag sewn into the bottom edge of the rendered fabric.
		var sag := .012*sin(PI*(p.x/Cloth.WIDTH+.5))
		p.y = (p.y+.5*sag)/(1.+sag/Cloth.WIDTH)
		var cell := (Vector2(p.x,-p.y)/STEP+Vector2.ONE*2.).floor()
		if Rect2(0,0,4,4).has_point(cell):
			cursor = int(cell.x+cell.y*4)
			choose()
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_SPACE: choose()
		KEY_D: tint()
		KEY_H: help()
		KEY_Z: back()
		KEY_ENTER,KEY_KP_ENTER: hang()
		KEY_ESCAPE: leave(false)
		KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
			cursor = (cursor+16+{KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-4,KEY_DOWN:4}[event.keycode])%16
			pair = [-1,-1]
			refresh()

func leave(keep: bool):
	if not game.site_work: return
	var work = game.service.shades
	work.draft = bits if not keep else 0
	if keep:
		work.hung = bits
		game.cottonwood.settle(game.service,game.evening)
		game.desk_sound(game.CHECK_MARK)
	if game.cottonwood.shades: game.cottonwood.shades.show()
	game.store_progress()
	game.site_work = null
	frame.queue_free()
	hide()
	queue_free()
	game.desk.controls.show()
	game.school_view()
	if keep:
		game.focus = Vector3(23.72,1.01,.55)
		game.distance = 6.65
		game.pitch = .09
		game.yaw = -.14
		game.update_view()
	game.desk.update()
