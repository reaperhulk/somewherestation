extends RefCounted

# Two passenger platforms and two loading docks. Each train takes the
# first ticket at one platform and the first crate at one dock.
const PAIRS := ["A + 1","A + 2","B + 1","B + 2"]
const NAMES := ["The milk train","School morning","Pay day","Saturday dance","County fair","Home for supper"]
const LETTERS := [
	"The last can came back with a note tied to the handle. More cream tomorrow, please.",
	"The children counted the cars from the school steps. The teacher counted the children.",
	"Someone changed a silver dollar at the window. All afternoon we heard pennies in the sweet shop till.",
	"A fiddle case went to the freight office. The fiddler followed it, playing all the way.",
	"The prize pumpkin came back in the passenger coach. Its owner insisted on a window seat.",
	"The dining room held supper until the last crew came in. Even the station cat got a chair."
]
var screen := "mixed_shift"
var exit_page := "night_register"
var exit_label := "Night register"
var number := 1
var gold := 0
var history := []
var plan := []
var pending := -1
var hint := -1
var lanes := []
var express := -1
var hubs := 0
var rules := []
var cache := {}
# Freeze the chosen school roll for all eight departures, including replays
# of a saved plan after earning more books at market.
var pupils := 0
var riding := -1

func roster(m,town: int) -> int:
	var mask := 0
	for i in m.requests.size():
		if m.requests[i]==town: mask |= m.books&(1<<i)
	return mask

func school(c) -> int:
	for i in 6:
		if pupils&(1<<i): return c.markets.requests[i]
	return -1

func pupil(row: int,column: int) -> bool:
	return row<2 and bool(pupils&(1<<(2*column+row)))

func field_trip(before: Array,after: Array) -> bool:
	return pupils!=0 and after[6]!=before[6]

func destinations(c,at: Array) -> String:
	var towns := []
	for town in 3:
		if at[6]&(1<<town): towns.append(c.NAMES[town])
	return ", ".join(towns) if towns else "None yet"

func ready(c) -> bool:
	return c.markets.Register.ready(c)

func unlocked(c,n: int) -> bool:
	return 0 not in c.markets.hospital.best

func title() -> String:
	return NAMES[(number-1)%6]

func letter() -> String:
	return LETTERS[(number-1)%6]

func shift_letter(c,at: Array) -> String:
	if not pupils: return letter()
	var town := school(c)
	if not at[6]: return "The class drew the yard from the window. Every drawing has a different number of wheels."
	if at[6]==(7^(1<<town)):
		return [
			"The smith’s class brought back peach stones and ribbon. By Friday they had strung a counting frame across the schoolroom.",
			"The orchard children brought home a tin crown and a velvet cape. The scarecrow wears both on Sundays.",
			"The young players came home with a tin thunder sheet and a box of peaches. The first row got a storm and supper."
		][town]
	return [
		"The smith let each pupil strike the anvil. All the way home they tapped the same rhythm on the seats.",
		"The teacher asked for a drawing of a whole peach. Only the first two pupils finished before lunch.",
		"The children took turns pulling the curtain. Their teacher had to bow eleven times."
	][[1,2,4].find(at[6])]

func explain(ui,c):
	var towns := []
	for i in 3:
		if hubs&(1<<i): towns.append(c.NAMES[i])
	ui.copy("Pair a colored passenger ticket with a colored freight ticket. Local +$3, "+c.NAMES[express]+" +$2, other lines +$1. Match the target for gold. Change lines for +$2 if both stop at "+", ".join(towns)+".").custom_minimum_size.x = 780

func connection(c,at: Array) -> String:
	return "Last line    /    "+c.NAMES[at[4]]+("     •     Class visited "+destinations(c,at) if pupils else "")

func linked(c,at: Array,k: int,after: Array) -> bool:
	return relay(c,at[4],after[4])

