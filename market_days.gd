extends RefCounted

const GOODS := ["Tin","Fruit","Cloth"]
const PAINT := ["893b2a","256150","374b6d"]
const PAIRS := [[0,1],[0,2],[1,2]]
const DAYS := ["School picnic","Travelling kitchen","Lantern parade","The county show","Harvest dance","Winter bazaar"]
const ORDERS := [
	["Lunch pails","Sun shades","Picnic baskets"],
	["Preserves","Camp stoves","Aprons"],
	["Candied pears","Tin lanterns","Bunting"],
	["Pie tins","Prize ribbons","Fruit hampers"],
	["Cider cups","Dance floor","Supper cloths"],
	["Gift tins","Toy trains","Pudding bags"]
]
const LETTERS := [
	"Every child went home with a tin pail. One came back with a frog in it.",
	"The cook chalked tomorrow’s menu on the side of the freight car.",
	"The lanterns came all the way down the hill to meet the night train.",
	"The blue ribbon went to a peach that had crossed the valley twice.",
	"Nobody heard the last whistle. The fiddler played it back in tune.",
	"All three towns brought gifts. We left one little train in the ticket window."
]
# Each pair of digits gives the loads from the two stops, in town order.
const BILLS := [[12,11,21],[21,31,12],[13,22,13],[31,13,31],[22,31,13],[31,22,22]]
var supplier := -1
var best := [0,0,0,0,0,0]
var job := -1
var state := [0]
var runs := 0
var pending := -1
var hint := -1
var sizes := []
var targets := []
var last := -1
var gift := false

func available(c) -> bool:
	return c.coach.available(c) and c.coach.job<0 and not 0 in c.coach.best

func prepare(c):
	if sizes: return
	for i in 3:
		var works: int = c.built.count(i)
		sizes.append(1+int(works>=2)+int(works>=5))
	for source in 3:
		var times := []
		for day in 6: times.append(search(day,source,[0])[0])
		targets.append(times)

# First element is the delivered mask. Remaining entries run from
# oldest to newest. Taking an order removes its oldest matching crates.
func step(day: int,source: int,at: Array,line: int) -> Array:
	if at[0]==7 or line not in range(6): return []
	var after := at.duplicate()
	if line<3:
		for k in sizes[line]:
			if after.size()==6: after.remove_at(1)
			after.append(line)
		if after==at: return []
	else:
		var i := line-3
		if at[0]&(1<<i): return []
		var bill: int = BILLS[day][i]
		for j in 2:
			for k in (bill/10 if j==0 else bill%10):
				var idx := after.find(PAIRS[i][j],1)
				if idx<0: return []
				after.remove_at(idx)
		after[0] |= 1<<i
		if after[0]!=7: after.append(source)
	return after

func search(day: int,source: int,start: Array) -> Array:
	var queue := [[start,0,-1]]
	var seen := {start:true}
	for item in queue:
		for line in [3,4,5,0,1,2]:
			var next := step(day,source,item[0],line)
			if not next or seen.has(next): continue
			var first: int = line if item[2]<0 else item[2]
			if next[0]==7: return [item[1]+1,first]
			seen[next] = true
			queue.append([next,item[1]+1,first])
	return [-1,-1]

func pack() -> Array:
	return [supplier,best,job,state,runs,last,gift]

func restore(c,data):
	if 0 in c.coach.best or not data is Array or data.size() not in [6,7]: return
	if not data[0] is int or data[0] not in range(3) or not data[1] is Array or data[1].size()!=6: return
	prepare(c)
	for i in 6:
		var n = data[1][i]
		if not n is int or n<0 or (n and n<targets[data[0]][i]): return
	supplier = data[0]
	best = data[1].duplicate()
	if data[5] is int and data[5] in range(6) and best[data[5]]: last = data[5]
	if not data[2] is int or data[2] not in range(6): return
	if not data[3] is Array or data[3].size() not in range(1,7) or not data[4] is int or data[4]<0: return
	for i in data[3].size():
		if not data[3][i] is int or data[3][i] not in range(7 if not i else 3): return
	if data[4]+search(data[2],supplier,data[3])[0]<targets[supplier][data[2]]: return
	job = data[2]
	state = data[3].duplicate()
	runs = data[4]
	gift = data.size()==7 and data[6] is bool and data[6] and state.size()>1 and state.back()==supplier and state[0]>0

func begin(index: int):
	job = index
	gift = false
	runs = 0
	state = [0]
	pending = -1
	hint = -1

func arrive(c,line: int,notes: Array):
	if pending<0: return
	var booked := pending
	pending = -1
	if booked!=line or job<0: return
	var after := step(job,supplier,state,line)
	if not after: return
	state = after
	gift = line>=3
	runs += 1
	hint = -1
	c.report = ("Loaded "+GOODS[line] if line<3 else ORDERS[job][line-3]+" delivered")+"    •    "+DAYS[job]
	if state[0]==7:
		if not best[job] or runs<best[job]: best[job] = runs
		last = job
		c.report = DAYS[job]+"    /    %d trains"%runs+("    •    Gold" if runs==targets[supplier][job] else "")
		notes.append(LETTERS[job])
		begin(-1)
	notes.append(c.report)

