extends HBoxContainer

# A second ticket is only a suggestion until the player books both.
# Keep an existing ticket in the opposite slot, including split deliveries.
const Flags = preload("res://flag_stops.gd")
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
var alternate := -1
var play: Button
var ride: Button
var book: Button
var advice: Label
var map_kind := 0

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
	map_kind = kind if other>=0 else 1-kind
	if other<0 and not s.Orders.active(s):
		prompt = "Pick a row for one car or Both for a pair. To split the train, point at a row and click the other town on the map."
	if s.celebrated:
		prompt = ui.booking_prompt(kind,other)
		if not s.fair.opened:
			prompt = "Build a venue after two shipments, then bring two groups of guests. Click the map or use M to compare tickets."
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
			both.focus_entered.connect(match_pair.bind(i))
			both.mouse_entered.connect(both.grab_focus)
			key.focus_neighbor_right = key.get_path_to(both)
			both.focus_neighbor_left = both.get_path_to(key)
			doubles.append(both)
		if s.celebrated:
			var detail: Array = ui.booking_caption(kind,i,other)
			var description = ui.label(left,"    "+detail[0],15,ui.RED if detail[1] else ui.INK)
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			continue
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
	inset.town_picked.connect(pick_map)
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
	if s.fair.opened and s.fair.flags.commission<0 and s.fair.flags.count()<18:
		play = ui.button(actions,"",depart.bind(true,true),ui.RED)
		links.append(play)
	ui.loading_view = ui.button(actions,ui.loading_caption(),ui.toggle_loading,ui.INK)
	ui.loading_view.size_flags_horizontal = SIZE_EXPAND_FILL
	links.append(ui.loading_view)
	links.append(ui.button(actions,"Back",ui.close,ui.INK))
	advice = ui.label(right,"",16,ui.GREEN,true)
	advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var launch := HBoxContainer.new()
	right.add_child(launch)
	book = ui.button(launch,"Book pair",depart.bind(false))
	links.append(book)
	ride = ui.button(launch,"4    Book & drive",depart,ui.RED)
	ride.size_flags_horizontal = SIZE_EXPAND_FILL
	ride.disabled = s.album.selected>=0 or s.district.pledge>=0
	if not ride.disabled: links.append(ride)

func match_pair(i: int):
	alternate = -1
	preview(i,true)

func pick_map(i: int):
	if selected<0 or not is_visible_in_tree(): return
	if map_kind==kind:
		picks[i].grab_focus()
	else:
		if get_viewport().gui_get_focus_owner() in doubles: book.grab_focus()
		alternate = i
		preview(selected,true)

func cycle_map():
	pick_map((pair[map_kind]+1)%3)

func depart(drive := true, play_flags := false):
	var s = ui.s
	if (drive and ride.disabled) or not is_visible_in_tree() or ui.game.moving or selected<0: return
	if ui.page not in ["passengers","freight"] or (drive and s.album.selected>=0) or s.district.pledge>=0: return
	if play_flags and (not play or play.disabled): return
	if not s.available_pair(pair[0],pair[1]): return
	var game = ui.game
	preload("res://planner.gd").reserve_plan(ui,pair[0]*3+pair[1],-1,false)
	if drive and ui.page=="" and s.manifest==pair: game.drive(false,play_flags)

static func pickup_jobs(s, tickets: Array) -> String:
	var jobs := PackedStringArray()
	var calls := Flags.offers(s,tickets)
	for call in calls:
		jobs.append(WORK[call.town][call.index%3].to_lower())
	return " and ".join(jobs) if Flags.double_call(s,calls) else " or ".join(jobs)

