extends RefCounted

var host := 0
var splits := preload("res://market_forecast.gd").new()

# A queue position can have several shortest prefixes. Keep one per
# school already served, so a different introduction can complete a pair.
const BOTH := -1
func connections(c,town: int) -> Dictionary:
	var o = c.outings
	o.prepare(c,town,o.PIONEER)
	return search(c)

func search(c) -> Dictionary:
	var o = c.outings
	var best: int = o.distance(c,o.at)
	var queue := [[o.at,[],-1]]
	var seen := {[o.at,-1]:true}
	var offers := {}
	for item in queue:
		var pos: Array = item[0]
		var steps: Array = item[1]
		for line in [3,4,5,0,1,2]:
			var seats: Array = o.riders(c,pos,line)
			if not seats: continue
			var after: Array = o.step(pos,seats)
			if steps.size()+1+o.distance(c,after)!=best: continue
			var bit: int = o.road_bit(c,pos,line,seats)
			var school: int = item[2]
			if bit and not (c.markets.school_routes & bit):
				if not offers.has(bit): offers[bit] = steps+[line]
				var town := 0 if bit<8 else 1 if bit<64 else 2
				if school>=0 and school!=town and not offers.has(BOTH): offers[BOTH] = steps+[line]
				school = town
			var state := [after,school]
			if after!=o.END and not seen.has(state):
				seen[state] = true
				queue.append([after,steps+[line],school])
	return offers

func proposal(c) -> Array:
	var o = c.outings
	if o.host<0 or o.charter!=o.PIONEER or o.plan.steps or o.cards.wanted or c.winter.plan: return []
	var offers := search(c)
	if not offers: return []
	return [2,offers[BOTH]] if offers.has(BOTH) else [1,offers.values().front()]

func book(ui):
	if ui.page!="excursions": return
	var c = ui.s.council
	var offer := proposal(c)
	if not offer: return
	c.outings.plan.restore(c,offer[1])
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("spring_plan")

func sequence(path: Array) -> String:
	var trains := []
	for line in path: trains.append(str(line+1))
	return " → ".join(trains)

func open(ui,town := 0):
	if ui.s.council.plans.pioneer<0: return
	host = town
	ui.open("school_forecast")

func key(ui,code: int):
	if ui.page!="school_forecast": return
	if code==KEY_ESCAPE: ui.open("coach_forecast")
	elif code in [KEY_P,KEY_B,KEY_D]: open(ui,[KEY_P,KEY_B,KEY_D].find(code))
	elif code in range(KEY_1,KEY_7+1): splits.apply(ui,code-KEY_1)

func page(ui):
	var p = ui.chapter.board.planner
	var c = p.forecast(ui.s.council)
	c.outings.sponsor = p.preview_host
	var a: int = (c.home+1)%3
	var b: int = (c.home+2)%3
	splits.compare(c.home,p.draft,ui.s.council.built.size())
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Pioneer    /    School deliveries")
	ui.copy("Choose a split to move the fewest sites. Open works stay put. Each trade fits a gold run.").custom_minimum_size.x = 855
	var strip := HBoxContainer.new()
	ui.sheet.add_child(strip)
	for i in 3:
		var button = ui.button(strip,["P","B","D"][i]+"    "+c.outings.EVENTS[i],open.bind(ui,i),ui.RED if host==i else ui.INK)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new()
	grid.columns = 5
	ui.sheet.add_child(grid)
	for caption in [c.NAMES[a]+"  /  "+c.NAMES[b],"Gold",c.NAMES[a]+" school",c.NAMES[b]+" school","Together"]:
		ui.label(grid,caption,17,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var detail = ui.label(ui.sheet,"",16,ui.GREEN,true)
	for n in 7:
		var option: Dictionary = splits.choices[n]
		var title := "%d    ·    %d   /   %d"%[n+1,n,6-n]
		if option and not option.changed: title += "    ✓"
		var choose = ui.button(grid,title,key.bind(ui,KEY_1+n),ui.RED if option and not option.changed else ui.INK)
		choose.custom_minimum_size.x = 270
		choose.disabled = not option
		if not option:
			for msg in ["–","Built sites fixed","–","–"]: ui.label(grid,msg,16,ui.INK)
			continue
		c.built = option.sites
		var offers := connections(c,host)
		ui.label(grid,str(c.outings.target),18,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for town in [a,b]:
			var box := HBoxContainer.new()
			grid.add_child(box)
			box.custom_minimum_size.x = 212
			for source in 3:
				var path: Array = offers.get(1<<(town*3+source),[])
				if not path: continue
				var route: String = c.NAMES[town]+" school    /    "+c.markets.GOODS[source]+" from "+c.NAMES[source]+"    •    Trains  "+sequence(path)
				var btn = ui.button(box,c.markets.GOODS[source]+"  ·  "+str(path.size()),detail.set_text.bind(route),ui.GREEN)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn.mouse_entered.connect(detail.set_text.bind(route))
				btn.focus_entered.connect(detail.set_text.bind(route))
				if not option.changed and not detail.text: detail.text = route
			if not box.get_child_count():
				ui.label(box,"No school" if not town in c.built else "No gold trade",16,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if offers.has(BOTH):
			var pair := "Both schools    •    Trains  "+sequence(offers[BOTH])
			var both = ui.button(grid,"Both  ·  %d"%offers[BOTH].size(),detail.set_text.bind(pair),ui.GREEN)
			both.mouse_entered.connect(detail.set_text.bind(pair))
			both.focus_entered.connect(detail.set_text.bind(pair))
			if not option.changed: detail.text = pair
		else: ui.label(grid,"–",16,ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not detail.text: detail.text = "A supplier needs two works on the founding line. Try another outing or building split."
	ui.copy("Numbers show the earliest trade. Select goods or Both for the train sequence.")
	ui.button(ui.sheet,"Esc    Back to spring coaches",key.bind(ui,KEY_ESCAPE),ui.INK)
