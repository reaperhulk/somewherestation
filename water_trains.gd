extends RefCounted

const Cisterns = preload("res://road_cisterns.gd")
var wells := Cisterns.new()
const JOBS := ["The quenching trough","A nursery in the dust","The riverside baths","Sparks at the forge","The orchard watch","A lantern drill"]+Cisterns.TITLES
const REQUESTS := [
	"Marta needs cold water to harden the points before the afternoon mail.",
	"Inés has one more week to keep the new saplings alive before the rains.",
	"Mr. Bell promised a cool bath to every hand coming off the track.",
	"Marta wants the night shift to practice dousing sparks before they reach the shavings.",
	"Inés has stationed a bucket crew at each end of the dry orchard.",
	"Mr. Bell is rehearsing a lantern spill. The curtain is an old flour sack."
]+Cisterns.CALLS
const LETTERS := [
	"The last switch clicked into place just as the mail came around the bend.",
	"Inés tied a blue thread around each tree that lived. The whole row is blue.",
	"The players carried their tubs outside and watched the lightning over the mesa.",
	"Marta chalked the crew’s time above the anvil. The apprentice shaved another minute off it.",
	"Inés passed peaches down the empty bucket line. Every hand got one.",
	"The curtain survived. Mr. Bell took a bow in soaking wet boots."
]+Cisterns.REPLIES
const BASE := [4,5,7]
const START := [0,0,0,13]
const NAMES := ["Red Bluff","Cottonwood","Silver Bend","Depot"]
var served := []
var records := [0,0,0]
var gold := [false,false,false]
var prior := []
var job := -1
var tanks := []
var goal := []
var limits := []
var runs := 0
var target := 0
var source := -1
var pending := -1
var hint := -1
var original_jobs := 0
var pump := []
var measure := 0
var brigade := -1
var drills := [0,0,0]
var medals := [false,false,false]

func drill_fee(town: int) -> int:
	if town not in range(3) or not drills[town]: return 0
	return 3 if medals[town] else 2

static func promise(sites: Array) -> String:
	if sites[0]==sites[1]: return "Guild pump    /    2 barrels between "+NAMES[sites[0]]+" and Depot"
	return "Co-op pump    /    1 barrel between "+NAMES[sites[0]]+" and "+NAMES[sites[1]]

func pump_move(a: int) -> int:
	if a not in pump: return -1
	return 48+4*a+pump[1-pump.find(a)]

func available(c) -> bool:
	return c.finished() and c.winter.supplied.size()==3 and c.outings.count()>0

func fee(town: int) -> int:
	if town not in served: return 0
	return (5 if town==served.front() else 2)+(2 if gold[town] else 0)+wells.bonus(town)

func pack() -> Array:
	var data := [served,job,tanks,runs,records,original_jobs]
	if drills.max() or job>=3 or wells.best.max(): data.append(drills)
	if wells.best.max() or job>=6: data.append(wells.best)
	return data

# Encode the two hose ends as a pair of base-four digits. A metered
# local uses a separate code even when its destination is almost full.
func step(at: Array,move: int) -> Array:
	var a := (move%16)/4
	var b := move%4
	if wells.loads:
		if move>=64: return wells.step(self,at,move)
		if a==3 and move<16: return []
	var bypass := brigade>=0 and brigade not in [a,b]
	if bypass and move<16: return []
	var n := mini(at[a],limits[b]-at[b])
	if a==b or n<=0: return []
	if move>=48:
		if move!=pump_move(a) or n<measure or (n==measure and not bypass): return []
		n = measure
	elif move>=16:
		if not prior or not ((a==3 and b==prior[0]) or (b==3 and a==prior[0])) or (n==1 and not bypass): return []
		n = 1
	var result := at.duplicate()
	result[a] -= n
	result[b] += n
	return result

func line(c,move: int) -> int:
	return c.MASK.find(((1<<((move%16)/4))|(1<<(move%4)))&7)

