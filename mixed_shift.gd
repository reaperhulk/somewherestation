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
var sidings := false
var switches := 0
var second := false
var night_stage := false
var visiting := false
# Four family tickets in platform order, plus the bell for one perfect night.
var lanterns := 0
const BELL := 16
var stage_trip := []
var road := []
var tolls := [0,0]

# Family tickets are in the second and fourth seats on each platform.
# Their escort comes off the preceding train at the sponsor's stop.
func family(row: int,column: int) -> bool:
	return visiting and row<2 and column in [1,3]

func escort(c,at: Array,k: int,route: int) -> bool:
	if not visiting or at[4]<0 or at[4]==route: return false
	var row := (k%4)/2
	return family(row,at[row]) and bool(c.MASK[at[4]]&(1<<lanes[row][at[row]]))

func family_mask(c) -> int:
	var at := initial()
	var mask := 0
	for k in history:
		var after := step(c,at,k)
		var row: int = (k%4)/2
		if escort(c,at,k,after[4]): mask |= 1<<(row*2+at[row]/2)
		at = after
	return mask

func visits(c) -> int:
	return lit(family_mask(c))

func lit(mask: int) -> int:
	var total := 0
	for i in 4: total += (mask>>i)&1
	return total

func award(c):
	var mask := family_mask(c)
	lanterns |= mask
	if mask==15: lanterns |= BELL

func restore_lanterns(c,value):
	if not unlocked(c,number): return
	if number>1 and value is int and (value in range(16) or value==31):
		lanterns = value
	# Reconstruct the last completed shift for saves from before the display.
	if visiting and history.size()==8:
		prepare(c)
		award(c)

# A large stage links its local to the train that skips the town.
# On a doubled road each town supplies its own outbound coach.
func stage_fare(previous: int,route: int) -> int:
	if not night_stage or previous<0: return 0
	if previous==road[0] and route==road[1]: return tolls[0]
	if previous==road[1] and route==road[0]: return tolls[1]
	return 0

func stage_rule(c) -> String:
	var a: String = c.NAMES[road[0]]
	var b: String = c.NAMES[road[1]]
	if not tolls[1]: return a+" → "+b+" only    /    +$%d on consecutive locals"%tolls[0]
	if tolls[0]==tolls[1]: return a+" ↔ "+b+" on consecutive trains +$%d"%tolls[0]
	return a+" → "+b+" +$%d    /    "%tolls[0]+b+" → "+a+" +$%d"%tolls[1]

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
	if visiting:
		var count := visits(c)
		if count==4: return "All four families made the change. The nurse borrowed chairs from the ticket office and supper lasted past the last whistle."
		if count==0: return "The families came in on separate trains. Dr. Chen left the porch lamp burning until the last pair of boots was inside."
		return "The nurse met the train with a lantern. By the time they reached the ward a little girl was carrying it for her."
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
	if visiting:
		ui.copy("Pair a passenger with freight. Local +$3, "+c.NAMES[express]+" +$2, others +$1. Change lines at "+", ".join(towns)+" for +$2.").custom_minimum_size.x = 780
		return
	ui.copy("Pair a colored passenger ticket with a colored freight ticket. Local +$3, "+c.NAMES[express]+" +$2, other lines +$1. Match the target for gold. Change lines for +$2 if both stop at "+", ".join(towns)+".").custom_minimum_size.x = 780

func connection(c,at: Array) -> String:
	return "Last line    /    "+c.NAMES[at[4]]+("     •     Class visited "+destinations(c,at) if pupils else "")

func linked(c,at: Array,k: int,after: Array) -> bool:
	return relay(c,at[4],after[4])

