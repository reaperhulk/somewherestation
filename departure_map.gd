extends HBoxContainer

# A fixed scale for the entire board. Every service uses the same points
# as the wheels, including a Limited that hasn't run for the first time.
const INK := Color("142f30")
const GOLD := Color("ffc76f")
const PAPER := Color("ffedbf")
const QUIET := Color("a4c0b3")
const CALLS := {
	"local":[], "bend":["bend"], "east":["east"], "west":["west"],
	"halt":["halt"], "limited":["west","east"], "canyon":["west","bend"],
	"flyer":["bend","east"], "flats":["flats","east"]
}
var rows := VBoxContainer.new()
var chart := Control.new()
var links := []
var buttons := {}
var routes := {}
var tracks := {}
var schedule := {}
var titles := {}
var history := {}
var selected := ""
var bounds := Rect2()
var depot: Vector2

func project(where: Vector3) -> Vector2:
	return Vector2(26,75)+(Vector2(where.x,where.z)-bounds.position)/bounds.size*Vector2(364,88)

# The map is a few hundred pixels wide even after the railway grows.
# Keep the bends to within a third of a pixel and omit intermediate ties.
static func trace(points: PackedVector2Array, first: int, last: int, out: PackedVector2Array):
	var split := -1
	var error := .3*.3
	var a := points[first]
	var b := points[last]
	for i in range(first+1,last):
		var p := points[i]
		var d := p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))
		if d>error:
			split = i
			error = d
	if split<0:
		out.append(b)
		return
	trace(points,first,split,out)
	trace(points,split,last,out)

func build(ui, options: Dictionary):
	var game = ui.game
	var book = ui.s.register
	ui.sheet.add_child(self)
	add_theme_constant_override("separation",22)
	add_child(rows)
	rows.add_theme_constant_override("separation",10)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(chart)
	chart.custom_minimum_size = Vector2(416,306)
	chart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chart.draw.connect(plot)
	var jobs = ui.branch_jobs
	var lines := {"local":game.path,"bend":game.path}
	if game.bluff:
		lines.west = game.bluff.route
		lines.halt = lines.west
		lines.canyon = lines.west
	if game.east:
		lines.east = game.east.route
		lines.flyer = lines.east
	if game.flats: lines.flats = game.flats.route
	if "limited" in options:
		lines.limited = game.through.route if game.through else jobs.Limited.alignment(game.path,game.bluff.section,game.east.route)
	var targets := {"west":jobs.West.DOCK,"halt":jobs.West.HALT,"bend":jobs.Bend.STOP,
		"east":jobs.East.STOP,"flats":game.Flats.WATER}
	var freight: int = ui.s.manifest[1]
	var cars := {"west":3 if freight==0 else 2, "bend":3 if freight==2 else 2,
		"east":3 if freight==1 else 2, "halt":2, "flats":1}
	var places := {"west":"Red Bluff","bend":"Silver Bend","east":"Cottonwood","halt":"Juniper Halt","flats":"Cider Flats"}
	var rate: float = 14./game.path.get_baked_length()
	var home: Vector3 = game.path.sample_baked(game.PARKED,true)
	bounds = Rect2(Vector2(home.x,home.z),Vector2.ZERO)
	for line in lines.values():
		if tracks.has(line): continue
		tracks[line] = PackedVector2Array()
		for p in line.get_baked_points(): bounds = bounds.expand(Vector2(p.x,p.z))
	for line in tracks:
		var path := PackedVector2Array()
		for p in line.get_baked_points(): path.append(project(p))
		var stroke := PackedVector2Array([path[0]])
		trace(path,0,path.size()-1,stroke)
		tracks[line] = stroke
	depot = project(home)
	for train in options:
		var path: Curve3D = lines[train]
		routes[train] = tracks[path]
		titles[train] = jobs.TRAINS[train]
		history[train] = "First punch available" if not book.punches.has(train) else "First ride    /    Day %d"%book.punches[train]
		if book.homeward()==train: history[train] = "Next return stamp"
		var stops := []
		var dwell := 0.
		for site in CALLS[train]:
			var offset := path.get_closest_offset(targets[site])
			var car: int = cars[site]
			var eta: float = (offset+game.CAR_OFFSETS[car]-game.PARKED)*rate+dwell
			var load_name: String = ["","Water","Coach","Freight"][car]
			stops.append([project(path.sample_baked(offset,true)),places[site],load_name,eta])
			dwell += game.Branch.DWELL
		stops.append([depot,"Somewhere","Home",rate*path.get_baked_length()+dwell])
		schedule[train] = stops

func add_train(button: Button, train: String):
	links.append(button)
	buttons[train] = button
	button.focus_entered.connect(preview.bind(train))
	button.gui_input.connect(point.bind(button))

func point(event: InputEvent, button: Button):
	if event is InputEventMouseMotion and event.relative!=Vector2.ZERO and not button.has_focus():
		button.grab_focus()

func preview(train: String):
	if selected==train: return
	if selected:
		buttons[selected].get_theme_stylebox("normal").bg_color = Color("1c423c")
	selected = train
	buttons[train].get_theme_stylebox("normal").bg_color = Color("963e27")
	chart.queue_redraw()

func text_at(pos: Vector2, value: String, color: Color, pixels := 16):
	chart.draw_string(get_theme_default_font(),pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func plot():
	if not selected: return
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),INK)
	chart.draw_rect(Rect2(Vector2(5,5),chart.size-Vector2(10,10)),Color("b48c54"),false,1.)
	text_at(Vector2(19,33),titles[selected],PAPER,20)
	var caption: String = history[selected]
	var width := get_theme_default_font().get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	text_at(Vector2(396-width,32),caption,GOLD,15)
	for path in tracks.values():
		if path!=routes[selected]: chart.draw_polyline(path,Color("49655e"),3.,true)
	chart.draw_polyline(routes[selected],GOLD,5.,true)
	chart.draw_polyline(routes[selected],INK,1.,true)
	chart.draw_line(Vector2(18,189),Vector2(398,189),Color("987847"))
	var calls: Array = schedule[selected]
	for i in calls.size():
		var row: Array = calls[i]
		var color := PAPER if i==calls.size()-1 else GOLD
		var y := 215+31*i
		for pos in [row[0],Vector2(30,y-6)]:
			chart.draw_circle(pos,14,INK,true,-1,true)
			chart.draw_circle(pos,11,color,true,-1,true)
			text_at(pos+Vector2(-5,6),str(i+1),INK,16)
		text_at(Vector2(51,y),row[1],color)
		text_at(Vector2(222,y),row[2],QUIET)
		text_at(Vector2(335,y),"%.1f s"%row[3],PAPER)
	if calls.size()==1: text_at(Vector2(51,249),"Nonstop around the valley",QUIET)
