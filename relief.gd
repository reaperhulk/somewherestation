extends Control

const Flags = preload("res://flag_stops.gd")
const PATHS := [
	[4,5,1,2,6,7], [4,8,9,5,6,2,3,7],
	[4,0,1,5,9,10,6,7], [4,8,9,10,6,5,1,2,3,7],
	[4,0,1,2,6,5,9,10,11,7], [4,5,9,10,6,2,3,7]
]
const DIR := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const STEP := [-4,1,4,-1]
const GOLD := Color("ffc868")
const CREAM := Color("fff0ca")
const INK := Color("172d2c")
const CELL := 92
var ui
var plan := []
var target := []
var tracks := []
var route := []
var cursor := 4
var connected := false
var send: Button
var hint: Button
var font: Font
var date: int
var reward: String

func build(desk):
	ui = desk
	name = "Relief"
	var s = ui.s
	date = s.day
	var trip: Dictionary = s.register.entries.front()
	var orders := []
	for call in Flags.unfinished(s):
		orders.append(call.load+"  →  "+s.TOWNS[call.town])
	var destination: String = s.TOWNS[trip.pair[1]]
	var roads = s.council.plans
	if trip.day==2: reward = "Unlock express routes" if trip.pair[0]*3+trip.pair[1]==Flags.opening_keys(s)[1] else ("Build the canyon road" if Flags.ranch(s) else "Build the corral" if Flags.music(s) else "Build the bandstand")
	elif roads.links in [3,5,6]: reward = "Large stage at "+destination
	elif roads.linked(trip.pair[0],trip.pair[1]): reward = "Double stage to "+destination
	elif roads.express_offer(s.charter)>=0: reward = "Express to "+destination
	else: reward = "Open the stage road"
	ui.heading("Relief run    /    "+s.TOWNS[trip.pair[0]]+"   &   "+s.TOWNS[trip.pair[1]])
	ui.label(ui.sheet,"     •     ".join(orders),18,ui.RED,true)
	custom_minimum_size = Vector2(724,302)
	ui.sheet.add_child(self)
	font = get_theme_font("font","Label")
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	ui.label(ui.sheet,"Join the gold rails to the flag. Click to turn a tile or use the arrows and Space.",16,ui.GREEN,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"Esc    Leave",leave,ui.INK)
	hint = ui.button(row,"H    Show a turn",suggest,ui.GREEN)
	send = ui.button(row,"",deliver,ui.RED)
	send.size_flags_horizontal = SIZE_EXPAND_FILL
	for b in row.get_children(): b.focus_mode = FOCUS_NONE
	setup(trip.pair[0]*11+trip.pair[1]*7+trip.day*5+Flags.sponsor(s)*13,s.switches)
	sync()

static func spin(mask: int) -> int:
	return (mask<<1)&15 | mask>>3

func setup(seed_value: int,turns: int):
	plan = PATHS[seed_value%PATHS.size()]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 12:
		var j := plan.find(i)
		var mask := 3 if rng.randi()%2 else 5
		if j>=0:
			var entry := 3 if j==0 else STEP.find(plan[j-1]-i)
			var exit := 1 if j==plan.size()-1 else STEP.find(plan[j+1]-i)
			mask = (1<<entry)|(1<<exit)
		target.append(mask)
		var n := rng.randi_range(0,3) if i!=4 else 1
		for k in n+((turns>>(2*i))&3): mask = spin(mask)
		tracks.append(mask)
	trace()

func trace():
	connected = false
	route.clear()
	var i := 4
	var entry := 3
	while i in range(12) and i not in route and tracks[i]&(1<<entry):
		route.append(i)
		var exit := [1,2,4,8].find(tracks[i]^(1<<entry))
		if exit==1 and i%4==3:
			connected = i==7
			break
		if exit==3 and i%4==0: break
		i += STEP[exit]
		entry = (exit+2)%4

func sync():
	send.text = ("Enter    Send handcar    •    " if connected else "Join rails    •    ")+reward
	send.disabled = not connected
	hint.disabled = connected
	queue_redraw()

func suggest():
	if connected: return
	for i in plan:
		if tracks[i]!=target[i]:
			cursor = i
			queue_redraw()
			return

