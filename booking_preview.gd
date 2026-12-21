extends HBoxContainer

# A second ticket is only a suggestion until the player books both.
# Keep an existing ticket in the opposite slot, including split deliveries.
const WORK := [
	["Canyon road","Ortega home","Gazette press"],
	["Corral","Schoolhouse","Orchard"],
	["Bandstand","Fountain","Clinic"]
]
var ui
var kind: int
var picks := []
var inset := preload("res://charter_map.gd").new()
var selected := -1
var pair := [-1,-1]
var receipt: Label
var outcome: Label
var doubles := []
var income: Label
var project: Label
var links := []

func build(desk, car: int):
	ui = desk
	kind = car
	var s = ui.s
	var other: int = s.manifest[1-kind]
	add_theme_constant_override("separation",22)
	var left := VBoxContainer.new()
	add_child(left)
	left.custom_minimum_size.x = 548
	left.add_theme_constant_override("separation",8)
	var prompt := "Pick a town for one car or choose Both for a matching pair. Point at a row or use ↑ and ↓ to preview both fares."
	if other>=0:
		prompt = "%s already booked for %s. Point at a row or use ↑ and ↓ to preview the full train."%[s.TASKS[1-kind],s.TOWNS[other]]
	if s.Orders.active(s):
		prompt = "Send the priority car first for $6, then the other for $9. A pair marked “with” earns $14 together."
		if other>=0: prompt = "%s to %s booked. Check tomorrow’s store orders before choosing the other car."%[s.TASKS[1-kind],s.TOWNS[other]]
	var info = ui.label(left,prompt,17,ui.INK)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var siding_button: Button
	if kind==1 and s.siding.open(s):
		var offer := "Pull a car    /    2    •    +$%d bonus    •    %d cars left"%[s.siding.premium(),s.siding.left()]
		siding_button = ui.button(left,offer,ui.open.bind("siding"),ui.RED)
	for i in 3:
		var town: String = s.TOWNS[i]
		var line := "%s     •     %s     +$%d"%[town,s.request(kind,i),s.fare(kind,i)]
		var count: int = mini(s.stamps[i],3)
		var row := HBoxContainer.new()
		left.add_child(row)
		var key: Button = ui.button(row,line,ui.reserve.bind(kind,i))
		key.size_flags_horizontal = SIZE_EXPAND_FILL
		key.focus_entered.connect(preview.bind(i))
		key.mouse_entered.connect(key.grab_focus)
		picks.append(key)
		if other<0:
			var both: Button = ui.button(row,"Both   +$%d"%s.pair_quote(i,i),commit.bind(i),ui.RED)
			both.focus_entered.connect(preview.bind(i))
			both.mouse_entered.connect(both.grab_focus)
			key.focus_neighbor_right = key.get_path_to(both)
			both.focus_neighbor_left = both.get_path_to(key)
			doubles.append(both)
		var caption := "All three requests filled"
		if count<3:
			var need := "Both cars needed"
			if s.charter.held[i]==s.charter.PEOPLE: need = "Needs freight"
			if s.charter.held[i]==s.charter.GOODS: need = "Needs passengers"
			caption = WORK[i][count]+"    •    "+need
		if s.Orders.active(s) and count<3: caption = "Order    /    "+s.Orders.caption(s,i)
		if kind==0 and s.level<2: caption += "    •    "+ui.game.Bank.NAMES[i]
		ui.label(left,"    %d / 3    •    %s"%[count,caption],15,ui.INK)
	links.append_array(picks)
	links.append_array(doubles)
	if siding_button: links.append(siding_button)
	var right := VBoxContainer.new()
	add_child(right)
	right.add_theme_constant_override("separation",8)
	right.custom_minimum_size.x = 466
	inset.title = ui.title_font
	right.add_child(inset)
	receipt = ui.label(right,"",16,ui.RED,true)
	outcome = ui.label(right,"",16,ui.INK)
	outcome.custom_minimum_size.y = 48
	outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ledger := VBoxContainer.new()
	ui.panel(right,ui.GREEN,9).add_child(ledger)
	income = ui.label(ledger,"",16,ui.HONEY)
	project = ui.label(ledger,"",15,ui.CREAM)
	if kind==1 and s.scales.next(s)>=0:
		links.append(ui.button(left,"Freight scales    /    Y    •    %d of 9 labels"%s.scales.count(),ui.open_scales))
	var actions := HBoxContainer.new()
	left.add_child(actions)
	if false in ui.line_plan.opened(s):
		links.append(ui.button(actions,"Open a line    /    L",ui.line_plan.start.bind(ui)))
	ui.loading_view = ui.button(actions,ui.loading_caption(),ui.toggle_loading,ui.INK)
	ui.loading_view.size_flags_horizontal = SIZE_EXPAND_FILL
	links.append(ui.loading_view)
	links.append(ui.button(actions,"Back",ui.close,ui.INK))

