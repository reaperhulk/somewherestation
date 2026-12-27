extends RefCounted

# Every invitation spends two distinct orders after the last opening.
# Check the whole guest list against one draft and one freight ledger.
var guests := 7
var fallback := 0
var origin := ""
var rows := []
var order := -1
var spend := false

func open(ui):
	var p = ui.chapter.board.planner
	origin = ui.page
	order = p.deliveries.order if origin=="delivery_plan" else -1
	spend = order>=0 and p.deliveries.spend
	guests = 7
	for town in 3:
		if p.draft.count(town)>=4: guests &= ~(1<<town)
	if p.guests: guests = p.guests[0]
	elif origin=="delivery_plan": guests = 1<<p.deliveries.buyer
	ui.open("invitation_plan")

func compare(c,p):
	var plans = p.Plans.new()
	plans.compare(p.base,p.draft,c.built.size())
	rows.clear()
	for hub in [-1,(p.base+1)%3,(p.base+2)%3]:
		var need := [0,0,0]
		var titles := []
		var row := {"hub":hub,"need":need,"titles":titles,"plan":{},"reason":"","spare":[]}
		rows.append(row)
		if hub>=0 and guests&(1<<hub):
			row.reason = c.NAMES[hub]+" lends this coach. Remove it from the host list to try this line."
			continue
		for buyer in 3:
			if not guests&(1<<buyer): continue
			var edition := 0 if hub<0 else posmod(hub-buyer,3)
			titles.append(c.coach.TITLES[c.coach.works.FIRST+3*buyer+edition])
			if hub>=0: need[hub] += 2
			else:
				for town in 3:
					if town!=buyer: need[town] += 1
		var short := 10
		for choice in plans.choices.values():
			var sites: Array = choice.sites
			if hub<0 and (sites.count(0)!=3 or sites.count(1)!=3): continue
			if hub>=0 and sites.count(hub)<4: continue
			var spare := []
			for town in 3:
				spare.append(sites.count(town)-c.orders.sent[town].size()-int(spend and town==order)-need[town])
			var missing: int = -spare.min()
			if missing>0:
				if missing<short:
					short = missing
					row.reason = c.NAMES[spare.find(-missing)]+" needs %d more order"%missing+("s" if missing>1 else "")+" to serve these towns."
				continue
			if not row.plan or choice.changed.size()<row.plan.changed.size():
				row.plan = choice
				row.spare = spare
		if row.plan: row.reason = ""
		elif not row.reason: row.reason = "The open works leave no room for this railway."

# Retain as many requested hosts as possible, then minimise changes.
# Prefer the original winter buyer when two lists are equally close.
func alternative(c,p) -> int:
	if rows.any(func(row): return not row.plan.is_empty()): return 0
	var other = get_script().new()
	other.order = order
	other.spend = spend
	var best := 0
	var score := -1
	for subset in range(1,guests):
		if subset&guests!=subset: continue
		other.guests = subset
		other.compare(c,p)
		for row in other.rows:
			if not row.plan: continue
			var keep_first: bool = origin=="delivery_plan" and subset&(1<<p.deliveries.buyer)!=0
			var value: int = 20*row.titles.size()-2*row.plan.changed.size()+int(keep_first)
			if value>score:
				score = value
				best = subset
	return best

func key(ui,code: int):
	var p = ui.chapter.board.planner
	if code==KEY_ESCAPE:
		ui.open(origin)
		return
	if code in [KEY_A,KEY_S,KEY_D]:
		var toggle := 1<<[KEY_A,KEY_S,KEY_D].find(code)
		if guests!=toggle: guests ^= toggle
	elif code==KEY_X and p.guests:
		p.remember()
		p.guests = []
		ui.open("works_plan")
		return
	elif code==KEY_R and fallback:
		guests = fallback
	elif code==KEY_Q and order>=0:
		spend = not spend
	elif code-KEY_1 in range(3):
		var choice: Dictionary = rows[code-KEY_1].plan
		if not choice: return
		var pin := [guests,rows[code-KEY_1].hub]
		if choice.changed or pin!=p.guests:
			p.remember()
			p.guests = pin
			p.draft = choice.sites.duplicate()
			p.service_edits = choice.changed.duplicate()
		ui.open("works_plan")
		return
	else: return
	ui.open("invitation_plan")

func page(ui):
	var c = ui.s.council
	var p = ui.chapter.board.planner
	compare(c,p)
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Plan the passenger evenings")
	ui.copy("Choose who hosts. Each host needs two orders after the ninth opening. Spare orders can go out early.").custom_minimum_size.x = 945
	var tabs := HBoxContainer.new()
	ui.sheet.add_child(tabs)
	for town in 3:
		var chosen: bool = guests&(1<<town)!=0
		var title: String = ["A","S","D"][town]+"    "+c.NAMES[town]+("    ✓" if chosen else "    +")
		ui.button(tabs,title,key.bind(ui,[KEY_A,KEY_S,KEY_D][town]),ui.GREEN if chosen else ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if order>=0:
		var cargo: String = c.orders.shipment(order,c.orders.sent[order].size())
		ui.button(ui.sheet,("If you send " if spend else "If you hold ")+cargo+"    /    Q    Try "+("holding" if spend else "sending")+" it",key.bind(ui,KEY_Q),ui.RED)
	for i in 3:
		var row: Dictionary = rows[i]
		var title: String = "Shared depots    /    Three seats rotate" if i==0 else c.NAMES[row.hub]+" lends a coach    /    Pick it up where you left it"
		ui.label(ui.sheet,str(i+1)+"    "+title,18,ui.GREEN,true)
		if row.titles: ui.label(ui.sheet,"    •    ".join(row.titles),17,ui.RED,true)
		var text: String = row.reason
		if row.plan:
			var counts := []
			for town in 3:
				counts.append(c.NAMES[town]+"   Hold %d, %d spare"%[row.need[town],row.spare[town]])
			var edits: Array = row.plan.changed
			text = (("Change site " if edits.size()==1 else "Change sites ")+", ".join(edits) if edits else "Current draft")+"\n"+"    /    ".join(counts)
		ui.button(ui.sheet,text,key.bind(ui,KEY_1+i),ui.GREEN).disabled = not row.plan
	fallback = alternative(c,p)
	if fallback:
		var names := []
		for town in 3:
			if fallback&(1<<town): names.append(c.NAMES[town])
		ui.button(ui.sheet,"R    Try a smaller list    /    "+" and ".join(names),key.bind(ui,KEY_R),ui.GREEN)
	elif not rows.any(func(row): return not row.plan.is_empty()):
		ui.copy("No selected host can receive two orders. "+("Try holding this shipment or change hosts." if spend else "Choose another host."))
	else:
		ui.copy("Choose a railway to pin these evenings to your draft. Orders stay open. Z undoes the change in Nine works.")
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if p.guests: ui.button(footer,"X    Unpin evenings",key.bind(ui,KEY_X),ui.RED)
	ui.button(footer,"Esc    Back to "+("deliveries" if origin=="delivery_plan" else "Nine works"),key.bind(ui,KEY_ESCAPE),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
