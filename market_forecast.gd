extends RefCounted

# Indexed by home, then works at the next town. Tests recompute all
# totals with the live routing rules so opening this sheet runs no BFS.
const TOTALS := [
	[[52,46,54],[56,52,57],[50,50,50],[50,50,50],[50,50,50],[57,59,53],[53,54,47]],
	[[55,53,47],[56,55,51],[50,50,50],[50,50,50],[50,50,50],[52,58,58],[47,53,54]],
	[[47,55,53],[53,59,57],[50,50,50],[50,50,50],[50,50,50],[55,48,54],[53,46,52]]
]
# Same indexing as TOTALS, with the final supplier at home + 1 or + 2.
const MORNING := [
	[[[46,43,49],[51,50,51],[45,47,45],[45,47,45],[42,45,43],[51,54,47],[48,54,42]],
	 [[47,42,52],[50,46,53],[42,42,45],[45,45,48],[45,45,48],[52,53,53],[47,48,43]]],
	[[[49,47,45],[51,50,51],[45,45,48],[45,45,48],[42,42,45],[46,52,53],[42,48,53]],
	 [[51,48,42],[52,49,45],[43,40,40],[46,44,44],[46,44,44],[50,53,52],[42,47,48]]],
	[[[43,50,47],[52,53,53],[46,44,44],[46,44,44],[43,40,40],[50,42,48],[50,41,47]],
	 [[42,54,48],[47,54,51],[42,45,43],[45,47,45],[45,47,45],[49,46,49],[47,43,46]]]
]
var side := 0

func open(ui):
	var c = ui.s.council
	side = (c.Contract.supplier(c)-c.home+3)%3 if c.contract else 0
	ui.open("market_forecast")

func preview(ui,index: int):
	if ui.page!="market_forecast" or index not in range(3): return
	side = index
	ui.open("market_forecast")

func totals(home: int,n: int) -> Array:
	return TOTALS[home][n] if not side else MORNING[home][side-1][n]

const SITES := preload("res://service_plans.gd").SITES
var choices := []

func compare(home: int,draft: Array,locked: int):
	choices.clear()
	var left := (home+1)%3
	for n in 7:
		var sites := draft.duplicate()
		var edits := []
		# Preserve earlier decisions whenever possible.
		for i in range(5,-1,-1):
			var slot: int = SITES[i]
			var count := sites.count(left)
			if count==n or slot<locked: break
			if (sites[slot]==left)!=(count>n): continue
			sites[slot] = 3-home-sites[slot]
			edits.push_front(str(i+1))
		choices.append({"sites":sites,"changed":edits} if sites.count(left)==n else {})

func apply(ui,index: int):
	if ui.page not in ["market_forecast","school_forecast"]: return
	var p = ui.chapter.board.planner
	if index>=0:
		if not choices[index]: return
		if choices[index].changed:
			p.remember()
			p.draft = choices[index].sites.duplicate()
			p.service_edits = choices[index].changed.duplicate()
	ui.open("works_plan")

func page(ui):
	var c = ui.s.council
	var p = ui.chapter.board.planner
	var home: int = p.base
	compare(home,p.draft,c.built.size())
	ui.sheet.add_theme_constant_override("separation",4)
	ui.heading("Market freight    /    "+c.NAMES[home])
	ui.copy("Compare final suppliers. Columns show the fewest trains for six markets. Preview only.")
	var tabs := HBoxContainer.new()
	ui.sheet.add_child(tabs)
	for i in 3:
		var town: int = (home+i)%3
		var name: String = c.NAMES[town] if i else "No contract"
		if c.contract and town==c.Contract.supplier(c): name += " ✓"
		var b = ui.button(tabs,["N","L","R"][i]+"    "+name,preview.bind(ui,i),ui.RED if side==i else ui.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left: int = (home+1)%3
	var right: int = (home+2)%3
	ui.label(ui.sheet,"Works in "+c.NAMES[left]+" and "+c.NAMES[right]+"    /    Warehouse by town",17,ui.GREEN,true)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation",12)
	ui.sheet.add_child(grid)
	for title in ["Works","Start","Red Bluff","Cottonwood","Silver Bend","Spring service","Sites to change"]:
		ui.label(grid,title,16,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for n in 7:
		var row := totals(home,n)
		var choice: Dictionary = choices[n]
		var current: bool = choice and not choice.changed
		var b = ui.button(grid,"%d   ·   %d + %d"%[n+1,n,6-n],apply.bind(ui,n),ui.RED if current else ui.GREEN)
		b.disabled = not choice
		var units: int = c.Contract.load_for_count(n if side==1 else 6-n) if side else 0
		ui.label(grid,str(units),17,ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for town in 3:
			var best: bool = row[town]==row.min()
			var cell = ui.label(grid,("★ " if best else "")+str(row[town]),17,ui.GREEN if best else ui.INK,best)
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var spring: String = "Stagecoach" if n==3 else c.NAMES[left if n>3 else right]+" coach"
		ui.label(grid,spring,16,ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var changes := "Locked" if not choice else "Current draft" if current else ", ".join(choice.changed)
		ui.label(grid,changes,16,ui.RED if current else ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.copy("★ Fastest warehouse. Start shows crates from the final supplier each morning. Locals load more at two and five works. Six covers one missing crate per order.")
	ui.copy("1–7 revise unbuilt sites. Sign contracts in Council. Choose a warehouse after Last Coach.")
	ui.button(ui.sheet,"Esc    Keep current draft",apply.bind(ui,-1),ui.INK)