func prepare(c):
	var setup := [number,c.built.duplicate(),c.winter.supplied.slice(0,2),pupils,c.markets.supplier]
	if rules==setup: return
	rules = setup
	cache.clear()
	express = c.orders.corridor(c,setup[2][0],setup[2][1])
	hubs = 0
	for i in 3:
		if c.built.count(i)>=3: hubs |= 1<<i
	# A stable deal independent of Godot RNG versions. The last ticket
	# in each queue belongs to the corresponding hospital or guild town.
	var seed_value := number
	lanes = []
	for slot in [4,7,0,1]:
		var lane := []
		for j in 3:
			seed_value = (seed_value*48271)%2147483647
			lane.append(school(c) if pupil(lanes.size(),j) else (seed_value/127)%3)
		lane.append(c.built[slot])
		lanes.append(lane)
	if pupils:
		# Keep the two founding crates. One class visit is available now
		# and the other requires clearing two tickets at the local dock.
		var town := school(c)
		var first: int = c.markets.supplier
		if first==town or first<0: first = (town+1+number%2)%3
		lanes[2][0] = town
		lanes[3][0] = first
		lanes[2][2] = 3-town-first

func initial() -> Array:
	return [0,0,0,0,-1,0,0] if pupils else [0,0,0,0,-1,0]

func pair(at: Array,k: int) -> int:
	var a := k/2
	var b := 2+k%2
	if at[a]>=4 or at[b]>=4: return -1
	return 3*lanes[a][at[a]]+lanes[b][at[b]]

func line(c,key: int) -> int:
	return c.MASK.find((1<<(key/3))|(1<<(key%3)))

func relay(c,previous: int,route: int) -> bool:
	return previous>=0 and previous!=route and bool(c.MASK[previous]&c.MASK[route]&hubs)

func step(c,at: Array,k: int) -> Array:
	if k not in range(4): return []
	var key := pair(at,k)
	if key<0: return []
	var route := line(c,key)
	var after := at.duplicate()
	after[k/2] += 1
	after[2+k%2] += 1
	after[4] = route
	after[5] += 3 if route<3 else 2 if route==express else 1
	if relay(c,at[4],route): after[5] += 2
	if pupil(k/2,at[k/2]) and key/3!=key%3:
		after[6] |= 1<<(key%3)
		if field_trip(at,after): after[5] += 4
	return after

func trace(c,actions: Array) -> Array:
	var at := initial()
	for k in actions:
		if not k is int: return []
		at = step(c,at,k)
		if not at: return []
	return at

# The accumulated fare is irrelevant to the optimal remaining dispatch.
func solve(c,at: Array) -> Array:
	if at[0]+at[1]==8: return [0,-1]
	var key := at.slice(0,5)+at.slice(6)
	if cache.has(key): return cache[key]
	var best := [-1,-1]
	for k in 4:
		var after := step(c,at,k)
		if not after: continue
		var score: int = after[5]-at[5]+solve(c,after)[0]
		if score>best[0]: best = [score,k]
	cache[key] = best
	return best

func pack() -> Array:
	return [number,gold,history,plan]+([pupils] if pupils else [])

func restore(c,data,day: int):
	if not data is Array or data.size() not in [4,5]: return
	if not data[0] is int or data[0]<1 or data[0]>1+day/8 or not data[1] is int or data[1]<0: return
	if not unlocked(c,data[0]): return
	if not data[2] is Array or not data[3] is Array or data[2].size()+data[3].size()>8: return
	if data[1]>data[0]-1+int(data[2].size()==8): return
	var trial = get_script().new()
	if data.size()==5:
		if screen!="mixed_shift" or not data[4] is int or data[4] not in range(1,64): return
		trial.pupils = data[4]
		var town: int = trial.school(c)
		if town<0 or (roster(c.markets,town)&data[4])!=data[4]: return
	trial.number = data[0]
	trial.prepare(c)
	if not trial.trace(c,data[2]+data[3]): return
	if data[2].size()==8:
		var won: bool = trial.trace(c,data[2])[5]==trial.solve(c,trial.initial())[0]
		if data[1]-int(won) not in range(data[0]): return
	pupils = trial.pupils
	number = data[0]
	gold = data[1]
	history = data[2].duplicate()
	plan = data[3].duplicate()

