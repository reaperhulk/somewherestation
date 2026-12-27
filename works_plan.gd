extends RefCounted

# Each round reserves its third site for home. The other six can change
# independently, even after another town has opened several works.
const Plans = preload("res://service_plans.gd")
const SITES := Plans.SITES
var deliveries := preload("res://delivery_plan.gd").new()
var guests := []
var invitations := preload("res://invitation_plan.gd").new()
var stories := preload("res://town_stories.gd").new()
var wire := preload("res://wire_practice.gd").new()
var pairs := preload("res://founding_pairs.gd").new()
var express := preload("res://express_forecast.gd").new()
var services := Plans.new()
var freight := preload("res://market_forecast.gd").new()
var schools := preload("res://school_forecast.gd").new()
var service_edits := []
var supply := preload("res://supply_plan.gd").new()
var history := []
var draft := []
var winter_order := []
var volunteer := -1
var base := -1

var survey := preload("res://mesa_survey.gd").new()
var from_map := false
var paired_load := {}

func begin(ui):
	prepare(ui)
	ui.open("works_plan")

func prepare(ui):
	paired_load = {}
	from_map = false
	history.clear()
	service_edits.clear()
	var c = ui.s.council
	var guide = ui.chapter.board.guide
	guests = (guide.guests if c.home<0 else c.orders.guests).duplicate()
	base = guide.town if c.home<0 else c.home
	winter_order = (guide.winter_order if c.home<0 else c.winter.preferred).duplicate()
	volunteer = guide.volunteer if c.home<0 else c.winter.volunteer
	draft = (guide.sites if c.home<0 else c.sites).duplicate()
	if not draft:
		draft = c.built.duplicate()
		draft.append(guide.target if c.home<0 else c.goal())
		var pair: Array = guide.pair.draft if c.home<0 else c.partnership
		if pair: draft.append(pair[1])
		fill(0)

func fill(side: int):
	for i in range(draft.size(),9):
		var offset := side
		if not side: offset = 1 if draft.count((base+1)%3)<=draft.count((base+2)%3) else 2
		draft.append(base if i%3==2 else (base+offset)%3)

func remember():
	history.append([draft.duplicate(),service_edits.duplicate(),guests.duplicate()])
	service_edits.clear()

func undo(ui):
	if history.is_empty() or ui.page!="works_plan": return
	var previous: Array = history.pop_back()
	draft = previous[0]
	service_edits = previous[1]
	guests = previous[2]
	ui.open("works_plan")

func preset(ui,side: int):
	remember()
	draft = ui.s.council.built.duplicate()
	fill(side)
	if history.back()[0]==draft: service_edits = history.pop_back()[1]
	ui.open("works_plan")

func toggle(ui,n: int):
	var slot: int = SITES[n]
	if slot<ui.s.council.built.size(): return
	remember()
	draft[slot] = 3-base-draft[slot]
	ui.open("works_plan")

func close(ui,keep: bool):
	var c = ui.s.council
	if c.home<0:
		var guide = ui.chapter.board.guide
		if keep:
			if guide.target!=draft[0]:
				guide.route.clear()
				guide.orders.clear()
			guide.target = draft[0]
			guide.guests = guests.duplicate()
			guide.sites = draft.duplicate()
			guide.winter_order = winter_order.duplicate()
			guide.volunteer = volunteer
			if guide.pair.draft and guide.pair.draft.slice(0,2)!=draft.slice(0,2): guide.pair.draft = []
		ui.open("home_preview")
	else:
		if keep:
			c.orders.guests = guests.duplicate()
			c.sites = draft.duplicate()
			c.winter.preferred = winter_order.duplicate()
			c.winter.volunteer = volunteer
			if c.partnership and c.partnership.slice(0,2)!=draft.slice(0,2): c.partnership = []
			c.prioritize(draft[c.built.size()])
			ui.game.store_progress()
		ui.open("atlas" if from_map else "council")

func key(ui,code: int):
	if code==KEY_ESCAPE: close(ui,false)
	elif code==KEY_Z: undo(ui)
	elif code in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]: toggle(ui,code-KEY_1)
	elif code in [KEY_B,KEY_L,KEY_R]: preset(ui,[KEY_B,KEY_L,KEY_R].find(code))

# Compare upgrades against the same saved order or a balanced completion.
func projected(c):
	base = c.home
	draft = c.sites.duplicate()
	if not draft:
		draft = c.built.duplicate()
		draft.append(c.goal())
		fill(0)
	return forecast(c)

# Use a separate tour so a forecast never freezes a real timetable.
func forecast(c,sites := draft):
	var v = c.get_script().new()
	v.home = base
	v.winter.sister_line = c.winter.sister_line
	v.built = sites.duplicate()
	v.shift.shop.owner = c.shift.shop.owner
	v.plans.partner = c.plans.partner
	v.plans.copy_roads(c.plans)
	v.yard.host = c.yard.host
	v.shift.school.crews = c.shift.school.crews
	v.first.seals = c.first.seals if c.built or not sites else c.first.trained_seals(sites[0],base)
	v.peddler.partners = c.peddler.partners.duplicate()
	v.plans.host = c.plans.host
	v.orders.sent = c.orders.sent.duplicate(true)
	v.orders.returns = c.orders.returns.duplicate()
	v.feeders = c.feeders.duplicate()
	v.builders = c.builders.duplicate()
	for town in 3: v.tour.linked[town] = v.orders.sent[town].size()
	v.tour.prepare(v)
	return v