func prepare(c):
	var setup := [number,c.built.duplicate(),c.winter.supplied.slice(0,2),pupils,c.markets.supplier,sidings,night_stage,c.plans.stage_hub,c.plans.double_stage,c.plans.express_from,c.plans.express_to]
	if visiting: setup.append(c.markets.hospital.hosts.duplicate())
	if rules==setup: return
	rules = setup
	cache.clear()
	express = c.orders.corridor(c,setup[2][0],setup[2][1])
	road = []
	for town in 3:
		var line_id: int = c.plans.stage_line(town)
		if line_id<0: continue
		road = [town,line_id]
		tolls[0] = 6 if c.built.count(town)>=2 else 4
		if town==c.plans.express_from:
			tolls[0] += 2
			tolls[1] = 0
		else:
			tolls[1] = tolls[0] if line_id>=3 else (6 if c.built.count(line_id)>=2 else 4)
		break
	switches = 0
	hubs = 0
	for i in 3:
		if sidings and c.built.count(i)>=2: switches |= 1<<i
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
	if visiting:
		for i in 2:
			var sponsor: int = c.markets.hospital.hosts[i]
			lanes[i][1] = sponsor
			lanes[i][3] = sponsor
			lanes[2+i][0] = sponsor
	if pupils:
		# Keep the two founding crates. One class visit is available now
		# and the other requires clearing two tickets at the local dock.
		var town := school(c)
		var first: int = c.markets.supplier
		if first==town or first<0: first = (town+1+number%2)%3
		lanes[2][0] = town
		lanes[3][0] = first
		lanes[2][2] = 3-town-first

# State 7 records unused town switches. A bit in state 8 holds
# the skipped crate at the head of its dock until the next pickup.
func initial() -> Array:
	if sidings: return [0,0,0,0,-1,0,0,switches,0]
	return [0,0,0,0,-1,0,0] if pupils else [0,0,0,0,-1,0]

func held(at: Array,dock: int) -> bool:
	return sidings and bool(at[8]&(1<<dock))

func can_pull(at: Array,dock: int) -> bool:
	if not sidings or at[dock]>=3 or held(at,dock): return false
	var queue: Array = lanes[dock]
	var town: int = queue[at[dock]+1]
	return town!=queue[at[dock]] and bool(at[7]&(1<<town))

func pair(at: Array,k: int) -> int:
	var a := (k%4)/2
	var b := 2+k%2
	if at[a]>=4 or at[b]>=4: return -1
	if k>=4 and not can_pull(at,b): return -1
	var crate: int = at[b]+int(k>=4)-int(held(at,b))
	return 3*lanes[a][at[a]]+lanes[b][crate]

func line(c,key: int) -> int:
	return c.MASK.find((1<<(key/3))|(1<<(key%3)))

func relay(c,previous: int,route: int) -> bool:
	return previous>=0 and previous!=route and bool(c.MASK[previous]&c.MASK[route]&hubs)

func step(c,at: Array,k: int) -> Array:
	if k<0 or k>=(8 if sidings else 4): return []
	var key := pair(at,k)
	if key<0: return []
	var route := line(c,key)
	var after := at.duplicate()
	var platform := (k%4)/2
	if sidings:
		var dock := 2+k%2
		if k>=4:
			after[7] &= ~(1<<(key%3))
			after[8] |= 1<<dock
		else: after[8] &= ~(1<<dock)
	after[platform] += 1
	after[2+k%2] += 1
	after[4] = route
	after[5] += 3 if route<3 else 2 if route==express else 1
	if escort(c,at,k,route): after[5] += 5
	if relay(c,at[4],route): after[5] += 2
	elif night_stage: after[5] += stage_fare(at[4],route)
	if pupil(platform,at[platform]) and key/3!=key%3:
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
	if at[0]+at[1]==8: return [0,-1,0,0,0,-1] if visiting else [0,-1,0]
	var key := at.slice(0,5)+at.slice(6)
	if cache.has(key): return cache[key]
	# Track the most stage changes still possible, even if the best
	# paying timetable sends the coach out fewer times.
	# In visiting hours, also retain the most families reachable,
	# the highest fare at that count and its first action.
	var best := [-1,-1,0,0,-1,-1] if visiting else [-1,-1,0]
	for k in (8 if sidings else 4):
		var after := step(c,at,k)
		if not after: continue
		var tail := solve(c,after)
		var score: int = after[5]-at[5]+tail[0]
		if night_stage:
			best[2] = maxi(best[2],tail[2]+int(stage_fare(at[4],after[4])>0))
		if visiting:
			var families: int = tail[3]+int(escort(c,at,k,after[4]))
			var earned: int = after[5]-at[5]+tail[4]
			if families>best[3] or (families==best[3] and earned>best[4]):
				best[3] = families
				best[4] = earned
				best[5] = k
		if score>best[0]:
			best[0] = score
			best[1] = k
	cache[key] = best
	return best

func pack() -> Array:
	if visiting: return [number,gold,history,plan,0,sidings,night_stage,true]
	if night_stage: return [number,gold,history,plan,pupils,sidings,true]
	if sidings: return [number,gold,history,plan,pupils,true]
	return [number,gold,history,plan]+([pupils] if pupils else [])

