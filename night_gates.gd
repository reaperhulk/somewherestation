extends RefCounted

# Each row of three lamps records the first crew to answer that watch.
const TOOLS := ["Double gate","Split channel","Lift pump"]
const RULES := [
	"Send two barrels from the headgate to one neighbour.",
	"Send one barrel from the headgate to each neighbour at once.",
	"Lift one barrel from a neighbour back to the headgate."
]
const JOBS := [
	["The kiln pond","Two seed beds","Water for the fly tower"],
	["The fire main","The mill race","The uphill laundry"],
	["The bridge tank","Twin orchards","The ferry steps"]
]
const REPLIES := [
	["By sunrise, last night’s bricks are cool enough to stack.","Two rows of beans have broken through the dust.","The wet canvas is safe to hang above the footlights."],
	["Marta turned the valve. The water cleared the roof.","Both millstones are turning for the first time in years.","The girls put the empty buckets away. No more climbing the bank."],
	["The masons hauled the last two barrels up the arch.","Peach blossoms on one bank, apricots on the other.","A brass drinking fountain greets the ferry passengers."]
]
var leads := []
var best := [0,0,0]
var goals := [[],[],[]]
var pars := [0,0,0]
var mode := -1

func setup(c):
	leads = []
	for row in 3: leads.append(c.midnight.visits[3*row])
	goals = [[],[],[]]
	pars = [0,0,0]
	mode = -1

func title(row: int) -> String:
	return JOBS[row][leads[row]]

func fee(town: int) -> int:
	var amount := 0
	for row in 3:
		if best[row] and leads[row]==town:
			amount += 3 if best[row]==pars[row] else 2
	return amount

func flow(w,to: int) -> String:
	if to<0: return "Gate closed"
	match mode:
		0: return "Two to "+w.NAMES[to]
		1: return "Both neighbours"
		2: return "Lift from "+w.NAMES[to]
	return "Feed "+w.NAMES[to]

func apply_gate(w,after: Array,to: int) -> bool:
	if to not in w.outlets: return false
	if mode==2:
		if not after[to] or after[w.hub]==w.limits[w.hub]: return false
		after[to] -= 1
		after[w.hub] += 1
		return true
	if after[w.hub]<2: return false
	var other: int = 3-w.hub-to if mode==1 else to
	if after[to]>=w.limits[to]: return false
	after[to] += 1
	if after[other]>=w.limits[other]: return false
	after[other] += 1
	after[w.hub] -= 2
	return true

# A shortest route must use the new equipment. Reuse the original
# rail-only distances, including the summer meter, for this comparison.
func prepare(w,row: int):
	if goals[row]: return
	var previous := mode
	mode = leads[row]
	var paths: Dictionary = w.search(w.START)
	mode = previous
	# If the same town led multiple watches, one search covers all
	# of them. Pick in watch order even when resuming a later job.
	for i in 3:
		if leads[i]==leads[row]: select_goal(w,paths,i)

func select_goal(w,paths: Dictionary,row: int):
	var score := -10000
	for at in paths:
		var depth: int = paths[at][0]
		if depth<3 or at.slice(0,3).min()==0 or at in goals.slice(0,row): continue
		if w.rail_only.has(at) and w.rail_only[at][0]<=depth: continue
		var rank: int = -100*absi(depth-5-row)+at[leads[row]]-20*int(at in w.targets)
		if rank<=score: continue
		score = rank
		goals[row] = at
		pars[row] = depth
	assert(goals[row])

func restore(w,data):
	if not data is Array or data.size()!=3: return
	for row in 3:
		if not data[row] is int or data[row]<=0 or data[row]>1000000 or w.count()<3*(row+1): continue
		prepare(w,row)
		if data[row]>=pars[row]: best[row] = data[row]

func page(ui):
	var c = ui.s.council
	var w = c.ditch
	ui.heading("Night gardens    /    %d of 3"%(3-best.count(0)))
	ui.copy("The first town you reached each watch sent a crew. Finish a row of daytime projects to try its night job. Each job unlocks a Last coach shuttle and adds $2 to freight here, or $3 for gold.")
	for row in 3:
		var town: int = leads[row]
		var ready: bool = w.count()>=3*(row+1)
		var route: Array = preload("res://garden_shuttle.gd").endpoints(town,row)
		var status := "Finish row %d"%(row+1)
		if ready:
			prepare(w,row)
			status = "Gold in %d trains"%pars[row]
			if best[row]: status = ("Gold" if pars[row]==best[row] else "Best %d"%best[row])+"    /    Replay"
		var b = ui.button(ui.sheet,"%d    "%(row+1)+title(row)+"    /    "+c.NAMES[town]+"    •    "+TOOLS[town]+"\n"+status,w.start.bind(ui,row+9),ui.GREEN if not best[row] else ui.INK)
		b.disabled = not ready
		ui.copy((REPLIES[row][town] if best[row] else RULES[town])+" Shuttle to "+w.NAMES[route[1]]+".")
	ui.button(ui.sheet,"Esc    Day projects",ui.open.bind("acequia"),ui.RED)
