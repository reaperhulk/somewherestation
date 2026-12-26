extends RefCounted

const TITLES := ["The switchman’s well","Shade for the pickers","A tank above the ferry"]
const CALLS := [
	"Marta’s crew still hauls drinking water up the grade. Fill the new well.",
	"Inés has shade for the picking crews. Bring them cool water.",
	"Mr. Bell needs fresh water for the ferry hands when the river runs red."
]
const REPLIES := [
	"Marta left a tin cup on a chain. Someone scratched the first engine’s number into it.",
	"Inés poured the first jug over her head. The whole orchard followed.",
	"The ferry hands gave the players a free crossing. They sang all the way back."
]
var best := [0,0,0]
var gold := [false,false,false]
var loads := {}

# Keep the ordinary depot/local pair in the low four bits for the
# water wagon and the timetable. The high bits name the road stop.
func fit(c):
	loads.clear()
	var plans = c.plans
	for a in 3:
		for b in 3:
			if not plans.linked(a,b): continue
			var large: bool = plans.stage_hub==a or plans.double_stage&(1<<(3-a-b))
			if plans.express_from>=0:
				if a!=plans.express_from or b!=plans.express_to: continue
				large = c.built.count(a)>=2
			loads[64+16*b+12+a] = 2 if large else 1

func step(w,at: Array,move: int) -> Array:
	if not loads.has(move): return []
	var a := move%4
	var b := move/16-4
	var n: int = loads[move]
	if at[3]<1+n or at[a]>=w.limits[a] or at[b]+n>w.limits[b]: return []
	var after := at.duplicate()
	after[3] -= 1+n
	after[a] += 1
	after[b] += n
	return after

func assign(w,site: int,paths: Dictionary,plain: Dictionary):
	w.job = 6+site
	w.tanks = w.START.duplicate()
	w.runs = 0
	w.source = -1
	w.hint = -1
	w.pending = -1
	var chosen := []
	for town in site+1:
		var request := pick(town,paths,plain,chosen)
		chosen.append(request)
	w.goal = chosen.back().duplicate()
	w.target = paths[w.goal][0]

func pick(site: int,paths: Dictionary,plain: Dictionary,chosen: Array) -> Array:
	var score := [999]
	var result := []
	for at in paths:
		if at[site]<3 or not at[(site+1)%3] or not at[(site+2)%3] or at in chosen: continue
		var length: int = paths[at][0]
		# Favour targets where stage service saves a train or makes
		# a previously unreachable level possible.
		var candidate := [int(plain.has(at) and plain[at][0]<=length),absi(length-6-site),-at[site],at[3],at[(site+1)%3]]
		if candidate<score:
			score = candidate
			result = at
	assert(result)
	return result

func bonus(site: int) -> int:
	if site not in range(3) or not best[site]: return 0
	return 3 if gold[site] else 2

func complete(w,site: int):
	if not best[site] or w.runs<best[site]: best[site] = w.runs
	gold[site] = best[site]==w.target
	loads.clear()

func page(ui):
	var c = ui.s.council
	var w = c.water
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Road cisterns    /    %d of 3"%(3-best.count(0)))
	ui.copy("The summer wells are low. Each depot train leaves one barrel at its station and sends the rest by stage. The meter and pump can still run alone.").custom_minimum_size.x = 710
	var routes := []
	fit(c)
	for move in loads:
		routes.append(c.NAMES[move%4]+" → "+c.NAMES[move/16-4]+"  ×"+str(loads[move]))
	loads.clear()
	for i in range(0,routes.size(),2):
		ui.label(ui.sheet,"     •     ".join(routes.slice(i,i+2)),16,ui.GREEN,true)
	ui.copy("Each town earns $2 extra on freight, or $3 for gold. A cistern also saves $40 if you build the acequia there.")
	for i in 3:
		ui.copy(REPLIES[i] if best[i] else CALLS[i])
		var title: String = "%d    "%(i+1)+c.NAMES[i]+"    /    "+TITLES[i]
		if best[i]: title += "    •    Best %d"%best[i]+("    •    Gold" if gold[i] else "")
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,title,w.start.bind(ui,i+6),ui.INK if best[i] else ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if best[i]: ui.button(row,("V    " if best.find_custom(func(n):return n>0)==i else "")+"Visit",ui.game.visit_cistern.bind(i),ui.RED)
	ui.button(ui.sheet,"Esc    Back to summer water",ui.open.bind("water_trains"),ui.INK)

func caption(w,move: int) -> String:
	return w.NAMES[move%4]+"  +1    →    "+w.NAMES[move/16-4]+"  +"+str(loads[move])

func choices(ui,w,gauges):
	var grid := GridContainer.new()
	grid.columns = 2
	ui.sheet.add_child(grid)
	for move in loads:
		var i := grid.get_child_count()
		var b: Button = ui.button(grid,"%d    "%(i+1)+caption(w,move),w.drive.bind(ui,move),ui.RED if move==w.hint else ui.GREEN)
		b.custom_minimum_size.x = 348
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not w.step(w.tanks,move)
		if move==w.hint: b.name = "TransferFocus"
		if not b.disabled: gauges.link(b,move)
