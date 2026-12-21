extends Control

# Only charter previews need this inset. Red Bluff depends on the buildings
# actually included in the plan. The other lines open with the stamps.
enum { PLANNED, OPEN, NEW }
const INK := Color("173936")
const PAPER := Color("f8e6bf")
const GOLD := Color("ffbf60")
const MIST := Color("b4c8bc")
const SITES := [Vector2(72,99),Vector2(342,99),Vector2(207,78)]
var routes := [PLANNED,PLANNED,PLANNED]
var captions := ["","",""]
var names: Array
var title: Font
var two_days := false
var full_plan := false
signal town_picked(index: int)
var summary := ""
var car := ""
var pin := -1

func choose_car(name_text: String, town: int):
	car = name_text
	pin = town
	mouse_filter = MOUSE_FILTER_STOP
	queue_redraw()

func hit(point: Vector2) -> int:
	var local := point-((size-custom_minimum_size)*.5).round()
	for i in 3:
		if Rect2(SITES[i].x-67.,33. if i==2 else 85.,134.,62. if i==2 else 74.).has_point(local):
			return i
	return -1

func _gui_input(event: InputEvent):
	if car.is_empty(): return
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hit(event.position)>=0 else CURSOR_ARROW
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var index := hit(event.position)
		if index>=0:
			accept_event()
			town_picked.emit(index)


func _init():
	custom_minimum_size = Vector2(414,210)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

static func access(level: int, school: int, band: int) -> Array:
	return [level>=2,school>=2,band>=1]

func project(before, plan, p: int, f: int, tomorrow: bool):
	full_plan = false
	two_days = tomorrow
	names = plan.TOWNS
	var current := access(before.level,before.stamps[1],before.stamps[2])
	var east: int = plan.stamps[1]+int(plan.charter.after(plan,1,p,f)==plan.charter.COMPLETE)
	var north: int = plan.stamps[2]+int(plan.charter.after(plan,2,p,f)==plan.charter.COMPLETE)
	show_lines(current,plan,east,north)

func completed(before,plan):
	full_plan = true
	names = plan.TOWNS
	show_lines(access(before.level,before.stamps[1],before.stamps[2]),plan,plan.stamps[1],plan.stamps[2])

func show_lines(current: Array,plan,east: int,north: int):
	var future := access(plan.level,east,north)
	for i in 3:
		routes[i] = OPEN if current[i] else (NEW if future[i] else PLANNED)
	captions[0] = ["Office, then store","Build the store","Freight only","Both cars","Both cars"][plan.level]
	captions[1] = ["Needs corral","Needs school","Schoolhouse","Orchard"][east]
	captions[2] = ["Needs bandstand","Bandstand","Fountain","Clinic"][north]
	queue_redraw()

func centered(x: float, y: float, text: String, color: Color, pt := 14, serif := false):
	var font := title if serif else get_theme_default_font()
	draw_string(font,Vector2(x-90,y),text,HORIZONTAL_ALIGNMENT_CENTER,180,pt,color)

func rail(points: PackedVector2Array, state: int):
	var color := GOLD if state==NEW else PAPER
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		if state==PLANNED:
			draw_dashed_line(a,b,MIST,1.6,5.)
			continue
		var crossbar := (b-a).normalized().orthogonal()*4.
		var ties := maxi(1,roundi(a.distance_to(b)/7.))
		for j in ties:
			var at := a.lerp(b,float(j)/ties)
			draw_line(at-crossbar,at+crossbar,color,1.5,true)
	if state!=PLANNED:
		draw_polyline(points,color,4.,true)
		draw_polyline(points,INK,1.5,true)

func _draw():
	if not title: return
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	draw_rect(Rect2(5,5,size.x-10,size.y-10),Color("b99b67"),false,1.)
	draw_set_transform(((size-custom_minimum_size)*.5).round())
	for side in [-1,1]:
		var ridge := PackedVector2Array()
		for p in [Vector2(85,74),Vector2(104,63),Vector2(113,43),Vector2(137,43),Vector2(145,59),Vector2(161,64),Vector2(169,54),Vector2(182,54),Vector2(194,74)]:
			ridge.append(Vector2(207+side*p.x,p.y))
		draw_colored_polygon(ridge,Color("39554a"))
		draw_polyline(ridge,Color("ad8951"),1.4,true)
		draw_line(Vector2(207+side*100,21),Vector2(207+side*184,21),Color("b99b67"))
	rail([Vector2(162,115),Vector2(174,103),Vector2(240,103),Vector2(252,115),Vector2(252,143),Vector2(240,155),Vector2(174,155),Vector2(162,143),Vector2(162,115)],OPEN)
	for i in 2:
		var d := 2*i-1
		rail([Vector2(207+d*45,125),Vector2(207+d*71,99),SITES[i]],routes[i])
	rail([Vector2(207,103),SITES[2]],routes[2])
	var heading := "AFTER THIS PLAN" if full_plan else ("AFTER BOTH TRAINS" if two_days else "AFTER THIS TRAIN")
	centered(207,26,heading if not car else car+"    /    M TO CHANGE",GOLD,13)
	centered(207,134,"Depot",PAPER,15,true)
	for i in 3:
		var color := [MIST,PAPER,GOLD][routes[i]] as Color
		var site: Vector2 = SITES[i]
		if routes[i]==NEW: draw_circle(site,10.,GOLD,false,1.5,true)
		draw_circle(site,6.,color,true,-1.,true)
		draw_circle(site,3.,INK,true,-1.,true)
		if pin==i:
			draw_circle(site,14.,GOLD,false,2.,true)
			draw_circle(site,4.,GOLD,true,-1.,true)
		centered(site.x,46 if i==2 else 130,names[i],GOLD if pin==i else PAPER,16,true)
		centered(site.x,61 if i==2 else 150,captions[i],color)
	draw_line(Vector2(18,168),Vector2(396,168),Color("827956"))
	if summary:
		draw_string(get_theme_default_font(),Vector2(7,193),summary,HORIZONTAL_ALIGNMENT_CENTER,400,14,PAPER)
		return
	for i in 3:
		var x := 26.+127*i
		rail([Vector2(x,188),Vector2(x+31,188)],i)
		centered(x+76,193,["Planned","Open","New line"][i],[MIST,PAPER,GOLD][i])
