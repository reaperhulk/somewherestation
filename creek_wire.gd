extends PanelContainer

# A temporary telegraph circuit. Nothing is committed until the player
# sends the wire, takes the west track and brakes at the platform.
const ROUTES := [
	[5,6,1,2,7,8,3,4],
	[5,0,1,6,7,8,9,4],
	[5,0,1,2,7,8,3,4],
	[5,6,7,2,3,8,9,4]
]
const STEP := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const PITCH := 74
const ORIGIN := Vector2(116,12)
var cab
var calls := {}
var turns := []
var bends := []
var layout := 0
var cursor := 5
var live := []
var outlet := -1
var trail := []
var board: Control
var send: Button
var status: Label

func path(side: int) -> Array:
	var result := []
	for cell in ROUTES[layout]:
		result.append(cell if side==0 else (2-cell/5)*5+cell%5)
	return result

# Ports clockwise from east. Mirrored routes use the same fitting at
# shared positions, so both destinations can always be reached.
func ports(route: Array, i: int) -> Array:
	var at: int = route[i]
	var a: int = route[i-1] if i else at-1
	var b: int = route[i+1] if i+1<route.size() else at+1
	return [[1,5,-1,-5].find(a-at),[1,5,-1,-5].find(b-at)]

func prepare(offers: Array, day: int):
	calls.clear()
	turns.clear()
	bends.clear()
	for call in offers: calls[call.side] = call
	layout = day%ROUTES.size()
	for i in 15:
		bends.append((i+day)%3!=0)
		turns.append((day+i*3+i/5)%4)
	for side in 2:
		var route := path(side)
		for i in route.size():
			var ends := ports(route,i)
			bends[route[i]] = abs(ends[0]-ends[1])!=2
	turns[5] = 0 if bends[5] else 1
	trace()

func ends_at(i: int) -> Array:
	return [turns[i],(turns[i]+(1 if bends[i] else 2))%4]

func trace():
	live.clear()
	outlet = -1
	var pos := Vector2i(0,1)
	var incoming := 2
	while Rect2i(0,0,5,3).has_point(pos):
		var cell := pos.y*5+pos.x
		var ends := ends_at(cell)
		if incoming not in ends or cell in live: return
		live.append(cell)
		var direction: int = ends[1-ends.find(incoming)]
		pos += STEP[direction]
		incoming = (direction+2)%4
	if pos.x==5 and pos.y!=1 and calls.has(pos.y/2): outlet = pos.y/2

func begin(driver, offers: Array):
	cab = driver
	var ui = cab.game.desk
	prepare(offers,ui.s.day)
	cab.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("182b29fa",12,22))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	add_child(column)
	ui.label(column,"Creek Junction    /    Wire ahead",26,ui.HONEY,true)
	ui.label(column,"Carry the signal to one crew. Stop on gold at Red Bluff to earn their stamp.",17,ui.CREAM)
	board = Control.new()
	board.custom_minimum_size = Vector2(814,246)
	board.draw.connect(paint)
	board.gui_input.connect(point)
	column.add_child(board)
	status = ui.label(column,"",17,ui.HONEY,true)
	var row := HBoxContainer.new()
	column.add_child(row)
	row.add_theme_constant_override("separation",8)
	send = ui.button(row,"Return    Send & drive west",dispatch,ui.RED)
	ui.button(row,"Space    Turn",rotate_piece)
	ui.button(row,"H    Hint",hint)
	ui.button(row,"Esc    Back",cancel)
	for b in row.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
	refresh()