func restore(c,data,day: int):
	if not data is Array or data.size() not in [4,5,6,7,8]: return
	if not data[0] is int or data[0]<1 or data[0]>1+day/8 or not data[1] is int or data[1]<0: return
	if not unlocked(c,data[0]): return
	if not data[2] is Array or not data[3] is Array or data[2].size()+data[3].size()>8: return
	if data[1]>data[0]-1+int(data[2].size()==8): return
	var trial = get_script().new()
	if data.size()==8:
		if screen!="mixed_shift" or not data[7] is bool or not data[7] or not data[6] is bool or not data[5] is bool: return
		if not data[4] is int or data[4]!=0 or c.markets.hospital.hosts.size()!=2: return
		trial.visiting = true
		trial.sidings = data[5]
	if data.size()==7 or (data.size()==8 and data[6]):
		if screen!="mixed_shift" or not data[6] is bool or not data[6] or not data[5] is bool or not data[4] is int: return
		if c.plans.stage_hub<0 and not c.plans.double_stage and c.plans.express_from<0: return
		trial.night_stage = true
		trial.sidings = data[5]
	elif data.size()==6:
		if screen!="mixed_shift" or not data[5] is bool or not data[5] or not data[4] is int: return
		trial.sidings = true
	if data.size()==5 or (data.size()>=6 and data[4]!=0):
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
	visiting = trial.visiting
	night_stage = trial.night_stage
	sidings = trial.sidings
	second = false
	pupils = trial.pupils
	number = data[0]
	gold = data[1]
	history = data[2].duplicate()
	plan = data[3].duplicate()

func settle(s,train: String,notes: Array) -> int:
	riding = -1
	stage_trip = []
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
	if pupil((k%4)/2,at[(k%4)/2]): riding = key
	history.append(plan.pop_front())
	var bonus: int = after[5]-at[5]
	c.report = "Shift %d    /    %d of 8    •    +$%d"%[number,history.size(),bonus]
	if history.size()==8:
		var target: int = solve(c,initial())[0]
		if after[5]==target: gold += 1
		c.report = "Shift %d    /    $%d of $%d"%[number,after[5],target]+("    •    Gold" if after[5]==target else "")
		if visiting:
			var old := lanterns
			award(c)
			if old!=lanterns:
				notes.append("Valley Hospital    /    "+("The families raised a brass bell." if lanterns&BELL else "%d of 4 lanterns lit."%lit(lanterns)))
		notes.append(shift_letter(c,after))
	var visit := ""
	if field_trip(at,after): visit = "    •    "+c.NAMES[key/3]+" school visits "+c.NAMES[key%3]+" (+$4)"
	var fare := stage_fare(at[4],after[4])
	if fare:
		var owner: int = at[4] if at[4]<3 else road[0]
		stage_trip = [owner,key/3,fare]
		visit += "    •    "+c.NAMES[owner]+" night stage (+$%d)"%fare
	if escort(c,at,k,after[4]): visit += "    •    "+c.NAMES[key/3]+" family met (+$5)"
	if k>=4: visit += "    •    "+c.NAMES[key%3]+" siding"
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
	if code==KEY_L and visiting and history.size()==8 and ui.game.headgate:
		ui.game.headgate.toys.house.visit(ui)
		return
	if code==KEY_C:
		c.dispatcher.start(ui,c.dispatcher.Duty.MIXED if screen=="mixed_shift" else c.dispatcher.Duty.MESA)
		return
	if code==KEY_D:
		drive(ui)
		return
	if code==KEY_H or (visiting and code==KEY_F):
		hint = solve(c,at)[5 if code==KEY_F else 1]
		second = hint>=4
		ui.open(screen)
		return
	if code==KEY_R and sidings and (second or can_pull(at,2) or can_pull(at,3)):
		second = not second
		hint = -1
		ui.open(screen)
		return
	var action := code-KEY_1+(4 if second else 0)
	if code==KEY_G and road and not history and not plan:
		night_stage = not night_stage
	elif code==KEY_T and screen=="mixed_shift" and not history and not plan:
		sidings = not sidings
	elif code==KEY_V and screen=="mixed_shift" and not history and not plan and c.markets.hospital.hosts.size()==2:
		visiting = not visiting
		pupils = 0
	elif code==KEY_S and screen=="mixed_shift" and not history and not plan and c.markets.books:
		visiting = false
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
	elif code-KEY_1 in range(4) and step(c,at,action):
		plan.append(action)
	else: return
	second = false
	hint = -1
	ui.game.store_progress()
	ui.open(screen)