func choose(ui,index: int):
	var c = ui.s.council
	if not available(c): return
	if supplier<0:
		if index not in range(3): return
		supplier = index
	else:
		if index not in range(-1,6): return
		begin(index)
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("market_days")

func key(ui,code: int):
	var c = ui.s.council
	if not available(c): return
	var line := code-KEY_1
	if job<0:
		if line>=0: choose(ui,line)
	elif code==KEY_W and ui.game.market_car:
		var g = ui.game
		ui.close()
		g.leave_porch()
		g.reset_view()
		g.focus = g.market_car.transform*Vector3(-.15,.79,0)
		g.yaw = g.market_car.rotation.y+.19
		g.pitch = .59
		g.distance = 4.86*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())
		g.update_view()
	elif code==KEY_H:
		hint = search(job,supplier,state)[1]
		ui.open("market_days")
	elif line in range(6) and pending<0 and not ui.s.done&3 and step(job,supplier,state,line):
		pending = line
		ui.chapter.board.choose(ui,line)
		if not ui.game.driver: pending = -1

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Market days    /    "+(DAYS[job] if job>=0 else "The valley warehouse" if supplier<0 else c.NAMES[supplier]))
	if not available(c):
		ui.copy("Finish all six Last Coach evenings and return from active services first.")
	else:
		prepare(c)
		if supplier<0:
			ui.copy("The morning markets need tin, fruit and cloth. Choose a permanent warehouse. After each order it sends back one free crate of its own goods for the next order.")
			ui.copy("Locals collect one crate, two at two works, three at five. Compare the shortest schedules across six days. Each day finished adds $1 to freight from your warehouse.")
			for i in 3:
				var total: int = targets[i].reduce(func(a,b):return a+b)
				ui.button(ui.sheet,"%d    Settle in %s    /    Free %s\n%d crates per local    •    %d trains total"%[i+1,c.NAMES[i],GOODS[i].to_lower(),sizes[i],total],choose.bind(ui,i),PAINT[i])
		elif job<0:
			ui.copy(LETTERS[last] if last>=0 else "Load five crates at most. Fill all three orders each day. Take the markets in any order.")
			ui.label(ui.sheet,"Free "+GOODS[supplier].to_lower()+" after deliveries    •    Freight +$%d at "%(6-best.count(0))+c.NAMES[supplier],17,ui.RED,true)
			for i in 6:
				var target: int = targets[supplier][i]
				var score := "Best %d    /    "%best[i] if best[i] else ""
				var mark := "Gold    /    %d trains"%target if best[i]==target else score+"Gold in %d"%target
				var b = ui.button(ui.sheet,"%d    %s    •    %s"%[i+1,DAYS[i],mark],choose.bind(ui,i),ui.RED if i==best.find(0) else ui.GREEN)
				if best[i]: b.tooltip_text = LETTERS[i]
		else: board(ui,c)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if job>=0: ui.button(row,"Leave day and clear load",choose.bind(ui,-1),ui.INK)
	ui.button(row,"Last coach",ui.open.bind("last_coach"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Back to railway",ui.close,ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func board(ui,c):
	var solution := search(job,supplier,state)
	ui.label(ui.sheet,"%d trains run    •    %d to go    /    Gold in %d    •    Free %s after delivery"%[runs,solution[0],targets[supplier][job],GOODS[supplier].to_lower()],17,ui.RED,true)
	ui.copy("Locals load on the right. Overflow pushes the oldest crates off the left. Through trains take the oldest matching crates for one order. Deliver all three in any order.")
	var rack = preload("res://market_wagon.gd").new()
	rack.setup(ui,c)
	for group in 2:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in 3:
			var line := group*3+i
			var after := step(job,supplier,state,line)
			var title: String = "%d    "%(line+1)+c.NAMES[line]
			if group:
				var bill: int = BILLS[job][i]
				title += "\n"+ORDERS[job][i]+"\n"+("Delivered" if state[0]&(1<<i) else "%d %s + %d %s"%[bill/10,GOODS[PAIRS[i][0]],bill%10,GOODS[PAIRS[i][1]]])
			else:
				var lost: int = maxi(0,state.size()+sizes[i]-6)
				title += "\nLoad %d "%sizes[i]+GOODS[i]+("  /  Lose %d"%lost if lost else "")
			var b = ui.button(row,title,key.bind(ui,KEY_1+line),ui.RED if hint==line else (ui.INK if group else PAINT[i]))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not after
			if hint==line: b.name = "MarketHint"
			if after:
				b.mouse_entered.connect(rack.preview.bind(line))
				b.focus_entered.connect(rack.preview.bind(line))
				var loadout := []
				for town in after.slice(1): loadout.append(GOODS[town])
				b.tooltip_text = "Market complete" if after[0]==7 else "Next load    •    "+" / ".join(loadout)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	if ui.game.market_car: ui.button(tools,"W    Inspect wagon",key.bind(ui,KEY_W),ui.GREEN)
	ui.button(tools,"H    Suggest a train" if hint<0 else "H    Try "+c.NAMES[hint]+" next",key.bind(ui,KEY_H),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
