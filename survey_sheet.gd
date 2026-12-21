extends TextureRect

# Equal runs between stakes. The two end benchmarks are fixed at 40 feet.
const LEVELS := [[5,4,3],[6,8,2],[8,5,1],[6,8,2],[5,3,4]]
const INK := Color("413226")
const SEA := Color("216060")
const RUST := Color("a43620")
const PAPER := Color("f6e2b5")
var rows := [1,1,1,1,1]
var cursor := 0
var drag := -1
var title: Font
signal revised

var view: SubViewport
var paper: Control

func _init():
	expand_mode = EXPAND_IGNORE_SIZE
	custom_minimum_size = Vector2(610,293)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

# Cache the contour lines and lettering together. Nothing on the paper
# moves between stake changes, even while the railway behind it runs.
func _ready():
	view = SubViewport.new()
	view.disable_3d = true
	view.gui_disable_input = true
	add_child(view)
	paper = Control.new()
	view.add_child(paper)
	paper.draw.connect(paint)
	texture = view.get_texture()
	get_viewport().size_changed.connect(fit)
	fit()

func fit():
	var scale_factor := clampi(ceili(get_viewport().get_final_transform().get_scale().x),1,3)
	view.size = Vector2i(custom_minimum_size)*scale_factor
	view.size_2d_override = Vector2i(custom_minimum_size)
	view.size_2d_override_stretch = true
	redraw_sheet()

func redraw_sheet():
	paper.queue_redraw()
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

func elevation(column: int) -> int:
	return LEVELS[column][rows[column]] if column in range(5) else 4

func slope(column: int) -> int:
	return elevation(column)-elevation(column-1)

func errors() -> int:
	var count := 0
	for i in 6:
		if absi(slope(i))>1: count += 1
	return count

func route() -> int:
	if errors(): return -1
	return 0 if rows[2]==1 else 1

func point(column: int, row: int) -> Vector2:
	return Vector2(305+(column-2)*86,147+(row-1)*71)

func pin(column: int) -> Vector2:
	return point(column,rows[column] if column in range(5) else 1)

func move_pin(column: int, row: int):
	if cursor==column and rows[column]==row: return
	cursor = column
	if rows[cursor]!=row:
		rows[cursor] = row
		revised.emit()
	redraw_sheet()

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		drag = -1
		if not event.pressed: return
		for i in 5:
			for j in 3:
				if point(i,j).distance_to(event.position)<31.:
					drag = i
					move_pin(i,j)
					accept_event()
					return
	elif event is InputEventMouseMotion and drag>=0:
		if not event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			drag = -1
			return
		move_pin(drag,clampi(roundi((event.position.y-76.)/71.),0,2))
		accept_event()

func ink(at: Vector2, value: String, pt: int, color: Color, serif := false):
	paper.draw_string(title if serif else ThemeDB.fallback_font,at-Vector2(175,0),value,HORIZONTAL_ALIGNMENT_CENTER,350,pt,color)

func paint():
	paper.draw_rect(Rect2(Vector2.ZERO,custom_minimum_size),PAPER)
	paper.draw_rect(Rect2(6,6,598,281),Color("a67c4d"),false,1.)
	paper.draw_rect(Rect2(9,9,592,275),Color("c69d62"),false,1.)
	# Contours around the two sandstone outcrops and a wash below them.
	for side in [-1,1]:
		for ring in 7:
			var loop := PackedVector2Array()
			for step in 81:
				var angle := TAU*step/80.
				var radius := 21.+ring*9.+4.*cos(angle*3.)+3.*sin(angle*5.)
				loop.append(Vector2(305+side*86,131)+Vector2(cos(angle),sin(angle)*1.26)*radius)
			paper.draw_polyline(loop,Color("ae764a80"),1.1,true)
	for wave in 3:
		var wash := PackedVector2Array()
		for x in range(18,594,4):
			wash.append(Vector2(x,222.+wave*3.+11.*sin(x*.035)+6.*sin(x*.09)))
		paper.draw_polyline(wash,Color("43849398"),1.5,true)
	ink(Vector2(305,36),"Red Bluff    •    Road survey",21,INK,true)
	ink(Vector2(63,34),"1887",14,INK,true)
	ink(Vector2(536,34),"FEET",12,INK)
	ink(Vector2(50,114),"Camp",16,INK,true)
	ink(Vector2(560,114),"Bluff",16,INK,true)
	for i in 5:
		paper.draw_dashed_line(point(i,0),point(i,2),Color("76513199"),1.6,4.)
		for j in 3:
			if rows[i]==j: continue
			var at := point(i,j)
			paper.draw_circle(at,18.,PAPER)
			paper.draw_circle(at,18.,Color("977148"),false,1.5,true)
			ink(at+Vector2.DOWN*6,str(LEVELS[i][j]*10),16,INK)
	for i in 6:
		var a := pin(i-1)
		var b := pin(i)
		if absi(slope(i))>1:
			paper.draw_dashed_line(a,b,RUST,4.,7.)
			var middle := (a+b)*.5
			paper.draw_circle(middle,10.,RUST)
			ink(middle+Vector2.DOWN*5,"!",14,PAPER)
		else: paper.draw_line(a,b,SEA,4.,true)
	for i in range(-1,6):
		var at := pin(i)
		if i==cursor: paper.draw_circle(at,26.,RUST,false,2.,true)
		paper.draw_circle(at,20.,INK if i in [-1,5] else SEA,true,-1.,true)
		ink(at+Vector2.DOWN*6,str(elevation(i)*10),17,PAPER)
		if i in range(5): ink(Vector2(at.x,273),str(i+1),15,INK,true)
