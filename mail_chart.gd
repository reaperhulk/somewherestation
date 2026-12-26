extends Control

var mail
var desk
var path := []
var at := 0
var down := -1
const CREAM := Color("fff1ce")
const GOLD := Color("ffd16e")
const JADE := Color("83e4be")
const BLUE := Color("8ad5ff")
const SLATE := Color("152e35")
const ABBR := ["Bluff","Cotton","Bend","Depot"]

func setup(ui,board,states: Array):
	desk = ui
	mail = board
	path = states
	at = path.back()
	custom_minimum_size = Vector2(700,255+32*ceili((path.size()-1)/8.))
	mouse_filter = Control.MOUSE_FILTER_STOP if mail.planning else Control.MOUSE_FILTER_IGNORE

func points() -> Array:
	return [Vector2(93,170),Vector2(size.x*.5,21),Vector2(size.x-93,170),Vector2(size.x*.5,112)]

func station_rect(p: Vector2) -> Rect2:
	return Rect2(p-Vector2(73,16),Vector2(146,32))

func ticket(i: int) -> Rect2:
	var width := (size.x-16.)/8.
	return Rect2(8+(i%8)*width,252+(i/8)*32,width-3,28)

func pick(p: Vector2) -> int:
	for i in path.size()-1:
		if ticket(i).has_point(p): return 4+i
	if at!=mail.END and path.size()<=mail.LIMIT:
		var sites := points()
		for i in mail.routes[at&3].size():
			if station_rect(sites[mail.routes[at&3][i][0]]).has_point(p): return i
	return -1

func _gui_input(event):
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if pick(event.position)>=0 else Control.CURSOR_ARROW
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var index := pick(event.position)
		if event.pressed:
			down = index
			return
		var activate := down==index and down>=0
		down = -1
		if activate:
			if index>=4: mail.revise(desk,index-4)
			else: mail.key(desk,KEY_1+index)

func caption(p: Vector2,value: String,color: Color,width := 154.):
	draw_string(ThemeDB.fallback_font,p+Vector2(-width*.5,5),value,HORIZONTAL_ALIGNMENT_CENTER,width,16,color)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),SLATE)
	var center := size.x*.5
	var stamps := 0
	for line in 6:
		if at&(4<<line): stamps += 1
	var sites := points()
	for a in 4:
		for edge in mail.routes[a]:
			var b: int = edge[0]
			var line: int = edge[1]
			var ink := JADE if mail.state&(4<<line) else (BLUE if at&(4<<line) else Color("9cabb1"))
			var start: Vector2 = sites[a]
			var end: Vector2 = sites[b]
			var axis := (end-start).normalized()
			var tip := start.lerp(end,.69)
			if a<b or not mail.routes[b].has([a,line]):
				if ink in [JADE,BLUE]: draw_line(start,end,ink,4,true)
				else: draw_dashed_line(start,end,ink,2,6)
			for side in [-1,1]:
				draw_line(tip,tip-axis*10+axis.orthogonal()*5*side,ink,3,true)
	for a in 4:
		var p: Vector2 = sites[a]
		var here: bool = a==(mail.state&3)
		var last: bool = path.size()>1 and a==(at&3)
		var r := station_rect(p)
		draw_rect(r,GOLD if here else (BLUE if last else Color("30544e")))
		if last: draw_rect(r.grow(2),BLUE,false,2.)
		caption(p,mail.NAMES[a],SLATE if here or last else CREAM)
	if at>>8<4 and mail.meets[mail.signatures[at>>8]]:
		var city: int = mail.signatures[at>>8]
		var stops := []
		for i in 3:
			if mail.meets[city]&(1<<i): stops.append(mail.NAMES[i])
		var side := -1 if city==0 else 1
		var x := center+side*size.x*.29
		caption(Vector2(x,36),mail.NAMES[city]+" wagon signs",GOLD,240)
		caption(Vector2(x,57),"at depot from "+("either neighbor" if stops.size()==2 else stops[0]),CREAM,240)
		x = center-side*size.x*.29
		var partner: int = mail.contracts[city]
		if partner>=0:
			caption(Vector2(x,36),"Parcel contract   +$4",JADE,240)
			caption(Vector2(x,57),mail.NAMES[partner]+" → "+mail.NAMES[city],CREAM,240)
		else:
			caption(Vector2(x,36),"K in cab   /   Pack parcels",JADE,240)
			caption(Vector2(x,57),"First route earns +$4",CREAM,240)
	var legend := "%d/6 stamped in green    •    Bag in gold"%stamps
	if mail.planning: legend = "%d/6 stamps    •    Bag in gold    •    Plan in blue"%stamps
	if mail.office>=0: legend += "    •    Night office at "+mail.NAMES[mail.office]
	caption(Vector2(center,197),legend,CREAM,size.x)
	for i in 4:
		var signed: bool = i<(mail.state>>8)
		var planned := i<(at>>8)
		var x := (i+.5)*size.x/4.
		var town: int = mail.signatures[i]
		var other: int = mail.junctions[town]
		var ink := JADE if signed else (BLUE if planned else (GOLD if i==at>>8 else CREAM))
		var prefix := "✓  " if signed or planned else "%d  "%(i+1)
		caption(Vector2(x,222 if other>=0 else 231),prefix+mail.NAMES[town],ink)
		if other>=0: caption(Vector2(x,241),"or "+mail.NAMES[other],ink)
	for i in path.size()-1:
		var rect := ticket(i)
		draw_rect(rect,BLUE if i==0 else Color("285270"))
		caption(rect.get_center(),"%d %s"%[i+1,ABBR[path[i+1]&3]],SLATE if i==0 else CREAM,rect.size.x)
