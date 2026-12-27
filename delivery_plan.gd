extends RefCounted

const Plans = preload("res://service_plans.gd")
var buyer := 0
var order := -1
var spend := false
var rows := []

# Each service plan fixes the counts in all three towns. Within a count
# only the nearest draft matters, regardless of which works opened first.
static func possible(c,sites: Array,source: int,target: int,spent: int) -> bool:
	if source==target: return false
	if source>=0:
		return sites.count(source)>=maxi(4,c.orders.sent[source].size()+2+int(spent==source))
	for town in 3:
		if sites.count(town)!=3: return false
		if town!=target and c.orders.sent[town].size()+int(town==spent)>=3: return false
	return true

static func at_risk(c,p,town: int) -> Array:
	var source := -1
	for i in 3:
		if p.draft.count(i)>=4: source = i
	var lost := []
	for target in 3:
		if possible(c,p.draft,source,target,-1) and not possible(c,p.draft,source,target,town):
			lost.append(target)
	return lost

func open(ui):
	var c = ui.s.council
	if c.built.size()>=9: return
	var p = ui.chapter.board.planner
	order = ui.chapter.board.order_town if ui.page=="order_offer" else -1
	spend = false
	if order>=0: p.prepare(ui)
	buyer = p.winter_order.front() if p.winter_order else p.base
	if order>=0:
		var lost := at_risk(c,p,order)
		if lost: buyer = lost.front()
	ui.open("delivery_plan")

func compare(c,p):
	var plans := Plans.new()
	plans.compare(p.base,p.draft,c.built.size())
	rows.clear()
	for source in [-1,(p.base+1)%3,(p.base+2)%3]:
		if source==buyer: continue
		var best := {}
		for option in plans.choices.values():
			if not possible(c,option.sites,source,buyer,order if spend else -1): continue
			if best and best.changed.size()<=option.changed.size(): continue
			best = option
		var row := {"source":source,"plan":best,"slots":[]}
		if best:
			var suppliers := [(buyer+1)%3,(buyer+2)%3] if source<0 else [source,source]
			for i in 2:
				var town: int = suppliers[i]
				var rank: int = c.orders.sent[town].size()+int(spend and town==order)+(i if source>=0 else 0)
				row.slots.append({"source":town,"rank":rank,"done":false})
		rows.append(row)

func reason(c,p,source: int) -> String:
	var used := order if spend else -1
	if source<0:
		for town in 3:
			if c.built.count(town)>3: return c.NAMES[town]+" already has more than three works."
			if town!=buyer and c.orders.sent[town].size()+int(town==used)>=3:
				return c.NAMES[town]+" has no order left to share at three works."
		return "The three towns cannot finish with equal numbers of works."
	var maximum: int = 6-c.built.count(3-source-p.base)
	var required := maxi(4,c.orders.sent[source].size()+2+int(source==used))
	return "%s needs %d works to keep two orders. Only %d can fit."%[c.NAMES[source],required,maximum]

func key(ui,code: int):
	var p = ui.chapter.board.planner
	if code==KEY_ESCAPE:
		ui.open("order_offer" if order>=0 else "works_plan")
	elif code in [KEY_A,KEY_S,KEY_D]:
		buyer = [KEY_A,KEY_S,KEY_D].find(code)
		ui.open("delivery_plan")
	elif code==KEY_Q and order>=0:
		spend = not spend
		ui.open("delivery_plan")
	elif code-KEY_1 in range(rows.size()):
		var choice: Dictionary = rows[code-KEY_1].plan
		if not choice: return
		if choice.changed:
			p.remember()
			p.draft = choice.sites.duplicate()
			p.service_edits = choice.changed.duplicate()
		ui.open("works_plan")

func page(ui):
	var p = ui.chapter.board.planner
	var c = ui.s.council
	compare(c,p)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Freight after the ninth opening")
	var tabs := HBoxContainer.new()
	ui.sheet.add_child(tabs)
	for town in 3:
		var title: String = ["A","S","D"][town]+"    Supply "+c.NAMES[town]+" first"
		var tab = ui.button(tabs,title,key.bind(ui,[KEY_A,KEY_S,KEY_D][town]),ui.RED if town==buyer else ui.INK)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if order>=0:
		var cargo: String = c.orders.shipment(order,c.orders.sent[order].size())
		var title: String = "If you send "+cargo+" now    /    Q    Try holding it" if spend else "If you hold "+cargo+"    /    Q    Try sending it now"
		ui.button(ui.sheet,title,key.bind(ui,KEY_Q),ui.GREEN)
	var available := rows.any(func(row): return not row.plan.is_empty())
	var note: String = "Keep one pair until all nine works open. Send both loads to "+c.NAMES[buyer]+", supply it first in winter, then bring two groups home in spring for "+preload("res://town_stories.gd").TITLES[buyer]+"."
	if not available:
		note = "No route here with these orders. Choose another winter town above."
		if spend: note += " Press Q to check again before sending this order."
	ui.copy(note).custom_minimum_size.x = 920
	for i in rows.size():
		var row: Dictionary = rows[i]
		var plan: Dictionary = row.plan
		var title := str(i+1)+"    "
		if row.source<0: title += "Shared depot    /    All sidings and both spring lines"
		else: title += "Return coach from "+c.NAMES[row.source]+"    /    "+c.NAMES[c.orders.corridor(c,buyer,row.source)]
		ui.label(ui.sheet,title,17,ui.GREEN,true)
		var button = ui.button(ui.sheet,"",key.bind(ui,KEY_1+i),ui.GREEN)
		button.disabled = plan.is_empty()
		if not plan:
			button.text = reason(c,p,row.source)
			continue
		var text: String = ("Change site " if plan.changed.size()==1 else "Change sites ")+", ".join(plan.changed) if plan.changed else "Current draft"
		if order<0: text += "    •    "+str(p.forecast(c,plan.sites).tour.remaining([0,0]))+" tour trains before new orders"
		else: text += "    •    "+("Three works each" if row.source<0 else "%d works in %s"%[plan.sites.count(row.source),c.NAMES[row.source]])
		button.custom_minimum_size = Vector2(924,88)
		button.accessibility_name = title+"    "+text
		var strip := preload("res://freight_links.gd").Manifest.new()
		button.add_child(strip)
		strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.build(c,row,text,true)
	if available: ui.copy("Choose a row to revise the fewest sites. Z undoes edits in Nine works. No orders are sent or reserved.")
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	ui.button(footer,"P    Plan several evenings",p.invitations.open.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Esc    Back to "+("order" if order>=0 else "Nine works"),key.bind(ui,KEY_ESCAPE),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
