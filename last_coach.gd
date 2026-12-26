extends RefCounted

const GUESTS := preload("res://garden_visitors.gd").PEOPLE
const STOPS := preload("res://water_trains.gd").NAMES
const TITLES := ["School supper","The foundry bell","Matinee","Peach auction","A new bridge","Lantern night"]
const LETTERS := [
	"Nell brings the empty dishes back. Someone has tucked a spelling book inside.",
	"Tomás hears the new bell from the orchard. He sets his watch by it.",
	"Ada makes the last curtain call in her travelling coat.",
	"Three boxes of peaches pay for a winter of school lunches.",
	"Nell walks across before they take the scaffolding down.",
	"Ada leaves a lantern burning in every window along the bank."
]
# Each column is a passenger. The last stop is always their own town.
const ROUTES := [
	[[3,1,0],[3,1],[3,1,2]],
	[[3,0,2,0],[3,0,2,1],[3,0,2]],
	[[3,2,1,0],[3,1,2,1],[3,2,1,2]],
	[[3,1,2,3,0],[3,0,1,2,1],[3,1,2,3,2]],
	[[3,0,1,2,0],[3,0,2,0,1],[3,2,0,1,2]],
	[[3,2,0,3,1,0],[3,2,0,3,2,1],[3,2,1,0,3,2]]
]
const START := [3,0,0,0]
var best := [0,0,0,0,0,0]
var gold := [false,false,false,false,false,false]
var job := -1
var state := START.duplicate()
var history := []
var pending := -1
var aboard := []
var hint := -1
var par := 0

func available(c) -> bool:
	return c.ditch.count()==9 and c.ditch.job<0 and c.midnight.available(c)

func line(c,a: int,b: int) -> int:
	return c.MASK.find(((1<<a)|(1<<b))&7)

func seats(c,a: int,b: int) -> int:
	var express: bool = a!=3 and b!=3 and a in c.winter.supplied.slice(0,2) and b in c.winter.supplied.slice(0,2)
	return mini(3,1+int(c.built.count(b)>=3)+int(c.built.count(a)>=4)+int(express))

# Low two bits select the stop. Higher bits select a boarding group
# when the line is oversubscribed. With three people, rotating the queue
# covers every one- or two-seat combination exactly once.
func choices(c,at: Array) -> Dictionary:
	var groups := {}
	for to in 4:
		if to==at[0]: continue
		var queue := []
		for i in 3:
			var path: Array = ROUTES[job][i]
			var index: int = at[i+1]
			if path[index]==at[0] and index+1<path.size() and path[index+1]==to:
				queue.append(i+1)
		var room := seats(c,at[0],to)
		for offset in (queue.size() if queue.size()>room else 1):
			var result := at.duplicate()
			result[0] = to
			for j in mini(room,queue.size()):
				result[queue[(j+offset)%queue.size()]] += 1
			groups[to+4*offset] = result
	return groups

func home(at: Array) -> bool:
	for i in 3:
		if at[i+1]+1<ROUTES[job][i].size(): return false
	return true

# Breadth first search includes empty positioning legs. Queue entries carry
# only distance and the first departure, so no paths need to be copied.
func solve(c,start: Array) -> Array:
	var queue := [start]
	var seen := {}
	seen[start] = [0,-1]
	var head := 0
	while head<queue.size():
		var at: Array = queue[head]
		head += 1
		var info: Array = seen[at]
		if home(at): return info
		var groups := choices(c,at)
		for to in groups:
			var after: Array = groups[to]
			if seen.has(after): continue
			seen[after] = [info[0]+1,to if head==1 else info[1]]
			queue.append(after)
	return []

func begin(c,index: int):
	job = index
	state = START.duplicate()
	history = []
	hint = -1
	pending = -1
	if job>=0: par = solve(c,state)[0]

func pack() -> Array:
	return [best,job,history]

func restore(c,data):
	if c.ditch.count()!=9 or not data is Array or data.size()!=3: return
	if not data[0] is Array or data[0].size()!=6 or not data[1] is int or data[1] not in range(-1,6) or not data[2] is Array: return
	for score in data[0]:
		if not score is int or score<0: return
	best = data[0].duplicate()
	for i in 6:
		gold[i] = false
		if best[i]:
			begin(c,i)
			if best[i]<par: best[i] = 0
			gold[i] = best[i]==par
	begin(c,data[1])
	if job<0: return
	for to in data[2]:
		var groups := choices(c,state)
		if not to is int or not groups.has(to):
			begin(c,-1)
			return
		state = groups[to]
		if home(state):
			begin(c,-1)
			return
		history.append(to)

