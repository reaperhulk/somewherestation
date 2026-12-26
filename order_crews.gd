extends RefCounted

# Forecast on separate railways. Keep only the minimum train counts for
# each set of winter stops so changing the filter never reruns the search.
const Loads = preload("res://tour_loads.gd")
var town := -1
var wanted := 0
var rows := []
var current := []
var possible := 0

func totals(t) -> Array:
	var costs := []
	var planner = Loads.new()
	for charter in [false,true]:
		t.select_schedule(charter)
		planner.prepare(t)
		var counts := []
		for mask in 8:
			var offer: Array = planner.route(0,mask,false)
			counts.append(offer[0].size() if offer else 0)
			if offer: possible |= 1<<mask
		costs.append(counts)
	return costs

# Only recommend the next unsent order at a workplace that can open
# before the timetable locks. Verify the original load earns the star.
func follow_up(c,other: int,guest: bool,sites: Array) -> String:
	var loader := other if guest else town
	var third := 3-town-other
	var rank: int = c.orders.sent[town].size()
	for source in [third,loader]:
		var next_rank: int = c.orders.sent[source].size()+int(source==town)
		if next_rank>=sites.slice(0,8).count(source): continue
		var recipient: int = loader if source==third else third
		var t = c.orders.preview(c,town,other,guest,source,recipient)
		var planner = Loads.new()
		for charter in [false,true]:
			t.select_schedule(charter)
			planner.prepare(t)
			var slot: int = t.queues[1].find_custom(func(item): return item[1]==town and item[2]==rank)
			var trip: Array = planner.route(1<<slot,0,false)
			if trip:
				return "Then "+c.orders.shipment(source,next_rank)+" → "+c.NAMES[recipient]+"    /    "+c.NAMES[loader]+" crew    •    "+("Charter " if charter else "Tour ")+str(trip[0].size())
	return ""

func prepare(c,source: int):
	town = source
	wanted = 0
	rows.clear()
	possible = 0
	var v = preload("res://works_plan.gd").new().projected(c)
	current = totals(v.tour)
	for other in 3:
		if other==town: continue
		for guest in [false,true]:
			if guest and not c.orders.crew_link(c,town,other): continue
			var t = c.orders.preview(c,town,other,guest)
			rows.append([other,guest,totals(t),""])
	if possible==1:
		for row in rows:
			if c.orders.crew_link(c,town,row[0]): row[3] = follow_up(c,row[0],row[1],v.built)

func begin(ui):
	var c = ui.s.council
	var source: int = ui.chapter.board.order_town
	if c.built.size()>=9 or not c.orders.ready(c,source): return
	prepare(c,source)
	ui.open("order_crews")

func available(costs: Array) -> bool:
	return costs[0][wanted]>0 or costs[1][wanted]>0

func key(ui,code: int):
	if code in [KEY_ESCAPE,KEY_W]:
		ui.open("order_offer")
		return
	if code in Loads.TOWN_KEYS:
		var mask := wanted^(1<<Loads.TOWN_KEYS.find(code))
		if not possible&(1<<mask): return
		wanted = mask
	elif code==KEY_X: wanted = 0
	elif code-KEY_1 in range(rows.size()):
		var row: Array = rows[code-KEY_1]
		if available(row[2]): ui.chapter.board.choose(ui,town,row[0],row[1])
		return
	else: return
	ui.open("order_crews")

func count_text(n: int) -> String:
	return str(n)+" trains" if n else "No route"

func page(ui):
	var c = ui.s.council
	var orders = c.orders
	ui.sheet.add_theme_constant_override("separation",4)
	ui.heading("Winter crews    /    "+orders.shipment(town,orders.sent[town].size()))
	var hint := "Choose where you want help. Meet a loading crew on tour to earn one free wagon pull per winter delivery, shared across the towns you unlock."
	if possible==1:
		hint = "Send both orders before the ninth work opens. Then pair the crew with its coach on the tour or charter to earn a winter pull." if rows.any(func(row): return row[3]!="") else "No meeting on the current plan. Another order or a different building plan may open a route."
	ui.copy(hint).custom_minimum_size.x = 865
	if possible!=1:
		var buttons := HBoxContainer.new()
		ui.sheet.add_child(buttons)
		for i in 3:
			var bit := 1<<i
			var title: String = ["R","O","S"][i]+"    "+c.NAMES[i]
			if wanted&bit: title += "    ✓"
			elif not possible&(1<<(wanted|bit)): title += "    /    "+("Conflict" if possible&(1<<bit) else "Unavailable")
			var b = ui.button(buttons,title,key.bind(ui,Loads.TOWN_KEYS[i]),ui.RED if wanted&bit else ui.GREEN)
			b.disabled = not possible&(1<<(wanted^bit))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(buttons,"X    Clear",key.bind(ui,KEY_X),ui.INK)
	var table := GridContainer.new()
	table.columns = 3
	ui.sheet.add_child(table)
	for title in ["Drive an order","Closing tour","Charter"]:
		var heading = ui.label(table,title,18,ui.GREEN,true)
		heading.custom_minimum_size.x = 560 if title=="Drive an order" else 150
		if title!="Drive an order": heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in range(-1,rows.size()):
		var costs: Array = current if i<0 else rows[i][2]
		if i<0:
			ui.label(table,"Without this order",17,ui.INK)
		else:
			var other: int = rows[i][0]
			var guest: bool = rows[i][1]
			var line: int = orders.corridor(c,town,other)
			var title: String = str(i+1)+"    "+("Invite " if guest else "Send to ")+c.NAMES[other]+"    /    "+(orders.VISITING[other] if guest else orders.JOBS[town])
			title += "\n"+orders.terms(c,line,other,town if guest else other)
			if rows[i][3]: title += "\n"+rows[i][3]
			var b = ui.button(table,title,key.bind(ui,KEY_1+i),ui.INK if guest else ui.GREEN)
			b.disabled = not available(costs)
		for kind in 2:
			var n: int = costs[kind][wanted]
			var label = ui.label(table,count_text(n),17,ui.INK if n else ui.RED,true)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var plan := "your saved building plan" if c.sites else "a balanced finish"
	ui.copy("Fewest trains with "+plan+". Columns show this order alone." if possible==1 else "Fewest trains for all selected towns with "+plan+". Later orders can change this.").custom_minimum_size.x = 865
	ui.button(ui.sheet,"Esc    Back to the order",key.bind(ui,KEY_ESCAPE),ui.INK)
