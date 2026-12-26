extends Node2D

# A diagram of the crossing running alongside this departure. The
# timetable advances at dispatch, so retain the actual riders here.
const CREAM := Color("ffe8bc")
const BRASS := Color("e9ac58")
const DARK := Color("112423")
var cab
var start: String
var finish: String
var passengers := ""
var service := "Garden shuttle"
var paint: Color
var reversed: bool
var last := -1
var box := StyleBoxFlat.new()

func board(driver,w):
	cab = driver
	top_level = true
	box.bg_color = Color("102628f5")
	box.set_corner_radius_all(9)
	var leg: Array = w.shuttle.leg
	if w.fleet>=6: service = "Volunteer brigade"
	start = w.STOPS[leg[0]]
	finish = w.STOPS[leg[1]]
	passengers = leg[2]
	paint = Color(["b54531","267759","366cab"][w.shuttle.route[0]])
	reversed = leg[0]!=w.shuttle.route[0]
	cab.add_child(self)
	update_position()

func update_position():
	position = Vector2(roundf(get_viewport_rect().size.x*.5)-276,18)
	var end: float = cab.line.second_stop if cab.selected==2 else cab.target
	var next := roundi(196.*smoothstep(0.,end,cab.metres))
	if next==last: return
	last = next
	queue_redraw()

func _draw():
	var font := ThemeDB.fallback_font
	draw_style_box(box,Rect2(0,0,552,83))
	draw_string(font,Vector2(16,26),service+"    /    "+passengers,HORIZONTAL_ALIGNMENT_CENTER,520,17,CREAM)
	draw_string(font,Vector2(4,61),finish if reversed else start,HORIZONTAL_ALIGNMENT_CENTER,130,16,CREAM)
	draw_string(font,Vector2(418,61),start if reversed else finish,HORIZONTAL_ALIGNMENT_CENTER,130,16,CREAM)
	draw_line(Vector2(136,69),Vector2(416,69),BRASS,2)
	for x in [136,416]: draw_circle(Vector2(x,69),4,BRASS)
	var x := 178+(196-last if reversed else last)
	draw_rect(Rect2(x-26,39,52,24),paint)
	draw_rect(Rect2(x-29,36,58,4),BRASS)
	for i in 4: draw_rect(Rect2(x-23+i*12,42,9,10),CREAM)
	draw_rect(Rect2(x-26,56,52,2),BRASS)
	for side in [-1,1]:
		draw_circle(Vector2(x+side*16,64),6,DARK)
		draw_circle(Vector2(x+side*16,64),3,BRASS)
	var direction := -1 if reversed else 1
	for side in [-1,1]:
		draw_line(Vector2(x+direction*31,49+side*6),Vector2(x+direction*38,49),BRASS,3,true)