func moves() -> Array:
	var result := []
	for a in 4:
		for b in 4:
			if a!=b: result.append(4*a+b)
	if prior: result.append_array([28+prior[0],19+4*prior[0]])
	for a in pump: result.append(pump_move(a))
	if wells.loads: result.append_array(wells.loads.keys())
	return result

# Every position can return all water to the depot. Breadth first search
# chooses reachable targets and gives a shortest hint even after detours.
func search(start: Array,stop := [],use_roads := true) -> Dictionary:
	var paths := {start:[0,-1]}
	var queue := [start]
	var edges := moves()
	if not use_roads: edges = edges.filter(func(m): return m<64)
	for at in queue:
		for move in edges:
			var after := step(at,move)
			if not after or paths.has(after): continue
			paths[after] = [paths[at][0]+1,move if at==start else paths[at][1]]
			if after==stop: return paths
			queue.append(after)
	return paths

func prepare(c,town: int) -> Dictionary:
	brigade = -1
	wells.loads.clear()
	if town>=6:
		prior = served.duplicate()
		set_limits(c)
		fit_pump(c)
		wells.fit(c)
		var paths := search(START)
		wells.assign(self,town-6,paths,search(START,[],false))
		return paths
	if town>=3:
		brigade = c.winter.supplied.front()
		prior = served.duplicate()
		set_limits(c)
		fit_pump(c)
		var drill_paths := search(START)
		assign_drill(town,drill_paths)
		return drill_paths
	# Replay the original request, including the equipment available then.
	prior = served.slice(0,served.find(town)) if town in served else served.duplicate()
	set_limits(c)
	pump = []
	var ordinary := {}
	if prior and not (original_jobs&(1<<town)):
		ordinary = search(START)
		fit_pump(c)
	var paths := search(START)
	assign(c,town,paths,ordinary)
	return paths

func fit_pump(c):
	var guild: bool = c.built[0]==c.built[1]
	pump = [c.built[0],3 if guild else c.built[1]]
	measure = 2 if guild else 1

# Every crew needs a reserve in all three towns. Put the largest share
# at the drill site so the three orders can never have the same answer.
func assign_drill(index: int,paths: Dictionary):
	job = index
	tanks = START.duplicate()
	runs = 0
	source = -1
	pending = -1
	hint = -1
	var site := index-3
	var best := [999]
	for at in paths:
		if at[site]<=at[(site+1)%3] or at[site]<=at[(site+2)%3] or not at[(site+1)%3] or not at[(site+2)%3]: continue
		var distance: int = paths[at][0]
		var score := [absi(distance-(6+site)),-at[site],at[3]]
		if score<best:
			best = score
			target = distance
			goal = at.duplicate()
	assert(best!=[999])

func set_limits(c):
	limits = BASE.duplicate()
	limits.append(13)
	for site in c.built: limits[site] += 1

func assign(c,town: int,paths: Dictionary,ordinary := {}):
	set_limits(c)
	job = town
	tanks = START.duplicate()
	var seed_index := town
	for site in c.built:
		seed_index = 3*seed_index+site
	for other in prior: seed_index = 3*seed_index+other
	var options := []
	var depth := 5+prior.size()
	var best_score := 999
	for at in paths:
		if at[town]<limits[town]/2 or at.slice(0,3).min()==0: continue
		var length: int = paths[at][0]
		# Prefer a request that rewards the new connection at par.
		var score := 2*absi(length-depth)+int(ordinary.has(at) and ordinary[at][0]<=length)
		if score<best_score:
			best_score = score
			target = length
			options.clear()
		if score==best_score and length==target: options.append(at)
	goal = options[seed_index%options.size()].duplicate()
	runs = 0
	source = -1
	pending = -1
	hint = -1

