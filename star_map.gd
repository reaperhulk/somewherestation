extends Control

# A printed plate. Positions are schematic, with Orion rotated to fit the paper.
const POINTS := [
	[Vector2(58,139),Vector2(146,78),Vector2(236,82),Vector2(330,108),Vector2(364,166),Vector2(510,150),Vector2(545,54)],
	[Vector2(60,56),Vector2(194,157),Vector2(308,82),Vector2(444,147),Vector2(550,52)],
	[Vector2(93,161),Vector2(121,47),Vector2(273,69),Vector2(301,105),Vector2(326,139),Vector2(519,166),Vector2(543,43)]
]
const OFFSET := [[21,-12,-12,-12,21,21,-12],[-12,21,-12,21,-12],[21,-12,-12,5,21,21,-12]]
signal picked(index: int)
var chart: int
var mask: int
var options: Array
var names: Array

func setup(club, day: int, paused: bool):
	custom_minimum_size = Vector2(610,210)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if paused else Control.MOUSE_FILTER_STOP
	chart = club.chart
	mask = club.marks[chart]
	options = [] if paused else club.options(day)
	names = club.NAMES[chart]

func star_at(point: Vector2) -> int:
	var local := point-(size-custom_minimum_size)*0.5
	for i in options:
		if local.distance_to(POINTS[chart][i])<=20.0:
			return i
	return -1

func _get_tooltip(at_position: Vector2) -> String:
	var i := star_at(at_position)
	return "Preview "+names[i] if i>=0 else ""

func _gui_input(event: InputEvent):
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if star_at(event.position)>=0 else CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var i := star_at(event.position)
		if i>=0:
			accept_event()
			picked.emit(i)

func _draw():
	var paper := Color("102338")
	var ink := Color("ffe0a2")
	var faint := Color("7996aa")
	draw_rect(Rect2(Vector2.ZERO,size),paper)
	draw_rect(Rect2(Vector2.ONE*5,size-Vector2.ONE*10),Color("956e43"),false,1)
	draw_set_transform((size-custom_minimum_size)*0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887+chart
	for i in 320:
		var dot := Vector2(rng.randf_range(11,599),rng.randf_range(11,199))
		draw_circle(dot,rng.randf_range(0.3,1.1),Color(0.83,0.91,1,rng.randf_range(0.14,0.56)),true,-1,true)
	var points: Array = POINTS[chart]
	var edges := []
	for i in range(1,points.size()):
		edges.append([i-1,i])
	if chart==0: edges.append([3,6])
	if chart==2: edges.append_array([[0,4],[2,6]])
	for pair in edges:
		var a: int = pair[0]
		var b: int = pair[1]
		if mask&(1<<a) and mask&(1<<b):
			draw_line(points[a],points[b],ink,1.6,true)
		else:
			draw_dashed_line(points[a],points[b],Color("41647d"),1,5)
	for i in points.size():
		var pos: Vector2 = points[i]
		var lit := bool(mask & (1<<i))
		var next := i in options
		var paint := ink if lit else (Color.WHITE if next else faint)
		draw_circle(pos,7,paper)
		if next:
			draw_circle(pos,10,Color("f1aa57"),false,1.5,true)
		if lit:
			draw_circle(pos,12,Color(1,0.64,0.24,0.13),true,-1,true)
			for axis in [Vector2.RIGHT,Vector2.UP]:
				draw_line(pos-axis*7,pos+axis*7,ink,1,true)
		draw_circle(pos,3.6 if lit or next else 2.5,paint,true,-1,true)
		var shift := Vector2(69,0) if chart==2 and i==3 else Vector2.ZERO
		var origin := pos+shift+Vector2(-90,OFFSET[chart][i])
		draw_string_outline(get_theme_default_font(),origin,names[i],HORIZONTAL_ALIGNMENT_CENTER,180,14,5,paper)
		draw_string(get_theme_default_font(),origin,names[i],HORIZONTAL_ALIGNMENT_CENTER,180,14,paint)