func paint():
	var ink := Color("412c22")
	var gold := Color("ffcc67")
	var font: Font = cab.game.desk.title_font
	board.draw_rect(Rect2(Vector2.ZERO,board.size),Color("edce98"))
	board.draw_rect(Rect2(Vector2(6,6),board.size-Vector2(12,12)),Color("b48152"),false,1.)
	for i in 15:
		var p := ORIGIN+Vector2(i%5,i/5)*PITCH
		var tile := Rect2(p+Vector2.ONE*2,Vector2.ONE*(PITCH-4))
		board.draw_rect(tile,Color("245950") if i==cursor else Color("684534"))
		board.draw_rect(tile.grow(-2),gold if i==cursor else Color("976849"),false,3. if i==cursor else 1.)
		var c := tile.get_center()
		var ends := ends_at(i)
		var a := Vector2(STEP[ends[0]])*PITCH*.5
		var b := Vector2(STEP[ends[1]])*PITCH*.5
		var cable := PackedVector2Array()
		for n in 13:
			var t := n/12.
			cable.append(c+a*(1.-t)*(1.-t)+b*t*t)
		board.draw_polyline(cable,ink,13.,true)
		board.draw_polyline(cable,gold if i in live else Color("deaa74"),7.,true)
		for d in [a,b]:
			board.draw_circle(c+d*.77,6.,ink)
			board.draw_circle(c+d*.77,3.5,gold if i in live else Color("fbe3bc"))
	if trail:
		var end := ORIGIN+Vector2(cursor%5+.5,cursor/5+.5)*PITCH
		board.draw_circle(end,12.,ink)
		board.draw_circle(end,7.,gold)
	board.draw_string(font,Vector2(22,108),"DEPOT",HORIZONTAL_ALIGNMENT_LEFT,-1,18,ink)
	board.draw_line(Vector2(32,123),Vector2(116,123),ink,8.)
	board.draw_line(Vector2(32,123),Vector2(116,123),gold,4.)
	board.draw_circle(Vector2(32,123),9.,ink)
	board.draw_circle(Vector2(32,123),5.,gold)
	board.draw_string(font,Vector2(23,150),"Drag →",HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
	for side in 2:
		var y := 49.+148.*side
		if not calls.has(side):
			board.draw_string(font,Vector2(540,y+6),"Line closed",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("896345"))
			continue
		var call: Dictionary = calls[side]
		var color := Color("115346") if outlet==side else ink
		board.draw_line(Vector2(486,y),Vector2(518,y),ink,8.)
		if outlet==side: board.draw_line(Vector2(486,y),Vector2(518,y),gold,4.)
		board.draw_circle(Vector2(518,y),10.,color)
		board.draw_circle(Vector2(518,y),5.,gold if outlet==side else Color("f7dfb7"))
		var stop: String = "Wagon" if side==0 else "Stage"
		board.draw_string(font,Vector2(540,y-3),stop+"    /    "+cab.game.service.TOWNS[call.town],HORIZONTAL_ALIGNMENT_LEFT,-1,19,color)
		board.draw_string(font,Vector2(540,y+20),call.load,HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
	board.draw_string(font,Vector2(542,128),"ONE SPARE COMPARTMENT",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("975033"))

func refresh():
	trace()
	board.queue_redraw()
	send.disabled = outlet<0
	status.text = "Drag from DEPOT to a crew. Turn tiles with a click or the arrows and Space."
	if outlet>=0: status.text = "Connected    /    "+calls[outlet].load+"    •    Send now or change the wire."

func rotate_piece():
	turns[cursor] = (turns[cursor]+1)%4
	cab.game.desk_sound(preload("res://audio/clack.wav"))
	refresh()

func hint():
	var side := 1 if cursor>=10 else 0
	if not calls.has(side): side = 1-side
	var route := path(side)
	for i in route.size():
		var ends := ports(route,i)
		var cell: int = route[i]
		if ends[0] not in ends_at(cell) or ends[1] not in ends_at(cell):
			cursor = cell
			board.queue_redraw()
			status.text = "Turn the green tile to join "+["east","south","west","north"][ends[0]]+" and "+["east","south","west","north"][ends[1]]+"."
			return

# Pull one continuous wire through the fittings. The previous and
# next squares determine the only valid rotation. Walking back one
# square lets a player try another exit without restarting.
func pull(pos: Vector2):
	var to := Vector2i(((pos-ORIGIN)/PITCH).floor())
	if to.x>=5 and to.y in [0,2]: to.x = 5
	if not Rect2i(0,0,6,3).has_point(to): return
	var cell := Vector2i(cursor%5,cursor/5)
	if cell.x!=to.x and cell.y!=to.y: return
	while cell!=to:
		var step := (to-cell).sign()
		var next := cell+step
		if next==trail[-2]:
			if trail.size()<=2: return
			trail.pop_back()
			cell = next
			cursor = cell.x+5*cell.y
			board.queue_redraw()
			continue
		if next in trail: return
		var a := STEP.find(trail[-2]-cell)
		var b := STEP.find(step)
		if bends[cursor]!=(abs(a-b)!=2):
			status.text = "This tile needs a bend. Turn a corner here." if bends[cursor] else "Straight tile. Continue across it."
			return
		turns[cursor] = a if not bends[cursor] or (a+1)%4==b else b
		if next.x==5:
			trail.clear()
			refresh()
			if outlet<0: status.text = "No crew here. Try the other line."
			return
		trail.append(next)
		cell = next
		cursor = cell.x+5*cell.y
		refresh()

func point(event):
	if event is InputEventMouseMotion and trail:
		pull(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if trail:
				pull(event.position)
				trail.clear()
				board.queue_redraw()
			return
		if Rect2(0,86,116,74).has_point(event.position):
			cursor = 5
			trail = [Vector2i(-1,1),Vector2i(0,1)]
			board.queue_redraw()
			return
		var cell := Vector2i(((event.position-ORIGIN)/PITCH).floor())
		if Rect2i(0,0,5,3).has_point(cell):
			cursor = cell.y*5+cell.x
			rotate_piece()

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	trail.clear()
	match event.keycode:
		KEY_ESCAPE: cancel()
		KEY_ENTER,KEY_KP_ENTER: dispatch()
		KEY_H: hint()
		KEY_SPACE: rotate_piece()
		KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT:
			var d := [KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP].find(event.keycode)
			var pos: Vector2i = Vector2i(cursor%5,cursor/5)+STEP[d]
			if Rect2i(0,0,5,3).has_point(pos): cursor = pos.y*5+pos.x
			board.queue_redraw()

func cancel():
	cab.wire = null
	cab.show()
	hide()
	queue_free()

func dispatch():
	if outlet<0 or not cab.wire: return
	cancel()
	cab.choose(1)
	cab.connection = calls[outlet]
	for key in cab.buttons.get_children():
		key.disabled = key!=cab.buttons.get_child(-1)
	cab.label.text = "Wire sent    /    Stop on gold for "+cab.connection.load
