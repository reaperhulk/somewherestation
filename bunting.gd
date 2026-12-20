extends Control

# A printer's proof of the string across the square. Each group has a
# badge and each freight destination a different cloth and cut.
const CLOTH := ["ac452a","237868","33547a"]
const CREAM := Color("ffedbf")
const GOLD := Color("f5bd63")
var ui
var flags
var group := 0
var tabs := []
var active := -1

func setup(desk, previous: String):
	ui = desk
	var s = ui.s
	var fair = s.fair
	flags = fair.flags
	if previous!="bunting":
		ui.flag_return = previous if previous else "fair"
		ui.flag_group = 0
		if flags.commission>=0: ui.flag_group = flags.commission/3
		elif flags.count(): ui.flag_group = flags.dates.find(flags.dates.max())/3
	group = ui.flag_group
	var town := group/2
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Fair bunting    /    %d of 18"%flags.count())
	ui.sheet.add_child(self)
	custom_minimum_size = Vector2(794,104)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for row in 2:
		var box := HBoxContainer.new()
		ui.sheet.add_child(box)
		for p in 3:
			var g := p*2+row
			var count: int = 3-flags.dates.slice(g*3,g*3+3).count(0)
			var tab = ui.button(box,"%s    %d/3"%[fair.GUESTS[p][row],count],select.bind(g),ui.RED if g==group else ui.GREEN)
			tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tabs.append(tab)
	ui.label(ui.sheet,s.TOWNS[town]+"    /    "+fair.GUESTS[town][group%2],19,ui.RED,true)
	var hint := "Book the coach for this group. The freight destination chooses their pennant."
	if flags.count()==18:
		hint = "Edith prints the last flag. The children ask her to leave the string up until the stars come out."
	elif s.district.pledge>=0: hint = "Finish or cancel your North Row donation before booking a pennant."
	elif fair.opened:
		hint = "Invite a group back on a paid trip. Booking here sets both fares and replaces any earlier invitation."
	elif not fair.built[town]:
		hint = "Build the %s in Town to invite the guests."%fair.VENUES[town]
		if fair.loads[town]<2:
			var verb := "Change freight to" if s.manifest[1] not in [-1,town] else "Book freight to"
			ui.button(ui.sheet,"%s %s    /    %s    •    %d of 2"%[verb,s.TOWNS[town],fair.booking(1,town),fair.loads[town]+1],supply.bind(town))
	elif fair.guests[town]<group%2: hint = "Bring "+fair.GUESTS[town][0]+" first."
	elif fair.guests[town]>group%2: hint = "When the fair opens, invite this group back to collect the other designs."
	elif s.done&3: hint = "Booking a pennant sets both tickets. Check the destinations before changing your fares."
	if flags.count()==18 or flags.dates.slice(group*3,group*3+3).has(0): paragraph(hint)
	for f in 3:
		var i := group*3+f
		var entry: Array = flags.STORIES[i]
		if flags.dates[i]:
			ui.label(ui.sheet,"%s    /    %s    •    Day %d"%[s.TOWNS[f],entry[0],flags.dates[i]],16,ui.GREEN,true)
			paragraph(entry[1])
		elif flags.eligible(s,i):
			var title: String = "%s coach    /    %s freight    +$%d    •    %s"%[s.TOWNS[town],s.TOWNS[f],s.pair_quote(town,f),entry[0]]
			var verb := "Book" if not fair.opened else "Invite"
			if flags.commission==i: verb = "Rebook"
			var choice = ui.button(ui.sheet,verb+"    /    "+title,reserve.bind(i),CLOTH[f])
			choice.focus_entered.connect(preview.bind(i))
			choice.mouse_entered.connect(preview.bind(i))
			choice.focus_exited.connect(clear.bind(i))
			choice.mouse_exited.connect(clear.bind(i))
		else:
			ui.label(ui.sheet,"%s freight    /    %s"%[s.TOWNS[f],entry[0]],17,ui.INK)
	var bottom := HBoxContainer.new()
	ui.sheet.add_child(bottom)
	if flags.commission>=0:
		ui.button(bottom,"Withdraw invitation    /    "+flags.STORIES[flags.commission][0]+"    •    Keep tickets",withdraw,ui.RED)
	elif fair.opened and flags.count()>=6 and not ui.game.muted and ui.game.porch_music.level:
		ui.button(bottom,"Play waltz",ui.view.bind(ui.game.play_waltz),ui.RED)
	if flags.dates.slice(town*6,town*6+6).count(0)<6:
		ui.button(bottom,"See pennants",ui.view.bind(ui.game.pennant_view.bind(town,group%2)))
	ui.button(bottom,"Along the line    /    Esc" if ui.flag_return=="line_stories" else "Back to the fair    /    Esc",ui.open.bind(ui.flag_return),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func paragraph(text: String):
	var story = ui.label(ui.sheet,text,16,ui.INK)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_constant_override("line_spacing",0)

func slot(at: Vector2) -> int:
	return clampi(floori((at.x-16.)*18./(size.x-32.)),0,17)

func _get_tooltip(at: Vector2) -> String:
	var i := slot(at)
	return ui.s.fair.GUESTS[i/6][i/3%2]+"    /    "+flags.STORIES[i][0]

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		select(slot(event.position)/3)

func focus(choices: Array):
	for i in 6:
		var b: Button = tabs[i]
		b.focus_neighbor_left = b.get_path_to(tabs[i-1] if i%3 else b)
		b.focus_neighbor_right = b.get_path_to(tabs[i+1] if i%3<2 else b)
		b.focus_neighbor_top = b.get_path_to(tabs[i-3] if i>=3 else choices[-1])
		b.focus_neighbor_bottom = b.get_path_to(tabs[i+3] if i<3 else choices[6])
	tabs[group/2+3*(group%2)].grab_focus()

func select(g: int):
	if not is_visible_in_tree() or ui.page!="bunting": return
	ui.flag_group = g
	ui.open("bunting")

func preview(i: int):
	active = i
	queue_redraw()

func clear(i: int):
	if active==i: preview(-1)

func supply(town: int):
	if is_visible_in_tree() and ui.page=="bunting" and ui.s.fair.loads[town]<2 and ui.s.district.pledge<0:
		ui.reserve(1,town)

func reserve(i: int):
	if not is_visible_in_tree() or ui.page!="bunting" or ui.game.moving or not flags.eligible(ui.s,i): return
	if ui.s.fair.opened: flags.commission = i
	preload("res://planner.gd").reserve_plan(ui,3*(i/6)+i%3,-1,false)

func withdraw():
	if not is_visible_in_tree() or ui.page!="bunting": return
	flags.commission = -1
	ui.game.store_progress()
	ui.open("bunting")

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("163637"))
	var step := (size.x-32.)/18.
	for i in 18:
		var x := (i+.5-9.)/9.
		var y := 16.+23.*(1.-x*x)
		var center := Vector2(16.+step*(i+.5),y)
		draw_set_transform(center,-.12*x)
		draw_line(Vector2(-step*.54,0),Vector2(step*.54,0),GOLD,1.5,true)
		var f := i%3
		var outline := PackedVector2Array([Vector2(-18,1),Vector2(18,1),Vector2(18,42)])
		if f==0: outline.append(Vector2(0,56))
		if f==1: outline.append(Vector2(0,34))
		if f==2: outline.append_array([Vector2(18,50),Vector2(-18,50)])
		outline.append(Vector2(-18,42))
		outline.append(outline[0])
		var sewn: bool = flags.dates[i]>0
		draw_colored_polygon(outline,Color(CLOTH[f]) if sewn or active==i else Color("244747"))
		draw_polyline(outline,GOLD if i/3==group else Color("86a6a0"),1.8 if i/3==group else 1.,true)
		draw_line(Vector2(-16,6),Vector2(16,6),GOLD if sewn else Color("567773"),2)
		if sewn or active==i:
			badge(i/3)
			draw_circle(Vector2(0,1),2.6,GOLD)
		else: draw_circle(Vector2(0,22),2.,Color("92a8a0"))
	draw_set_transform(Vector2.ZERO,0.)

