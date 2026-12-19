extends RefCounted

const CLOTH := [["963c30","20575a","c77e39"],["345374","9e4e49","387168"],["704053","2f626b","b46931"]]
const THREAD := Color("fff1c6")
const GOLD := Color("ffbd4b")
const DARK := Color("312735")
var cells := []
var selected := 0
var status: Label
var detail: Label

var sample := -1

func paragraph(ui, parent, words: String, size := 17) -> Label:
	var text: Label = ui.label(parent,words,size,ui.INK)
	text.custom_minimum_size.x = 364
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return text

func build(ui, album := -1):
	ui.sheet.add_theme_constant_override("separation",6)
	var q = ui.s.quilt
	sample = album
	var active: bool = sample<0 and not q.turns.is_empty()
	var pattern: int = q.given if active else (sample if sample>=0 else q.given-1)
	ui.heading("Valley quilts    /    %d of 3 given"%q.given)
	if pattern<0:
		ui.copy("The six families have sent cloth to the depot. A scrap of a school apron, a fiddle case lining, a square of a conductor’s coat. Ada wants to sew a railway.")
		ui.copy(q.REQUESTS[0])
		ui.copy("Collect nine squares on nine different routes. Turn the pieces to stitch one track across the quilt. Deliver it for $360 and a permanent $12 increase in that town’s telegraph bonus.")
	else:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		row.add_theme_constant_override("separation",24)
		var frame: PanelContainer = ui.panel(row,ui.INK,9)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation",2)
		grid.add_theme_constant_override("v_separation",2)
		frame.add_child(grid)
		var trail: Array = q.trail()
		for i in 9:
			var tile: Button = ui.button(grid,"",activate.bind(ui,i))
			tile.custom_minimum_size = Vector2(112,112)
			var edges: int = q.edges(i) if active else q.PATTERNS[pattern][i]
			var cloth: String = CLOTH[pattern][(i+i/3)%3] if edges else "e6ca98"
			for state in ["normal","hover","pressed"]:
				tile.add_theme_stylebox_override(state,ui.box(cloth,1,0))
			tile.draw.connect(stitch.bind(tile,i,edges,not active or i in trail,q.START[pattern] if i==0 else 0,q.END[pattern] if i==q.LAST[pattern] else 0))
			if active:
				tile.focus_entered.connect(describe.bind(ui,i))
				tile.mouse_entered.connect(tile.grab_focus)
				tile.tooltip_text = "Passengers to "+ui.s.TOWNS[i/3]+", freight to "+ui.s.TOWNS[i%3]
				cells.append(tile)
			else:
				tile.focus_mode = Control.FOCUS_NONE
				tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation",10)
		row.add_child(words)
		ui.label(words,q.NAMES[pattern],23,ui.RED,true)
		ui.label(words,q.PLACES[pattern],18,ui.GREEN,true)
		if active:
			ui.label(words,"%d of 9 squares    •    %d linked"%[q.count(),trail.size()],16,ui.RED,true)
			paragraph(ui,words,"Pick a blank to preview its trip. Turn the cloth squares until one gold track joins both diamonds through all nine squares.",16)
			status = ui.label(words,"",17,ui.GREEN,true)
			detail = paragraph(ui,words,"",16)
			if ui.s.district.pledge>=0:
				paragraph(ui,words,"Donated trains leave the cloth at the depot.",16)
			elif q.ready():
				ui.button(ui.sheet,"Preview delivery    /    +$%d"%q.GIFT,ui.preview_route.bind(4*pattern),ui.RED)
			else:
				paragraph(ui,words,"Use the arrows and Return, or click a square.",15)
		else:
			paragraph(ui,words,q.LETTERS[pattern])
			paragraph(ui,words,"Same-town trains to "+ui.s.TOWNS[pattern]+" now earn $12 more for the telegraph.",16)
			if sample<0 and q.given<3:
				paragraph(ui,words,q.REQUESTS[q.given],16)
	if sample>=0:
		ui.button(ui.sheet,"Back to the quilting circle",ui.open.bind("quilts"))
	elif not active and q.given<3:
		var start: Button = ui.button(ui.sheet,"Start "+q.NAMES[q.given]+"    /    $%d"%q.COST,begin.bind(ui),ui.RED)
		start.disabled = ui.s.funds<q.COST
		if start.disabled: start.focus_mode = Control.FOCUS_NONE
	if q.given>0 and (sample>=0 or not active):
		ui.button(ui.sheet,"Visit the "+["schoolhouse","hotel porch","bandstand"][pattern],ui.view.bind(ui.game.quilt_view.bind(pattern)))
		var next: int = (pattern+1)%q.given
		if q.given>1:
			ui.button(ui.sheet,"View "+q.NAMES[next],browse.bind(ui,next))
	ui.button(ui.sheet,"Station projects    ·    J",ui.open.bind("projects"),ui.INK)

