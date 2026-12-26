extends RefCounted

# Leave the actual shipment and saved plan untouched until release.
const START := Vector2(530,29)
const ROW := 51
var source := -1
var line := -1
var target := -1
var preview := []
var original := ""
var hover := -1
var indicated := -1

func row(b,p: Vector2,lead := false) -> int:
	var offset := p-START
	var i := floori(offset.y/ROW)
	if i not in range(3) or offset.y-i*ROW>44: return -1
	var width: int = 76 if lead else 80*b.yard.sizes[i]
	return i if offset.x>=0 and offset.x<width else -1

func can_start(b,town: int) -> bool:
	if town<0: return false
	if not b.buttons[town].disabled: return true
	for i in 3:
		if i!=town and not b.buttons[b.c.orders.corridor(b.c,town,i)].disabled: return true
	return false

func reset(b):
	if source>=0: b.status.text = original
	source = -1
	line = -1
	preview = []
	target = -1
	hover = -1
	indicated = -1
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	b.queue_redraw()

func drag(b,pos: Vector2):
	var town := row(b,pos)
	# Dropping back on the handle cancels, even after a long drag.
	if town==source and pos.x<START.x+80: town = -1
	if target==town: return
	target = town
	preview = []
	line = -1
	b.status.text = "Move to another row to swap fronts, or to the rear of this row to rotate. Release outside to cancel."
	if town>=0:
		var service: int = source if source==town else b.c.orders.corridor(b.c,source,town)
		if b.buttons[service].disabled:
			b.status.text = "These wagons would stay in the same order. Choose another siding."
		else:
			line = service
			var w = b.yard
			preview = w.step(b.at,line)
			var action := "Rotate" if line<3 else "Swap two pairs" if w.width(line)==2 else "Swap fronts"
			var caption: String = b.c.NAMES[line]+"    •    "+action+"    /    Moves left %d → %d"%[w.distances[b.at],w.distances[preview]]
			if b.prediction and b.prediction.left:
				var riders: Array = b.c.outings.riders(b.c,b.prediction.pos,line)
				caption += "    •    %d aboard"%riders.size()
			elif line==w.siding: caption += "    •    Free shunt available"
			if preview==w.goal: caption += "    •    Sorted"
			b.status.text = caption
	b.queue_redraw()

func input(b,event):
	if event is InputEventMouseMotion:
		if source>=0:
			drag(b,event.position)
			b.accept_event()
		else:
			var h := row(b,event.position,true)
			if not can_start(b,h): h = -1
			if h!=hover:
				hover = h
				b.mouse_default_cursor_shape = Control.CURSOR_DRAG if h>=0 else Control.CURSOR_ARROW
				b.queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			var town := row(b,event.position,true)
			if not can_start(b,town): return
			reset(b)
			source = town
			original = b.status.text
			b.status.text = "Drag to a different siding or the rear of this row. Release outside to cancel."
			b.mouse_default_cursor_shape = Control.CURSOR_DRAG
			b.accept_event()
		elif source>=0:
			drag(b,event.position)
			var move := line
			reset(b)
			if move>=0:
				b.key(KEY_1+move)
				b.ui.game.play_effect(preload("res://audio/clack.wav"))
			b.accept_event()

func highlight(b,town: int,k: int) -> bool:
	if source<0 and indicated<0: return not k and hover==town
	var route := line if source>=0 else indicated
	if route<0: return source==town and not k
	if route<3: return route==town
	return bool(b.c.MASK[route]&(1<<town)) and k<b.yard.width(route)
