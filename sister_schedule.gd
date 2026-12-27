extends VBoxContainer

const Early = preload("res://early_services.gd")
const Trade = preload("res://sister_trade.gd")
var ui
var guide
var rows := []

static func available(desk) -> bool:
	var g = desk.chapter.board.guide
	var s = desk.s
	if not g.today or g.town<0 or s.level>=4 or s.celebrated: return false
	var line: int = s.charter.sister_line(s.council)
	return line>=3 and not Early.platform(s,line,g.town)

static func loads(s,c,line: int) -> Array:
	var goods: Array = s.charter.sister_goods(c,line)
	return Trade.quotes(goods) if goods else []

static func add_load(c,goods: Array):
	for i in 3: c.stock[i] += goods[i]

static func restore(s,data):
	var c = s.council
	if not data is Array or data.size()!=c.morning.size(): return
	var linked: int = s.charter.sister_line(c)
	if linked<3: return
	for i in data.size():
		if not data[i] is int or data[i] not in [-1,0,1]: return
		if data[i]>=0 and c.morning[i]!=linked: return
	if 0 in data or 1 in data: c.morning_orders = data.duplicate()

# The station can hold one missing unit. Prefer a town the driver
# is already due to visit, then the first unserved supplier.
static func reserve(c,lost: Array,need: Array,remaining: Array) -> int:
	for line in remaining:
		for town in 3:
			if lost[town] and need[town] and c.MASK[line]&(1<<town): return town
	for town in 3:
		if lost[town] and need[town]: return town
	return -1

static func hold(cab):
	var s = cab.game.service
	var c = s.council
	if c.held_supply>=0 or not Early.active(s): return
	var g = cab.game.desk.chapter.board.guide.get_script().new()
	g.today = true
	g.town = c.home
	g.target = c.goal()
	g.route = c.morning
	g.orders = c.morning_orders
	var need: Array = g.rehearsal(s).missing(g.target)
	c.held_supply = reserve(c,cab.sister_load,need,c.morning)
	if c.held_supply>=0:
		s.register.entries[0].notes.append("Freight held    •    "+c.held_label()+" before the lamps go up")
		cab.game.store_progress()

# Use the same timetable for both outcomes. The second calculation
# removes the first bonus only, leaving later deliveries intact.
func forecast(s,modes: Array) -> Dictionary:
	var search := {"modes":modes,"orders":[]}
	var path: Array = guide.suggest(s,-1,search)
	var orders: Array = search.orders
	var c = guide.trial(s)
	var miss = guide.trial(s)
	var lamps: int = s.lamp_mask() if s.town_lamps else 7
	var names := []
	var lost := []
	var after := []
	for i in path.size():
		var line: int = path[i]
		var text: String = guide.SHORT[line]
		lamps |= c.MASK[line]
		c.arrive(s,c.LINES[line],[],true)
		miss.arrive(s,c.LINES[line],[],true)
		if lost: after.append(line)
		if orders and orders[i]>=0:
			var cargo: Array = loads(s,c,line)[orders[i]]
			add_load(c,cargo)
			if lost: add_load(miss,cargo)
			else: lost = cargo
			text += " (trade)" if orders[i] else " (keep)"
		names.append(text)
	if not lost: orders = []
	var held := reserve(c,lost,miss.missing(guide.target),after) if lost and s.council.held_supply<0 else -1
	var recovery := ""
	if held>=0:
		var calls := after.any(func(train): return c.MASK[train]&(1<<held))
		recovery = ("On route" if calls else "Extra trip")+"    /    Gold at "+c.NAMES[held]+" for 1"
	var left: Array = c.missing(guide.target)
	var label: String = "Still need "+c.quantities(left) if left.max() else "Supplies ready"
	if not left.max():
		var spare: Array = c.planned_price(guide.target)
		for i in 3: spare[i] = c.stock[i]-spare[i]
		if spare.max(): label += "    /    Spare "+c.quantities(spare)
	if lamps!=7: label += "    •    Lamps missing"
	return {"path":path,"orders":orders,"names":" → ".join(names),"stock":c.stock,"status":label,"held":held,"recovery":recovery,"miss":miss.missing(guide.target)}

func page(desk):
	ui = desk
	guide = ui.chapter.board.guide
	name = "SisterSchedule"
	var s = ui.s
	var c = guide.trial(s)
	var line: int = s.charter.sister_line(c)
	var extras := loads(s,c,line)
	ui.heading("♥    "+c.NAMES[line]+"    /    "+c.name_for(guide.target))
	ui.copy("Compare routes from "+c.NAMES[guide.town]+" with today’s platforms. Choose one to try before saving. Each ♥ trip needs gold at both stops.").custom_minimum_size.x = 810
	ui.label(ui.sheet,"Keep    +"+c.quantities(extras[0])+"      /      Trade    +"+c.quantities(extras[1]),17,ui.GREEN,true)
	ui.sheet.add_child(self)
	add_theme_constant_override("separation",7)
	for modes in [[],[0],[1],[0,1]]:
		var item := forecast(s,modes)
		if rows.any(func(row): return row.path==item.path and row.orders==item.orders): continue
		rows.append(item)
		var n := rows.size()
		var trips: int = item.path.size()
		var rule := "Regular" if not item.orders else "Mix loads" if 0 in item.orders and 1 in item.orders else "Trade" if 1 in item.orders else "Keep"
		var text: String = "%d    %s    /    %d trip%s    •    "%[n,rule,trips,"" if trips==1 else "s"]+item.status
		if trips: text += "\n"+item.names
		if item.orders:
			text += "\nMiss the first bonus    /    "+("Still need "+c.quantities(item.miss) if item.miss.max() else "Supplies ready")
			if item.recovery: text += "    •    "+item.recovery
		var b = ui.button(self,text,key.bind(KEY_1+n-1),ui.GREEN if item.orders else ui.INK)
		b.name = "Schedule%d"%n
	ui.copy("The regular forecast counts ordinary supplies only. Press J in the cab to change a trade before braking. Extra contract rewards are separate.")
	ui.button(ui.sheet,"Esc    Return without changes",key.bind(KEY_ESCAPE),ui.INK)

func key(code: int):
	if ui.page!="sister_schedule": return
	if code==KEY_ESCAPE:
		ui.open("home_preview")
		return
	var index := code-KEY_1
	if index not in range(rows.size()): return
	guide.route = rows[index].path.duplicate()
	guide.orders = rows[index].orders.duplicate()
	ui.open("home_preview")