func begin(ui):
	if ui.s.quilt.start(ui.s):
		ui.open("quilts")
		ui.game.store_progress()

func browse(ui, index: int):
	ui.quilt_sample = index
	ui.open("quilts")

func describe(ui, i: int):
	if ui.sewing!=self: return
	selected = i
	status.text = "Square %d    /    "%(i+1)+("Turn clockwise" if ui.s.quilt.edges(i) else "Preview trip")
	detail.text = "Passengers to "+ui.s.TOWNS[i/3]+"\nFreight to "+ui.s.TOWNS[i%3]
	if ui.s.district.pledge>=0 and not ui.s.quilt.edges(i):
		status.text = "Square %d    /    Donation pending"%(i+1)

func activate(ui, i: int):
	if ui.sewing!=self or sample>=0: return
	var q = ui.s.quilt
	if not q.edges(i):
		if ui.s.district.pledge<0: ui.preview_route(i)
		return
	q.rotate(i)
	ui.game.play_effect(preload("res://audio/clack.wav"))
	ui.open("quilts")
	ui.sewing.cells[i].grab_focus()
	ui.game.store_progress()

func focus_grid(choices: Array):
	for i in 9:
		var tile: Button = cells[i]
		tile.focus_neighbor_left = tile.get_path_to(cells[i-1] if i%3 else tile)
		tile.focus_neighbor_right = tile.get_path_to(cells[i+1] if i%3!=2 else tile)
		tile.focus_neighbor_top = tile.get_path_to(cells[i-3] if i>=3 else choices[-1])
		tile.focus_neighbor_bottom = tile.get_path_to(cells[i+3] if i<6 else choices[0])
		tile.focus_next = tile.get_path_to(choices[0])
		tile.focus_previous = tile.get_path_to(choices[-1])
	choices[0].focus_previous = choices[0].get_path_to(cells[0])
	choices[0].focus_neighbor_top = choices[0].focus_previous
	choices[-1].focus_next = choices[-1].get_path_to(cells[0])
	choices[-1].focus_neighbor_bottom = choices[-1].focus_next
	cells[0].grab_focus()

func stitch(tile: Button, index: int, edges: int, linked: bool, start: int, finish: int):
	var center := tile.size*0.5
	var ink := THREAD if edges else Color("9a683d")
	for side in 4:
		var v := Vector2.UP.rotated(side*PI/2)
		var t := v.orthogonal()
		var rim := center+v*49
		tile.draw_dashed_line(rim-t*49,rim+t*49,ink,1.2,4)
		if edges:
			var a := center+v*45+t*45
			tile.draw_colored_polygon([a,a-v*33,a-t*33],Color("f5ce8d"))
			tile.draw_colored_polygon([a-v*8-t*8,a-v*20-t*8,a-t*20-v*8],DARK)
			if edges&(1<<side):
				tile.draw_line(center,center+v*56,DARK,19)
				tile.draw_line(center,center+v*56,GOLD if linked else THREAD,10)
				tile.draw_dashed_line(center,center+v*56,DARK,2,4)
		if (start|finish)&(1<<side):
			var tip := center+v*42
			tile.draw_colored_polygon([tip+v*13,tip+t*12,tip-v*13,tip-t*12],DARK)
			tile.draw_colored_polygon([tip+v*9,tip+t*8,tip-v*9,tip-t*8],GOLD)
	if edges:
		tile.draw_circle(center,13,DARK)
		tile.draw_circle(center,9,GOLD if linked else THREAD)
		tile.draw_circle(center,4,DARK)
	else:
		tile.draw_string(ThemeDB.fallback_font,Vector2(0,64),str(index+1),HORIZONTAL_ALIGNMENT_CENTER,112,24,ink)
	if tile.has_focus():
		tile.draw_rect(Rect2(Vector2.ONE*2,tile.size-Vector2.ONE*4),Color.WHITE,false,4)
