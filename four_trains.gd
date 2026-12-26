extends RefCounted

# Replay the same four tickets against each unmodified home. No partner,
# stamps or freight already on the player's line enter the contest.
const PROJECTS := [[1,2,0],[2,0,1],[1,2,0]]
const BONUS := [2,1,0]
const PRIZES := ["1 hand","1 food","1 iron"]
const KEYS := [KEY_A,KEY_B,KEY_C]
var round_id := 0
var order := []
var reviewing := false
var results := []

func begin(ui):
	if ui.s.council.home>=0: return
	reviewing = false
	order.clear()
	round_id = 0
	ui.open("four_trains")

func evaluate(s):
	results.clear()
	for home in 3:
		var c = s.council.get_script().new()
		c.home = home
		var project: int = PROJECTS[round_id][home]
		var last := []
		for line in order:
			last = c.yield_for(line)
			c.arrive(s,c.LINES[line],[])
		var missing: Array = c.missing(project)
		results.append({"last":last,"stock":c.stock,"need":missing,"project":project,"power":c.power()})

func ready() -> int:
	return results.filter(func(r): return not r.need.max()).size()

func prize(guide) -> int:
	if not reviewing or guide.today or guide.route!=order or order.size()!=4 or ready()!=3: return -1
	if guide.town not in range(3) or guide.target!=PROJECTS[round_id][guide.town]: return -1
	return BONUS[round_id]

func review(ui,home: int):
	if ui.s.council.home>=0 or ready()!=3 or order.size()!=4: return
	var guide = ui.chapter.board.guide
	guide.prepare(ui,home)
	guide.today = false
	guide.target = PROJECTS[round_id][home]
	guide.sites.clear()
	guide.route = order.duplicate()
	reviewing = true
	ui.open("home_preview")

func key(ui,code: int):
	if ui.page!="four_trains" or ui.s.council.home>=0: return
	if code==KEY_ESCAPE:
		ui.open("council")
		return
	if code in KEYS:
		review(ui,KEYS.find(code))
		return
	if code==KEY_T:
		round_id = (round_id+1)%3
		order.clear()
	elif code==KEY_Z: order.pop_back()
	elif code==KEY_X: order.clear()
	elif code-KEY_1 in range(4):
		var line := code-KEY_1 if code!=KEY_4 else 3+round_id
		if line in order: order.erase(line)
		else: order.append(line)
	else: return
	ui.open("four_trains")

func page(ui):
	var s = ui.s
	var c = s.council
	evaluate(s)
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Four trains    /    "+c.NAMES[3+round_id])
	ui.copy("Supply all three railways with one timetable. Pick each train once. Pick it again to remove it. Use the rules after the night train, without a freight partner.")
	var tickets := HBoxContainer.new()
	ui.sheet.add_child(tickets)
	for i in 4:
		var line: int = i if i<3 else 3+round_id
		var slot := order.find(line)
		var title := "%d    %s"%[i+1,c.NAMES[line]]
		if slot>=0: title += "\nDeparts "+str(slot+1)
		else:
			var load := [0,0,0]
			for town in 3:
				if c.MASK[line]&(1<<town): load[town] = 2 if line<3 else 1
			title += "\n"+c.quantities(load)
		var ticket = ui.button(tickets,title,key.bind(ui,KEY_1+i),ui.INK if slot>=0 else ui.GREEN)
		ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var steps := []
	for line in order: steps.append(c.NAMES[line])
	ui.label(ui.sheet," → ".join(steps) if steps else "Choose the first departure",17,ui.RED,true)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",8)
	ui.sheet.add_child(grid)
	var won := ready()==3 and order.size()==4
	for home in 3:
		var r = results[home]
		var box := VBoxContainer.new()
		grid.add_child(box)
		box.custom_minimum_size.x = 264
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.label(box,c.NAMES[home],20,ui.INK,true)
		var hint: String = ["Run Red Bluff before the two-stop train for +3 at both stops.","After Cottonwood local, the next train skipping it gets +4 per stop.","Visit all three towns on single stops for +4 of every supply."][home]
		var rule = ui.label(box,hint,16,ui.INK)
		rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rule.custom_minimum_size.y = 64
		ui.label(box,"Last    +"+c.quantities(r.last) if order else "No deliveries yet",15,ui.GREEN,true)
		ui.label(box,"Build "+c.name_for(r.project),16,ui.RED,true)
		var cost: Array = c.price(r.project)
		for town in 3:
			var color = ui.GREEN if r.stock[town]>=cost[town] else ui.INK
			ui.label(box,"%s    %d / %d"%[c.GOODS[town].capitalize(),r.stock[town],cost[town]],16,color)
			ui.chapter.board.guide.stock_bar(ui,box,r.stock[town],cost[town])
		var label: String = "Ready" if not r.need.max() else "Need "+c.quantities(r.need)
		if not won:
			ui.label(box,label,16,ui.RED if r.need.max() else ui.GREEN,true)
			continue
		label = ["A","B","C"][home]+"    Review "+c.NAMES[home]
		var button = ui.button(box,label,review.bind(ui,home),ui.RED)

		button.add_theme_font_size_override("font_size",15)
		button.tooltip_text = r.power
	var message: String = "Review any home freely. Confirm a qualifying home for +"+PRIZES[round_id]+"." if won else "%d / 3 ready    •    Choose a home with a winning plan for +%s."%[ready(),PRIZES[round_id]]
	ui.label(ui.sheet,message,17,ui.GREEN,true)
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	for item in [["Z    Undo",KEY_Z],["X    Clear",KEY_X],["T    Next puzzle",KEY_T],["Esc    Compare homes",KEY_ESCAPE]]:
		ui.button(tools,item[0],key.bind(ui,item[1]),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