func preview(i: int):
	if not is_visible_in_tree() or selected==i: return
	selected = i
	var s = ui.s
	var other: int = s.manifest[1-kind]
	pair[kind] = i
	pair[1-kind] = i if other<0 else other
	var p: int = pair[0]
	var f: int = pair[1]
	inset.project(s,s,p,f,false)
	var future = s.next_day(3*p+f)
	receipt.text = "Coach to %s    /    Freight to %s"%[s.TOWNS[p],s.TOWNS[f]]
	var lines := []
	for town in 3:
		var result: int = s.charter.after(s,town,p,f)
		if result==s.charter.held[town]: continue
		var name_text: String = s.TOWNS[town]
		if result==s.charter.COMPLETE:
			var work: String = WORK[town][s.stamps[town]]
			var opening := "    •    New line" if inset.routes[town]==inset.NEW else ""
			lines.append("%s    +1 stamp    •    %s%s"%[name_text,work,opening])
		else:
			lines.append(name_text+(" needs freight next" if result==s.charter.PEOPLE else " needs passengers next"))
	if not lines: lines.append("Regular fares only. No new stamps.")
	elif lines.size()==1 and other<0: lines.append(("Freight" if kind==0 else "Passengers")+"    /    "+s.request(1-kind,i))
	var next: String = s.Orders.upcoming(s,p,f)
	if next: lines.append(next)
	outcome.text = "\n".join(lines)
	income.text = "Train +$%d    /    $%d after arrival"%[future.funds-s.funds,future.funds]
	var joint: int = s.Orders.together(s,p,f)
	if joint: income.text += "    •    $%d pair included"%joint
	var name_text: String = s.PROJECTS[s.level]
	var cost: int = s.COSTS[s.level]
	if future.ready_to_build():
		project.text = "Build %s in Town    •    $%d left"%[name_text,future.funds-cost]
	else:
		var missing := 0
		for count in future.stamps: missing += maxi(0,s.level-count)
		var needs := []
		if missing: needs.append("%d more stamp%s"%[missing,"" if missing==1 else "s"])
		if future.funds<cost: needs.append("$%d more"%(cost-future.funds))
		if future.needs_stops(): needs.append("%d lamps via First rides"%future.lamps_left().size())
		project.text = name_text+" needs "+" and ".join(needs)

func link_rows():
	if not doubles: return
	for i in 2:
		doubles[i].focus_neighbor_bottom = doubles[i].get_path_to(doubles[i+1])
		doubles[i+1].focus_neighbor_top = doubles[i+1].get_path_to(doubles[i])
	picks[2].focus_neighbor_bottom = picks[2].get_path_to(links[6])
	doubles[0].focus_neighbor_top = doubles[0].get_path_to(links[-1])

func commit(i: int):
	if not is_visible_in_tree() or ui.game.moving or ui.s.manifest[1-kind]>=0: return
	preload("res://planner.gd").reserve_plan(ui,i*4,-1,false)