func restore(c,data):
	if not data is Array or data.size() not in [5,6,7,8] or c.built.size()!=9 or c.winter.supplied.size()!=3 or not c.outings.count(): return
	if data.size()>=6 and (not data[5] is int or data[5] not in range(8)): return
	if not data[0] is Array or data[0].size()>3: return
	for town in data[0]:
		if not town is int or town not in range(3) or data[0].count(town)!=1: return
	if not data[4] is Array or data[4].size()!=3: return
	var check = get_script().new()
	# Keep the original tank puzzle for completed and active pre-pump jobs.
	if data.size()>=6: check.original_jobs = data[5]
	else:
		for town in data[0]: check.original_jobs |= 1<<town
		if data[1] is int and data[1] in range(3): check.original_jobs |= 1<<data[1]
	for i in 3:
		var best = data[4][i]
		if not best is int or best<0 or (best>0)!=(i in data[0]): return
		if best:
			check.served = data[0].duplicate()
			check.prepare(c,i)
			if best<check.target: return
			check.gold[i] = best==check.target
	original_jobs = check.original_jobs
	served = data[0].duplicate()
	records = data[4].duplicate()
	gold = check.gold.duplicate()
	if data.size()>=7 and served.size()==3 and data[6] is Array and data[6].size()==3:
		check.served = served.duplicate()
		var drill_paths: Dictionary = check.prepare(c,3)
		for i in 3:
			var result = data[6][i]
			if not result is int or result<=0: continue
			check.assign_drill(i+3,drill_paths)
			if result<check.target: continue
			drills[i] = result
			medals[i] = result==check.target
	var jobs := 6 if served.size()==3 and data.size()>=7 else 3
	if jobs==6 and data.size()==8 and c.plans.links and data[7] is Array and data[7].size()==3:
		jobs = 9
		check.served = served.duplicate()
		check.prior = served.duplicate()
		check.set_limits(c)
		check.fit_pump(c)
		check.wells.fit(c)
		var routes: Dictionary = check.search(START)
		var plain: Dictionary = check.search(START,[],false)
		for i in 3:
			var record = data[7][i]
			if not record is int or record<=0: continue
			check.wells.assign(check,i,routes,plain)
			if record<check.target: continue
			wells.best[i] = record
			wells.gold[i] = record==check.target
	if not data[1] is int or data[1] not in range(jobs): return
	if not data[2] is Array or data[2].size()!=4 or not data[3] is int or data[3]<0: return
	for level in data[2]:
		if not level is int or level not in range(14): return
	var paths := prepare(c,data[1])
	if data[2]==goal or not paths.has(data[2]) or paths[data[2]][0]>data[3]:
		job = -1
		tanks = []
		return
	tanks = data[2].duplicate()
	runs = data[3]

func arrive(c,actual: int,notes: Array):
	if job<0 or pending<0: return
	var move := pending
	pending = -1
	if actual!=line(c,move): return
	var a := (move%16)/4
	var next := step(tanks,move)
	if not next: return
	runs += 1
	c.report = "%s → %s    •    "%[NAMES[a],NAMES[move%4]]+barrels(tanks[a]-next[a])
	if move>=64: c.report = "Road cistern    •    "+wells.caption(self,move)
	elif move>=48: c.report += "    /    "+("Guild pump" if measure==2 else "Co-op pump")
	notes.append(c.report)
	tanks = next
	hint = -1
	source = -1
	if tanks==goal and job>=6:
		var site := job-6
		wells.complete(self,site)
		c.report = JOBS[job]+"    •    +$%d freight"%wells.bonus(site)+("    •    Gold" if runs==target else "")
		notes.append(c.report+"    /    %d trains"%runs)
		notes.append(LETTERS[job])
		job = -1
		tanks = []
		runs = 0
	elif tanks==goal and brigade>=0:
		var site := job-3
		if not drills[site] or runs<drills[site]: drills[site] = runs
		medals[site] = drills[site]==target
		c.report = JOBS[job]+"    •    +$%d freight"%drill_fee(site)+("    •    Gold" if runs==target else "")
		notes.append(c.report+"    /    %d trains"%runs)
		notes.append(LETTERS[job])
		brigade = -1
		job = -1
		tanks = []
		runs = 0
	elif tanks==goal:
		var first := not served
		if job not in served: served.append(job)
		if not records[job] or runs<records[job]: records[job] = runs
		gold[job] = records[job]==target
		c.report = JOBS[job]+("    •    Metered local opened" if first else "    •    Delivered")+("    •    Gold" if runs==target else "")
		notes.append(c.report+"    /    %d trains"%runs)
		notes.append(LETTERS[job])
		job = -1
		tanks = []
		runs = 0