func turn():
	var s = ui.s
	var bit := 2*cursor
	var count: int = ((s.switches>>bit)+1)&3
	s.switches = (s.switches&~(3<<bit))|(count<<bit)
	tracks[cursor] = spin(tracks[cursor])
	trace()
	sync()

func leave():
	ui.game.store_progress()
	ui.close()

func deliver():
	var s = ui.s
	if not connected or ui.page!="relief" or date!=s.day or ui.game.moving: return
	var flags := Flags.new()
	flags.calls = Flags.unfinished(s)
	if not flags.calls: return
	flags.second_bay = s.relief==3
	var trip: Dictionary = s.register.entries.front()
	trip.notes.append("Relief handcar    •    "+str(flags.calls.size())+" missed stop"+("s" if flags.calls.size()>1 else ""))
	while flags.calls:
		if not flags.collect(s): return
	s.seats.roadside = -1
	s.switches = 0
	ui.game.engine_bell.pull(true)
	ui.game.sync_platform()
	leave()

func key(code: Key):
	match code:
		KEY_LEFT: if cursor%4>0: cursor -= 1
		KEY_RIGHT: if cursor%4<3: cursor += 1
		KEY_UP: if cursor>=4: cursor -= 4
		KEY_DOWN: if cursor<8: cursor += 4
		KEY_H: suggest()
		KEY_SPACE: turn()
		KEY_ESCAPE: leave()
		KEY_ENTER,KEY_KP_ENTER: deliver()
	queue_redraw()

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for i in 12:
			if Rect2(center(i)-Vector2.ONE*46,Vector2.ONE*92).has_point(event.position):
				cursor = i
				turn()
				accept_event()
				return

func center(i: int) -> Vector2:
	return size*.5+Vector2(i%4-1.5,i/4-1)*CELL

func rail(points: PackedVector2Array,lit: bool):
	draw_polyline(points,INK,24,true)
	for j in range(1,points.size()-1,2):
		var d := (points[j+1]-points[j-1]).normalized().orthogonal()*11
		draw_line(points[j]-d,points[j]+d,Color("947050") if lit else Color("665549"),5,true)
	for side in [-1,1]:
		var line := PackedVector2Array()
		for j in points.size():
			var tangent := points[mini(j+1,points.size()-1)]-points[maxi(0,j-1)]
			line.append(points[j]+side*6*tangent.normalized().orthogonal())
		draw_polyline(line,GOLD if lit else Color("aac1b3"),3,true)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	for i in 12:
		var p := center(i)
		var tile := Rect2(p-Vector2.ONE*44,Vector2.ONE*88)
		draw_rect(tile,Color("356054") if i in route else Color("274440"))
		if i==cursor: draw_rect(tile,CREAM,false,3)
		var ends := []
		for j in 4:
			if tracks[i]&(1<<j): ends.append(p+DIR[j]*46)
		var pts := PackedVector2Array()
		for k in 15: pts.append(ends[0].bezier_interpolate(ends[0].lerp(p,.55),ends[1].lerp(p,.55),ends[1],k/14.))
		rail(pts,i in route)
	for side in [-1,1]:
		var p := size*.5+Vector2(side*262,0)
		var pts := PackedVector2Array()
		for k in 15: pts.append(p+Vector2(side*(k*7-78),0))
		rail(pts,side<0 or connected)
		draw_string(font,p+Vector2(-78,46),"DEPOT" if side<0 else "FLAG STOP",HORIZONTAL_ALIGNMENT_CENTER,156,16,GOLD)
		if side>0:
			draw_line(p,p+Vector2(0,-60),CREAM,4)
			draw_colored_polygon([p+Vector2(1,-60),p+Vector2(40,-50),p+Vector2(1,-37)],GOLD if connected else Color("f6754e"))
		else:
			for x in [-18,18]:
				draw_circle(p+Vector2(x,-7),10,INK)
				draw_circle(p+Vector2(x,-7),6,GOLD)
			draw_rect(Rect2(p-Vector2(32,22),Vector2(64,10)),Color("e16c44"))
			draw_line(p-Vector2(0,22),p-Vector2(0,43),CREAM,5)
			draw_line(p-Vector2(23,51),p+Vector2(23,-35),GOLD,5)