func riders(after: Array) -> String:
	var names := []
	for i in 3:
		if after[i+1]!=state[i+1]: names.append(GUESTS[i])
	return ", ".join(names) if names else "Empty coach"

func arrive(c,actual: int,notes: Array):
	if job<0 or pending<0: return
	var to := pending
	pending = -1
	if actual!=line(c,state[0],to%4): return
	var after: Array = choices(c,state)[to]
	c.report = riders(after)+"    •    "+STOPS[state[0]]+" to "+STOPS[to%4]
	# Capture the leg before the evening resets, including its last rider.
	for i in 3:
		var index: int = after[i+1]
		if index==state[i+1]: continue
		var path: Array = ROUTES[job][i]
		aboard.append([i,job,to%4,path[index+1] if index+1<path.size() else -1])
	state = after
	history.append(to)
	hint = -1
	if home(state):
		if not best[job] or history.size()<best[job]: best[job] = history.size()
		gold[job] = best[job]==par
		notes.append(LETTERS[job])
		c.report = TITLES[job]+"    /    %d trains    •    "%history.size()+("Gold" if history.size()==par else "All home")
		begin(c,-1)
	notes.append(c.report)

func start(ui,index: int):
	if not available(ui.s.council): return
	begin(ui.s.council,index)
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("last_coach")

func key(ui,code: int):
	var c = ui.s.council
	if not available(c): return
	var to := code-KEY_1
	if job<0:
		if to in range(6): start(ui,to)
	elif code==KEY_H:
		hint = solve(c,state)[1]
		ui.open("last_coach")
	elif to>=0 and not ui.s.done&3:
		var options := choices(c,state).keys()
		if to>=options.size(): return
		pending = options[to]
		ui.chapter.board.choose(ui,line(c,state[0],pending%4))
		if not ui.game.driver: pending = -1

func page(ui):
	var c = ui.s.council
	ui.heading("Last coach    /    "+("Six evenings" if job<0 else TITLES[job]))
	if not available(c):
		ui.copy("Finish the garden and any active service to take the visitors home.")
	elif job<0:
		ui.copy("Bring the three gardeners home by way of their errands. Each evening earns a permanent $1 on passenger fares. Replay to improve your record.")
		for i in 6:
			var record := "New"
			if best[i]:
				record = ("Gold" if gold[i] else "Best")+"    %d trains"%best[i]
			ui.button(ui.sheet,"%d    %s    /    %s"%[i+1,TITLES[i],record],start.bind(ui,i),ui.RED if i==best.find(0) else ui.GREEN)
	else:
		var origin: int = state[0]
		ui.label(ui.sheet,"Coach at "+STOPS[origin]+"    •    %d trains run    /    Gold in %d"%[history.size(),par],20,ui.GREEN,true)
		ui.copy("Each ticket starts where its owner waits. Choose who boards for the next stop or run empty to fetch someone.")
		for i in 3:
			var path: Array = ROUTES[job][i]
			var stops := []
			for town in path.slice(state[i+1]): stops.append(STOPS[town])
			var waiting: bool = path[state[i+1]]==origin and stops.size()>1
			ui.label(ui.sheet,GUESTS[i]+"    /    "+"   →   ".join(stops)+("    •    Home" if stops.size()==1 else ""),18,ui.RED if waiting else ui.INK,true)
		ui.copy("Three works add a seat on arrivals, four on departures. The winter express adds one each way. Three seats maximum.")
		var groups := choices(c,state)
		var options := groups.keys()
		var focus := hint
		if focus<0:
			for option in options:
				if groups[option].slice(1)!=state.slice(1):
					focus = option
					break
		for to in 4:
			if to==origin: continue
			var count := seats(c,origin,to)
			var line_row := HBoxContainer.new()
			ui.sheet.add_child(line_row)
			var title = ui.label(line_row,STOPS[to]+"   /   %d "%count+("seat" if count==1 else "seats"),16,ui.INK)
			title.custom_minimum_size.x = 210
			title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			for action in options:
				if action%4!=to: continue
				var n := options.find(action)
				var text := "%d    "%(n+1)+riders(groups[action])
				var b = ui.button(line_row,text,key.bind(ui,KEY_1+n),ui.RED if hint==action else ui.GREEN)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if focus==action: b.name = "CoachHint"
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,"Shortest next leg    [H]",key.bind(ui,KEY_H),ui.INK)
		ui.button(row,"Restart evening",start.bind(ui,job),ui.INK)
		ui.button(row,"Abandon evening",start.bind(ui,-1),ui.INK)
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	if ui.game.headgate and ui.game.headgate.cabinet.selected>=0:
		ui.button(links,"Keepsake cabinet    /    %d of 6"%(6-best.count(0)),ui.game.headgate.cabinet.visit.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(links,"Valley council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
