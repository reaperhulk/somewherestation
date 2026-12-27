extends RefCounted

const Early = preload("res://early_services.gd")
var contest := preload("res://four_trains.gd").new()
var pair := preload("res://opening_pair.gd").new()
var today := false
const PHOTOS := ["iron","cotton","stage"]
const CROPS := [Rect2(52,20,480,225),Rect2(125,108,322,151),Rect2(73,5,464,217)]
const SPECIAL := [
	"Drive speed trials and fit No. 7 with new brakes or cylinders. Build racks to load steel at another town.",
	"Plant three rows of apples. Time the water trains and sell fresh fruit to open new loading routes.",
	"Cast three plays, then haul the scenery on tour. Each host changes which trains count as visits."
]
const INVITATIONS := [
	"Test locomotives and choose your fittings",
	"Grow apples and time deliveries to market",
	"Cast plays and take the company on tour"
]
const SHORT := ["Bluff","Cottonwood","Bend","Limited","Mail","Flyer"]
var town := -1
var target := -1
var route := []
# One instruction per train. -1 uses the regular forecast, 0 keeps
# the two-stop load and 1 exchanges it for the third town’s supply.
var orders := []
const Sisters = preload("res://sister_schedule.gd")
var sites := []
var guests := []
var winter_order := []
var volunteer := -1
var starts := []
var comparing := false
var proposed_load := -1

const LoadOffer = preload("res://first_load.gd")
const Projects = preload("res://booking_preview.gd")

# A practice timetable never books a train. This separate departure
# carries today's actual waybills and leaves the home decision open.
func project_ticket(s) -> int:
	if town not in range(3) or s.council.home>=0 or s.stamps[town]>=2: return -1
	if s.celebrated or s.level>=4 or s.done or s.reminder()>=0 or s.reminder(1)>=0: return -1
	if s.district.pledge>=0 or s.album.selected>=0 or s.letters.draft>=0 or s.introductions.invited>=0 or s.story_pin or s.parcels.handcar>=0: return -1
	return s.charter.route(s,town)

func drive_project(ui):
	if ui.page!="home_preview" or ui.game.moving or ui.game.driver: return
	var ticket := project_ticket(ui.s)
	if ticket<0: return
	if ui.s.charter.held[town]: ui.open("project_pair")
	else: ui.chapter.depart(ticket)

func paired_ticket(s,other: int) -> int:
	if other not in range(3) or project_ticket(s)<0: return -1
	match s.charter.held[town]:
		s.charter.PEOPLE: return other*3+town
		s.charter.GOODS: return town*3+other
	return -1

func pair_effect(s,other: int,ticket: int) -> String:
	if other==town: return "Local service    •    Both cars stay here"
	var stage: int = s.stamps[other]
	if stage==3: return "Regular service    •    All projects open"
	var next: int = s.charter.after(s,other,ticket/3,ticket%3)
	var work: String = Projects.WORK[other][stage]
	if next==s.charter.COMPLETE:
		var result := "Also finishes "+work
		if stage==1: result += "    •    Qualifies "+s.TOWNS[other]+" as home"
		if stage==1 and s.stamps[town]==1:
			result += "\nSister towns    /    "+s.council.NAMES[s.council.orders.corridor(s.council,town,other)]+"    •    Two gold stops earn supplies after founding"
		if stage==2 and s.council.plans.focus==other and s.council.plans.partner<0:
			result += "    •    Signs permanent freight contract"
		return result
	var need: String = s.CARGO[other][stage] if next==s.charter.PEOPLE else s.PEOPLE[other][stage]
	return ("Still waiting" if next==s.charter.held[other] else "Starts "+work)+"    •    Next    "+need

func pair_key(ui,key: int):
	if ui.page!="project_pair" or ui.game.moving or ui.game.driver: return
	if key==KEY_ESCAPE:
		ui.open("home_preview")
		return
	var ticket := paired_ticket(ui.s,key-KEY_1)
	if ticket>=0: ui.chapter.depart(ticket)

