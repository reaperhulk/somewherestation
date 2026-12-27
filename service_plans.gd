extends RefCounted

# Nine possible spring arrangements for a given home. Enumerate the six
# flexible sites once. Keep the nearest draft, preferring later edits on ties.
const SITES := [0,1,3,4,6,7]
const PERKS := ["Two groups here","Two to either stop","Three on the local"]
var choices := {}

static func option(base: int,sites: Array) -> int:
	for side in [1,2]:
		var n := sites.count((base+side)%3)
		if n>=4: return 3*side+n-4
	var first: int = sites.front()
	for next in sites:
		if first!=next: return 3-first-next
	return -1

func compare(base: int,draft: Array,locked: int):
	choices.clear()
	for edits in 64:
		var sites := draft.duplicate()
		var changed := []
		for i in 6:
			if not edits&(32>>i): continue
			var slot: int = SITES[i]
			if slot<locked:
				sites.clear()
				break
			sites[slot] = 3-base-sites[slot]
			changed.append(str(i+1))
		if not sites: continue
		var index := option(base,sites)
		if not choices.has(index) or changed.size()<choices[index].changed.size():
			choices[index] = {"sites":sites,"changed":changed}

func apply(ui,index: int):
	if ui.page not in ["service_plans","special_plans","tour_plans"]: return
	var planner = ui.chapter.board.planner
	if index>=0:
		if not choices.has(index): return
		if choices[index].changed:
			planner.remember()
			planner.draft = choices[index].sites.duplicate()
			planner.service_edits = choices[index].changed.duplicate()
	ui.open("works_plan")

# Find the cheapest invitation across both schedules. The same crew can
# sign on either journey. Prefer a tour invitation when the cost ties.
static func invitation(v) -> Dictionary:
	var t = v.tour
	var r = t.reunions
	var slots: int = r.crew_slots(v)
	var offer := {"runs":[],"extra":19,"pin":0,"when":""}
	for charter in [false,true]:
		t.select_schedule(charter)
		var runs: int = t.remaining([0,0])
		offer.runs.append(runs)
		if not slots or offer.extra==0: continue
		var paths: Dictionary = r.routes(t,[0,0],{})
		for mask in paths:
			if not mask&slots: continue
			var extra: int = paths[mask].size()-runs
			if extra>=offer.extra: continue
			offer.extra = extra
			offer.when = "Charter" if charter else "Tour"
			for i in 9:
				if slots&mask&(1<<i):
					offer.pin = i+1
					break
	return offer

func page(ui):
	var planner = ui.chapter.board.planner
	var base: int = planner.base
	var c = ui.s.council
	compare(base,planner.draft,c.built.size())
	ui.sheet.add_theme_constant_override("separation",6)
	var tours: bool = ui.page=="tour_plans"
	if tours:
		ui.heading("Winter crews    /    "+c.NAMES[base])
		ui.copy("Press R on the tour to reunite guests with cargo. For towns with four or more works, pin the group shown and finish both trips.")
	else:
		ui.heading("Plan a spring service    /    "+c.NAMES[base])
		ui.copy("Choose a service to revise the fewest sites. Open works stay put. Review the new draft before saving.")
	for row in 3:
		var town: int = (base+row)%3
		var rule := "Three works each    /    Train and stage take one group per town"
		if row: rule = c.NAMES[town]+"    /    Through trains can carry three groups"
		if tours:
			rule = "Three works each    /    Reunite all three towns to rotate nine wagons"
			if row: rule = c.NAMES[town]+"    /    Home receives the rear three wagons    •    "+c.winter.EXCHANGE[town]
		ui.label(ui.sheet,rule,17,ui.GREEN,true)
		var strip := HBoxContainer.new()
		ui.sheet.add_child(strip)
		for col in 3:
			var index := row*3+col
			var title := "Stage to "+str(c.NAMES[col])
			var detail: String = c.NAMES[c.MASK.find(7^(1<<col))]
			if row:
				title = "%d works"%[4+col]
				detail = PERKS[col]
			var note := "Blocked by open works"
			var current := false
			if choices.has(index):
				var edits: Array = choices[index].changed
				current = edits.is_empty()
				note = "Current draft" if current else "Change "+("site " if edits.size()==1 else "sites ")+", ".join(edits)
			var text := "%d    %s\n%s\n%s"%[index+1,title,detail,note]
			if tours and choices.has(index):
				var offer := invitation(planner.forecast(c,choices[index].sites))
				var cost := "No extra trains" if not offer.extra else "+%d train%s"%[offer.extra,"" if offer.extra==1 else "s"]
				var invite: String = "%s pin %d    •    %s"%[offer.when,offer.pin,cost] if offer.pin else "One reunion per town" if not row else "No invitation"
				text = "%d    %s    /    %s\nTour %d    •    Charter %d\n%s"%[index+1,title,"Draft" if current else "Edit "+", ".join(choices[index].changed),offer.runs[0],offer.runs[1],invite]
			var b = ui.button(strip,text,apply.bind(ui,index),ui.RED if current else ui.GREEN)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.x = 332 if tours else 262
			b.disabled = not choices.has(index)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	ui.button(tools,"T    Spring coaches" if tours else "T    Compare tours and winter crews",ui.open.bind("service_plans" if tours else "tour_plans"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(tools,"Esc    Keep current draft",apply.bind(ui,-1),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Show the same nearest drafts as Plan by service. Each event is a
# separate first outing, before a sponsor provides a permanent coach.
func specials(ui):
	var planner = ui.chapter.board.planner
	var base: int = planner.base
	var c = ui.s.council
	var special = c.outings.Special
	compare(base,planner.draft,c.built.size())
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Spring specials    /    "+c.NAMES[base]+" railway")
	ui.copy("Choose a draft to try. Each changes the fewest sites for that service. Open works stay put.")
	ui.copy("Compare trains needed for gold. Each count assumes you run that outing first.")
	for row in 3:
		var town: int = (base+row)%3
		var city: int = town if row else special.FAIR
		ui.label(ui.sheet,special.TITLES[city]+"    /    "+special.RULES[city],17,ui.GREEN,true)
		var strip := HBoxContainer.new()
		ui.sheet.add_child(strip)
		for col in 3:
			var index := row*3+col
			var name: String = c.NAMES[town]+" ×"+str(4+col) if row else "Stage to "+c.NAMES[col]
			var detail := "Open works rule this out"
			var current := false
			if choices.has(index):
				var pick: Dictionary = choices[index]
				var v = planner.forecast(c,pick.sites)
				var counts := []
				for host in 3:
					v.outings.prepare(v,host,special.ID)
					counts.append(v.outings.target)
				current = pick.changed.is_empty()
				var edits := "Change site " if pick.changed.size()==1 else "Change sites "
				detail = "Picnic %d    Blossom %d    Dance %d\n"%counts+("Current draft" if current else edits+", ".join(pick.changed))
			var b = ui.button(strip,"%d    %s\n%s"%[index+1,name,detail],apply.bind(ui,index),ui.RED if current else ui.GREEN)
			b.custom_minimum_size.x = 282
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not choices.has(index)
	ui.copy("Three works each open the fair. Four in one town fund its special. Full coaches can earn winter shunts.")
	ui.button(ui.sheet,"Esc    Keep current draft",apply.bind(ui,-1),ui.INK)
