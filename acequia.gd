extends "res://water_trains.gd"

const PROJECTS := [
	["The brick kiln","The school garden","The cottonwoods"],
	["A fire cistern","The gristmill","The washhouse"],
	["Bridge mortar","A peach nursery","The river walk"]
]
const REPLIES := [
	["Marta stamps the first red brick with the date.","The children take home radishes with the leaves still on.","The saplings throw their first shade across the stage door."],
	["The bucket line reaches the forge in half the time.","Inés grinds a sack of corn for every family on the ditch.","Clean sheets fly like signal flags above the river."],
	["The last arch holds. The masons take the first train across.","Inés sends a peach stone home with every passenger.","Mr. Bell leads a procession down the shaded bank."]
]
var hub := -1
var candidate := -1
var gate := -1
var best := [0,0,0,0,0,0,0,0,0]
var targets := []
var depths := []
var outlets := []
var night := preload("res://night_gates.gd").new()
var rail_only := {}

func title(index: int) -> String:
	return night.title(index-9) if index>=9 else PROJECTS[index/3][index%3]

func gates() -> Array:
	return [-1,outlets[0]] if night.mode==1 else [-1]+outlets

func unlocked(c) -> bool:
	return c.midnight.visits.size()==9

func price(c,town: int) -> int:
	return 420-40*c.built.count(town)-(40 if c.water.wells.best[town] else 0)

func count() -> int:
	return 9-best.count(0)

func fee(town: int) -> int:
	if hub<0: return 0
	var n := 0
	for i in 3:
		if best[i*3+town]: n += 1
	return n*(2 if town==hub else 1)+night.fee(town)

func buy(s,town: int) -> bool:
	var c = s.council
	if not unlocked(c) or not c.finished() or hub>=0 or town not in range(3) or s.funds<price(c,town): return false
	s.funds -= price(c,town)
	hub = town
	layout(c)
	return true

# Low five bits use the same wagon and metered local as the summer jobs.
# The upper bits select a downstream town for the single gravity barrel.
func step(at: Array,move: int) -> Array:
	var after := super.step(at,move%32)
	var to := move/32-1
	if not after or to<0: return after
	if night.mode>=0:
		return after if night.apply_gate(self,after,to) and after!=at else []
	if to==hub or to>2 or not after[hub] or after[to]>=limits[to]: return []
	after[hub] -= 1
	after[to] += 1
	return after if after!=at else []

func rail(at: Array,move: int) -> Array:
	return super.step(at,move%32)

func moves() -> Array:
	var regular := super.moves()
	var result := regular.duplicate()
	for i in gates().slice(1):
		for code in regular: result.append(code+32*(i+1))
	return result

func layout(c):
	night.setup(c)
	set_limits(c)
	prior = [c.water.served.front()]
	outlets = []
	rail_only = search(START)
	outlets = [(hub+1)%3,(hub+2)%3]
	var paths := search(START)
	targets = []
	depths = []
	var seed: int = hub+3*prior[0]
	for town in c.built+c.midnight.visits: seed = (seed*5+town)%1000003
	for i in 9:
		var options := []
		var score := -999
		for at in paths:
			if at in targets or at.slice(0,3).min()==0: continue
			var depth: int = paths[at][0]
			if depth<3 or (rail_only.has(at) and rail_only[at][0]<=depth): continue
			var rank: int = -10*absi(depth-(4+i/3))+mini(at[i%3],limits[i%3]/2)
			if rank>score:
				score = rank
				options = []
			if rank==score: options.append(at)
		var chosen: Array = options[seed%options.size()]
		targets.append(chosen)
		depths.append(paths[chosen][0])
		seed = (seed*7+i)%1000003

func begin_job(index: int):
	if not allowed(index): return
	if index>=9:
		var row := index-9
		night.prepare(self,row)
		night.mode = night.leads[row]
		goal = night.goals[row]
		target = night.pars[row]
	else:
		night.mode = -1
		goal = targets[index]
		target = depths[index]
	job = index
	tanks = START.duplicate()
	runs = 0
	clear_selection()

