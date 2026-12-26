extends RefCounted

# The first town of a watch supplies the shuttle. The watch itself
# determines the other end so repeated sponsors can offer three routes.
var route := []
var room := 0
var leg := []

static func endpoints(town: int,row: int) -> Array:
	return [town,3 if row==0 else (town+row)%3]

func configure(c,row: int):
	var town: int = c.ditch.night.leads[row]
	route = endpoints(town,row)
	room = 2 if c.built.count(town)>=3 else 1

func other(origin: int) -> int:
	return route[0]+route[1]-origin

func pick(mask: int) -> int:
	var seats := 0
	for i in room:
		if not mask: break
		seats |= mask&-mask
		mask &= mask-1
	return seats

# The shuttle boards first, in printed ticket order. All departures
# inspect the same snapshot, so no one can ride twice in one turn.
func boarding(paths: Array,at: Array) -> int:
	var mask := 0
	for i in 3:
		var path: Array = paths[i]
		var stop: int = at[i+1]
		if stop+1<path.size() and path[stop]==at[4] and path[stop+1]==other(at[4]):
			mask |= 1<<i
	return pick(mask)

func roster(w,seats: int) -> String:
	var guests := []
	for i in 3:
		if seats&(1<<i): guests.append(w.GUESTS[i])
	return "Empty" if not guests else ", ".join(guests)

func describe(w,at: Array) -> String:
	return "Shuttle    "+w.STOPS[at[4]]+" → "+w.STOPS[other(at[4])]+"    /    "+roster(w,boarding(w.ROUTES[w.job],at))

func choose(ui,n: int):
	var c = ui.s.council
	var w = c.coach
	var mode := 0 if n==0 else n+2
	if w.job>=0 or not w.available(c) or not w.allowed(c,mode): return
	w.separate_records()
	w.fleet = mode
	ui.game.store_progress()
	ui.open("last_coach")

func page(ui):
	var c = ui.s.council
	var w = c.coach
	ui.heading("Garden shuttles    /    Last coach")
	ui.copy("Choose one service before an evening. Its shuttle takes waiting riders in ticket order, then your train boards. Both leave together. The shuttle turns back every trip, even when empty.")
	ui.copy("Three works in the lending town earn a second seat. Compare the fewest trains for evenings 1–6. Each service keeps its own gold records.")
	var trial = w.get_script().new()
	for i in 4:
		var mode := 0 if not i else i+2
		var ready: bool = w.allowed(c,mode)
		var title := "0    Train alone"
		var note := ""
		if i:
			trial.shuttle.configure(c,i-1)
			var ends: Array = trial.shuttle.route
			title = "%d    "%i+w.STOPS[ends[0]]+" ⇄ "+w.STOPS[ends[1]]+"    /    "+("Two seats" if trial.shuttle.room==2 else "One seat")
			if not ready: note = "Finish "+c.ditch.night.title(i-1)+" in Night gardens"
		if ready:
			trial.fleet = mode
			var times := []
			for evening in 6:
				trial.begin(c,evening)
				times.append(trial.par)
			note = "    •    ".join(times)+"      /      %d trains"%times.reduce(func(a,b): return a+b)
			if mode==w.fleet: title += "    •    Selected"
		var b = ui.button(ui.sheet,title+"\n"+note,choose.bind(ui,i),ui.RED if mode==w.fleet else ui.GREEN)
		b.disabled = not ready
		b.custom_minimum_size.x = 720
	ui.button(ui.sheet,"Esc    Back to evenings",ui.open.bind("last_coach"),ui.INK)