func driving_note(s, route: String, future) -> String:
	if route==ui.game.Driving.FORK:
		var jobs := pickup_jobs(s,pair)
		return "1 Silver Bend    /    2 Cottonwood"+("    /    3 Pick up for "+jobs if jobs else "")
	var service := "local"
	var stops := []
	var west := route=="Creek switch"
	if west:
		service = "west"
		if 1 in pair and s.stamps[1]>=2: service = "limited"
		elif 2 in pair and s.stamps[2]>0: service = "canyon"
	elif route=="Cottonwood": service = "east"
	elif route=="Silver Bend": service = "bend"
	var lamps: Array = s.new_lamps(service)
	var choices := pickup_jobs(s,pair) if west or route=="Depot" else ""
	if lamps:
		var option := ("At switch, 3" if service!="west" else "At switch, 2") if west else "Drive"
		stops.append(option+" for "+" + ".join(lamps)+(" lamps" if lamps.size()>1 else " lamp"))
	if choices:
		stops.append(("Local (1)" if west else "Brake at both flags" if Flags.double_call(s,Flags.offers(s,pair)) else "Brake at a flag")+" for "+choices)
	if stops: return "    •    ".join(stops)
	var town: int = 0 if west else (pair[1] if route=="Depot" else s.TOWNS.find(route))
	if future.stamps[town]==3 and not (s.churn[0] & (1<<town)):
		return "Keep pace for "+ui.game.Driving.Cream.STOCK[town]+" at the ice cream cart"
	return "Smooth stop +$4    •    Q to scatter "+ui.game.Bank.NAMES[pair[0]].to_lower()

func preview(i: int, force := false):
	if not is_visible_in_tree() or (selected==i and not force): return
	selected = i
	var s = ui.s
	var other: int = s.manifest[1-kind]
	pair[kind] = i
	pair[1-kind] = (i if alternate<0 else alternate) if other<0 else other
	inset.choose_car(["COACH","FREIGHT"][map_kind],pair[map_kind])
	var p: int = pair[0]
	var f: int = pair[1]
	inset.project(s,s,p,f,false)
	var route: String = ui.game.Driving.pair_route(s,pair)
	ride.text = "4    Book & drive    /    "+("Local" if route=="Depot" else route)
	receipt.text = "Coach to %s    /    Freight to %s"%[s.TOWNS[p],s.TOWNS[f]]
	if play:
		var n: int = ui.game.Driving.Pennants.offers(s,pair).size()
		play.disabled = n==0
		play.text = "B    Whistle run" if n else "Both flags sewn"
	if s.celebrated:
		fair_preview(s,p,f,route)
		return
	var future = s.next_day(3*p+f)
	advice.text = driving_note(s,route,future)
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
			var condition := ""
			if route=="Depot" or route=="Creek switch" or route==ui.game.Driving.FORK:
				condition = "Without a pickup, "
			lines.append(condition+name_text+(" needs freight next" if result==s.charter.PEOPLE else " needs passengers next"))
	if not lines: lines.append("Both towns have all their stamps." if s.stamps[p]>=3 and s.stamps[f]>=3 and p!=f else "Regular fares only. No new stamps.")
	elif lines.size()==1 and other<0 and p==f: lines.append(("Freight" if kind==0 else "Passengers")+"    /    "+s.request(1-kind,i))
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
		var needs := []
		if future.project_need(): needs.append(future.project_need())
		if future.funds<cost: needs.append("$%d more"%(cost-future.funds))
		if future.needs_stops():
			var left: int = future.lamps_left().size()
			needs.append("%d more lamp%s"%[left,"" if left==1 else "s"])
		project.text = ("Main Street" if s.level==3 else name_text)+" needs "+" and ".join(needs)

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

