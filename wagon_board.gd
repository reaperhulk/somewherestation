extends Control

const SIDE := 67
const OFFSET := Vector2(18,15)
var ui
var deck
var cursor := 0
var selected := 0
var tip := 0
var message := ""
var status: Label
var drive: Button
var shortfall := []

func build(desk,puzzle):
	ui = desk
	deck = puzzle
	name = "WagonBoard"
	var c = ui.s.council
	ui.heading(("Guild" if c.built[0]==c.built[1] else "Co-op")+"    /    Pack the wagon")
	ui.copy("Select four squares in the shape of a load. Turn or flip it any way you like. Fill the deck for +2 supplies. The star’s town can deliver first at Founders’ Week for "+c.shift.occasion(c)+".").custom_minimum_size.x = 776
	custom_minimum_size = Vector2(776,298)
	focus_mode = FOCUS_ALL
	ui.sheet.add_child(self)
	focus_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	cursor = first(deck.room())
	status = ui.label(ui.sheet,"",17,ui.GREEN,true)
	var hints := HBoxContainer.new()
	ui.sheet.add_child(hints)
	for i in 2:
		var t: int = deck.towns[i]
		ui.button(hints,"%d    Hint for "%(i+1)+c.GOODS[t],key.bind(KEY_1+i),ui.INK).size_flags_horizontal = SIZE_EXPAND_FILL
	ui.button(hints,"Z    Undo",key.bind(KEY_Z),ui.INK)
	ui.button(hints,"X    Reset",key.bind(KEY_X),ui.INK)
	drive = ui.button(ui.sheet,"",key.bind(KEY_D),ui.RED)
	ui.button(ui.sheet,"Esc    Save and return to shift",key.bind(KEY_ESCAPE),ui.INK)
	refresh()

func first(mask: int) -> int:
	for i in 24:
		if mask&(1<<i): return i
	return 0

func refresh():
	var c = ui.s.council
	var t: int = deck.reward()
	var line: int = c.shift.next(c)
	shortfall = c.missing(c.goal())
	var incoming: Array = c.yield_for(line)
	for i in 3: shortfall[i] = maxi(0,shortfall[i]-incoming[i])
	status.text = message if message else "Click a square or use arrows and Space. Crossed boards are occupied."
	if t>=0: status.text = "+2 "+c.GOODS[t]+" on delivery, +1 on final gold    •    "+c.NAMES[t]+" pass for "+c.shift.occasion(c)
	drive.text = "D    "+("Deliver" if t>=0 else "Skip packing")+"    /    "+c.NAMES[line]+"    •    +"+c.quantities(c.yield_for(line))
	queue_redraw()

func key(code: int):
	if ui.page!="wagon_deck": return
	var c = ui.s.council
	if code==KEY_ESCAPE:
		ui.open("founders_shift")
		return
	if code==KEY_D:
		ui.open("founders_shift")
		c.shift.drive(ui)
		return
	if code in [KEY_1,KEY_2]:
		var t: int = deck.towns[code-KEY_1]
		selected = 0
		var result: Array = deck.solve(t)
		tip = result[0] if result else 0
		if tip:
			cursor = first(tip)
			message = "Fit the outlined "+deck.NAMES[deck.owner(tip)].to_lower()+" to work toward +2 "+c.GOODS[t]+"."
		else: message = "No way to earn +2 "+c.GOODS[t]+" from here. Undo a load or reset."
	elif code in [KEY_Z,KEY_X]:
		if code==KEY_X: deck.moves.clear()
		elif not selected and deck.moves: deck.moves.pop_back()
		selected = 0
		message = ""
		tip = 0
		ui.game.store_progress()
	else: return
	grab_focus()
	refresh()

