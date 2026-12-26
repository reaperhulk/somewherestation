extends RefCounted

# Market rules freeze when the warehouse sheet opens. Only the accepted
# crates change after another spring outing, so cache each cargo separately.
var costs := []
var offers := []
var selected := -1

func minimums(m,day: int,warehouse: int) -> Array:
	var queue := [[m.opening,0]]
	var seen := {m.opening:true}
	var result := [0,0,0]
	for item in queue:
		for line in [3,4,5,0,1,2]:
			var after: Array = m.step(day,warehouse,item[0],line)
			if not after or seen.has(after): continue
			seen[after] = true
			var n: int = item[1]+1
			if after[0]!=7:
				queue.append([after,n])
				continue
			for i in range(1,after.size()):
				if not result[after[i]]: result[after[i]] = n
			if not 0 in result: return result
	return result

func totals(m,warehouse: int,extra := 0) -> Array:
	var row := []
	for day in 6:
		var school: int = m.requests[day]
		var times: Array = costs[warehouse][day]
		var n: int = times[school]
		for source in 3:
			if (m.school_routes|extra)&(1<<(school*3+source)):
				n = mini(n,times[source])
		row.append(n)
	return row

# Search a separate outing for the first new exchange. Stop the draft
# at the transfer so the player can plan the rest or change the tickets.
func find_roads(c) -> Array:
	var found := {}
	var o = c.outings.get_script().new()
	o.sponsor = c.outings.sponsor
	var assignments := []
	if c.plans.links: assignments.append(o.road_service(c))
	if o.licensed(c): assignments.append(o.OVERLAND)
	if c.plans.pioneer>=0: assignments.append(o.PIONEER)
	if o.stage(c)>=0: assignments.append(o.routes(c)[1])
	if c.shift.shop.owner>=0: assignments.append(o.STORE)
	for coach in assignments:
		for host in 3:
			o.prepare(c,host,coach)
			var queue := [[o.at,[]]]
			var seen := {o.at:true}
			for item in queue:
				var pos: Array = item[0]
				var steps: Array = item[1]
				for line in 6:
					var seats: Array = o.riders(c,pos,line)
					if not seats: continue
					var bit: int = o.road_bit(c,pos,line,seats)
					var next: Array = o.step(pos,seats)
					if bit and not c.markets.school_routes&bit:
						var delta: int = steps.size()+1+o.distance(c,next)-o.target
						var score: int = delta*100+steps.size()
						if not found.has(bit) or score<found[bit].score:
							found[bit] = {"host":host,"coach":coach,"steps":steps+[line],"bit":bit,"score":score,"extra":delta}
						continue
					if not seen.has(next):
						queue.append([next,steps+[line]])
						seen[next] = true
	var result := []
	for i in 9:
		if found.has(1<<i):
			var offer: Dictionary = found[1<<i]
			offer.town = i/3
			offer.source = i%3
			result.append(offer)
	return result

func open(ui):
	var c = ui.s.council
	var m = c.markets
	if m.job>=0 or not m.available(c): return
	m.prepare(c)
	if not costs:
		for warehouse in 3:
			var row := []
			for day in 6: row.append(minimums(m,day,warehouse))
			costs.append(row)
	offers = find_roads(c)
	selected = -1
	ui.open("school_routes")

func key(ui,code: int):
	if ui.page!="school_routes": return
	var c = ui.s.council
	var m = c.markets
	if code in [KEY_ESCAPE,KEY_S]:
		ui.open("market_days")
	elif code-KEY_1 in range(offers.size()):
		var index := code-KEY_1
		selected = index if index!=selected else -1
		ui.open("school_routes")
	elif code==KEY_P and selected>=0 and m.job<0 and m.available(c):
		var o = c.outings
		var offer: Dictionary = offers[selected]
		o.begin(c,offer.host,offer.coach)
		if o.host<0: return
		o.plan.restore(c,offer.steps)
		ui.game.store_progress()
		ui.game.refresh()
		ui.open("spring_plan")

func page(ui):
	var c = ui.s.council
	var m = c.markets
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("School parcels    /    Warehouse comparison")
	ui.copy("Each column counts trains for the orders and a schoolbook. Green earns both gold and the book in one visit.")
	var choice: Dictionary = offers[selected] if selected>=0 else {}
	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation",15)
	ui.sheet.add_child(grid)
	for title in ["Warehouse","Picnic","Kitchen","Parade","Show","Dance","Bazaar","Total","Gold"]:
		ui.label(grid,title,16,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for warehouse in 3:
		var base := totals(m,warehouse)
		var row := totals(m,warehouse,choice.get("bit",0))
		var gold := 0
		var total := 0
		var name: String = c.NAMES[warehouse]+(" ✓" if warehouse==m.supplier else "")
		ui.label(grid,name,16,m.PAINT[warehouse],true)
		for day in 6:
			total += row[day]
			var won: bool = row[day]==m.targets[warehouse][day]
			if won: gold += 1
			var text := str(row[day]) if base[day]==row[day] else "%d → %d"%[base[day],row[day]]
			var cell = ui.label(grid,text,16,ui.GREEN if won else ui.INK,true)
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.label(grid,str(total),17,ui.INK,true)
		ui.label(grid,"%d/6"%gold,17,ui.GREEN,true)
	if m.supplier>=0: ui.copy("✓    "+c.NAMES[m.supplier]+" is your permanent warehouse. Other rows are for comparison.")
	else: ui.copy("You haven’t chosen a warehouse yet. Return to Market days to settle in a town.")
	for school in 3:
		if school in m.requests:
			ui.label(ui.sheet,c.NAMES[school]+" school    /    Keep "+m.options(school),16,m.PAINT[school],true)
	if offers:
		ui.copy("Preview a transfer or select it again to undo. Totals exclude spring trains.")
		for i in offers.size():
			var offer: Dictionary = offers[i]
			var text := "%d    %s → %s    /    Trade %s for %s"%[i+1,c.NAMES[offer.source],c.NAMES[offer.town],m.GOODS[offer.source].to_lower(),m.GOODS[offer.town].to_lower()]
			ui.button(ui.sheet,text,key.bind(ui,KEY_1+i),ui.RED if i==selected else ui.GREEN)
		if choice:
			var pace := "Gold possible" if not choice.extra else "+%d beyond gold"%choice.extra
			var service := "Pioneer" if choice.coach==c.outings.PIONEER else "Stage"
			ui.button(ui.sheet,"P    Start %s    /    %s on train %d    •    %s"%[c.outings.EVENTS[choice.host],service,choice.steps.size(),pace],key.bind(ui,KEY_P),ui.RED)
	elif m.school_routes: ui.copy("You have all school exchanges available on your railway.")
	else: ui.copy("No exchange serves a sponsoring school. The wagon must bring the requested goods.")
	ui.button(ui.sheet,"Esc    Back to markets",key.bind(ui,KEY_ESCAPE),ui.INK)
