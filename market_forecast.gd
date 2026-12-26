extends RefCounted

# Indexed by home, then works at the next town. Tests recompute all
# totals with the live routing rules so opening this sheet runs no BFS.
const TOTALS := [
	[[52,46,54],[56,52,57],[50,50,50],[50,50,50],[50,50,50],[57,59,53],[53,54,47]],
	[[55,53,47],[56,55,51],[50,50,50],[50,50,50],[50,50,50],[52,58,58],[47,53,54]],
	[[47,55,53],[53,59,57],[50,50,50],[50,50,50],[50,50,50],[55,48,54],[53,46,52]]
]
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
	if ui.page!="market_forecast": return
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
	ui.copy("Each warehouse column shows the fewest trains for all six markets.")
	var left: int = (home+1)%3
	var right: int = (home+2)%3
	ui.label(ui.sheet,"Works in "+c.NAMES[left]+" and "+c.NAMES[right]+"    /    Warehouse by town",17,ui.GREEN,true)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation",12)
	ui.sheet.add_child(grid)
	for title in ["Works","Red Bluff","Cottonwood","Silver Bend","Spring service","Sites to change"]:
		ui.label(grid,title,16,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for n in 7:
		var row: Array = TOTALS[home][n]
		var choice: Dictionary = choices[n]
		var current: bool = choice and not choice.changed
		var b = ui.button(grid,"%d   ·   %d + %d"%[n+1,n,6-n],apply.bind(ui,n),ui.RED if current else ui.GREEN)
		b.disabled = not choice
		for town in 3:
			var best: bool = row[town]==row.min()
			var cell = ui.label(grid,("★ " if best else "")+str(row[town]),17,ui.GREEN if best else ui.INK,best)
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var spring: String = "Stagecoach" if n==3 else c.NAMES[left if n>3 else right]+" coach"
		ui.label(grid,spring,16,ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var changes := "Locked" if not choice else "Current draft" if current else ", ".join(choice.changed)
		ui.label(grid,changes,16,ui.RED if current else ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.copy("★ Fastest warehouse in each row. Two works load two crates, five load three. At six, the town also supplies one missing crate at each through stop.")
	ui.copy("1–7 revise unbuilt sites. Settle your warehouse after Last Coach.")
	ui.button(ui.sheet,"Esc    Keep current draft",apply.bind(ui,-1),ui.INK)