func badge(g: int):
	match g:
		0:
			for y in [14,22,30]: draw_line(Vector2(-7,y),Vector2(7 if y!=22 else 4,y),CREAM,3)
			draw_line(Vector2(-6,14),Vector2(-6,30),CREAM,3)
		1:
			draw_rect(Rect2(-10,15,20,14),CREAM)
			draw_polyline(PackedVector2Array([Vector2(-10,15),Vector2(0,24),Vector2(10,15)]),Color("7d4530"),1.6,true)
		2:
			for x in [-3,3]: draw_circle(Vector2(x,24),6.6,CREAM)
			draw_line(Vector2(0,19),Vector2(4,12),GOLD,3,true)
		3:
			draw_circle(Vector2(0,22),9.,CREAM)
			draw_colored_polygon(PackedVector2Array([Vector2(0,22),Vector2(0,12),Vector2(10,19)]),Color("7d4530"))
		4:
			draw_colored_polygon(PackedVector2Array([Vector2(-10,20),Vector2(1,20),Vector2(9,13),Vector2(9,29),Vector2(1,23),Vector2(-10,23)]),CREAM)
			draw_arc(Vector2(-2,24),5.,0.,PI,10,GOLD,2.,true)
		5:
			for x in [-7,5]:
				draw_circle(Vector2(x,26),3.8,CREAM)
				draw_line(Vector2(x+3,26),Vector2(x+3,14),CREAM,2)
			draw_line(Vector2(-4,14),Vector2(8,14),CREAM,3)