func tap(i: int):
	if not deck.room()&(1<<i): return
	cursor = i
	selected ^= 1<<i
	var fits := false
	for t in deck.towns:
		if not deck.left(t): continue
		for m in deck.pieces[t]:
			if m&selected==selected and m&deck.room()==m: fits = true
	if deck.place(selected):
		selected = 0
		tip = 0
		ui.game.store_progress()
		ui.game.play_effect(preload("res://audio/clack.wav"))
		message = "Load packed    •    %d of 5"%deck.moves.size()
	elif not fits:
		selected ^= 1<<i
		message = "No load fits there. Select a different square or undo."
	else: message = "Finish the shape. Select a marked square again to release it."
	refresh()

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p: Vector2 = (event.position-OFFSET)/SIDE
		if p.x>=0 and p.x<6 and p.y>=0 and p.y<4:
			grab_focus()
			tap(int(p.y)*6+int(p.x))
			accept_event()
	elif event is InputEventKey and event.pressed and not event.alt_pressed and not event.is_command_or_control_pressed():
		match event.keycode:
			KEY_LEFT: cursor = cursor/6*6+(cursor+5)%6
			KEY_RIGHT: cursor = cursor/6*6+(cursor+1)%6
			KEY_UP: cursor = (cursor+18)%24
			KEY_DOWN: cursor = (cursor+6)%24
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
				if not event.echo: tap(cursor)
			_: return
		queue_redraw()
		accept_event()

func _draw():
	var font := get_theme_default_font()
	var cream := Color("ffebc1")
	var c = ui.s.council
	draw_rect(Rect2(Vector2.ZERO,size),Color("173737"))
	for i in 24:
		var bit := 1<<i
		var p := OFFSET+Vector2(i%6,i/6)*SIDE
		var bounds := Rect2(p+Vector2.ONE*2,Vector2.ONE*(SIDE-4))
		var tile := Color("506962")
		var mark := ""
		if not deck.floor_mask&bit:
			tile = Color("533728")
			mark = "×"
		elif selected&bit: tile = Color("be8030")
		for j in deck.moves.size():
			if deck.moves[j]&bit:
				tile = Color(deck.PAINT[deck.owner(deck.moves[j])])
				mark = str(j+1)
		if deck.star==bit: mark = "★"
		draw_rect(bounds,tile)
		if not deck.floor_mask&bit:
			draw_line(bounds.position+Vector2(6,6),bounds.end-Vector2(6,6),Color("945a32"),8.)
			draw_line(bounds.position+Vector2(6,57),bounds.end-Vector2(6,57),Color("945a32"),8.)
			for x in [7,56]:
				for y in [7,56]: draw_circle(bounds.position+Vector2(x,y),2.5,cream)
		else:
			for y in [13,26,39,52]:
				draw_line(bounds.position+Vector2(1,y),bounds.position+Vector2(62,y),Color(0,0,0,.11),1.)
		draw_string(font,p+Vector2(0,42),mark,HORIZONTAL_ALIGNMENT_CENTER,SIDE,26,Color("ffce6e") if bit==deck.star else cream)
		if tip&bit: draw_rect(bounds.grow(-4),Color("ffce6e"),false,3)
		if i==cursor and has_focus(): draw_rect(bounds,Color.WHITE,false,2)
	for j in 2:
		var t: int = deck.towns[j]
		var p := Vector2(452,43+j*130)
		draw_string(font,p,c.NAMES[t]+"   •   "+deck.NAMES[t]+"   × %d"%deck.left(t),HORIZONTAL_ALIGNMENT_LEFT,307,18,cream)
		for cell in deck.SHAPES[t]:
			draw_rect(Rect2(p+Vector2(0,14)+Vector2(cell)*31,Vector2.ONE*29),Color(deck.PAINT[t]))
		draw_string(font,p+Vector2(145,39),"+2 "+c.GOODS[t],HORIZONTAL_ALIGNMENT_LEFT,150,18,Color("ffce6e"))
		var need := "%d short"%shortfall[t] if shortfall[t] else "Covered"
		draw_string(font,p+Vector2(145,67),need,HORIZONTAL_ALIGNMENT_LEFT,150,17,cream)
	draw_string(font,Vector2(450,278),c.name_for(c.goal())+" after delivery",HORIZONTAL_ALIGNMENT_LEFT,318,17,cream)