# Forecast the two cars together. Never deliver to the live fair on hover.
func fair_preview(s,p: int,f: int,route: String):
	var fair := preload("res://fair.gd").new()
	fair.unpack(s.fair.pack().duplicate(true))
	fair.recipes = s.fair.recipes
	var fare: int = s.pair_quote(p,f)
	var balance: int = s.funds+fare
	income.text = "Train +$%d    /    $%d after arrival"%[fare,balance]
	var report := fair.deliver(p,f)
	inset.summary = "After arrival    /    %d venues built    •    %d of 6 guest groups"%[fair.built.count(true),fair.guests[0]+fair.guests[1]+fair.guests[2]]
	if fair.opened: inset.summary = "Match both tickets to learn a cider recipe" if fair.recipes!=7 else "Valley Fair    /    All three recipes served"
	var work := PackedStringArray()
	if not fair.opened:
		if fair.loads[f]!=s.fair.loads[f]:
			work.append("%s    •    Supplies %d / 2"%[fair.VENUES[f],fair.loads[f]])
		if fair.guests[p]!=s.fair.guests[p]:
			work.append("%s    •    Guests %d / 2"%[fair.VENUES[p],fair.guests[p]])
		project.text = fair_next(fair,f,balance)
	elif report:
		work.append(report)
	for i in 3:
		if fair.opened:
			inset.captions[i] = fair.CIDER[i][0] if not fair.wants_recipe(i) else "Match tickets"
		elif fair.built[i]:
			inset.captions[i] = "Ready" if fair.guests[i]==2 else "%d / 2 guests"%fair.guests[i]
		else:
			inset.captions[i] = "Build in Town" if fair.loads[i]==2 else "%d / 2 loads"%fair.loads[i]
	var jobs := preload("res://errand_trains.gd").new().errands(s,p,f)
	if jobs:
		var first := mini(2,jobs.size())
		var details := "    •    ".join(jobs.slice(0,first))
		if jobs.size()>first: details += "    +%d"%(jobs.size()-first)
		work.append(details)
	if work.is_empty(): work.append(s.request(0,p)+"    •    "+s.request(1,f))
	outcome.text = "\n".join(work)
	if fair.opened:
		project.text = "Cider stall    •    %d / 3 recipes"%[int(bool(fair.recipes&1))+int(bool(fair.recipes&2))+int(bool(fair.recipes&4))]
		if s.mail_open:
			var bag: int = f if s.mail_town<0 or s.carries_mail(p) else s.mail_town
			project.text = "Next mailbag    •    "+s.TOWNS[bag]+" passengers +$12"
	var fresh: bool = s.fair.loads[f]==0
	if route=="Orchard Flyer":
		var offer: String = ("1" if f==2 else "2")+" brake for both loads" if fresh else "Orchard Flyer"
		var next: int = s.seeds.dates.size()
		if next<s.seeds.PAIRS.size() and p*3+f!=s.seeds.PAIRS[next]:
			advice.text = offer+"    •    Swap destinations to "+s.seeds.JOBS[next].to_lower()
		else:
			advice.text = offer+"    •    3 for both stops    /    "+s.seeds.flyer_job(pair)
	elif fresh and route=="Creek switch" and f==0: advice.text = "2 for Red Bluff    •    Smooth stop for both loads"
	elif fresh and route==s.TOWNS[f]: advice.text = "Smooth stop for both "+fair.VENUES[f]+" loads"
	elif route=="Creek switch" and p!=f: advice.text = "At switch, 3 for Red Bluff + "+s.TOWNS[p+f]
	else: advice.text = driving_note(s,route,s)
	if play and not play.disabled:
		var titles := PackedStringArray()
		for call in ui.game.Driving.Pennants.offers(s,pair):
			titles.append(fair.flags.STORIES[call.design][0])
		advice.text = "B    Local pennant run    /    "+" or ".join(titles)

func fair_next(fair, freight: int, balance: int) -> String:
	if fair.ready(): return "Open the Valley Fair in Town"
	for i in [freight,(freight+1)%3,(freight+2)%3]:
		if not fair.built[i] and fair.loads[i]==2:
			if balance<fair.PRICE: return "%s needs $%d more"%[fair.VENUES[i],fair.PRICE-balance]
			return "Build %s in Town    •    $%d left"%[fair.VENUES[i],balance-fair.PRICE]
	for i in [freight,(freight+1)%3,(freight+2)%3]:
		if fair.loads[i]<2: return "Next load    •    "+fair.SUPPLIES[i][fair.loads[i]]+" for "+fair.VENUES[i]
	for i in 3:
		if fair.guests[i]<2: return "Invite "+fair.GUESTS[i][fair.guests[i]]
	return ""