func settle(s,train: String,notes: Array) -> int:
	riding = -1
	if pending<0: return 0
	var k := pending
	pending = -1
	var c = s.council
	if not plan or plan[0]!=k or not ready(c): return 0
	prepare(c)
	var at := trace(c,history)
	var key := pair(at,k)
	var after := step(c,at,k)
	if s.manifest!=[key/3,key%3] or c.LINES[after[4]]!=train:
		notes.append("Mixed shift    •    Tickets held for "+c.NAMES[after[4]])
		return 0
	if pupil(k/2,at[k/2]): riding = key
	history.append(plan.pop_front())
	var bonus: int = after[5]-at[5]
	c.report = "Shift %d    /    %d of 8    •    +$%d"%[number,history.size(),bonus]
	if history.size()==8:
		var target: int = solve(c,initial())[0]
		if after[5]==target: gold += 1
		c.report = "Shift %d    /    $%d of $%d"%[number,after[5],target]+("    •    Gold" if after[5]==target else "")
		notes.append(shift_letter(c,after))
	var visit := ""
	if field_trip(at,after): visit = "    •    "+c.NAMES[key/3]+" school visits "+c.NAMES[key%3]+" (+$4)"
	notes.append(c.report+visit)
	return bonus

func blocked(s,key: int) -> bool:
	return (bool(s.done&3) and s.manifest!=[key/3,key%3]) or s.district.pledge>=0 or s.album.selected>=0 or s.parcels.handcar>=0

func drive(ui):
	var s = ui.s
	if not plan or pending>=0: return
	var c = s.council
	var key := pair(trace(c,history),plan[0])
	if blocked(s,key): return
	pending = plan[0]
	var route := line(c,key)
	ui.chapter.depart(key)
	var cab = ui.game.driver
	if not cab: pending = -1
	elif cab.junction: cab.choose(1 if route==0 else 2)

func keypress(ui,code: int):
	var c = ui.s.council
	if ui.page!=screen or not ready(c): return
	if code==KEY_ESCAPE:
		ui.open(exit_page)
		return
	prepare(c)
	var at := trace(c,history+plan)
	if code==KEY_C:
		c.dispatcher.start(ui,c.dispatcher.Duty.MIXED if screen=="mixed_shift" else c.dispatcher.Duty.MESA)
		return
	if code==KEY_D:
		drive(ui)
		return
	if code==KEY_H:
		hint = solve(c,at)[1]
		ui.open(screen)
		return
	if code==KEY_S and screen=="mixed_shift" and not history and not plan and c.markets.books:
		var options := [0]
		for town in 3:
			var roll := roster(c.markets,town)
			if roll: options.append(roll)
		pupils = options[(options.find(pupils)+1)%options.size()]
	elif code==KEY_N and history.size()==8 and unlocked(c,number+1):
		number += 1
		pupils = 0
		history = []
	elif code==KEY_Z and plan: plan.pop_back()
	elif code==KEY_X and plan: plan.clear()
	elif code-KEY_1 in range(4) and step(c,at,code-KEY_1):
		plan.append(code-KEY_1)
	else: return
	hint = -1
	ui.game.store_progress()
	ui.open(screen)

