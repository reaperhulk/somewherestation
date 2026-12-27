extends VBoxContainer

const Trade = preload("res://sister_trade.gd")
const Early = preload("res://early_services.gd")
var desk
var line := -1
var loads := []
var ordinary := []
var selected := 0
var choices := []
var departure: Button

static func route(s) -> int:
	var c = s.council
	var linked: int = s.charter.sister_line(c)
	if not s.charter.sister_goods(c,linked) or s.done&3: return -1
	if Early.active(s):
		if Early.blocked(s,linked): return -1
	elif not s.celebrated or s.district.pledge>=0 or s.album.selected>=0 or s.parcels.handcar>=0 or s.reminder()>=0: return -1
	return linked

static func offer(ui,row):
	var s = ui.s
	var train := route(s)
	if train<0: return
	var c = s.council
	var b = ui.button(row,"Shift J    ♥ Freight",ui.open.bind("sister_quote"),ui.GREEN)
	b.tooltip_text = c.NAMES[train]+"    /    Compare loads against your next projects before you drive."
	var town: int = c.goal()
	var base: Array = c.yield_for(train,Early.active(s))
	if not Trade.shortfall(c,town,base).max(): return
	for extra in Trade.quotes(s.charter.sister_goods(c,train)):
		if not Trade.shortfall(c,town,total(base,extra)).max():
			b.text = "Shift J    ♥ Supply "+c.name_for(town)
			return

static func total(base: Array,extra: Array) -> Array:
	return [base[0]+extra[0],base[1]+extra[1],base[2]+extra[2]]

func page(ui):
	desk = ui
	name = "SisterQuote"
	ui.sheet.add_child(self)
	var s = ui.s
	var c = s.council
	line = route(s)
	if line<0:
		ui.button(ui.sheet,"Back to trains",ui.open.bind("council"))
		return
	loads = Trade.quotes(s.charter.sister_goods(c,line))
	ordinary = c.yield_for(line,Early.active(s))
	ui.heading(c.NAMES[line]+"    /    "+Trade.JOBS[loads[0].find(0)])
	ui.label(ui.sheet,Trade.OFFERS[loads[0].find(0)],17,ui.INK)
	ui.label(ui.sheet,Trade.rate(c,loads),16,ui.INK)
	ui.label(ui.sheet,"In store    "+Trade.stores(c)+"      •      Train brings    +"+c.quantities(ordinary),17,ui.RED,true)
	ui.sheet.move_child(self,-1)
	var grid := GridContainer.new()
	var towns: Array = c.options()
	grid.columns = 1+towns.size()
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",9)
	add_child(grid)
	ui.label(grid,"Choose a bonus load",17,ui.RED,true)
	for town in towns: ui.label(grid,c.name_for(town)+"    /    Still needed",16,ui.RED,true)
	for i in range(-1,loads.size()):
		var shipment: Array = ordinary if i<0 else total(ordinary,loads[i])
		if i<0:
			ui.label(grid,"Ordinary delivery only",16,ui.INK)
		else:
			var title := Trade.title(i)
			var b = ui.button(grid,str(i+1)+"    "+title+"    /    +"+c.quantities(loads[i]),select.bind(i))
			b.focus_mode = Control.FOCUS_NONE
			choices.append(b)
		for town in towns:
			var left := Trade.needs(c,town,shipment)
			ui.label(grid,left,16,ui.GREEN if left=="Ready" else ui.INK,left=="Ready")
	var note := "Stop on gold twice for the bonus. Press J to change it before the first stop."
	if Early.active(s): note += " Construction opens after the night train."
	elif c.needs_fair(s): note += " Open the fair before building."
	ui.copy(note)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	departure = ui.button(row,"",drive,ui.RED)
	departure.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Back to trains",ui.open.bind("council"),ui.INK)
	select(0)

func select(index: int):
	if index not in range(loads.size()): return
	selected = index
	for i in choices.size():
		choices[i].modulate = Color("ffca81") if i==selected else Color.WHITE
	departure.text = "D    Drive "+desk.s.council.NAMES[line]+"    /    +"+desk.s.council.quantities(loads[index])

func key(code: int):
	if code==KEY_ESCAPE: desk.open("council")
	elif code==KEY_D: drive()
	elif code in range(KEY_1,KEY_5): select(code-KEY_1)

func drive():
	if desk.page!="sister_quote" or line!=route(desk.s): return
	if Early.active(desk.s): Early.drive(desk,line)
	else: desk.chapter.board.choose(desk,line)
	var cab = desk.game.driver
	if cab and cab.junction:
		cab.sister_order = [line,selected]
