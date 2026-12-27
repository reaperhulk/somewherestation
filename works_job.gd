extends RefCounted

# One job for each new pair of works in a town. Solving and paying
# happen together, so a reset or an interruption costs nothing.
const TITLES := ["Sort the work train","Water the nursery","Set the playbill"]
const PEOPLE := ["Marta","Inés","Mr. Bell"]
const TRACKS := [["AB","BA","CC"],["BC","CA","AB"],["BCB","CA","A"]]
const SCHEDULE := ["Fiddle","Banjo","Choir","Horns","Piano"]
const ORDER := [[3,1,4,2,0],[1,0,3,4,2],[2,4,0,3,1]]
const PAINT := ["a64830","266a59","425882"]
const CROPS := ["Melons","Corn","Chiles"]
var town := -1
var stage := 0
var selected := -1
var state := []
var history := []
var cells := []
var note: Label
var accept: Button
var undo: Button

var supplier := -1
var trades := 0

func start(i: int,n: int,source := -1,units := 0):
	supplier = source
	trades = units
	town = i
	stage = n
	selected = -1
	history.clear()
	if i==0: state = TRACKS[n].duplicate()
	elif i==1:
		state = [1,1,1,1,1,1,1,1,1]
		for gate in [[0,4,7],[0,1,3,5,8],[0,2,3,4,5,7,8]][n]: pour(state,gate)
	else: state = [0,1,2,3,4]

func solved() -> bool:
	match town:
		0: return state==["AA","BB","CC"]
		1: return not state.has(0)
		2: return state==ORDER[stage]
	return false

static func pour(plots: Array, gate: int):
	for i in 9:
		if absi(i/3-gate/3)+absi(i%3-gate%3)<=1: plots[i] ^= 1

static func shunt(tracks: Array,a: int,b: int):
	tracks[b] += tracks[a][-1]
	tracks[a] = tracks[a].left(-1)

func play(i: int):
	if solved(): return
	if town!=1:
		if selected==i:
			selected = -1
			return
		if selected<0:
			if town!=0 or state[i]: selected = i
			return
		if town==0 and state[i].length()==3: return
	history.append(state.duplicate())
	match town:
		0: shunt(state,selected,i)
		1: pour(state,i)
		2:
			var swap = state[i]
			state[i] = state[selected]
			state[selected] = swap
	selected = -1

# Search only on request. At most 3 tracks of 3 cars, or 512 gate masks.
func hint() -> Array:
	if solved(): return []
	if town==2:
		for i in 5:
			if state[i]!=ORDER[stage][i]: return [i,state.find(ORDER[stage][i])]
	if town==1:
		for mask in range(1,512):
			var plots := state.duplicate()
			var first := -1
			for i in 9:
				if mask&(1<<i):
					if first<0: first = i
					pour(plots,i)
			if not plots.has(0): return [first]
		return []
	var queue := [[state,[]]]
	var seen := {"/".join(state):true}
	var index := 0
	while index<queue.size():
		var entry: Array = queue[index]
		index += 1
		for a in 3:
			for b in 3:
				if a==b or not entry[0][a] or entry[0][b].length()==3: continue
				var tracks: Array = entry[0].duplicate()
				shunt(tracks,a,b)
				var key := "/".join(tracks)
				if seen.has(key): continue
				seen[key] = true
				var first: Array = entry[1] if entry[1] else [a,b]
				if key=="AA/BB/CC": return first
				queue.append([tracks,first])
	return []

func page(ui):
	var c = ui.s.council
	ui.heading(PEOPLE[town]+"    /    "+TITLES[town])
	ui.label(ui.sheet,c.name_for(town)+"    •    "+c.quantities(c.Bids.bill(c,town,supplier,trades)),18,ui.RED,true)
	if town==0:
		ui.copy("Put both A cars on track A, both B cars on B and both C cars on C. Choose a track to pull its rightmost car, then a track to push it onto. Three cars fit on each track.")
	elif town==1:
		ui.copy("Leave every bed watered. Turning a gate reverses its own bed and the beds touching its four edges. Diagonal beds stay as they are.")
	else:
		var order: Array = ORDER[stage]
		ui.copy("Swap two acts at a time. %s closes. %s plays immediately before %s. %s opens, and %s must play before %s."%[SCHEDULE[order[4]],SCHEDULE[order[2]],SCHEDULE[order[3]],SCHEDULE[order[0]],SCHEDULE[order[1]],SCHEDULE[order[2]]])
	var grid := GridContainer.new()
	grid.columns = [1,3,5][town]
	ui.sheet.add_child(grid)
	cells.clear()
	for i in state.size():
		var b: Button = ui.button(grid,"",tap.bind(i),ui.GREEN)
		b.custom_minimum_size = Vector2([560,192,119][town],76)
		cells.append(b)
	note = ui.label(ui.sheet,"",17,ui.INK,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	undo = ui.button(row,"Undo",back)
	ui.button(row,"Hint",show_hint)
	ui.button(row,"Later",ui.open.bind("council"),ui.INK)
	accept = ui.button(row,"Build "+c.name_for(town),ui.chapter.board.complete.bind(ui,supplier,trades,town),ui.RED)
	accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh()

func tap(i: int):
	play(i)
	refresh()

func back():
	if selected>=0: selected = -1
	elif history: state = history.pop_back()
	refresh()

func show_hint():
	selected = -1
	refresh()
	var steps := hint()
	if not steps: return
	if town==0: note.text = "Move a car from track %s to track %s."%["ABC"[steps[0]],"ABC"[steps[1]]]
	elif town==1: note.text = "Turn gate %d next."%(steps[0]+1)
	else: note.text = "Exchange acts %d and %d."%[steps[0]+1,steps[1]+1]

func refresh():
	for i in state.size():
		var b: Button = cells[i]
		var paint: String = PAINT[i%3]
		match town:
			0:
				var cars := []
				for j in 3: cars.append("[   "+state[i][j]+"   ]" if j<state[i].length() else "    ·    ")
				b.text = "Track "+"ABC"[i]+"       "+" ─ ".join(cars)+"       →"
			1:
				b.text = "%d    %s\n%s"%[i+1,CROPS[i/3],"Watered" if state[i] else "Dry"]
				paint = "286a70" if state[i] else "945332"
			2: b.text = "%d\n%s"%[i+1,SCHEDULE[state[i]]]
		var style: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
		style.bg_color = Color("a36210" if selected==i else paint)
		b.add_theme_stylebox_override("normal",style)
	var ready := solved()
	accept.disabled = not ready
	if ready: accept.grab_focus()
	undo.disabled = not history and selected<0
	note.text = "Ready to build. The supplies are still yours until you confirm." if ready else ("Choose a destination." if selected>=0 else "Moves    /    "+str(history.size()))
