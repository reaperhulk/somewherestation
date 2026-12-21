extends Control

# Each tray holds three shards. The two sides of a break use exactly
# the same polyline, in reverse order, including on a resumed puzzle.
const SCALE := .83
const CELL := Vector2(150,100)
const ORIGIN := Vector2(238,49)
const GOLD := Color("efbc66")
const CLAY := Color("98502c")
const LINEN := Color("ffefc7")
var ui
var writer: int
var glaze: int
var order := [0,1,2,3,4,5]
var shapes := []
var selected := -1
var dragging := false
var pointer := Vector2.ZERO
var pickup := Vector2.ZERO
var status: Label
var helper: Button
var mask := 0
var font: Font

func build(desk):
	ui = desk
	writer = ui.s.charter.tales.TALES[ui.tale_index][2]
	glaze = ui.s.seats.choices[writer]
	mask = ui.s.charter.shards[writer]
	cut(writer*2+glaze)
	ui.heading("The potter’s parcel    /    "+ui.s.letters.WRITERS[writer])
	ui.copy("Drag the pieces into the frame, or pick a number and then a letter. The potter will set the finished tile under the ticket window.")
	custom_minimum_size = Vector2(776,398)
	ui.sheet.add_child(self)
	font = get_theme_default_font()
	status = ui.label(ui.sheet,"",17,ui.INK,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	helper = ui.button(row,"Fit one piece    /    H",help_piece,ui.RED)
	helper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Back to the letter    /    Esc",back,ui.INK)
	update_note()

func cut(pattern: int):
	var rng := RandomNumberGenerator.new()
	rng.seed = 188701+pattern
	for i in range(5,0,-1):
		var j := rng.randi_range(0,i)
		var old: int = order[i]
		order[i] = order[j]
		order[j] = old
	var knots := []
	for row in 4:
		for col in 3:
			var p := Vector2(col,row)*CELL
			if col==1: p.x += rng.randf_range(-13.,13.)
			if row in [1,2]: p.y += rng.randf_range(-9.,9.)
			knots.append(p)
	var edges := {}
	for i in 6:
		var first := i/2*3+i%2
		var ring := [first,first+1,first+4,first+3,first]
		var shape := PackedVector2Array()
		for j in 4:
			var a: int = ring[j]
			var b: int = ring[j+1]
			var key := Vector2i(mini(a,b),maxi(a,b))
			shape.append(knots[a])
			if (a/3==b/3 and a/3 in [0,3]) or (a%3==b%3 and a%3!=1): continue
			if not edges.has(key):
				var start: Vector2 = knots[a]
				var end: Vector2 = knots[b]
				var normal := (end-start).normalized().orthogonal()
				var signum := -1. if rng.randi()%2 else 1.
				edges[key] = [start.lerp(end,.28)+normal*signum*10.,start.lerp(end,.53)-normal*signum*13.,start.lerp(end,.73)+normal*signum*6.]
			else:
				edges[key].reverse()
			for pt in edges[key]: shape.append(pt)
		shapes.append(shape)

func center(i: int) -> Vector2:
	return CELL*Vector2(.5+i%2,.5+i/2)

func tray(slot: int) -> Vector2:
	return Vector2(129 if slot<3 else 647,71+128*(slot%3))

func resting(i: int) -> Vector2:
	return tray(order.find(i))-center(i)*SCALE

func inside(p: Vector2) -> int:
	for i in 6:
		if Geometry2D.is_point_in_polygon(p-ORIGIN,shapes[i]): return i
	return -1

func select_slot(slot: int):
	var piece: int = order[slot]
	if mask & (1<<piece): return
	selected = piece
	ui.game.desk_sound(ui.game.LEAF)
	update_note()

func update_note():
	var count := 0
	for i in 6: count += (mask>>i)&1
	var message := "Choose a piece." if selected<0 else "Where does piece %d fit?"%(order.find(selected)+1)
	status.text = "%d of 6    •    "%count+message
	if mask==63:
		status.text = "Set at the counter    •    "+ui.s.seats.STORIES[writer][1][glaze]
		helper.text = "See the tile at the window" if ui.s.celebrated else "Back to the dedication ticket"
	queue_redraw()

func place(slot: int):
	dragging = false
	queue_redraw()
	if selected<0 or mask==63: return
	if selected!=slot:
		status.text = "Try another space. Look for the straight edges and the gold rim."
		return
	if not ui.s.charter.fit_shard(ui.s,writer,slot): return
	mask |= 1<<selected
	selected = -1
	if mask==63: ui.game.refresh()
	ui.game.desk_sound(ui.game.CHECK_MARK,.91+.04*slot)
	update_note()
	ui.game.store_progress()

func help_piece():
	if mask==63:
		if ui.s.celebrated: ui.view(ui.game.tile_view.bind(writer))
		else: ui.open("finale")
		return
	if selected<0:
		for slot in 6:
			if not (mask & (1<<order[slot])):
				select_slot(slot)
				break
	place(selected)

func back():
	ui.open("postscripts")

func key(code: Key):
	if code==KEY_ESCAPE: back()
	elif code==KEY_H: help_piece()
	elif code>=KEY_1 and code<=KEY_6: select_slot(code-KEY_1)
	elif code>=KEY_A and code<=KEY_F: place(code-KEY_A)

func _gui_input(event):
	if mask==63: return
	if event is InputEventMouseMotion and dragging:
		pointer = event.position
		queue_redraw()
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	accept_event()
	pointer = event.position
	if event.pressed:
		for i in 6:
			if mask & (1<<i): continue
			if Geometry2D.is_point_in_polygon((pointer-resting(i))/SCALE,shapes[i]):
				select_slot(order.find(i))
				pickup = (pointer-resting(i))/SCALE
				dragging = true
				return
		var slot := inside(pointer)
		if slot>=0: place(slot)
	elif dragging:
		dragging = false
		var offset := pointer-pickup
		if offset.distance_to(ORIGIN)<40.: place(selected)
		elif inside(pointer)>=0: place(inside(pointer))
		queue_redraw()

func draw_piece(i: int, shift: Vector2, lifted := false):
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for pos in shapes[i]:
		points.append(pos*(1. if lifted or shift==ORIGIN else SCALE)+shift)
		uv.append((Vector2(writer,glaze)+Vector2.ONE*.003+pos*(.994/300.))/Vector2(10,2))
	if shift!=ORIGIN:
		draw_set_transform(Vector2(1,8 if lifted else 4))
		draw_colored_polygon(points,Color("11090588"))
		draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(points,Color.WHITE,uv,ui.game.Tiles.ART)
	points.append(points[0])
	draw_polyline(points,GOLD if i==selected else Color("542a1b"),3. if i==selected else 1.3,true)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("4c2e23"))
	for i in 5:
		draw_rect(Rect2(0,i*80,size.x,78),Color("613b28") if i%2 else Color("693e29"))
	for x in [8,553]:
		draw_rect(Rect2(x,8,215,382),Color("322820"))
		for y in [135.,263.]:
			draw_line(Vector2(x+5,y),Vector2(x+210,y),Color("90623e"),1.4)
	var bed := Rect2(ORIGIN,Vector2(300,300))
	draw_rect(bed.grow(8),Color("36211c"))
	draw_rect(bed.grow(6),GOLD,false,2.)
	draw_rect(bed,CLAY)
	for i in 6:
		if mask & (1<<i):
			draw_piece(i,ORIGIN)
			continue
		var poly: PackedVector2Array = shapes[i].duplicate()
		poly.append(poly[0])
		draw_set_transform(ORIGIN)
		draw_polyline(poly,Color("e8b17b"),1.6,true)
		draw_string(font,center(i)+Vector2(-18,7),char(65+i),HORIZONTAL_ALIGNMENT_CENTER,36,22,LINEN)
		draw_set_transform(Vector2.ZERO)
		var slot := order.find(i)
		if not dragging or selected!=i: draw_piece(i,resting(i))
		var tag := tray(slot)+Vector2(-99 if slot<3 else 99,0)
		draw_circle(tag,14.,Color("90532e") if i!=selected else Color("152e2a"))
		draw_string(font,tag+Vector2(-14,6),str(slot+1),HORIZONTAL_ALIGNMENT_CENTER,28,19,GOLD if selected==i else LINEN)
	if dragging: draw_piece(selected,pointer-pickup,true)
