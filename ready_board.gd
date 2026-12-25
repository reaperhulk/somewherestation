extends VBoxContainer

var ui
var yard
var source := -1
var rails := []
var note: Label
var detail: Label
var pull: Button
var undo: Button
var links := []

func build(desk):
	ui = desk
	yard = ui.s.siding
	source = yard.booked
	add_theme_constant_override("separation",10)
	ui.label(self,"Pull the rightmost car or drag it to another track. One move costs $4 of your bonus.",17,ui.INK)
	for i in 3:
		var b: Button = ui.button(self,"",select.bind(i),ui.INK)
		b.custom_minimum_size = Vector2(912,84)
		var rail := Rail.new()
		b.add_child(rail)
		rail.mouse_filter = MOUSE_FILTER_IGNORE
		rail.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		rail.number = i
		rail.board = self
		b.set_drag_forwarding(drag.bind(i),can_drop.bind(i),drop.bind(i))
		rails.append(rail)
		links.append(b)
	note = ui.label(self,"",18,ui.RED,true)
	detail = ui.label(self,"",16,ui.INK)
	var row := HBoxContainer.new()
	add_child(row)
	pull = ui.button(row,"",book,ui.RED)
	pull.size_flags_horizontal = SIZE_EXPAND_FILL
	undo = ui.button(row,"Undo    U",reset)
	links.append_array([pull,undo,ui.button(row,"Regular freight",ui.open.bind("freight")),ui.button(row,"Back    Esc",ui.close,ui.INK)])
	refresh()

func drag(point: Vector2,i: int):
	if ui.page!="siding" or yard.move_from>=0 or yard.end(i)<0: return null
	var x: int = 73+160*(yard.tracks[i].length()-1)
	if not Rect2(x-6,5,161,69).has_point(point): return null
	var preview := Rail.new()
	preview.board = self
	preview.number = i
	preview.floating = true
	preview.position = Vector2(x,0)-point
	preview.mouse_filter = MOUSE_FILTER_IGNORE
	links[i].set_drag_preview(preview)
	return rails[i]

func can_drop(_point: Vector2, data: Variant, i: int) -> bool:
	return data is Rail and data in rails and data.number!=i and yard.tracks[i].length()<3 and yard.move_from<0

func drop(point: Vector2, data: Variant, i: int):
	if can_drop(point,data,i):
		source = data.number
		select(i)

func rate(town: int) -> int:
	return ui.s.fare(1,town)-yard.pay(ui.s,town)+yard.premium()

func refresh():
	for rail in rails: rail.queue_redraw()
	var s = ui.s
	undo.disabled = yard.move_from<0 and yard.booked<0
	pull.disabled = source<0
	pull.text = "Select a track    /    1, 2 or 3"
	var coach: int = s.manifest[0]
	var shift := "One move available" if yard.move_from<0 else "Move used"
	note.text = "%s    •    $%d bonus    •    %d cars left to earn the brass engine"%[shift,yard.premium(),yard.left()]
	detail.text = ("Coach to "+s.TOWNS[coach] if coach>=0 else "No coach booked")+"    /    $6 market premium    •    "+s.TOWNS[(s.day+1)%3]+" today, "+s.TOWNS[(s.day+2)%3]+" tomorrow"
	if s.Orders.active(s):
		detail.text = "Store orders    /    Select a car to see what the town needs. Regular freight lists all three orders."
	if ui.chapter.target>=0:
		var goal: int = ui.chapter.target%3
		pull.disabled = yard.end(source)!=goal
		pull.text = "Find "+s.TOWNS[goal] if pull.disabled else "Couple & drive    •    Return"
		detail.text = "Pull "+s.request(1,goal)+" for "+s.TOWNS[goal]+"    /    "+s.request(0,ui.chapter.target/3)+" aboard"
		return
	if source>=0:
		var t: int = yard.end(source)
		pull.text = "Couple    /    %s    +$%d    •    Return"%[s.TOWNS[t],rate(t)]
		var effect: String = s.charter.needs(s,t) if s.level<4 else "Valley freight"
		if coach>=0 and s.level<4:
			var awards: Array = s.charter.awards(s,coach,t)
			effect = "Stamp for "+" and ".join(awards) if awards else "No new stamp on this trip"
		if s.Orders.active(s):
			detail.text = s.Orders.caption(s,t)+"    /    "+effect
			return
		detail.text = s.request(1,t)+"    •    "+effect+"    /    "+("Pick a track to move it." if yard.move_from<0 else "Couple or undo.")