func clear_selection():
	source = -1
	gate = -1
	hint = -1
	pending = -1

func allowed(index: int) -> bool:
	if hub<0 or index not in range(12): return false
	return index/3<=count()/3 if index<9 else count()>=3*(index-8)

func pack() -> Array:
	var data := [hub,best,job,tanks,runs]
	if job>=9 or night.best.max(): data.append(night.best)
	return data

func restore(c,data):
	if not unlocked(c) or not data is Array or data.size() not in [5,6]: return
	if not data[0] is int or data[0] not in range(3) or not data[1] is Array or data[1].size()!=9: return
	hub = data[0]
	layout(c)
	for i in 9:
		var n = data[1][i]
		if i/3<=count()/3 and n is int and n>=depths[i] and n<=1000000: best[i] = n
	if data.size()==6: night.restore(self,data[5])
	if not data[2] is int or not allowed(data[2]) or (data[2]>=9 and data.size()!=6): return
	if not data[3] is Array or data[3].size()!=4 or not data[4] is int or data[4]<0 or data[4]>1000000: return
	for value in data[3]:
		if not value is int or value not in range(14): return
	begin_job(data[2])
	var paths := search(START,data[3])
	if data[3]==goal or not paths.has(data[3]) or paths[data[3]][0]>data[4]:
		job = -1
		tanks = []
		night.mode = -1
		return
	tanks = data[3].duplicate()
	runs = data[4]

func arrive(c,actual: int,notes: Array):
	if job<0 or pending<0: return
	var move := pending
	pending = -1
	if actual!=line(c,move): return
	var after := step(tanks,move)
	if not after: return
	tanks = after
	runs += 1
	clear_selection()
	c.report = title(job)+"    •    "+night.flow(self,move/32-1)
	notes.append(c.report)
	if tanks!=goal: return
	var scores: Array = night.best if job>=9 else best
	var slot := job-9 if job>=9 else job
	var town := night.mode if job>=9 else job%3
	if not scores[slot] or scores[slot]>runs: scores[slot] = runs
	c.report = title(job)+("    •    Gold" if runs==target else "    •    Complete")+"    /    +$%d freight at "%fee(town)+NAMES[town]
	notes.append(night.REPLIES[slot][town] if job>=9 else REPLIES[job/3][town])
	night.mode = -1
	notes.append(c.report)
	job = -1
	tanks = []
	runs = 0

func choose(ui,town: int):
	candidate = town
	ui.open("acequia")

func fund(ui):
	if buy(ui.s,candidate):
		ui.game.store_progress()
		ui.game.refresh()
		choose(ui,-1)

func start(ui,index: int):
	if job>=0 or not ui.s.council.finished(): return
	begin_job(index)
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("acequia")

func set_gate(ui,town: int):
	gate = town
	hint = -1
	ui.open("acequia")