func start(ui,town: int):
	var c = ui.s.council
	if job>=0 or town not in range(3 if served.size()<3 else 9 if c.plans.links else 6) or not available(c): return
	prepare(c,town)
	ui.game.store_progress()
	ui.open("water_trains")

func drive(ui,move: int):
	if job<0 or not step(tanks,move) or ui.s.done&3: return
	pending = move
	ui.chapter.board.choose(ui,line(ui.s.council,move))
	if not ui.game.driver: pending = -1

func key(ui,keycode: int):
	if job<0: return
	if keycode==KEY_H:
		hint = search(tanks,goal)[goal][1]
		source = (hint%16)/4
	elif keycode==KEY_Z:
		source = -1
		hint = -1
	elif keycode==KEY_B and source in pump:
		drive(ui,pump_move(source))
		return
	elif keycode==KEY_M and prior and source in [3,prior[0]]:
		drive(ui,28+served[0] if source==3 else 19+4*served[0])
		return
	elif source==3 and wells.loads and keycode in range(KEY_1,KEY_6+1):
		var slot := keycode-KEY_1
		if slot<wells.loads.size(): drive(ui,wells.loads.keys()[slot])
		return
	elif keycode>=KEY_1 and keycode<=KEY_4:
		var i := keycode-KEY_1
		if source<0:
			if not tanks[i]: return
			source = i
		elif source==i:
			source = -1
			hint = -1
		else:
			drive(ui,4*source+i)
			return
	else: return
	ui.open("water_trains")

func barrels(n: int) -> String:
	return "1 barrel" if n==1 else "%d barrels"%n