func select(i: int):
	if ui.page!="siding": return
	if source==i:
		source = -1
	elif source<0 or yard.move_from>=0:
		if yard.end(i)<0:
			detail.text = "Empty track. Pick a car on another track first."
			return
		source = i
	elif yard.shunt(source,i):
		# Keep the newly exposed car selected so Return can couple it.
		if yard.end(source)<0: source = -1
		ui.game.store_progress()
		ui.game.play_effect(preload("res://audio/clack.wav"))
	else:
		detail.text = "That track holds three cars already. Choose another or tap the selected track to cancel."
		return
	refresh()
	if source>=0: pull.grab_focus()
	else: links[i].grab_focus()

func reset():
	if ui.page!="siding" or undo.disabled: return
	yard.undo()
	source = -1
	ui.game.store_progress()
	refresh()
	links[0].grab_focus()
	detail.text = "Move undone. Any booked freight still travels at the regular fare."

func book():
	if source<0 or ui.page!="siding" or not yard.open(ui.s): return
	var t: int = yard.end(source)
	if t<0: return
	if ui.chapter.target>=0:
		if t==ui.chapter.target%3: ui.chapter.depart(ui.chapter.target,source)
		return
	ui.reserve(1,t,source)

func key(code: Key):
	match code:
		KEY_1, KEY_2, KEY_3: select(code-KEY_1)
		KEY_U: reset()
		KEY_ENTER, KEY_KP_ENTER: book()
		KEY_ESCAPE: ui.close()

class Rail extends Control:
	var number: int
	var floating := false
	var board
	const PAINT := ["ac432a","277466","375d88"]
	func _draw():
		var yard = board.yard
		var ui = board.ui
		var font: Font = ui.title_font
		var track: String = yard.tracks[number]
		var gold := Color(ui.HONEY)
		var cream := Color(ui.CREAM)
		var lit: bool = board.source==number
		if not floating:
			draw_string(font,Vector2(18,52),str(number+1),HORIZONTAL_ALIGNMENT_LEFT,-1,26,gold)
			for i in 39:
				draw_rect(Rect2(56+13*i,66,7,7),Color("997355"))
			draw_rect(Rect2(52,64,514,3),Color("bda589"))
			draw_rect(Rect2(54,33,8,33),Color("bb7760"))
		for i in track.length():
			var town: int = yard.TOWNS.find(track[i])
			var front := i==track.length()-1
			if floating and not front: continue
			var x := 0 if floating else 73+160*i
			if lit and front: draw_rect(Rect2(x-6,6,161,65),gold,false,2.)
			for dx in [17,34,114,131]:
				draw_circle(Vector2(x+dx,57),8,Color("101618"))
				draw_circle(Vector2(x+dx,57),5,Color("746653"))
				draw_circle(Vector2(x+dx,57),2,gold)
			draw_rect(Rect2(x-6,47,161,5),Color("593833"))
			draw_rect(Rect2(x,14,148,36),Color(PAINT[town]))
			for j in 18:
				draw_rect(Rect2(x+3+8*j,15,1,34),Color("300e092e"))
			draw_rect(Rect2(x-2,12,152,4),Color("d19c65"))
			for dx in [4,140]:
				draw_rect(Rect2(x+dx,16,4,34),Color("efc78690"))
			draw_string(font,Vector2(x,39),ui.s.TOWNS[town],HORIZONTAL_ALIGNMENT_CENTER,148,16,cream)
			if not front: draw_rect(Rect2(x,14,148,38),Color("14232754"))
		if floating: return
		var t: int = yard.end(number)
		if t<0:
			draw_string(font,Vector2(591,49),"Spare track",HORIZONTAL_ALIGNMENT_LEFT,-1,18,gold)
		else:
			draw_string(font,Vector2(591,36),ui.s.request(1,t),HORIZONTAL_ALIGNMENT_LEFT,-1,18,cream)
			var tag := "Booked" if yard.booked==number else ("Selected" if lit else "Ready")
			draw_string(get_theme_default_font(),Vector2(591,60),"%s    /    +$%d freight"%[tag,board.rate(t)],HORIZONTAL_ALIGNMENT_LEFT,-1,16,gold)
