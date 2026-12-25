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
	if ui.page!="service_plans": return
	var planner = ui.chapter.board.planner
	if index>=0:
		if not choices.has(index): return
		if choices[index].changed:
			planner.remember()
			planner.draft = choices[index].sites.duplicate()
			planner.service_edits = choices[index].changed.duplicate()
	ui.open("works_plan")

func page(ui):
	var planner = ui.chapter.board.planner
	var base: int = planner.base
	var c = ui.s.council
	compare(base,planner.draft,c.built.size())
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Plan a spring service    /    "+c.NAMES[base])
	ui.copy("Choose a service to revise the fewest sites. Open works stay put. Review the new draft before saving.")
	for row in 3:
		var town: int = (base+row)%3
		var rule := "Three works each    /    Train and stage take one group per town"
		if row: rule = c.NAMES[town]+"    /    Through trains can carry three groups"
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
			var b = ui.button(strip,"%d    %s\n%s\n%s"%[index+1,title,detail,note],apply.bind(ui,index),ui.RED if current else ui.GREEN)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.x = 262
			b.disabled = not choices.has(index)
	ui.button(ui.sheet,"Esc    Keep current draft",apply.bind(ui,-1),ui.INK)