func project_pair(ui):
	var s = ui.s
	var freight: bool = s.charter.held[town]==s.charter.GOODS
	var fixed: String = s.request(0 if freight else 1,town)
	var work: String = Projects.WORK[town][s.stamps[town]]
	var recommended := project_ticket(s)
	ui.heading("Who gets the "+("freight car?" if freight else "coach?"))
	ui.copy(s.charter.story(s,town))
	ui.label(ui.sheet,s.TOWNS[town]+"    /    "+fixed+"    •    Finish "+work+(" to qualify this town as home" if s.stamps[town] else ""),17,ui.GREEN,true)
	ui.copy("Choose a train to drive today. Each takes one day. ★ marks the dispatcher’s pick.")
	for other in 3:
		var ticket := paired_ticket(s,other)
		var pick := ticket==recommended
		var title: String = "%d    "%(other+1)+s.TOWNS[other]+"    /    "+s.request(1 if freight else 0,other)
		title += "    •    $%d fare"%s.pair_quote(ticket/3,ticket%3)+("    ★" if pick else "")
		var b = ui.button(ui.sheet,title+"\n"+pair_effect(s,other,ticket),pair_key.bind(ui,KEY_1+other),ui.RED if pick else ui.GREEN)
		portrait(b,other,146)
	ui.button(ui.sheet,"Esc    Back to practice",pair_key.bind(ui,KEY_ESCAPE),ui.INK)

func portrait(b: Button,place: int,width: int):
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_constant_override("icon_max_width",width)
	b.add_theme_constant_override("h_separation",18)
	var photo := AtlasTexture.new()
	photo.atlas = load("res://art/home_"+PHOTOS[place]+".jpg")
	photo.region = CROPS[place]
	b.icon = photo

func compare(ui):
	contest.reviewing = false
	var c = ui.s.council
	ui.heading("Where will your railway be based?")
	if ui.s.first_load>=0:
		var hint := "Choose a town to drive its next project. Two projects qualify it as home." if ui.s.stamps.min()<2 and ui.s.level<4 else "Try the supply routes before choosing a permanent home."
		ui.copy("In store    •    "+LoadOffer.LABELS[ui.s.first_load]+". "+hint)
	else:
		ui.copy("Choose a town to try its first supply runs. You can compare all three before you commit. Two local projects qualify a town.")
	for i in 3:
		var status := "Try this railway" if c.eligible(ui.s,i) else "Preview    •    %d of 2 projects"%ui.s.stamps[i]
		if ui.s.first_load==i: status += "    •    ★ "+LoadOffer.START[i]
		if c.plans.pinned_home()==i: status = "◆    "+status
		if ui.s.level<4: status += "    •    "+ui.chapter.board.Early.INVITE[i]
		var b: Button = ui.button(ui.sheet,c.NAMES[i]+"    /    "+c.HOMES[i]+"\n"+INVITATIONS[i]+"\n"+status,open.bind(ui,i),ui.GREEN if c.eligible(ui.s,i) else ui.INK)
		portrait(b,i,202)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"C    Compare six starts",compare_starts.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"F    Four trains",contest.begin.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Decide later",ui.close,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func compare_starts(ui):
	if ui.s.council.home>=0: return
	today = ui.s.level<4 and not ui.s.celebrated
	fill_starts(ui)

func fill_starts(ui):
	starts.clear()
	for base in 3:
		for offset in [1,2]:
			var plan = get_script().new()
			plan.town = base
			plan.target = (base+offset)%3
			plan.today = today
			plan.route = plan.suggest(ui.s)
			starts.append(plan)
	ui.open("six_starts")