func page(ui):
	var c = ui.s.council
	var v = forecast(c)
	ui.sheet.add_theme_constant_override("separation",3)
	ui.heading("Nine works    /    "+c.NAMES[base]+" railway")
	if paired_load:
		ui.label(ui.sheet,preload("res://freight_pairs.gd").check_draft(v,paired_load),16,ui.GREEN,true).name = "PairForecast"
	else: ui.copy("1–6 switch towns. First two sites set the trade    /    "+c.Bids.terms(draft))
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	for i in 3:
		var title: String = "B    Spread evenly" if not i else ["","L","R"][i]+"    Favor "+c.NAMES[(base+i)%3]
		ui.button(tools,title,preset.bind(ui,i),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if can_preview(ui): ui.button(tools,"I    3D view",inspect_sites.bind(ui),ui.GREEN)
	ui.button(tools,"V    High Mesa",survey.open.bind(ui),ui.GREEN)
	ui.button(tools,"G    Supplies",supply.open.bind(ui),ui.GREEN)
	ui.button(tools,"D    Deliveries",deliveries.open.bind(ui),ui.GREEN)
	var revert = ui.button(tools,"Z    Undo",undo.bind(ui),ui.INK)
	revert.disabled = history.is_empty()
	var grid := GridContainer.new()
	grid.columns = 3
	ui.sheet.add_child(grid)
	var counts := [0,0,0]
	for i in 9:
		var town: int = draft[i]
		var locked: bool = i<c.built.size() or town==base
		var mark := "Open" if i<c.built.size() else ("Home" if town==base else str(SITES.find(i)+1))
		if str(SITES.find(i)+1) in service_edits: mark = "Changed "+mark
		var text: String = mark+"    "+c.NAMES[town]+"\n"+c.WORKS[town][counts[town]]
		if paired_load and town==paired_load.source and counts[town]==paired_load.rank and i<8: text = "★ "+text
		if i in [4,7]: text += "\n"+c.Bids.promise(draft.slice(0,i+1))
		counts[town] += 1
		var b: Button = ui.button(grid,text,toggle.bind(ui,SITES.find(i)),ui.GREEN if town==(base+1)%3 else ui.RED)
		b.disabled = locked
		b.custom_minimum_size.x = 212
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var partner: int = v.tour.queues[1][0][1]
	var trains: int = v.tour.remaining([0,0])
	v.tour.select_schedule(true)
	var premium: int = 18-v.tour.remaining([0,0])
	var first: String = "Tour    /    %s first    •    %d trains    +$%d"%[c.NAMES[partner],trains,18-trains]
	var extra: String = "%s    /    +$%d on %s"%[v.tour.title(v),premium,c.NAMES[v.tour.route(v)]]
	ui.label(ui.sheet,first+"      •      "+extra,16,ui.GREEN,true)
	var road: int = v.outings.stage(v)
	var hub: int = v.outings.terminal(v)
	var service: String
	if road>=0:
		service = c.NAMES[v.outings.routes(v)[1]]+" meets the "+c.NAMES[road]+" stage at "+c.NAMES[hub]
	else:
		service = c.NAMES[hub]+"    /    "+Plans.PERKS[counts[hub]-4]
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	var switcher = ui.button(links,"S    Plan by service    •    "+service,ui.open.bind("service_plans"),ui.GREEN)
	switcher.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(links,"E    Winter express",express.open.bind(ui),ui.GREEN)
	ui.button(links,"Y    Try yard",ui.open.bind("yard_practice"),ui.GREEN)
	ui.button(links,"M    Markets",freight.open.bind(ui),ui.GREEN)
	ui.button(links,"W    Wire",wire.open.bind(ui),ui.GREEN)
	switcher.tooltip_text = "Pick a stage or extra coach. The tour estimate changes with orders and the post clock."
	var table := GridContainer.new()
	table.columns = 7
	var line := preload("res://mesa_line.gd").itinerary(draft)
	table.add_theme_constant_override("h_separation",14)
	ui.sheet.add_child(table)
	for title in ["Town","Works","Trade per work","Peddler runs","Mesa stop","Winter wagons","Spring parties per local"]:
		ui.label(table,title,16,ui.GREEN,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var depots := []
	for town in 3:
		ui.label(table,c.NAMES[town],16,ui.INK,true)
		ui.label(table,str(counts[town]),16,ui.INK)
		var trades: int = draft.slice(0,8).count(town)
		ui.label(table,c.Bids.TERMS[town] if trades else "None",16,ui.INK)
		var runs: int = c.peddler.remaining(c,draft,town)
		ui.label(table,str(runs),16,ui.INK).tooltip_text = "Remaining trips. From the second work here, trade two supplies once per opening for up to six from either neighbor."
		var stop := line.find(town)+1
		ui.label(table,str(stop) if stop else "—",16,ui.INK).tooltip_text = "Each second work extends High Mesa. The stop number is the amount one collection brings back."
		var wagons = ui.label(table,str(v.winter.wagons(counts[town]))+("   + engine" if town==v.winter.engine_home(draft) else ""),16,ui.INK)
		if road>=0 and c.orders.sent[(town+1)%3].size()<3 and c.orders.sent[(town+2)%3].size()<3:
			depots.append(c.NAMES[town])
			wagons.text += "   / depot"
			wagons.mouse_filter = Control.MOUSE_FILTER_STOP
			wagons.tooltip_text = "After the ninth opening, send one order from each neighbour to this town. Its winter crew can pull at any siding. Supply it first to open both spring lines."
		if counts[town]>=4:
			wagons.text += "  ◆"
			wagons.mouse_filter = Control.MOUSE_FILTER_STOP
			wagons.tooltip_text = "Finish a charter and reunite a crew from the third work here or later. Trade the rear three wagons with home in winter ("+v.winter.EXCHANGE[town]+")."
		var sisters: int = c.winter.sister_line
		if sisters>=3 and c.MASK[sisters]&(1<<town):
			var other: int = c.MASK.find(c.MASK[sisters]^(1<<town))
			var six: bool = counts[town]>=3 and counts[other]>=3
			wagons.text += "  ♥"
			wagons.mouse_filter = Control.MOUSE_FILTER_STOP
			var offer := "Swap six wagons" if six else "Swap four wagons"
			wagons.tooltip_text = offer+" with "+c.NAMES[other]+". Three works in each sister town unlock six." + ("\n"+wagons.tooltip_text if wagons.tooltip_text else "")
		var seats = ui.label(table,"2" if counts[town]>=3 else "1    /    2 if first host",16,ui.INK)
		if counts[town]>=4:
			seats.text += "    + return coach"
			seats.mouse_filter = Control.MOUSE_FILTER_STOP
			seats.tooltip_text = "After the ninth opening, send two orders from "+c.NAMES[town]+" to one buyer. Supply the buyer first in winter to bring two groups home there."
	var shared := 0
	for route in 3:
		for stage in range(c.letters.choices[route].size(),3):
			if c.letters.shared(v,3*route+stage): shared += 1
	var summary := "Platform letters    /    %d remaining bookings can share a coach with this plan"%shared
	if c.plans.loan_from>=0:
		var sender: int = c.plans.loan_from
		var benefit := "3 or 6 wagons" if counts[sender]>=3 else "3 wagons"
		summary = "%d shared letters    •    Winter bay at %s    /    %s    •    Spring    /    %s"%[shared,c.NAMES[sender],benefit,"2 groups" if counts[sender]>=3 else "1 group" if counts[sender] else "no bay"]
	if depots and c.plans.loan_from<0:
		summary = "%d shared letters    •    Hold one order per neighbour until work nine for both spring lines and all sidings."%shared
	if guests: summary = c.orders.Lists.summary(c,guests,draft)
	var forecast_row := HBoxContainer.new()
	ui.sheet.add_child(forecast_row)
	ui.label(forecast_row,summary,16,ui.RED,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var evening = ui.button(forecast_row,"P    Evenings",invitations.open.bind(ui),ui.GREEN)
	evening.custom_minimum_size.y = 28
	for style in ["normal","pressed","hover","disabled","focus"]:
		var box = evening.get_theme_stylebox(style)
		box.content_margin_top = 2
		box.content_margin_bottom = 2
	var actions := HBoxContainer.new()
	ui.sheet.add_child(actions)
	ui.button(actions,"F    First two works",pairs.begin.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(actions,"N    "+v.outings.Special.TITLES[v.outings.Special.kind(v)],ui.open.bind("special_plans"),ui.GREEN).tooltip_text = "Compare town specials and their gold targets before you build."
	ui.button(actions,"C    Spring coaches",preview.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(actions,"T    Town stories"+("    ◆" if winter_order else ""),stories.open.bind(ui),ui.GREEN)
	ui.button(actions,"Esc    Discard changes",close.bind(ui,false),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := "Keep for practice" if c.home<0 else "Save building order"
	ui.button(actions,title,close.bind(ui,true),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL

var preview_host := -1

func preview(ui,town := -1):
	preview_host = town
	ui.open("coach_forecast")

func coaches(ui):
	var v = forecast(ui.s.council)
	v.outings.sponsor = preview_host
	v.outings.coaches(ui,v,true)

func can_preview(ui) -> bool:
	return ui.game.bluff!=null and ui.game.cottonwood!=null and ui.game.bend_stop!=null and not ui.game.site_work and (ui.page=="works_plan" or (ui.page=="home_preview" and ui.s.council.home<0))

func inspect_sites(ui):
	if not can_preview(ui): return
	if ui.page=="home_preview": prepare(ui)
	ui.game.site_work = ui.game.FutureWorks.new()
	ui.game.site_work.begin(ui.game,draft[0])
