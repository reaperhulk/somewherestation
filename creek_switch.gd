extends PanelContainer

# Optional dispatch desk. Route selection is a preview until departure.
var ui
var stack := VBoxContainer.new()
var puzzle
var market: Button
var board: Button
var detail := false
var inspect: Button
var caption: Label
var send: Button
var previous := preload("res://view_book.gd").new()

func show_switch(desk):
	ui = desk
	var g = ui.game
	previous.slots[0] = previous.snapshot(g)
	ui.close()
	ui.page = "creek_switch"
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f5",9,16))
	stack.add_theme_constant_override("separation",12)
	add_child(stack)
	var top := HBoxContainer.new()
	stack.add_child(top)
	caption = ui.label(top,"",18,ui.HONEY,true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspect = ui.button(top,"Points    /    Space",toggle_view)
	inspect.focus_mode = Control.FOCUS_NONE
	if ui.s.level>=3: setup_wire(top)
	var keys := HBoxContainer.new()
	stack.add_child(keys)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	keys.add_theme_constant_override("separation",10)
	ui.button(keys,"1    Local curve",choose.bind(false))
	ui.button(keys,"2    Red Bluff",choose.bind(true))
	send = ui.button(keys,"",depart,ui.RED)
	send.custom_minimum_size.x = 303
	ui.button(keys,"Esc    Back",cancel,ui.INK)
	for key in keys.get_children(): key.focus_mode = Control.FOCUS_NONE
	choose(false)
	resize_panel()
	g.reset_view()
	frame()

func toggle_view():
	detail = not detail
	inspect.text = "Stand    /    Space" if detail else "Points    /    Space"
	frame()

func frame():
	var g = ui.game
	if detail:
		var stand = g.bluff.stand
		g.focus = stand.transform*Vector3(-.09,.12,.07)
		g.distance = 2.49
		g.yaw = stand.rotation.y+.32
		g.pitch = 1.08
		g.update_view()
		return
	g.focus = g.bluff.stand.transform*Vector3(-.24,.54,-.54)
	g.distance = 5.75
	g.yaw = -1.82
	g.pitch = .58
	g.update_view()

func choose(west: bool):
	var g = ui.game
	if g.bluff.stand.west!=west:
		g.bluff.stand.west = west
		g.desk_sound(preload("res://audio/clack.wav"))
	caption.text = "Creek switch    /    "+("Red Bluff    •    26½ seconds" if west else "Local curve    •    14 seconds")
	if telegram and telegram.visible and not choices.is_empty():
		preview(west)
		return
	send.disabled = ui.s.done!=7 or (west and not g.Bluff.eligible(ui.s))
	if ui.s.done!=7: send.text = "Finish booking first"
	elif west and ui.s.album.selected>=0: send.text = "Photo requires local train"
	elif send.disabled: send.text = "Needs Red Bluff booking"
	else: send.text = "Return    Depart    +$%d"%ui.s.quote()

func leave():
	ui.switch_panel = null
	ui.controls.show()
	ui.close()
	queue_free()

func cancel():
	ui.game.bluff.stand.west = false
	leave()
	previous.recall(0,ui.game)
	ui.open("west")

func depart():
	if send.disabled: return
	var west: bool = ui.game.bluff.stand.west
	if telegram and telegram.visible and not choices.is_empty():
		var s = ui.s
		if s.done!=7 or s.manifest!=pair:
			if not s.book_pair(pair[0],pair[1]): return
			for group in ui.game.loading: group.begin()
			ui.game.act(2)
			choose(west)
			return
		s.ferry.signing = true
	if detail: toggle_view()
	leave()
	if west: ui.game.run_west(false)
	else: ui.game.act(3)

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	if puzzle:
		puzzle.handle(event.keycode)
		return
	if ringing:
		if event.keycode in [KEY_ESCAPE,KEY_R,KEY_SPACE]: finish_ring()
		elif event.keycode==KEY_M: ui.game.toggle_sound()
		return
	match event.keycode:
		KEY_1,KEY_LEFT: choose(false)
		KEY_2,KEY_RIGHT: choose(true)
		KEY_ENTER,KEY_KP_ENTER: depart()
		KEY_ESCAPE: cancel()
		KEY_SPACE: toggle_view()
		KEY_C: crossing()
		KEY_D: market_day()
		KEY_B:
			if wire: toggle_wire()
		KEY_P,KEY_F:
			if telegram: cycle(int(event.keycode==KEY_F))
		KEY_R:
			if telegram: ring()
		KEY_M: ui.game.toggle_sound()

var wire: Button
var telegram: VBoxContainer
var choices := []
var pair := []
var ringing := false

func setup_wire(top):
	wire = ui.button(top,"B    Ferry Bell",toggle_wire,ui.INK)
	wire.focus_mode = Control.FOCUS_NONE
	telegram = VBoxContainer.new()
	stack.add_child(telegram)
	telegram.hide()
	var book = ui.s.ferry
	var n: int = book.dates.size()
	var title: String = "WIRE   %d / 4     •     "%(n+1)+book.TITLES[n] if n<4 else "THE FERRY BELL     •     "+ui.s.TOWNS[book.foundry]
	if n in [1,2,3]: title += "     •     "+ui.s.TOWNS[book.foundry]+" foundry"
	telegram.custom_minimum_size.x = 934
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel",ui.box("f4dfae",4,9))
	telegram.add_child(paper)
	var strip := VBoxContainer.new()
	paper.add_child(strip)
	var head = ui.label(strip,title,16,"85381d",true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var letter = ui.label(strip,book.clue(ui.s),17,ui.INK)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if n:
		var days := PackedStringArray()
		for i in n: days.append("Day %d   %s"%[book.dates[i],book.TITLES[i]])
		var history = ui.label(strip,"     /     ".join(days),14,"794426")
		history.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	telegram.add_child(row)
	if n==4:
		var play = ui.button(row,"R    Ring the ferry bell",ring)
		play.focus_mode = Control.FOCUS_NONE
		play.size_flags_horizontal = SIZE_EXPAND_FILL
		board = ui.button(row,"C    The Last Ferry    /    %d of 3"%book.crossing.best.size(),crossing,ui.RED)
		board.focus_mode = FOCUS_NONE
		board.size_flags_horizontal = SIZE_EXPAND_FILL
		market = ui.button(row,"",market_day,ui.GREEN)
		market.focus_mode = FOCUS_NONE
		market.size_flags_horizontal = SIZE_EXPAND_FILL
		update_market()
		return
	for i in 2:
		var pick = ui.button(row,"",cycle.bind(i))
		pick.focus_mode = Control.FOCUS_NONE
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		choices.append(pick)
		pair.append(maxi(0,ui.s.manifest[i]))

func toggle_wire():
	telegram.visible = not telegram.visible
	wire.text = "B    Fold wire" if telegram.visible else "B    Ferry Bell"
	choose(ui.game.bluff.stand.west)
	resize_panel()

func resize_panel():
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_MINSIZE)
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_top -= 24.
	offset_bottom -= 24.

func cycle(i: int):
	if choices.is_empty() or not telegram.visible: return
	pair[i] = (pair[i]+1)%3
	ui.game.desk_sound(preload("res://audio/clack.wav"))
	choose(ui.game.bluff.stand.west)

func preview(west: bool):
	var s = ui.s
	for i in 2:
		choices[i].text = ["P    Coach     /     ","F    Freight     /     "][i]+s.TOWNS[pair[i]]
	send.disabled = true
	if s.album.selected>=0: send.text = "Finish the photograph first"
	elif s.district.pledge>=0: send.text = "Finish the pledge first"
	elif not s.ferry.matches(pair,west): send.text = "Check towns and signal"
	else:
		send.disabled = false
		send.text = "Return    Book both & fill tender" if s.done!=7 or s.manifest!=pair else "Return    Depart    +$%d"%s.quote()

func ring():
	if ringing or not telegram.visible or ui.s.ferry.dates.size()!=4: return
	ringing = true
	hide()
	var g = ui.game
	g.landing.elapsed = 0.
	g.landing.hits = 0
	g.focus = g.landing.position+Vector3.DOWN*.29
	g.distance = 2.85
	g.yaw = -.53
	g.pitch = .138
	g.update_view()

func update_market():
	market.visible = ui.s.ferry.crossing.best.size()==3
	market.text = "D    Market Day    /    %d of 6"%ui.s.ferry.market.slips.size()

func market_day():
	if not market or not market.is_visible_in_tree(): return
	stack.hide()
	puzzle = preload("res://market_board.gd").new()
	add_child(puzzle)
	puzzle.open(self)

func crossing():
	if not telegram or not telegram.visible or ui.s.ferry.dates.size()!=4: return
	stack.hide()
	puzzle = preload("res://ferry_board.gd").new()
	add_child(puzzle)
	puzzle.open(self)

func advance(delta: float):
	if puzzle:
		puzzle.advance(delta)
		return
	if not ui.game.landing.advance(ui.game,delta): finish_ring()

func finish_ring():
	ringing = false
	ui.game.landing.rest()
	show()
	frame()