func fire_page(ui):
	var c = ui.s.council
	if served.size()!=3 or job>=0: return
	ui.heading("Volunteer brigade    /    %d of 3 drills"%(3-drills.count(0)))
	ui.copy(NAMES[c.winter.supplied.front()]+" received the first winter freight and kept the hose wagon. Every full transfer must start or end there. The meter and pump can take other routes.")
	ui.label(ui.sheet,"Meter at "+NAMES[served[0]]+"    •    "+promise(c.built),16,ui.GREEN,true)
	ui.copy("Each drill unlocks a volunteer coach in Last coach (B) and earns $2 extra on local freight, or $3 for gold.")
	for i in 3:
		ui.copy(LETTERS[i+3] if drills[i] else REQUESTS[i+3])
		var title: String = "%d    "%(i+1)+NAMES[i]+"    /    "+JOBS[i+3]
		if i==c.winter.volunteer: title += "    ★"
		if drills[i]: title += "    •    Best %d    •    +$%d"%[drills[i],drill_fee(i)]+("    •    Gold" if medals[i] else "")
		ui.button(ui.sheet,title,start.bind(ui,i+3),ui.INK if drills[i] else ui.RED if i==c.winter.volunteer else ui.GREEN)
	ui.button(ui.sheet,"Esc    Back to summer water",ui.open.bind("water_trains"),ui.INK)

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",5)
	if job<0:
		ui.heading("Summer water trains    /    %d of 3"%served.size())
		ui.copy("Each work adds one barrel of storage. Finish in the fewest trains for gold and $2 extra per freight booking.")
		ui.copy("The first town gets a metered local and $5 per freight booking. Others earn $2. Choose "+NAMES[c.outings.sponsor]+" for a mail clerk or another town for a second route and post riders." if not served else NAMES[served[0]]+" keeps the metered local. It can move just one barrel to or from the depot.")
		if original_jobs!=7: ui.label(ui.sheet,("After one delivery    •    " if not served else "")+promise(c.built),16,ui.GREEN,true)
		for i in 3:
			var title: String = JOBS[i]+"    /    "+NAMES[i]+"    •    %d barrels"%(BASE[i]+c.built.count(i))
			ui.copy(LETTERS[i] if i in served else REQUESTS[i])
			if i in served:
				title = NAMES[i]+"    /    Replay    •    Best %d    •    +$%d"%[records[i],fee(i)]+("    •    Gold" if gold[i] else "")
			var b: Button = ui.button(ui.sheet,title,start.bind(ui,i),ui.INK if i in served else ui.GREEN)
			b.custom_minimum_size.x = 607
		if served.size()==3:
			var extras := HBoxContainer.new()
			ui.sheet.add_child(extras)
			if c.plans.links: ui.button(extras,"R    Road cisterns    /    %d of 3"%(3-wells.best.count(0)),ui.open.bind("road_cisterns"),ui.GREEN)
			ui.button(extras,"F    Volunteer brigade    /    %d of 3 drills    •    Base in "%(3-drills.count(0))+NAMES[c.winter.supplied.front()],ui.open.bind("fire_drills"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not served: ui.button(ui.sheet,"A    Compare autumn mail routes",ui.open.bind("meter_forecast"),ui.RED)
		ui.button(ui.sheet,"Back to council",ui.open.bind("council"),ui.INK)
		return
	ui.heading(JOBS[job]+"    /    "+("1 train" if runs==1 else "%d trains"%runs))
	ui.copy(REQUESTS[job]+(" Replay uses the original tanks before the valve opened." if job in served and not prior else ""))
	if wells.loads:
		ui.copy("Pick a train and stage pair. Both towns must have room for their share." if source==3 else "4    Split a depot load. Other tanks pour until empty or full. Match the gold marks.")
	elif brigade>=0: ui.copy("Match the gold marks. Full transfers must touch "+NAMES[brigade]+". M meters one barrel on the "+NAMES[served[0]]+" local. B uses the pump.")
	else: ui.copy("Match all four gold marks. Pick a source, then a destination to drive. Water flows until the source is empty or the destination is full.")
	if prior and not pump: ui.label(ui.sheet,"Original request    •    Before the pump opened",16,ui.GREEN,true)
	if pump: ui.label(ui.sheet,promise(c.built),16,ui.GREEN,true)
	var gauges := preload("res://tank_gauges.gd").new()
	gauges.board = self
	ui.sheet.add_child(gauges)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var split: bool = source==3 and not wells.loads.is_empty()
	if split: wells.choices(ui,self,gauges)
	for i in (0 if split else 4):
		var title := "Take from here"
		var blocked: bool = not tanks[i]
		var move := 4*source+i
		if source>=0:
			blocked = false
			if source==i: title = "Cancel"
			else:
				var after := step(tanks,move)
				blocked = not after
				title = "Via brigade" if blocked and brigade>=0 and brigade not in [source,i] else "Full" if blocked else "Drive    •    "+barrels(after[i]-tanks[i])
		var b: Button = ui.button(row,"%d    %s\n%s"%[i+1,NAMES[i],title],key.bind(ui,KEY_1+i),ui.RED if source>=0 and move==hint else ui.GREEN)
		b.custom_minimum_size.x = 174
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = blocked
		if source>=0 and (move==hint or (hint<0 and i==source)): b.name = "TransferFocus"
		if source>=0 and source!=i and not blocked: gauges.link(b,move)
	var valves := HBoxContainer.new()
	ui.sheet.add_child(valves)
	if split:
		var cancel: Button = ui.button(valves,"Z    Cancel",key.bind(ui,KEY_Z),ui.INK)
		if hint<0: cancel.name = "TransferFocus"
	if prior and source in [3,prior[0]]:
		var move: int = 28+served[0] if source==3 else 19+4*served[0]
		if step(tanks,move):
			var valve: Button = ui.button(valves,"M    Meter one to "+NAMES[move%4],key.bind(ui,KEY_M),ui.RED if move==hint else ui.GREEN)
			valve.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if move==hint: valve.name = "TransferFocus"
			gauges.link(valve,move)
	if source in pump:
		var move := pump_move(source)
		if step(tanks,move):
			var valve: Button = ui.button(valves,"B    Pump "+barrels(measure)+" to "+NAMES[move%4],key.bind(ui,KEY_B),ui.RED if move==hint else ui.GREEN)
			valve.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if move==hint: valve.name = "TransferFocus"
			gauges.link(valve,move)
	var status := "Gold in %d trains    •    "%target+("Hover or focus to preview    •    Z cancels" if source>=0 else "Choose a tank with water")
	if hint>=64: status = "Split the load    •    "+wells.caption(self,hint)
	elif hint>=0: status = "Try "+c.NAMES[line(c,hint)]+"    /    "+NAMES[source]+" → "+NAMES[hint%4]+("    •    Pump "+barrels(measure) if hint>=48 else "    •    Meter one" if hint>=16 else "")
	ui.label(ui.sheet,status,17,ui.RED,true)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	ui.button(tools,"H    Suggest a move",key.bind(ui,KEY_H),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(tools,"Back to council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Compare first deliveries without moving the actual meter or opening an
# office. Tour connections in this preview are the ones earned so far.
func mail_costs(c) -> Array:
	var trial = c.get_script().new()
	trial.home = c.home
	trial.built = c.built.duplicate()
	trial.winter.supplied = c.winter.supplied.duplicate()
	trial.outings.sponsor = c.outings.sponsor
	c.mail.copy_freight(c,trial)
	trial.outings.panels = c.outings.panels
	trial.outings.signers = c.outings.signers.duplicate()
	trial.mail.seals = c.mail.seals.duplicate()
	trial.outings.cards.mailed = c.outings.cards.mailed.duplicate()
	trial.shift.school.crews = c.shift.school.crews
	var costs := []
	for town in 3:
		trial.water.served = [town]
		var row := []
		for office in 3: row.append(trial.mail.forecast(trial,office))
		costs.append(row)
	return costs

func meter_page(ui):
	var c = ui.s.council
	var host: int = c.outings.sponsor
	var costs := mail_costs(c)
	ui.heading("First water delivery    /    Autumn mail")
	ui.copy(c.NAMES[host]+" hosted the first outing. Give it the meter and a clerk rides through trains from there, stamping the destination local too. Supply another town for two departures and post riders who can earn Midnight wire crews.")
	ui.copy("Each column shows the fewest trains for all three mail jobs if that town opens the night office. Green marks the best meter in each column with today’s routes.")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",12)
	ui.sheet.add_child(grid)
	for title in ["Water first","Red Bluff","Cottonwood","Silver Bend"]:
		ui.label(grid,title,17,ui.INK,true).custom_minimum_size.x = 173
	for town in 3:
		var b = ui.button(grid,"%d    "%(town+1)+c.NAMES[town],start.bind(ui,town),ui.RED if town==host else ui.INK)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for office in 3:
			var best: int = mini(costs[0][office],mini(costs[1][office],costs[2][office]))
			var value: int = costs[town][office]
			var card = ui.panel(grid,ui.GREEN if value==best else "655541",10)
			ui.label(card,"%d trains"%value+("   ✓" if value==best else ""),17,ui.CREAM,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.copy("Choose a numbered town to start its water job. The first delivery fixes your meter. You choose the night office in autumn.")
	ui.button(ui.sheet,"Esc    Back to water requests",ui.open.bind("water_trains"),ui.INK)
