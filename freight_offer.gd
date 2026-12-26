extends RefCounted

# A priority normally moves the town's direct train to the front. Capture
# the actual ticket first so a split delivery can still earn the contract.
const Flags = preload("res://flag_stops.gd")
var delivery := preload("res://clock_delivery.gd").new()
var options := []
var selected := -1

func collect(chapter):
	options.clear()
	var s = chapter.ui.s
	var plans = s.council.plans
	if plans.partner>=0:
		for town in 3:
			if plans.return_load(s,[town,plans.partner]) and s.available_pair(town,plans.partner):
				options.append({"ticket":town*3+plans.partner,"town":town,"back":true})
		return
	if 2 not in s.stamps: return
	for index in chapter.keys.size():
		var ticket: int = chapter.keys[index]
		var pair := [ticket/3,ticket%3]
		var route: String = chapter.ui.game.Driving.pair_route(s,pair)
		var spare: bool = index==1 and chapter.bay_button.visible and not chapter.crossroads() and ticket==chapter.Survey.pinned(chapter.ui)
		var calls := Flags.offers(s,pair)
		for town in 3:
			if s.stamps[town]!=2 or town not in pair: continue
			var note := "Complete the waiting order" if s.charter.held[town] else "Both bookings together"
			if s.charter.after(s,town,pair[0],pair[1])!=s.charter.COMPLETE:
				if not spare and route not in ["Depot","Creek switch",chapter.ui.game.Driving.FORK]: continue
				var side := pair.find(town)
				if not calls.any(func(call): return call.town==town): continue
				note = "Brake at "+Flags.PLACES[side]
				if calls.size()==2 and side==1 and not Flags.double_call(s,calls): note = "Pass the first flag, brake at Stage road"
				if not spare and route!="Depot": note = ("Local 1" if route=="Creek switch" else "Local 3")+"    /    "+note
			options.append({"ticket":ticket,"town":town,"index":index,"note":note,"spare":spare})

func open(ui):
	if ui.page or not ui.chapter.offer_button.is_visible_in_tree(): return
	if delivery.available(ui.s):
		delivery.open(ui)
		return
	collect(ui.chapter)
	if not options: return
	selected = -1
	ui.open("freight_offer")

func return_page(ui,plans):
	var s = ui.s
	var town: int = plans.partner
	var supply: String = plans.GOODS[town]
	ui.heading(s.TOWNS[town]+"    /    A return load")
	ui.copy([
		"“Send the train back by the forge. I’ll have the iron strapped down by noon.”   — Marta",
		"“The last basket’s for the engine crew. Mind you leave the rest for market.”   — Tomás",
		"“We have seats for six stagehands. Seven if the drummer holds his drum.”   — Mr. Bell"
	][town])
	ui.copy("Brake at the wagon landing to finish one project and bring back "+supply+". Pass it and the project waits for its cargo. Either way, the fare includes $3 for partner freight.")
	var lines: Array = plans.UNLOAD[town]
	ui.copy("After founding, skip the collection trip. Deliver on "+s.council.NAMES[lines[0]]+" or "+s.council.NAMES[lines[1]]+" for two supplies from each town and a step toward the post clock.")
	for i in options.size():
		var p: int = options[i].town
		var title := "%d    %s    /    %s    •    $%d\n%s    /    Brake for %s"%[i+1,s.TOWNS[p],plans.WORK[p][s.stamps[p]],s.pair_quote(p,town),s.request(0,p),s.CARGO[p][s.stamps[p]]]
		var b = ui.button(ui.sheet,title,pick.bind(ui,i),ui.RED if i==selected else ui.GREEN)
		b.custom_minimum_size.x = 810
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"Esc    Back to trains",ui.close,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: String = "Choose a project" if selected<0 else "Return    Drive the local for "+s.TOWNS[options[selected].town]
	var b = ui.button(row,title,drive.bind(ui),ui.RED)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = selected<0

func page(ui):
	var s = ui.s
	var plans = s.council.plans
	if plans.partner>=0:
		return_page(ui,plans)
		return
	ui.heading("A freight partner    /    Today’s trains")
	ui.copy("Choose a town and drive the listed train. Finish its third project to sign a permanent contract for free. Miss the stop and the town stays prioritized.")
	ui.copy("Earn $3 extra for its freight with another town’s passengers. Its winter crew shunts free. Your railway home is a separate choice.")
	ui.sheet.add_theme_constant_override("separation",5)
	for i in options.size():
		var opt = options[i]
		var town: int = opt.town
		var name: String = s.TOWNS[town]
		var title := "%d    %s    /    %s    •    Train %d    /    %s"%[i+1,name,ui.chapter.Booking.WORK[town][2],opt.index+1,opt.note]
		var load: String = s.request(0,opt.ticket/3)+"  +  "+s.request(1,opt.ticket%3)
		var button = ui.button(ui.sheet,title+"\n"+load,pick.bind(ui,i),ui.RED if selected==i else ui.GREEN)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.x = 880
	if selected>=0:
		var town: int = options[selected].town
		ui.label(ui.sheet,"After founding    •    "+plans.ROUTES[town],17,ui.GREEN,true)
		if plans.focus>=0 and plans.focus!=town: ui.copy("This replaces the priority for "+s.TOWNS[plans.focus]+".")
	else:
		ui.copy("Select a ticket to compare supply routes before driving. Hiring after all nine projects costs $%d."%plans.PRICE)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"Esc    Leave unchanged",ui.close,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := "Choose a ticket above"
	if selected>=0: title = "Return    Prioritize "+s.TOWNS[options[selected].town]+" and drive train %d"%(options[selected].index+1)
	var confirm = ui.button(row,title,drive.bind(ui),ui.RED)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.disabled = selected<0

func pick(ui,i: int):
	if ui.page!="freight_offer" or i not in range(options.size()): return
	selected = i
	ui.open("freight_offer")

func drive(ui):
	if ui.page!="freight_offer" or selected not in range(options.size()) or ui.game.moving: return
	var opt: Dictionary = options[selected]
	var s = ui.s
	var plans = s.council.plans
	if s.done or not s.available_pair(opt.ticket/3,opt.ticket%3): return
	collect(ui.chapter)
	if opt not in options: return
	if opt.has("back"):
		ui.chapter.drive_bay(opt.ticket)
		return
	if plans.focus!=opt.town: plans.target = -1
	plans.focus = opt.town
	if opt.spare: ui.chapter.drive_bay(opt.ticket)
	else: ui.chapter.depart(opt.ticket)