func page(ui):
	var s = ui.s
	var c = s.council
	if not ready(c): return
	prepare(c)
	ui.sheet.add_theme_constant_override("separation",5)
	var at := trace(c,history+plan)
	var target: int = solve(c,initial())[0]
	var possible: int = at[5]+solve(c,at)[0]
	ui.heading("Shift %d    /    "%number+title())
	var totals := "%d run    •    %d planned    /    $%d of $%d    •    Best finish $%d    /    %d gold shifts"%[history.size(),plan.size(),at[5],target,possible,gold]
	ui.label(ui.sheet,totals,17,ui.GREEN if possible==target else ui.RED,true)
	if history.size()==8:
		if pupils: ui.label(ui.sheet,c.NAMES[school(c)]+" school    /    Visited "+destinations(c,at),17,ui.GREEN,true)
		ui.copy(shift_letter(c,at)).custom_minimum_size.x = 690
		for i in 8:
			var before := trace(c,history.slice(0,i))
			var after := step(c,before,history[i])
			var k := pair(before,history[i])
			ui.label(ui.sheet,"%d    "%(i+1)+c.NAMES[after[4]]+"    /    "+c.NAMES[k/3]+" passengers    •    "+c.NAMES[k%3]+" freight    +$%d"%(after[5]-before[5]),16,ui.INK)
		if unlocked(c,number+1): ui.button(ui.sheet,"N    Next shift",keypress.bind(ui,KEY_N),ui.RED)
		else: ui.copy("Finish another cable freight job to open the next shift.")
	else:
		explain(ui,c)
		if screen=="mixed_shift":
			if not history and not plan and c.markets.books:
				var caption := "S    Invite a school    /    Regular tickets"
				if pupils: caption = "S    Change class    /    "+c.NAMES[school(c)]+" school"
				ui.button(ui.sheet,caption,keypress.bind(ui,KEY_S),ui.GREEN)
			elif not history and not plan:
				ui.copy("Earn a schoolbook at Market days to invite a class on a field trip.")
			if pupils:
				ui.label(ui.sheet,"★    "+c.NAMES[school(c)]+" pupils    /    +$4 for each new freight town outside their own.",16,ui.RED,true)
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation",8)
		ui.sheet.add_child(grid)
		for i in 4:
			ui.label(grid,["A    Passengers","B    Passengers","1    Freight","2    Freight"][i],16,ui.INK,true)
			for j in 4:
				var done: bool = j<at[i]
				var town: int = lanes[i][j]
				var card = ui.panel(grid,"dac7a2" if done else c.markets.PAINT[town] if j==at[i] else ui.INK,5)
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ui.label(card,"✓" if done else ("★ " if pupil(i,j) else "")+c.NAMES[town],15,ui.INK if done else ui.CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var path := []
		for k in plan: path.append(PAIRS[k])
		ui.label(ui.sheet,"Plan    /    "+("Choose a pair" if not plan else "   →   ".join(path)),16,ui.GREEN,true)
		if at[4]>=0 and history.size()+plan.size()<8: ui.label(ui.sheet,connection(c,at),16,ui.INK,true)
		var row := GridContainer.new()
		row.columns = 2
		ui.sheet.add_child(row)
		if history.size()+plan.size()<8:
			for k in 4:
				var after := step(c,at,k)
				var text: String = str(k+1)+"    "+PAIRS[k]
				if after:
					text += "    /    "+c.NAMES[after[4]]+"    +$%d"%(after[5]-at[5])
					if linked(c,at,k,after): text += "   ✓"
					if field_trip(at,after): text += "   ★"
				var b = ui.button(row,text,keypress.bind(ui,KEY_1+k),ui.RED if k==hint else ui.GREEN)
				b.disabled = not after
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if k==hint: b.name = "NextChapter"
		var tools := HBoxContainer.new()
		ui.sheet.add_child(tools)
		ui.button(tools,"H    Hint",keypress.bind(ui,KEY_H),ui.INK).disabled = plan.size()+history.size()==8
		ui.button(tools,"Z    Undo",keypress.bind(ui,KEY_Z),ui.INK).disabled = not plan
		ui.button(tools,"X    Clear",keypress.bind(ui,KEY_X),ui.INK).disabled = not plan
		if plan:
			var key := pair(trace(c,history),plan[0])
			var route := line(c,key)
			var b = ui.button(tools,"D    Drive    /    "+c.NAMES[route],keypress.bind(ui,KEY_D),ui.RED)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = blocked(s,key)
			if pupils:
				var start := trace(c,history)
				if pupil(plan[0]/2,start[plan[0]/2]):
					b.tooltip_text = "Drive, then press Shift + F three times to see the class in the coach."
			if b.disabled: b.text = "Finish your booked trip first"
			elif plan.size()+history.size()==8:
				b.name = "NextChapter"
				var auto = ui.button(tools,"C    Crew 3×",keypress.bind(ui,KEY_C),ui.GREEN)
				if s.done&3:
					auto.text = "Drive first"
					auto.disabled = true
				elif s.reminder()>=0:
					auto.text = "Reminder pending"
					auto.disabled = true
	ui.button(ui.sheet,"Esc    "+exit_label,keypress.bind(ui,KEY_ESCAPE),ui.INK)