func choose_start(ui,index: int):
	orders.clear()
	if index not in range(starts.size()) or ui.s.council.home>=0: return
	var plan = starts[index]
	town = plan.town
	target = plan.target
	route = plan.route.duplicate()
	guests = []
	sites.clear()
	winter_order = []
	volunteer = -1
	pair.draft = []
	comparing = true
	ui.open("home_preview")

func start_key(ui,key: int):
	if key==KEY_ESCAPE:
		starts.clear()
		ui.open("council")
	elif key==KEY_T and ui.s.level<4 and not ui.s.celebrated:
		today = not today
		fill_starts(ui)
	elif key in range(KEY_1,KEY_7): choose_start(ui,key-KEY_1)

func starts_page(ui):
	var s = ui.s
	var c = s.council
	ui.sheet.add_theme_constant_override("separation",4)
	ui.heading("Six starts    /    "+("Today’s platforms" if today else "After the night train"))
	ui.copy("Try a row with 1–6. Confirming fixes your home. You can still change the first work.")
	var grid := GridContainer.new()
	grid.columns = 5
	ui.sheet.add_child(grid)
	for label in ["Permanent home","First work and its benefit","Supply plan","Left after build","Winter crew"]:
		ui.label(grid,label,17,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in starts.size():
		var plan = starts[i]
		var h: int = plan.town
		var t: int = plan.target
		var trial_run = plan.rehearsal(s)
		var missing: Array = trial_run.missing(t)
		var ready: bool = not missing.max() and (not today or not s.town_lamps or plan.lamps(s)==7)
		var eligible: bool = c.eligible(s,h)
		var status: String = c.HOMES[h] if eligible else "%d / 2 projects"%s.stamps[h]
		var color = ui.GREEN if ready and eligible else ui.INK
		var base = ui.button(grid,"%d    "%(i+1)+c.NAMES[h]+"\n"+status,choose_start.bind(ui,i),color)
		base.custom_minimum_size.x = 179
		base.add_theme_font_size_override("font_size",15)
		var project = ui.button(grid,c.name_for(t)+"    /    "+c.NAMES[t]+"\n"+c.first.PROMISE[t],choose_start.bind(ui,i),color)
		project.add_theme_font_size_override("font_size",15)
		var detail := "Supplies ready"
		if not ready:
			detail = "More trips needed"
			for city in 3:
				if (missing[city] or (s.town_lamps and not plan.lamps(s)&(1<<city))) and Early.platform(s,city,h):
					detail = Early.CLOSED[city]
					break
		elif trial_run.plans.host>=0: detail = "Clock in "+c.NAMES[trial_run.plans.host]
		else: detail = "First    •    "+c.NAMES[plan.route.front()]
		var count := ("1 train" if plan.route.size()==1 else "%d trains"%plan.route.size()) if ready else "Partial plan"
		var trip = ui.button(grid,count+"\n"+detail,choose_start.bind(ui,i),color)
		trip.custom_minimum_size.x = 210
		trip.add_theme_font_size_override("font_size",15)
		var balance := "—"
		if ready:
			var price: Array = trial_run.price(t)
			var hands: int = trial_run.stock[2]-price[2]
			balance = "%d iron   %d food\n%d %s"%[trial_run.stock[0]-price[0],trial_run.stock[1]-price[1],hands,"hand" if hands==1 else "hands"]
		var stores = ui.button(grid,balance,choose_start.bind(ui,i),color)
		stores.add_theme_font_size_override("font_size",15)
		stores.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var crew = ui.button(grid,c.first.WINTER[t]+"\nOnce per delivery",choose_start.bind(ui,i),color)
		crew.add_theme_font_size_override("font_size",15)
	var note := "Green plans cover the first work. Build after the night train."
	if today and s.town_lamps: note = "Green covers supplies and lamps. Build after the night train."
	if c.plans.partner>=0: note += " Partner    •    "+c.NAMES[c.plans.partner]
	ui.copy(note)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if s.level<4 and not s.celebrated:
		ui.button(row,"T    After night" if today else "T    Today",start_key.bind(ui,KEY_T),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    Compare homes",start_key.bind(ui,KEY_ESCAPE),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func opening_delivery(s,base: int,line: int):
	orders.clear()
	town = base
	today = Early.platform(s,line,base).is_empty()
	target = (town+1)%3
	if s.council.plans.pinned_home()==town: target = s.council.plans.bay_draft[1]
	route = [line]

func prepare(ui,i: int):
	orders.clear()
	contest.reviewing = false
	comparing = false
	town = i
	today = ui.s.level<4 and not ui.s.celebrated
	guests = []
	sites.clear()
	winter_order = []
	volunteer = -1
	pair.draft = []
	target = (town+1)%3
	var plans = ui.s.council.plans
	if plans.pinned_home()==town:
		sites = plans.bay_draft.slice(1)
		target = sites.front()
	route.clear()

func open(ui,i: int,line := -1):
	prepare(ui,i)
	if line>=0: opening_delivery(ui.s,i,line)
	ui.open("home_preview")

func replan(ui):
	comparing = false
	var c = ui.s.council
	if not Early.active(ui.s): return
	today = true
	town = c.home
	target = c.goal()
	route = c.morning.duplicate()
	orders = c.morning_orders.duplicate()
	ui.open("home_preview")

func keep(ui):
	var c = ui.s.council
	if not Early.active(ui.s) or town!=c.home or target!=c.goal(): return
	c.morning = route.duplicate()
	c.morning_orders = orders.duplicate()
	ui.game.store_progress()
	ui.close()

func back(ui):
	orders.clear()
	route.clear()
	if contest.reviewing:
		contest.reviewing = false
		ui.open("four_trains")
		return
	if comparing:
		comparing = false
		if starts and starts[0].today==today: ui.open("six_starts")
		else: fill_starts(ui)
		return
	ui.open("council")

func confirm(ui):
	var c = ui.s.council
	if ui.page!="home_preview" or not c.found(ui.s,town): return
	var supply := contest.prize(self)
	if supply>=0: c.stock[supply] += 1
	contest.reviewing = false
	c.focus = target
	comparing = false
	starts.clear()
	c.sites = sites.duplicate()
	c.orders.guests = guests.duplicate()
	c.winter.preferred = winter_order.duplicate()
	c.winter.volunteer = volunteer
	if c.Pair.valid(c,pair.draft): c.partnership = pair.draft.duplicate()
	if today:
		c.morning = route.duplicate()
		c.morning_orders = orders.duplicate()
	else: c.opening = route.duplicate()
	ui.close()
	ui.game.store_progress()

func edit(ui,key: int):
	match key:
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
			if today and Early.platform(ui.s,key-KEY_1,town): return
			if route.size()<6:
				route.append(key-KEY_1)
				if orders: orders.append(-1)
		KEY_T:
			if ui.s.level>=4 or ui.s.council.home>=0: return
			orders.clear()
			today = not today
			pair.draft = []
			route.clear()
		KEY_Z:
			if route: route.pop_back()
			if orders: orders.pop_back()
			if not (0 in orders or 1 in orders): orders.clear()
		KEY_X:
			route.clear()
			orders.clear()
		KEY_H:
			orders.clear()
			route = suggest(ui.s)
		KEY_TAB:
			if ui.s.council.home>=0: return
			pair.draft = []
			target = 3-town-target
			if sites: sites[0] = target
	ui.open("home_preview")

# Preview through the council's actual arrival rules on a separate railway.
func trial(s,supplier := -1,with_prize := true):
	var c = s.council.get_script().new()
	c.home = town
	var cargo: int = proposed_load if proposed_load>=0 else s.first_load
	if cargo>=0: LoadOffer.unload(c,cargo)
	c.plans.partner = s.council.plans.partner
	c.plans.loaded = s.council.plans.loaded
	c.plans.copy_roads(s.council.plans)
	if supplier>=0:
		c.plans.loan_from = supplier
		c.plans.links |= 1<<c.plans.partner
	c.plans.visits = s.council.plans.visits.duplicate()
	c.plans.host = s.council.plans.host
	c.focus = target
	var supply := contest.prize(self)
	if with_prize and supply>=0: c.stock[supply] += 1
	if s.council.home==town:
		c.first.apprentices = s.council.first.apprentices
		c.first.both_crews = s.council.first.both_crews
		c.stock = s.council.stock.duplicate()
		c.charge = s.council.charge
		c.contract = s.council.contract
		c.contract_source = s.council.contract_source
	return c

func rehearsal(s):
	var c = trial(s)
	for i in route.size():
		c.arrive(s,c.LINES[route[i]],[],today)
		if i<orders.size() and orders[i]>=0:
			var loads := Sisters.loads(s,c,route[i])
			if loads: Sisters.add_load(c,loads[orders[i]])
	return c

func lamps(s) -> int:
	var mask: int = s.lamp_mask()
	for line in route: mask |= s.council.MASK[line]
	return mask

# Ignore stock beyond the bill. Only cargo, the home bonus, partner
# loading, unused reloads and lamps can change the usefulness of the next departure.
func suggest(s,supplier := -1,forecast := {}) -> Array:
	var c = trial(s,supplier,false)
	var modes: Array = forecast.get("modes",[])
	var linked: int = s.charter.sister_line(c) if modes else -1
	var loads := Sisters.loads(s,c,linked) if linked>=3 else []
	var lines := []
	var preferred: Array = [Early.SPECIAL[town]] if today else [[0,5,target],[1,4],[2,0,1]][town]
	for line in preferred+[0,1,2,3,4,5]:
		if line not in lines and (not today or not Early.platform(s,line,town)): lines.append(line)
	var queue := [[c.stock,c.charge,c.plans.loaded,s.lamp_mask() if today and s.town_lamps else 7,[],c.plans.visits,c.plans.host,[]]]
	var seen := {}
	var best := []
	var score := 100
	for entry in queue:
		c.stock = entry[0]
		var need: Array = c.missing(target)
		var key := [need,entry[1],entry[2],entry[3]]
		if c.plans.links and c.plans.partner>=0: key.append_array([entry[5],entry[6]])
		if seen.has(key): continue
		seen[key] = true
		var left: int = need[0]+need[1]+need[2]
		for i in 3:
			if not entry[3]&(1<<i): left += 1
		if left<score:
			score = left
			best = entry[4]
			if modes: forecast.orders = entry[7]
			if not left: break
		if entry[4].size()==6: continue
		for line in lines:
			c.stock = entry[0].duplicate()
			c.charge = entry[1]
			c.plans.loaded = entry[2]
			c.plans.visits = entry[5].duplicate()
			c.plans.host = entry[6]
			c.arrive(s,c.LINES[line],[],today)
			if not modes:
				queue.append([c.stock,c.charge,c.plans.loaded,entry[3]|c.MASK[line],entry[4]+[line],c.plans.visits,c.plans.host,[]])
				continue
			for mode in (modes if line==linked and loads else [-1]):
				var stock: Array = c.stock.duplicate()
				if mode>=0:
					for i in 3: stock[i] += loads[mode][i]
				queue.append([stock,c.charge,c.plans.loaded,entry[3]|c.MASK[line],entry[4]+[line],c.plans.visits,c.plans.host,entry[7]+[mode]])
	return best

func meter(ui,row,c,i: int):
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 210
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var need: int = c.price(target)[i]
	ui.label(box,"%s    %d / %d"%[c.GOODS[i].capitalize(),c.stock[i],need],17,ui.GREEN if c.stock[i]>=need else ui.INK,true)
	stock_bar(ui,box,c.stock[i],need)

func stock_bar(ui,box,stock: int,need: int):
	var gauge := ProgressBar.new()
	gauge.show_percentage = false
	gauge.max_value = need
	gauge.value = stock
	gauge.custom_minimum_size.y = 9
	gauge.add_theme_stylebox_override("background",ui.box("d9bf90",3,0))
	gauge.add_theme_stylebox_override("fill",ui.box(ui.GREEN if stock>=need else "bb652e",3,0))
	box.add_child(gauge)

func page(ui):
	var c = rehearsal(ui.s)
	ui.sheet.add_theme_constant_override("separation",4 if today else 6)
	var settled: bool = ui.s.council.home>=0
	var heading: String = c.NAMES[town]+"    /    "+c.HOMES[town]
	if not settled and ui.s.first_load>=0: heading += "    + "+("1 each" if ui.s.first_load==3 else LoadOffer.LABELS[ui.s.first_load])
	if not settled and ui.s.first_load==town: heading += "    •    "+LoadOffer.START[town]
	ui.heading(heading)
	if not settled: ui.copy(SPECIAL[town]+" Your closing tour is “"+c.ENDINGS[town]+".”")
	ui.copy(Early.RULES[town] if today else c.RULES[town])
	var goal: String = c.name_for(target)+" in "+c.NAMES[target]
	if c.first.double_trial(ui.s,target): goal += "    •    Blue trains both crews"
	var ready: bool = not c.missing(target).max()
	if settled: ui.label(ui.sheet,"First project    /    "+goal,17,ui.GREEN,true)
	else: ui.button(ui.sheet,"First project   [F]    /    "+goal+"    •    "+c.first.PROMISE[target]+"    /    Winter    "+c.first.WINTER[target],edit.bind(ui,KEY_TAB),ui.INK)
	var bars := HBoxContainer.new()
	ui.sheet.add_child(bars)
	for i in 3: meter(ui,bars,c,i)
	var steps := []
	for i in route.size():
		var tag := ""
		if i<orders.size() and orders[i]>=0: tag = " ♥" if not orders[i] else " ⇄"
		steps.append(SHORT[route[i]]+tag)
	var stage := "Today" if today else "After night" if ui.s.level<4 else "Practice"
	if not settled and not ui.s.council.eligible(ui.s,town) and stage!="Practice": stage = "Practice    /    "+stage
	ui.label(ui.sheet,stage+"    /    "+(" → ".join(steps) if steps else "Add a train to see what it brings"),17,ui.RED,true)
	if today and ui.s.town_lamps:
		var names := []
		for i in 3:
			if lamps(ui.s)&(1<<i): names.append(c.NAMES[i])
		ui.label(ui.sheet,"Lamps    •    %d / 3    "%names.size()+" · ".join(names),16,ui.GREEN,true)
	var status: String = c.power()
	if today and not c.charge and town==0: status = "Load steel at Red Bluff or on the Valley Limited"
	if ready: status = "Supplies ready    •    "+c.orders.JOBS[target]+" opens with this project"
	if orders: status = "Two gold stops    /    ♥ Keep    ⇄ Trade    •    "+status
	ui.label(ui.sheet,status,17,ui.GREEN,true)
	var trains := GridContainer.new()
	trains.columns = 3
	ui.sheet.add_child(trains)
	for line in 6:
		var lock := Early.platform(ui.s,line,town) if today else ""
		var detail: String = lock if lock else "+"+c.quantities(c.yield_for(line,today))
		var title: String = "%d    %s\n"%[line+1,c.NAMES[line]]+detail
		var delivery: String = c.plans.stage_note(c,line)
		if delivery: title = title.replace(c.NAMES[line],c.NAMES[line]+" + stage")
		var b: Button = ui.button(trains,title,edit.bind(ui,KEY_1+line),ui.GREEN)
		if delivery: b.tooltip_text = delivery+"    /    Two works there double the delivery."
		if not lock: Early.mark_sisters(b,ui.s,c,line)
		b.custom_minimum_size.x = 211
		b.disabled = route.size()>=6 or not lock.is_empty()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	ui.button(tools,"H    Route" if Sisters.available(ui) else "H    Show a route",edit.bind(ui,KEY_H),ui.INK)
	if Sisters.available(ui): ui.button(tools,"J    ♥ Gold",ui.open.bind("sister_schedule"),ui.RED)
	ui.button(tools,"Z    Undo",edit.bind(ui,KEY_Z),ui.INK).disabled = not route
	ui.button(tools,"X    Clear",edit.bind(ui,KEY_X),ui.INK).disabled = not route
	if settled:
		ui.button(tools,"Esc    Cancel",back.bind(ui),ui.INK)
		if ui.s.council.held_supply>=0:
			ui.copy("Freight held outside this estimate    •    "+ui.s.council.held_label()+" before the lamps go up.")
		else: ui.copy("Use today’s platforms and current freight partner. A different run clears these tickets. Supplies stay in your stores.")
		ui.button(ui.sheet,"Save plan" if route else "Clear saved plan",keep.bind(ui),ui.RED)
		return
	if ui.s.level<4: ui.button(tools,"T    After night" if today else "T    Today",edit.bind(ui,KEY_T),ui.INK)
	ui.button(tools,"P    Two works",pair.open.bind(ui),ui.GREEN)
	ui.button(tools,"Nine works",ui.chapter.board.planner.begin.bind(ui),ui.GREEN)
	if ui.chapter.board.planner.can_preview(ui): ui.button(tools,"I    3D view",ui.chapter.board.planner.inspect_sites.bind(ui),ui.GREEN)
	ui.button(tools,"Four trains" if contest.reviewing else "Six starts" if comparing else "Compare homes",back.bind(ui),ui.INK)
	if ui.s.council.eligible(ui.s,town):
		if pair.draft:
			if pair.draft.size()==4: ui.label(ui.sheet,"After work 2    /    Wagon %d reserved    •    Council → F to change"%(pair.draft[3]+1),16,ui.GREEN,true)
			ui.copy("Next    •    "+c.first.TITLES[target]+" serves "+c.NAMES[pair.draft[2]]+"    /    "+("Guild" if pair.draft[1]==target else "Co-op")+" in "+c.NAMES[pair.draft[1]]+". Only home is permanent.")
		elif today: ui.copy("These tickets stay in Home trains until the lamps go up. A different run clears the plan. Your home stays fixed.")
		else: ui.copy("Keep this plan and drive it yourself"+("" if ui.s.celebrated else " after the first night train")+". Another route clears the plan. Your home stays fixed.")
		var prize: String = "    •    +"+contest.PRIZES[contest.round_id] if contest.prize(self)>=0 else ""
		ui.button(ui.sheet,"Confirm permanent home    /    "+c.NAMES[town]+prize,confirm.bind(ui),ui.RED)
	else:
		var ticket := project_ticket(ui.s)
		if ticket<0:
			ui.copy("Complete two projects in "+c.NAMES[town]+" to settle here. This practice run leaves your railway unchanged.")
			return
		var completed: int = ui.s.stamps[town]
		var project: String = Projects.WORK[town][completed]
		var effect := "Qualifies this town" if completed else "One project left afterward"
		ui.copy("Next departure    •    Project %d of 2 in "%(completed+1)+c.NAMES[town]+". This takes one day and leaves your home undecided.")
		var waybill: String = ui.s.request(0,ticket/3)+"  +  "+ui.s.request(1,ticket%3)
		var title := "D    Drive for "+project+"    /    "+waybill
		if ui.s.charter.held[town]:
			title = "D    "+project+"    /    Choose "+("freight" if ui.s.charter.held[town]==ui.s.charter.GOODS else "passengers")
		var b = ui.button(ui.sheet,title+"    •    "+effect,drive_project.bind(ui),ui.RED)
		b.name = "ProjectTrain"
