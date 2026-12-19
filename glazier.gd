extends RefCounted

const GLASS := preload("res://art/glass.png")
var cells := []
var detail: Label

func build(ui, sample: int):
	var g = ui.s.glassworks
	var n: int = g.windows.size()
	var active: bool = not g.draft.is_empty()
	var shop: int = g.shop_index() if active or n==0 else (sample if sample in range(n) else g.latest)
	var editing: bool = active and g.delivered<0
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Stained glass    /    %d of 3 installed"%n)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",20)
	ui.sheet.add_child(row)
	var frame: PanelContainer = ui.panel(row,"282634",8)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",1)
	grid.add_theme_constant_override("v_separation",1)
	frame.add_child(grid)
	var design: Array = g.draft if active else (g.windows[shop] if n else g.SEED)
	for i in 9:
		var tile: Button = ui.button(grid,"",cycle.bind(ui,i))
		tile.custom_minimum_size = Vector2(94,108)
		for state in ["normal","hover","pressed"]:
			tile.add_theme_stylebox_override(state,ui.box("282634",0,0))
		var picture := TextureRect.new()
		var piece := AtlasTexture.new()
		piece.atlas = GLASS
		piece.region = Rect2(256*design[i],256*shop,256,256)
		piece.filter_clip = true
		picture.texture = piece
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tile.add_child(picture)
		if editing:
			cells.append(tile)
			var fixed: bool = i in g.pins()
			tile.tooltip_text = g.COLORS[design[i]]+("    •    Fixed" if fixed else "    •    Change color")
			tile.focus_entered.connect(describe.bind(ui,i))
			tile.mouse_entered.connect(tile.grab_focus)
			picture.draw.connect(marks.bind(picture,tile,fixed))
			tile.focus_entered.connect(picture.queue_redraw)
			tile.focus_exited.connect(picture.queue_redraw)
		else:
			tile.focus_mode = Control.FOCUS_NONE
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if active and not (g.delivered & (1<<(i/3))):
				picture.modulate = Color(0.44,0.44,0.44)
	var words := VBoxContainer.new()
	row.add_child(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation",10)
	ui.label(words,g.SHOPS[shop],23,ui.RED,true)
	if not active:
		if n:
			copy(ui,words,g.LETTERS[shop])
			ui.button(ui.sheet,"Visit the "+g.SHOPS[shop]+" door",ui.view.bind(ui.game.window_view.bind(shop)))
			if n>1:
				var next := (shop+1)%n
				ui.button(ui.sheet,"View "+g.SHOPS[next],browse.bind(ui,next))
		else:
			copy(ui,words,"The quilting circle has sent a pattern to the glazier. Design three windows for Main Street. Every pane you choose will catch the light at dusk.")
		if n==3:
			copy(ui,words,"The glazier can now recut any window. All nine panes are yours to change.")
			var redo: Button = ui.button(ui.sheet,"Redesign this window    /    $%d"%g.COST,renew.bind(ui,shop),ui.RED)
			redo.disabled = ui.s.funds<g.COST
			if redo.disabled: redo.focus_mode = Control.FOCUS_NONE
		if n<3:
			copy(ui,words,g.ORDERS[n])
			var begin: Button = ui.button(ui.sheet,"Design for "+g.SHOPS[n]+"    /    $%d"%g.COST,start.bind(ui),ui.RED)
			begin.disabled = ui.s.funds<g.COST
			if begin.disabled: begin.focus_mode = Control.FOCUS_NONE
	elif editing:
		copy(ui,words,"Fit one of each in every row and column. Click a pane or use the arrows and Return to change it.")
		ui.label(words,"Amber sun    •    Jade leaf    •    Cobalt star",16,ui.GREEN,true)
		if not g.pins().is_empty(): copy(ui,words,"The brass pins hold the shopkeeper’s pieces in place.")
		var lines := 0
		for i in 3:
			lines += int(g.complete(design,3*i,1))+int(g.complete(design,i,3))
		ui.label(words,"%d of 6 lines complete"%lines,17,ui.RED,true)
		detail = ui.label(words,"",16,ui.GREEN,true)
		if lines==6 and not g.ready():
			copy(ui,words,"Change the pattern to place a new order. The old window stays up until delivery.")
		elif g.ready():
			copy(ui,words,"Approve to lock this pattern and order the glass.")
			ui.button(ui.sheet,"Approve design",approve.bind(ui),ui.RED)
	else:
		copy(ui,words,"Each row needs one train. The left pane chooses the glazier’s passenger route. The right pane chooses the freight route.")
		copy(ui,words,"Amber    /    Red Bluff\nJade    /    Cottonwood\nCobalt    /    Silver Bend")
		copy(ui,words,"Finish the donation to resume deliveries." if ui.s.district.pledge>=0 else "Bright rows have arrived. The glazier will fit the last one on arrival.")
		for i in 3:
			var key: int = g.route(i)
			var route: String = g.ROWS[i]+"    /    "+ui.s.TOWNS[key/3]+" passengers    •    "+ui.s.TOWNS[key%3]+" freight"
			if g.delivered & (1<<i):
				ui.label(ui.sheet,g.ROWS[i]+" row    •    Delivered",17,ui.GREEN,true)
			elif ui.s.district.pledge<0:
				ui.button(ui.sheet,route,ui.preview_route.bind(key))
	ui.button(ui.sheet,"Station projects    ·    J",ui.open.bind("projects"),ui.INK)

func marks(picture: TextureRect, tile: Button, fixed: bool):
	if fixed:
		for x in [12,picture.size.x-12]:
			picture.draw_circle(Vector2(x,12),8,Color("32201a"))
			picture.draw_circle(Vector2(x,12),5,Color("ffcf66"))
			picture.draw_circle(Vector2(x-1,10),2,Color("fff6d9"))
	if tile.has_focus():
		picture.draw_rect(Rect2(Vector2(3,3),picture.size-Vector2(6,6)),Color.WHITE,false,4)

func copy(ui, parent, words: String):
	var text: Label = ui.label(parent,words,17,ui.INK)
	text.custom_minimum_size.x = 382
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func describe(ui, i: int):
	if ui.glazier!=self: return
	var g = ui.s.glassworks
	detail.text = "Pane %d    /    "%(i+1)+g.COLORS[g.draft[i]]+("    •    Fixed" if i in g.pins() else "")

func cycle(ui, i: int):
	if ui.glazier!=self or not ui.s.glassworks.change(i): return
	ui.game.play_effect(preload("res://audio/clack.wav"))
	ui.open("glassworks")
	ui.glazier.cells[i].grab_focus()
	ui.game.store_progress()

func start(ui):
	if ui.s.glassworks.start(ui.s):
		ui.open("glassworks")
		ui.game.store_progress()

func approve(ui):
	if ui.s.glassworks.approve():
		ui.open("glassworks")
		ui.game.store_progress()

func browse(ui, index: int):
	ui.glass_sample = index
	ui.open("glassworks")

func renew(ui, shop: int):
	if ui.s.glassworks.renew(ui.s,shop):
		ui.open("glassworks")
		ui.game.store_progress()