func page(ui):
	var s = ui.s
	var c = s.council
	if not ready(c): return
	prepare(c)
	ui.sheet.add_theme_constant_override("separation",5)
	if visiting: ui.sheet.add_theme_constant_override("separation",3)
	var at := trace(c,history+plan)
	var target: int = solve(c,initial())[0]
	var remaining := solve(c,at)
	var possible: int = at[5]+remaining[0]
	ui.heading("Shift %d    /    "%number+("Visiting hours" if visiting else title()))
	var totals := "%d run    •    %d planned    /    $%d of $%d    •    Best finish $%d    /    %d gold shifts"%[history.size(),plan.size(),at[5],target,possible,gold]
	ui.label(ui.sheet,totals,17,ui.GREEN if possible==target else ui.RED,true)
	if history.size()==8:
		if visiting: ui.label(ui.sheet,"%d of 4 families met    /    +$%d"%[visits(c),5*visits(c)],17,ui.GREEN,true)
		if pupils: ui.label(ui.sheet,c.NAMES[school(c)]+" school    /    Visited "+destinations(c,at),17,ui.GREEN,true)
		ui.copy(shift_letter(c,at)).custom_minimum_size.x = 690
		for i in 8:
			var before := trace(c,history.slice(0,i))
			var after := step(c,before,history[i])
			var k := pair(before,history[i])
			ui.label(ui.sheet,"%d    "%(i+1)+("↗ " if history[i]>=4 else "")+c.NAMES[after[4]]+"    /    "+c.NAMES[k/3]+" passengers    •    "+c.NAMES[k%3]+" freight    +$%d"%(after[5]-before[5])+("    Stage" if stage_fare(before[4],after[4]) else "")+("    Family" if escort(c,before,history[i],after[4]) else ""),16,ui.INK)
		if visiting and ui.game.headgate:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			ui.button(row,"L    Hospital    /    %d of 4 lanterns"%lit(lanterns)+("    •    Brass bell" if lanterns&BELL else ""),keypress.bind(ui,KEY_L),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ui.button(row,"N    Next shift",keypress.bind(ui,KEY_N),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif unlocked(c,number+1): ui.button(ui.sheet,"N    Next shift",keypress.bind(ui,KEY_N),ui.RED)
		else: ui.copy("Finish another cable freight job to open the next shift.")
	else:
		explain(ui,c)
		if screen=="mixed_shift":
			if not history and not plan:
				var modes := HBoxContainer.new()
				ui.sheet.add_child(modes)
				var toggle = ui.button(modes,"T    "+("Close sidings" if sidings else "Open town sidings"),keypress.bind(ui,KEY_T),ui.GREEN)
				toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				toggle.tooltip_text = "Two works let a town move its freight ahead once per shift."
				if road:
					var stage = ui.button(modes,"G    "+("Cancel stage" if night_stage else "Night stage"),keypress.bind(ui,KEY_G),ui.RED if night_stage else ui.GREEN)
					stage.tooltip_text = stage_rule(c)+" Two works in the supplying town add $2."
				if c.markets.hospital.hosts.size()==2:
					ui.button(modes,"V    "+("End visits" if visiting else "Visiting hours"),keypress.bind(ui,KEY_V),ui.RED if visiting else ui.GREEN)
				if c.markets.books:
					var caption := "S    Switch to school" if visiting else "S    Invite a school    /    Regular tickets"
					if pupils: caption = "S    Change class    /    "+c.NAMES[school(c)]+" school"
					ui.button(modes,caption,keypress.bind(ui,KEY_S),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				else: ui.label(modes,"Earn a market book for school trips.",16,ui.INK)
			if night_stage:
				var summary: String
				if not remaining[2]:
					if not history and not plan: summary = "No stage connection with these tickets. "+("Change class with S." if pupils else "Try another shift.")
					elif plan.size()+history.size()<8: summary = "No more stage connections possible with the remaining tickets."
					else: summary = "Night stage    /    Timetable full"
				else: summary = "Stage rides possible    /    %d    •    "%remaining[2]+stage_rule(c)
				ui.label(ui.sheet,summary,16,ui.GREEN,true)
			if sidings and history.size()+plan.size()<8:
				var towns := []
				for i in 3:
					if at[7]&(1<<i): towns.append(c.NAMES[i])
				var controls := HBoxContainer.new()
				ui.sheet.add_child(controls)
				var switch = ui.button(controls,"R    "+("Front crates" if second else "Pull second crate"),keypress.bind(ui,KEY_R),ui.RED if second else ui.INK)
				switch.disabled = not second and not can_pull(at,2) and not can_pull(at,3)
				var rule := "One pull per town with two works. Held crates go next at their dock."
				if second: rule = "Pick a pair marked ↗. The front crate must go next from that dock."
				elif switch.disabled:
					if not towns: rule = "All switches used. Load the remaining crates in order."
					elif held(at,2) or held(at,3): rule = "Clear held crates before pulling again at the same dock."
					elif at[2]>=3 and at[3]>=3: rule = "Neither dock has a second crate left."
					else: rule = "Wait for a second crate bound for a different town with a switch."
				ui.label(controls,"   "+rule+"\n   Switches left    /    "+(", ".join(towns) if towns else "None"),16,ui.GREEN,true)
			if visiting:
				if not history and not plan:
					ui.label(ui.sheet,"Hospital    /    %d of 4 lanterns    •    "%lit(lanterns)+("Brass bell earned" if lanterns&BELL else "Meet all four in one shift to earn the brass bell."),16,ui.GREEN,true)
				ui.label(ui.sheet,"+    Hospital family    /    Earn $5 if the previous train called at their town on a different line.",16,ui.RED,true)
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
				var freight: bool = i>=2 and sidings and not done
				var waiting: bool = freight and j==at[i] and held(at,i)
				var eligible: bool = freight and j==at[i]+1 and can_pull(at,i)
				var active: bool = eligible if freight and second else j==at[i]
				var town: int = lanes[i][j-int(waiting)]
				var card = ui.panel(grid,"dac7a2" if done else c.markets.PAINT[town] if active else ui.INK,5)
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var mark := "★ " if pupil(i,j) else "↗ " if eligible else "Held " if waiting else ""
				if family(i,j):
					mark = "+ "
					if lanterns&(1<<(i*2+j/2)): mark = "+ • "
				ui.label(card,"✓" if done else mark+c.NAMES[town],15,ui.INK if done else ui.CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var path := []
		for k in plan: path.append(("↗" if k>=4 else "")+PAIRS[k%4])
		ui.label(ui.sheet,"Plan    /    "+("Choose a pair" if not plan else "   →   ".join(path)),16,ui.GREEN,true)
		if at[4]>=0 and history.size()+plan.size()<8: ui.label(ui.sheet,connection(c,at),16,ui.INK,true)
		var row := GridContainer.new()
		row.columns = 2
		ui.sheet.add_child(row)
		if history.size()+plan.size()<8:
			for option in 4:
				var k: int = option+(4 if second else 0)
				var after := step(c,at,k)
				var text: String = str(option+1)+"    "+("↗ " if second else "")+PAIRS[option]
				if after:
					text += "    /    "+c.NAMES[after[4]]+"    +$%d"%(after[5]-at[5])
					if stage_fare(at[4],after[4]): text += "   Stage"
					if escort(c,at,k,after[4]): text += "   Family"
					if linked(c,at,k,after): text += "   ✓"
					if field_trip(at,after): text += "   ★"
				var b = ui.button(row,text,keypress.bind(ui,KEY_1+option),ui.RED if k==hint else ui.GREEN)
				b.disabled = not after
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if k==hint: b.name = "NextChapter"
		var tools := HBoxContainer.new()
		ui.sheet.add_child(tools)
		ui.button(tools,"H    Fare" if visiting else "H    Hint",keypress.bind(ui,KEY_H),ui.INK).disabled = plan.size()+history.size()==8
		if visiting and remaining[3]:
			var family_hint = ui.button(tools,"F    Meet %d more    /    $%d"%[remaining[3],at[5]+remaining[4]],keypress.bind(ui,KEY_F),ui.GREEN)
			family_hint.tooltip_text = "Meet as many families as possible, then earn the most on that route."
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
				if pupil((plan[0]%4)/2,start[(plan[0]%4)/2]):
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