func key(ui,code: int):
	if job<0: return
	if code==KEY_H:
		hint = search(tanks,goal)[goal][1]
		source = (hint%16)/4
		gate = hint/32-1
	elif code==KEY_Z: clear_selection()
	elif code==KEY_G:
		set_gate(ui,gates()[(gates().find(gate)+1)%gates().size()])
		return
	elif code==KEY_M and source in [3,prior[0]]:
		drive(ui,(28+prior[0] if source==3 else 19+4*prior[0])+32*(gate+1))
		return
	elif code-KEY_1 in range(4):
		var i := code-KEY_1
		if source<0:
			if not tanks[i]: return
			source = i
		elif source==i: clear_selection()
		else:
			drive(ui,4*source+i+32*(gate+1))
			return
	else: return
	ui.open("acequia")

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	if hub<0:
		ui.heading("The acequia    /    A ditch for the valley")
		ui.copy("The storm filled the old cistern. The neighbours offer to dig a shared irrigation ditch if the railway pays for a headgate.")
		ui.copy("Choose one permanent source. After each water train, you can send one barrel from there to either neighbour. Water never runs back uphill.")
		ui.label(ui.sheet,"Treasury    $%d    •    Each local work saves $40 on construction"%ui.s.funds,17,ui.GREEN,true)
		for town in 3:
			var label := "    •    Cistern saves $40" if c.water.wells.best[town] else ""
			var b = ui.button(ui.sheet,"%s    /    %d works    /    $%d"%[NAMES[town],c.built.count(town),price(c,town)]+label,choose.bind(ui,town),ui.RED if candidate==town else ui.GREEN)
			b.custom_minimum_size.x = 624
		if candidate>=0:
			var cost := price(c,candidate)
			ui.copy(NAMES[candidate]+" feeds "+NAMES[(candidate+1)%3]+" and "+NAMES[(candidate+2)%3]+". Each project raises local freight income by $2 here or $1 in a downstream town.")
			var b = ui.button(ui.sheet,"Build permanently at "+NAMES[candidate]+"    /    $%d left"%(ui.s.funds-cost) if ui.s.funds>=cost else "Earn $%d more to build"%(cost-ui.s.funds),fund.bind(ui),ui.RED)
			b.disabled = ui.s.funds<cost
		else: ui.copy("Select a town to review the route and the freight income before you spend.")
	elif job<0:
		ui.heading("The acequia    /    %d of 9 projects"%count())
		if count()==9:
			ui.copy("The whole valley shares water from "+NAMES[hub]+". All nine works are earning freight. Visit a card to read its reply or replay for gold.")
		else:
			ui.copy(NAMES[hub]+" feeds both neighbours. Finish all three projects in a row to open the next. Replay any project for gold.")
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for town in 3:
			var heading = ui.label(row,NAMES[town]+"   +$%d"%fee(town),17,ui.GREEN,true)
			heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var grid := GridContainer.new()
		grid.columns = 3
		ui.sheet.add_child(grid)
		for i in 9:
			var locked := i/3>count()/3
			var status := "Waiting" if locked else "Gold in %d trains"%depths[i]
			if best[i]: status = ("Gold" if best[i]==depths[i] else "Replay")+"    •    Best %d"%best[i]
			var b = ui.button(grid,PROJECTS[i/3][i%3]+"\n"+status,start.bind(ui,i),ui.INK if best[i] else ui.GREEN)
			b.custom_minimum_size.x = 232
			b.disabled = locked
			if best[i]:
				b.tooltip_text = REPLIES[i/3][i%3]
				if c.report.begins_with(PROJECTS[i/3][i%3]) and c.report.contains("freight at"):
					ui.copy(b.tooltip_text)
		ui.copy(c.report if c.report.contains("freight at") else "Each project raises freight income in its town. Projects in "+NAMES[hub]+" add $2 each. Others add $1 each.")
	else:
		ui.heading(title(job)+"    /    "+NAMES[night.mode if job>=9 else job%3])
		if job>=9:
			ui.copy(night.TOOLS[night.mode]+"    /    Headgate at "+NAMES[hub]+". After unloading, leave the gate closed or use the crew. "+night.RULES[night.mode])
		else:
			ui.copy("Match the four gold marks. Set the gate, then choose a source and destination. The train moves as much as fits. An open gate then sends one barrel from "+NAMES[hub]+" to the chosen town.")
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in gates():
			var title: String = night.flow(self,i)
			ui.button(row,("G    •    " if gate==i else "")+title,set_gate.bind(ui,i),ui.RED if gate==i else ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var gauges := preload("res://tank_gauges.gd").new()
		gauges.board = self
		ui.sheet.add_child(gauges)
		row = HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in 4:
			var move := 4*source+i+32*(gate+1)
			var title := "Take from here"
			var blocked: bool = not tanks[i]
			if source>=0:
				blocked = false
				if source==i: title = "Cancel"
				else:
					blocked = not step(tanks,move)
					title = "No transfer" if blocked else "Drive    •    "+barrels(rail(tanks,move)[i]-tanks[i])
			var b = ui.button(row,"%d    %s\n%s"%[i+1,NAMES[i],title],key.bind(ui,KEY_1+i),ui.RED if hint>=0 and hint==move else ui.GREEN)
			b.custom_minimum_size.x = 180
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = blocked
			if source>=0 and (hint==move or (hint<0 and i==source)): b.name = "TransferFocus"
			if source>=0 and source!=i and not blocked: gauges.link(b,move)
		if source in [3,prior[0]]:
			var move: int = (28+prior[0] if source==3 else 19+4*prior[0])+32*(gate+1)
			if step(tanks,move):
				var b = ui.button(ui.sheet,"M    Meter one barrel to "+NAMES[move%4],key.bind(ui,KEY_M),ui.RED if hint==move else ui.GREEN)
				if hint==move: b.name = "TransferFocus"
				gauges.link(b,move)
		var tip: String = "G cycles gates    •    Z clears" if hint<0 else "Try "+NAMES[source]+" → "+NAMES[hint%4]+("    •    Meter one" if hint%32>=16 else "")
		ui.label(ui.sheet,"%d trains    /    Gold in %d    •    "%[runs,target]+tip,17,ui.RED,true)
		ui.button(ui.sheet,"H    Suggest a move",key.bind(ui,KEY_H))
	if hub>=0 and job<0:
		var tools := HBoxContainer.new()
		ui.sheet.add_child(tools)
		if count()>=3: ui.button(tools,"N    Night gardens    %d/3"%(3-night.best.count(0)),ui.open.bind("night_gates"),ui.GREEN)
		ui.button(tools,"Visit the garden    /    %d blooms"%count(),visit.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(tools,"Back to council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else: ui.button(ui.sheet,"Back to council",ui.open.bind("council"),ui.INK)

func visit(ui):
	ui.close()
	var g = ui.game
	g.leave_porch()
	g.reset_view()
	g.focus = g.headgate.centre()
	g.yaw = .46
	g.pitch = .845
	g.distance = (8.76 if g.headgate.toys.selected>=0 else 7.49 if g.headgate.visitors.arms else 6.16)*clampf(1.68/g.get_viewport().get_visible_rect().size.aspect(),1.,1.9)
	g.update_view()
	ui.chapter.sync()

var plot := 0

func read_bed(ui,town: int):
	plot = town
	ui.open("garden_letters")

func letters(ui):
	ui.heading(NAMES[plot]+"    /    Station garden")
	ui.copy("The headgate stands here. Each bloom earns $2 on local freight." if plot==hub else "Water comes down from "+NAMES[hub]+". Each bloom earns $1 on local freight.")
	for row in 3:
		var i := row*3+plot
		var status := "Waiting" if row>count()/3 else "Ready to plant"
		if best[i]: status = ("Gold" if best[i]==depths[i] else "Best")+"    /    %d trains"%best[i]
		ui.label(ui.sheet,PROJECTS[row][plot]+"    •    "+status,18,ui.GREEN,true)
		if best[i]: ui.copy(REPLIES[row][plot])
	if night.fee(plot): ui.copy("Night gardens add another $%d per freight booking here."%night.fee(plot))
	var guests = ui.game.headgate.visitors
	if guests.arms.has(plot):
		ui.copy(guests.story(ui.s.council,plot))
		ui.button(ui.sheet,"Meet "+guests.PEOPLE[plot]+" in the garden",guests.portrait.bind(ui,plot),ui.GREEN)
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	for town in 3:
		var b = ui.button(links,NAMES[town],read_bed.bind(ui,town),ui.INK)
		b.disabled = town==plot
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Open projects",ui.open.bind("acequia"),ui.RED)
	ui.button(ui.sheet,"Back to garden",visit.bind(ui),ui.INK)
