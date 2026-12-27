extends RefCounted

const WORK_YAW := [.33,PI-.29,-.26]
const WORK_PITCH := [.27,.154,.22]
const Early = preload("res://early_services.gd")
var evenings := preload("res://evening_preview.gd").new()
var order_town := -1
var order_link := -1
var order_from_mail := false
var order_crews := preload("res://order_crews.gd").new()
var joint := preload("res://joint_service.gd").new()
var loads := preload("res://tour_loads.gd").new()
var dispatch_map := preload("res://tour_routes.gd").new()
var planner := preload("res://works_plan.gd").new()
var guide := preload("res://home_guide.gd").new()
var job := preload("res://works_job.gd").new()

var bids := preload("res://works_bids.gd").new()

func project(ui,town: int,source := -1,units := 0):
	var c = ui.s.council
	if town not in c.options(): return
	if c.goal()!=town:
		c.prioritize(town)
		ui.game.store_progress()
		ui.open("council")
	elif c.needs_job(town):
		job.start(town,c.built.count(town)/2,source,units)
		ui.open("works_job")
	else: complete(ui,source,units)

func complete(ui,source := -1,units := 0,town := -1):
	var c = ui.s.council
	if town<0: town = c.goal()
	if town<0 or not c.invest(ui.s,town,job,source,units): return
	ui.game.play_effect(preload("res://audio/bell.wav"))
	ui.game.build_shop(4)
	visit(ui,town)
	ui.game.store_progress()

func replay(ui,charter := false):
	var c = ui.s.council
	if not c.finished(): return
	c.tour.restart(charter)
	c.finale = c.tour.runs.size()
	c.report = c.tour.title(c) if charter else "Return engagement"
	ui.game.store_progress()
	ui.open("council")

func pause_charter(ui):
	var c = ui.s.council
	c.tour.pause_charter()
	c.finale = c.tour.runs.size()
	c.report = "Charter paused    •    Resume in Council"
	ui.game.store_progress()
	ui.open("council")

func timetable(ui,c):
	var t = c.tour
	t.prepare(c)
	if t.partners.max()>=0 or t.feeders.max()>=0: ui.sheet.add_theme_constant_override("separation",3)
	ui.heading(c.tour.title(c) if c.tour.charter else c.ENDINGS[c.home])
	var guide := "Dots mark trade routes. Hover for partners." if t.linked.max() else "Guests follow opening order. Freight starts at "+str(c.NAMES[t.queues[1][0][1]])+"."
	if t.junction:
		guide = c.NAMES[t.junction[0]]+" yard    /    BOTH uses one ticket. SOLO sends freight alone and keeps the ticket."
	if t.feeders.max()>=0:
		var links := []
		for source in 3:
			if t.feeders[source]>=0: links.append(t.ABBR[source]+" → "+t.ABBR[t.feeders[source]])
		ui.label(ui.sheet,"FEED    /    Free transfer    •    Freight origin → pickup station    •    "+",   ".join(links),16,ui.GREEN,true)
	if t.partners.max()>=0:
		var pacts := []
		for town in 3:
			if t.partners[town]>=0: pacts.append(t.ABBR[town]+" → "+t.ABBR[t.partners[town]])
		ui.label(ui.sheet,"PACT    /    Free coach → freight    •    "+",   ".join(pacts),16,ui.GREEN,true)
	if t.locals:
		var crews := []
		for town in t.locals:
			var partner: String = "either local" if t.locals[town].size()==2 else t.ABBR[t.locals[town][0]]
			crews.append(t.ABBR[town]+" → "+partner)
		ui.label(ui.sheet,"FREE    /    Passenger local → freight    •    "+",   ".join(crews),16,ui.GREEN,true)
	if t.pilots:
		var lines := []
		for line in t.pilots: lines.append(c.NAMES[line])
		var rules := "Pair either local. B plans freight with a ring." if t.meetings else "Pair either local with a through train."
		if c.winter.supplied.size()<3:
			rules += "    •    Free shunt ready" if c.winter.credit else "    •    P in cab for a shunt"
		ui.copy("FREE    /    "+" and ".join(lines)+"    •    "+rules)
	if t.charter:
		var order: String = c.NAMES[c.built[0]]+" ships newest first, then the other neighbour, then home."
		if not t.guild(c): order = "Home sends crates. Alternate neighbours until one runs out, then finish at home."
		ui.copy(order+" Each match adds $1 on "+c.NAMES[t.route(c)]+". Plan with 1 or 2. Click gold to revise.")
		if t.junction: ui.copy(guide)
	else: ui.copy(guide+" Click Add or press 1 or 2 to plan. Each shared train earns $1 per future paid trip. Click gold to revise. Drive when ready.")
	var note: String = t.reunions.winter_note(c)
	if note and c.winter.supplied.size()<3:
		ui.sheet.add_theme_constant_override("separation",3)
		ui.label(ui.sheet,note,16,ui.RED,true)
	preload("res://tour_board.gd").new().setup(ui)

func page(ui):
	var s = ui.s
	var c = s.council
	ui.sheet.add_theme_constant_override("separation",7)
	if c.home<0:
		guide.compare(ui)
		return
	if c.built.size()<9 or c.tour.legacy:
		ui.heading(c.HOMES[c.home]+"    /    "+s.TOWNS[c.home])
		var rules: String = Early.RULES[c.home] if Early.active(s) else c.RULES[c.home]
		if Early.active(s) and not c.contract: rules += " ★ Stop on gold for a trade."
		if Early.active(s): ui.sheet.add_theme_constant_override("separation",3)
		if Early.active(s) and c.contract: rules += " Contract    "+preload("res://home_contract.gd").reward(c)+"."
		ui.copy(rules)
	if c.tour.charter and not c.finished():
		ui.button(ui.sheet,"Pause charter    /    Save plan and return to seasons",pause_charter.bind(ui),ui.INK)
	elif not c.finished():
		ui.label(ui.sheet,c.power()+"    •    "+inventory(c) if c.built.size()<9 else "Nine works completed",17,ui.RED,true)
	if c.finished():
		ui.heading(c.tour.title(c) if c.tour.charter else c.ENDINGS[c.home])
		if not c.tour.charter and not c.winter.supplied and not c.outings.count(): ui.copy(c.FINISH[c.home])
		else: ui.copy(c.tour.letter(c))
		ui.sheet.add_theme_constant_override("separation",4)
		preload("res://railway_year.gd").page(ui,c,joint)
		if c.tour.record:
			var note: String = c.tour.reunions.winter_note(c) if c.winter.supplied.size()<3 else ""
			var results := "%d trains    /    Best %d    •    +$%d per paid train"%[c.finale,c.tour.remaining([0,0]),c.tour.bonus()]
			if note: results += "    •    "+note
			ui.copy(results)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,"Run another tour    /    Keep best",replay.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c.tour.record:
			var t = c.tour
			var fare: String = "+$%d"%t.premium() if t.charter_record else "+$1 per match"
			var offer: String = t.title(c)+"    /    "+fare+" on "+c.NAMES[t.route(c)]
			if t.paused: offer = "Resume "+offer
			ui.button(row,offer,replay.bind(ui,true),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif c.built.size()==9 and not c.tour.legacy:
		timetable(ui,c)
	elif c.built.size()==9:
		var stages := []
		for line in c.itinerary(): stages.append(c.NAMES[line])
		ui.copy(c.ENDINGS[c.home]+"    /    "+" → ".join(stages))
		line_button(ui,ui.sheet,c.itinerary()[c.finale])
	else:
		var planning := HBoxContainer.new()
		ui.sheet.add_child(planning)
		var title := "Edit nine works" if c.sites else "Plan nine works"
		if c.built.size()==1: ui.button(planning,"P    Second work" if c.shift.future<0 else "P    Wagon %d planned"%(c.shift.future+1),guide.pair.open.bind(ui),ui.GREEN)
		elif c.built.size()<3: title += "    /    Preview the tour and seasons"
		ui.button(planning,title,planner.begin.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c.built.size()>=3:
			var y = c.yard
			var name: String = "Transfer yard    /    Choose a junction" if y.host<0 else c.NAMES[y.host]+" yard    /    "+("Wagon waiting" if y.origin>=0 else "Plan a transfer")
			ui.button(planning,name,y.select.bind(ui,y.host if y.host>=0 else c.built[0]),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not c.built:
			var site: int = c.goal()
			var lock: String = c.first.training_lock(s)
			var task: String = ["Coast","Hold speed","Whistle"][site]
			var label: String = "F    "+c.NAMES[site]+" local    /    "+(lock if lock else task+" to train home crew")
			if not lock and c.first.double_trial(s,site):
				label = "F    "+c.NAMES[site]+"    /    "+task+" then brake in blue for both crews"
			var trial = ui.button(planning,label,c.first.train_home.bind(ui),ui.RED)
			trial.disabled = not lock.is_empty()
			trial.tooltip_text = preload("res://pilot_run.gd").RULES[site]+" Stop on gold. Open "+c.name_for(site)+" first to qualify the "+c.NAMES[c.home]+" crew."
			if c.first.double_trial(s,site):
				trial.tooltip_text += " Your first shipment lets you train both crews within ¼ yard. "+c.first.UNLOCK[site]+"."
		if c.built:
			var service: String = c.first.TITLES[c.built[0]]
			if c.built.size()<3 or c.yard.host>=0: service += "    /    "+c.first.status(c)
			var route = ui.button(planning,service,ui.open.bind("first_work"),ui.GREEN if c.first.active(c) else ui.RED)
			route.tooltip_text = c.first.BOTH[c.built[0]] if c.first.paired(c) else c.first.STORY[c.built[0]]
		if s.celebrated:
			var ready: bool = c.Builders.open_run(c)
			var title_b := "B    Builders’ train" if ready else "B    Crew signed" if c.built.size()%3==2 else "B    Compare sites"
			ui.button(planning,title_b,ui.open.bind("builders_train"),ui.RED if ready else ui.INK)
		for town in c.options():
			var n: int = c.built.count(town)
			var text: String = s.TOWNS[town]+"    /    "+c.name_for(town)
			if not c.built and c.first.apprentices&(1<<town): text += "    •    Both crews trained" if c.first.both_crews&(1<<town) else "    •    Home crew trained"
			var price: String = c.quantities(c.planned_price(town))
			if c.bid_pin and town==c.goal(): text = "Review pinned bill    •    "+text
			elif c.goal()!=town: text = "Plan    •    "+text
			elif not c.missing(town).max() and s.celebrated and not c.needs_fair(s): text = (job.TITLES[town] if c.needs_job(town) else "Build")+"    •    "+text
			else: text = "Planned    •    "+text
			var reward: String = c.PERKS[n] if c.built.size()<8 else "Unlock "+c.ENDINGS[c.home]
			var links: Array = c.letters.links(c,town)
			reward += "    •    "+("Shared coach with "+", ".join(links) if links else c.orders.JOBS[town])
			if not c.built:
				reward = c.PERKS[n]+"    •    "
				if c.first.both_crews&(1<<town): reward += c.first.UNLOCK[town]
				elif c.first.double_trial(s,town): reward += "Blue stop → "+c.first.UNLOCK[town]
				else: reward += c.first.PROMISE[town]
			var detail := reward
			if c.built.size()==1:
				reward = ("Guild" if town==c.built[0] else "Co-op")+" for works 3–9    •    "+bids.terms(c.built+[town])
			if c.built.size() in [3,6]:
				reward = c.PERKS[n]+"    •    Night watch %d    /    "%(1+c.built.size()/3)+c.midnight.TOOLS[town]
			if c.built.size() in [4,7]:
				reward = c.PERKS[n]+"    •    "+bids.promise(c.built+[town])
			if n==1 and c.built.size()<8:
				reward += "    •    Peddler"
				if c.plans.stage_line(town)>=0: reward += " + 2× stage"
			var action := bids.begin.bind(ui) if c.bid_pin and town==c.goal() else project.bind(ui,town)
			var pick: Button = ui.button(ui.sheet,text+"\n"+price+"    /    "+reward,action,ui.RED if c.goal()==town else ui.GREEN)
			if not c.built: pick.tooltip_text = "Last coach    /    "+c.coach.TITLES[c.coach.works.FOUNDERS+town]+"\n"+c.coach.works.RULES[town]
			if links: pick.tooltip_text = c.orders.JOBS[town]+"    •    Carry both bookings in Platform letters to recruit a winter crew."
			if c.built.size() in [3,6]:
				pick.tooltip_text = detail+"\nMidnight wire    /    "+c.midnight.RULES[town]+("\n"+pick.tooltip_text if pick.tooltip_text else "")
			if c.built.size() in [4,7]:
				pick.tooltip_text = detail+"\n"+bids.EXCHANGE_NOTES[town]+"\nUse Neighbours’ offers. Two exchanges in one town double capacity."
			if c.built.size()==1:
				pick.tooltip_text = detail+"    •    Use the agreement in Neighbours’ offers.\nSummer    •    "+c.water.promise(c.built+[town])
				pick.tooltip_text += "\nSpring pass    •    "+("Two "+c.NAMES[town]+" groups share a seat." if town==c.built[0] else c.NAMES[c.built[0]]+" and "+c.NAMES[town]+" groups share a seat.")
				var backhaul: String = "Two crates from the town you skip. All six freight bonuses go to "+c.NAMES[town] if town==c.built[0] else "A crate from each partner, in building order. Partners split six freight bonuses"
				pick.tooltip_text += "\nFounders’ Week    •    "+backhaul+"."
			if n==1 and c.built.size()<8:
				var road: int = c.plans.stage_line(town)
				if road>=0: pick.tooltip_text += "\n"+c.NAMES[road]+" receives 4 "+c.GOODS[town]+" by stage instead of 2."
				pick.tooltip_text += "\nJ → R    Open a two-train trade circuit. Spend "+c.peddler.supply(c,town)+" for up to 2 supplies at the first stop and 3 at the second."
			if town!=c.home:
				pick.tooltip_text += "\nSpring    /    "+preload("res://spring_sites.gd").consequence(c,town)
			if c.first.paired(c) and town!=c.home:
				var call := "First call +%d"%(n+2) if town==c.built[0] else "Second call +%d"%(n+1)
				pick.text = pick.text.replace(c.name_for(town),c.name_for(town)+"    •    "+call)
			if c.peddler.waiting.max()>=0: pick.tooltip_text += "\nOpening this work ends all unfinished trade circuits."
			var sister: int = s.charter.sister_line(c)
			if sister>=3 and c.MASK[sister]&(1<<town) and n<2 and c.built.size()<8:
				var partner: int = c.MASK.find(c.MASK[sister]^(1<<town))
				var extra: String = "♥  "+c.NAMES[partner]+" sends +1 "+c.GOODS[partner]+" for two gold stops on the "+c.NAMES[sister]+"."
				pick.tooltip_text = extra+("\n"+pick.tooltip_text if pick.tooltip_text else "")
			pick.disabled = not c.bid_pin and c.goal()==town and (c.missing(town).max()>0 or not s.celebrated or c.needs_fair(s))
		if Early.active(s): Early.board(ui)
		elif not s.celebrated: ui.copy("Ride the first night train to open construction.")
		else:
			if not s.fair.opened:
				ui.button(ui.sheet,"Open the fair to start the second round" if c.needs_fair(s) else "Prepare the valley fair    /    Required after three works",ui.open.bind("town"),ui.RED if c.needs_fair(s) else ui.INK)
			for i in 2:
				var row := HBoxContainer.new()
				ui.sheet.add_child(row)
				for j in 3: line_button(ui,row,i*3+j)
	if c.built:
		var names := []
		for i in 3:
			names.append("%s  %d"%[s.TOWNS[i],c.built.count(i)])
		var ledger := HBoxContainer.new()
		ui.sheet.add_child(ledger)
		ui.button(ledger,"Works ledger    /    "+"    •    ".join(names),ui.open.bind("works_ledger"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c.tour.charter_record:
			for i in (1 if c.tour.guild(c) else 2):
				var b = ui.button(ledger,c.NAMES[c.built[i]]+" pennant",inspect_flag.bind(ui,i),ui.GREEN)
				b.tooltip_text = "One gold stitch per shared train on your best charter"
		if c.built.size()<9:
			var who: int = bids.offer(c,c.goal())
			var offer := "Neighbours’ offers"
			if c.bid_pin: offer += "    •    Pinned ×%d"%c.bid_pin[3]
			elif who>=0: offer += "    •    Ready with "+bids.name_of(c,who)
			ui.button(ledger,offer,bids.begin.bind(ui),ui.RED if who>=0 else ui.GREEN)
	if c.Contract.available(s):
		var back := HBoxContainer.new()
		ui.sheet.add_child(back)
		var title := "Supply contract" if not c.contract else ("Move contract" if c.Contract.can_sign(c) else "View contract")
		ui.button(back,"G    "+title,ui.open.bind("supply_contract"),ui.RED if c.Contract.can_sign(c) else ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c.built.size() in range(1,9):
			ui.button(back,"F    "+c.shift.title(c),ui.open.bind("founders_shift"),ui.RED if c.shift.step==1 else ui.INK)
		if c.peddler.towns(c):
			var waiting: int = 3-c.peddler.waiting.count(-1)
			ui.button(back,"J    Peddler trains"+("    /    %d waiting"%waiting if waiting else ""),ui.open.bind("peddler"),ui.RED if waiting else ui.GREEN)
		preload("res://sister_quote.gd").offer(ui,back)
		ui.button(back,"Back to the railway",ui.close,ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif Early.active(s):
		var back := HBoxContainer.new()
		ui.sheet.add_child(back)
		preload("res://sister_quote.gd").offer(ui,back)
		ui.button(back,"Back to the railway",ui.close,ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else: ui.button(ui.sheet,"Back to the railway",ui.close,ui.GREEN)

func inspect_flag(ui,index: int):
	var g = ui.game
	ui.close()
	g.leave_porch()
	g.reset_view()
	var side := 1-2*index
	g.focus = g.cars[0].transform*Vector3(-1.42,1.645,.646*side)
	g.yaw = g.cars[0].rotation.y+(-.44 if index==0 else PI+.44)
	g.pitch = .065
	g.distance = 1.64
	g.update_view()

func freight_case(ui):
	var c = ui.s.council
	if not c.built: return
	visit(ui,c.built[0])
	var display = preload("res://freight_case.gd").new()
	ui.game.add_child(display)
	display.build(ui)

func ledger(ui):
	var c = ui.s.council
	var header := HBoxContainer.new()
	ui.sheet.add_child(header)
	ui.label(header,"The valley we built    /    %d of 9"%c.built.size(),27,ui.INK,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(header,"B    Freight case    /    %d delivered"%(c.built.size()-c.orders.count(c)),freight_case.bind(ui),ui.GREEN)
	ui.sheet.add_theme_constant_override("separation",5)
	var counts := [0,0,0]
	for index in c.built.size():
		var town: int = c.built[index]
		var n: int = counts[town]
		ui.label(ui.sheet,c.WORKS[town][n]+"    •    "+ui.s.TOWNS[town]+"    /    "+(c.PERKS[n] if index<8 else c.ENDINGS[c.home]),17,ui.GREEN,true)
		ui.label(ui.sheet,c.STORY[town][n],15,ui.INK)
		counts[town] += 1
	if c.shift.shop.owner>=0:
		ui.sheet.add_theme_constant_override("separation",3)
		var shop = c.shift.shop
		ui.button(ui.sheet,"S    Visit company store    /    "+c.NAMES[shop.line(c,shop.owner)]+"    •    +$3 per booking",ui.open.bind("company_store"),ui.GREEN)
	var visits := HBoxContainer.new()
	ui.sheet.add_child(visits)
	for i in 3:
		if not counts[i]: continue
		var b: Button = ui.button(visits,"Visit "+c.NAMES[i],visit.bind(ui,i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.plans.loan_from>=0 and counts[c.plans.loan_from]:
		var b = ui.button(visits,"V    Weathervane",visit_vane.bind(ui),ui.GREEN)
		b.tooltip_text = c.NAMES[c.plans.partner]+" engine    /    "+c.NAMES[c.plans.loan_from]+" wagons    •    Three works add a second wagon."
	var featured := counts.find(6)
	if featured>=0:
		var detail: String = ["At the hearth","Grain towers","Ring theatre bell"][featured]
		ui.button(visits,detail,close_up.bind(ui,featured),ui.RED)
	if ui.game.mesa_line: ui.button(visits,"M    High Mesa",ui.game.mesa_line.open.bind(ui),ui.GREEN)
	if c.first.seals:
		var names := PackedStringArray()
		for town in 3:
			if c.first.qualified(town): names.append(c.NAMES[town])
		var pins = ui.button(visits,"Crew badges",visit_badges.bind(ui),ui.GREEN)
		pins.tooltip_text = " + ".join(names)+"    /    "+c.NAMES[c.built[0]]
	ui.button(visits,"Back to the council",ui.open.bind("council"),ui.INK)

func visit_badges(ui):
	var game = ui.game
	var c = ui.s.council
	if not c.first.seals: return
	var site = game.landmarks[c.built[0]]
	if not site: return
	visit(ui,c.built[0])
	game.focus = site.to_global(site.signs[0].get_center())
	game.visit_focus = game.focus
	game.yaw = site.rotation.y+.11
	game.pitch = .08
	game.distance = 3.65
	game.update_view()

func visit_vane(ui):
	var game = ui.game
	var town: int = ui.s.council.plans.loan_from
	if town<0: return
	var site = game.landmarks[town]
	if not site or not site.vane: return
	ui.close()
	game.leave_porch()
	game.reset_view()
	game.focus = site.to_global(site.vane.pivot+Vector3.UP*.12)
	game.yaw = site.rotation.y+.23
	game.pitch = .15
	game.distance = 1.98
	game.update_view()
	site.vane.gust(site)

func close_up(ui,town: int):
	var game = ui.game
	var site = game.landmarks[town]
	if not site or site.level!=6: return
	ui.close()
	game.leave_porch()
	game.reset_view()
	game.focus = site.to_global([Vector3(.05,.934,.74),Vector3(0,2.41,.04),Vector3(0,3.49,0)][town])
	game.yaw = [.13,PI+.45,-.18][town]
	game.pitch = [.045,.31,.085][town]
	game.distance = [3.44,6.44,3.58][town]
	game.update_view()
	if town==2:
		site.ring()
		game.play_effect(preload("res://audio/bell.wav"))

func visit(ui,town: int):
	var game = ui.game
	var site = game.landmarks[town]
	if not site: return
	ui.close()
	game.leave_porch()
	game.reset_view()
	game.focus = site.to_global([Vector3(0,1.51,.35),Vector3(0,1.61,.19),Vector3(0,1.99,.48)][town])
	game.yaw = WORK_YAW[town]
	game.pitch = WORK_PITCH[town]
	game.distance = [7.46,8.95,9.88][town]
	if site.vane:
		game.focus.y += [.45,.24,.69 if site.level==6 else .24][town]
		game.distance = minf(10.5,game.distance+.46)
	# Include the night office even on narrow windows. Keep the works
	# sign in frame on the far side of the portrait.
	if game.night_office and game.night_office.host==town:
		var booth = game.night_office
		var narrow := 1.-smoothstep(1.,1.6,ui.get_viewport().get_visible_rect().size.aspect())
		game.focus = game.focus.lerp(booth.to_global(booth.TARGET),.16+.21*narrow)
		game.distance = minf(10.5,game.distance*(1.+.095*narrow))
		if town==1: game.pitch = .46 # Look over the school roof across the tracks.
	game.visiting = town
	game.visit_focus = game.focus
	game.sign_press = Vector2.INF
	game.update_view()
	ui.chapter.sync()

func inventory(c) -> String:
	return ("%d iron    %d food    %d hand"%c.stock)+("" if c.stock[2]==1 else "s")

func line_button(ui,row,line: int):
	var c = ui.s.council
	var caption: String = c.NAMES[line]
	if c.built.size()<9: caption += "\n+"+c.quantities(c.yield_for(line))
	else: caption = "Drive    /    "+caption
	var b: Button = ui.button(row,caption,choose.bind(ui,line),ui.GREEN)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 243
	b.tooltip_text = cargo(ui.s,line)
	var pair: int = c.pair_for(ui.s,line)
	var crew: int = ui.s.CabSchool.active(ui.s,[pair/3,pair%3])
	if crew>=0:
		b.tooltip_text += "\n"+ui.s.CabSchool.PEOPLE[crew]+"    /    "+ui.s.CabSchool.PRIZES[crew]
	for source in 3:
		if c.feeders[source]==line:
			b.tooltip_text += "\n"+c.NAMES[source]+" feeder    /    "+ui.s.CabSchool.Feeder.benefit(c,source)
	if c.shift.shop.on_line(c,line):
		b.text = b.text.replace(c.NAMES[line],c.NAMES[line]+" + store")
		b.tooltip_text += "\nCompany store    /    "+c.shift.shop.benefit(c,c.shift.shop.owner)
	if c.shift.next(c)==line:
		b.text = "◆    "+b.text
		b.tooltip_text += "\n"+c.shift.hint(c)
	if c.contracted_supplier(line)>=0:
		b.tooltip_text += "\nContract    "+preload("res://home_contract.gd").reward(c)
		b.tooltip_text += "\nW    Inspect the load aboard. Brake earlier with a heavy car."
		b.text = b.text.replace(c.NAMES[line],c.NAMES[line]+"  ✓")
	if c.plans.loan_source(c,line)>=0:
		b.text = b.text.replace(c.NAMES[line],c.NAMES[line]+" + bay")
		b.tooltip_text += "\nW    Look for the linked brass rings. Brake on gold at the last stop for an extra supply."
	var stage: String = c.plans.stage_note(c,line)
	if stage:
		b.text = b.text.replace(c.NAMES[line],c.NAMES[line]+" + stage")
		b.tooltip_text += "\n"+stage+"    /    Two works there double the delivery."
	var transfer: String = c.plans.tip(c,line)
	if c.yard.collects(c,line): b.tooltip_text += "\nCollect the wagon from "+c.NAMES[c.yard.origin]
	if transfer: b.tooltip_text += "\n"+transfer
	Early.mark_sisters(b,ui.s,c,line)

func cargo(s,line: int) -> String:
	var key: int = s.council.pair_for(s,line)
	return s.request(0,key/3)+"  +  "+s.request(1,key%3)

func venue(s) -> int:
	for i in 3:
		if s.fair.can_build(i,s.funds): return i
	return -1

func action(ui):
	var s = ui.s
	if s.council.finished(): ui.open("town_clocks")
	elif s.council.home<0: ui.open("council")
	elif venue(s)>=0: ui.build_venue(venue(s))
	elif not s.fair.opened and s.fair.ready(): ui.festival()
	elif s.council.needs_fair(s): ui.open("fair")
	else: ui.open("council")

func ready(c,s) -> bool:
	return c.built.size()<9 and c.home>=0 and s.celebrated and not c.needs_fair(s) and not c.missing(c.goal()).max()

func sync(ui):
	var s = ui.s
	var c = s.council
	var h = ui.chapter
	ui.left.text = "Chapter II    /    Valley council"
	ui.instruction.text = "The night train has arrived. Choose a permanent home for your railway."
	h.keys = [-1,-2]
	var captions := ["Choose your home\nCompare three ways to run the railway","Valley fair\nVisit the fair" if s.fair.opened else "Valley fair\nBuild venues and bring the guests"]
	if c.home>=0:
		ui.instruction.text = c.report
		h.orders.show()
		h.orders.text = "Orders    %d"%c.orders.count(c) if c.built else "Compare works"
		ui.left.text = inventory(c)
		if c.home==1:
			h.band.show()
			h.band.text = "Plant row" if c.market.available(c) else "Market"
			for row in c.market.trees.size():
				if c.market.water[row]==c.market.peak(row):
					h.band.text = "Sell fresh"
					break
		if c.home==0:
			h.band.show()
			h.band.text = "Engine works"
		if c.home==2:
			h.band.show()
			h.band.text = "Road show" if c.troupe.shows.size()>c.troupe.road.bills.size() else "Company"
			if c.troupe.available(c):
				h.band.text = "Take stage" if c.troupe.cast.size()==3 else "Cast %d/3"%c.troupe.cast.size()
		h.keys = c.suggestions(s)
		if c.finished():
			h.build_now.show()
			h.build_now.text = "Noon bells    %d/3"%c.clocks.count()
			if c.clocks.message: ui.instruction.text = c.clocks.message
			h.keys = [-5,-1]
			captions = ["Winter freight    /    %d of 3 supplied\nSort wagons and hire loading crews"%c.winter.supplied.size(),c.ENDINGS[c.home]+"\nRead the last letter"]
			if c.winter.supplied.size()==3:
				h.keys = [-6,-1]
				captions = ["Spring excursions    /    %d of 3\nFind seats for nine parties"%c.outings.count(),c.ENDINGS[c.home]+"\nRead the last letter"]
			elif c.winter.job>=0:
				captions[0] = c.winter.TARGETS[c.winter.job]+"\nOpen the winter sidings"
				if c.winter.plan:
					var first: int = c.winter.plan.front()
					h.keys = [first,-5]
					captions = ["Drive "+c.NAMES[first]+"\n"+c.winter.waybill(c),captions[0]+"    •    %d planned"%c.winter.plan.size()]
			ui.left.text = "" if c.clocks.message else "Winter freight    /    %d of 3 supplied"%c.winter.supplied.size()
			if c.winter.job>=0 and not c.clocks.message: ui.left.text = c.winter.TARGETS[c.winter.job]+"    •    %d trains run"%c.winter.runs
			if c.winter.job>=0 and not c.clocks.message:
				ui.instruction.text = "Free shunt    •    Open winter sidings" if c.winter.credit else (("Gold at second stop for a free shunt" if c.winter_crew(c.winter.plan.front()) else "Stop on gold twice for a free shunt") if c.winter.plan and c.winter.plan.front()>=3 else "Winter freight")
			var outing = c.outings
			if c.water.available(c):
				h.keys = [-7,-1]
				ui.left.text = "Summer water    /    %d of 3"%c.water.served.size()
				captions[0] = "Summer water trains\nChoose a town to supply" if c.water.job<0 else c.water.JOBS[c.water.job]+"\nPlan a water transfer"
				if outing.count()<3:
					h.keys[1] = -6
					captions[1] = "Spring excursions\n%d of 3 outings"%outing.count()
				if c.water.served.size()==3 and c.water.job<0: captions[0] = "Summer water trains\nRead the three replies"
			if c.mail.unlocked(c) and c.water.job<0 and not c.winter.plan:
				var post = c.mail
				h.keys = [-8,-1]
				ui.left.text = "Autumn mail    /    %d of 3"%post.delivered.size()
				captions = ["Autumn mail\n"+("Read the replies or replay" if post.delivered.size()==3 else "Choose a mail relay"),"Valley council\nRevisit the seasons"]
				if post.job>=0: captions[0] = post.JOBS[post.job]+"\nBag at "+post.NAMES[post.state&3]
				if post.plan:
					h.keys = [-9,-8]
					captions = ["Drive "+c.NAMES[post.plan.front()]+"\nMail from "+post.NAMES[post.state&3],"Review mail route\n%d planned"%post.plan.size()]
			if c.midnight.available(c):
				h.keys = [-11,-1]
				ui.left.text = "Midnight wire    /    %d of 9 lamps"%c.midnight.visits.size()
				captions = ["Midnight wire\n"+("See your lamps or replay" if c.midnight.visits.size()==9 else "Reconnect the valley by night"),"Valley council\nRevisit the seasons"]
				if c.ditch.unlocked(c):
					h.keys = [-13,-11]
					ui.left.text = c.season_title()
					captions = ["The acequia\n"+("Choose a permanent headgate" if c.ditch.hub<0 else "Choose a project" if c.ditch.job<0 else "Set the gate and run a train"),"Midnight wire\nSee your lamps or replay"]
					if c.coach.available(c):
						h.keys = [-14,-1]
						ui.left.text = "Last coach    /    %d of 6 evenings"%(6-c.coach.best.count(0))
						captions = ["Last coach\n"+("Take the gardeners home" if c.coach.job<0 else c.coach.TITLES[c.coach.job]+" from "+c.coach.STOPS[c.coach.state[c.coach.current]]),"Valley council\nRevisit the garden or seasons"]
						if c.coach.job>=c.coach.works.FIRST:
							ui.left.text = "Works evening    /    %d trains"%c.coach.history.size()
						elif c.coach.job>=6:
							ui.left.text = "Lantern Fair    /    Night %d of 6"%(c.coach.job-5)
						if c.markets.available(c):
							var market = c.markets
							h.keys = [-19,-1]
							ui.left.text = "Market days    /    %d of 6"%(6-market.best.count(0))
							var offer: String = "Settle a warehouse" if market.supplier<0 else "Choose a market day"
							if market.job>=0: offer = market.DAYS[market.job]+"    /    %d crates"%(market.state.size()-1)
							if market.plan: offer = market.DAYS[market.job]+"    /    %d planned"%market.plan.size()
							captions = ["Market days\n"+offer,"Valley council\nRevisit the garden or seasons"]
							if market.job>=12:
								ui.left.text = "Valley Hospital    /    %d of 6"%(6-market.hospital.best.count(0))
								captions[0] = "Valley Hospital\n"+offer
							elif market.job>=6:
								ui.left.text = "Founders’ Week    /    %d of 6"%(6-market.week.best.count(0))
								captions[0] = "Founders’ Week\n"+offer
							if market.job<0 and not 0 in market.best:
								h.keys = [-20,-1]
								ui.left.text = "Milestones    /    %d of 54"%market.Register.total(market)
								captions = ["The Sunday book\n"+market.Register.next(market),"Valley council\nReplay a chapter"]
								var mixed = market.mixed
								if market.Register.ready(c) and (mixed.history or mixed.plan or mixed.number>1):
									h.keys = [-25,-20]
									ui.left.text = "Mixed shift %d    /    %d gold"%[mixed.number,mixed.gold]
									var resume := "%d run    •    %d planned"%[mixed.history.size(),mixed.plan.size()]
									captions = ["Mixed shift\n"+("See results and next shift" if mixed.history.size()==8 else resume),"Sunday book\nReturn to the garden"]
							var nights: int = c.coach.fair.nights.size()
							if market.job<0 and nights and h.keys[0]!=-25:
								h.keys[1] = -27
								captions[1] = "Lantern Fair\n"+("See the closing score" if nights==6 else "Night %d    /    "%(nights+1)+c.coach.TITLES[6+nights])
						if c.coach.plan.steps:
							var step: int = c.coach.plan.steps.front()
							h.keys = [-16,-14]
							captions = ["Drive "+("relief" if step&16 else "main")+" coach\n"+c.coach.STOPS[c.coach.origin_for(step)]+" to "+c.coach.STOPS[step%4],"Review coach plan\n%d planned"%c.coach.plan.steps.size()]
			elif c.mail.delivered.size()==3 and c.mail.job<0 and c.water.job<0 and outing.count()<3:
				h.keys = [-6,-1]
				ui.left.text = "Spring excursions    /    %d of 3"%outing.count()
				captions[0] = "Spring excursions\nFinish all three for Midnight wire"
			if outing.host>=0 and not c.winter.plan:
				h.keys = [-6,-1]
				ui.left.text = "%d trains run"%outing.history.size()
				captions = [outing.EVENTS[outing.host]+"    /    Spring excursions\nChoose a train for the next parties","Valley council\nWinter freight and closing tour"]
			if joint.available(c):
				h.keys[1] = -12
				captions[1] = "Pair freight and passengers\nCompare shared timetables"
			if outing.host>=0 and outing.plan.steps and not c.winter.plan:
				h.keys = [-23,-6]
				captions = ["Review passenger timetable\n%d planned    /    "%outing.plan.steps.size()+c.NAMES[outing.plan.steps.front()],"Spring excursions\nChoose a train"]
			if c.clocks.active>=0:
				h.build_now.text = "Noon bells    /    All six trains"
				ui.instruction.text = "Wind to noon    •    Red Bluff    /    Cottonwood    /    Silver Bend"
				ui.left.text = c.clocks.times()
				h.keys = c.clocks.departures(c)
				captions.clear()
				for line in h.keys: captions.append(c.clocks.preview(c,line))
		else:
			captions.clear()
			for line in h.keys:
				if c.built.size()==9 and not c.tour.legacy:
					var t = c.tour
					var kind := "Shared train" if t.shared(t.cursor) else ("Coach" if line==t.next(t.cursor,0) else "Freight")
					if t.transfer(t.cursor) and line==t.next(t.cursor,0): kind = "Loading crew" if t.meeting(t.cursor) else "Circuit pact" if t.pact(t.cursor) else "Feeder" if t.feeder(t.cursor)>=0 else "Free relay" if t.pilot(t.cursor) else "Yard transfer"
					var note: String = t.hint(line)
					if t.plan: note = "Next in plan    •    %d left"%t.plan.size() if t.plan.front()==line else "Change course and clear plan"
					captions.append("Drive "+c.NAMES[line]+"    /    "+kind+"\n"+t.cargo(line)+"\n"+note)
					continue
				var gain: String = "+"+c.quantities(c.yield_for(line)) if c.built.size()<9 else c.ENDINGS[c.home]
				var tip: String = c.power() if c.built.size()<9 else "Leg %d of %d    •    Other trains keep your place"%[c.finale+1,c.itinerary().size()]
				var exchange: String = c.plans.tip(c,line)
				if c.plans.stage_source(line)>=0 and c.built.size()<9: tip = c.plans.stage_note(c,line)
				if exchange: tip = exchange
				if c.troupe.needs(c,line): tip = "Bring "+c.troupe.PEOPLE[line*2]+" and "+c.troupe.PEOPLE[line*2+1]+" aboard"
				if c.letters.request(c,line-3)>=0: tip = "Stop on gold for "+c.letters.TITLES[line-3].to_lower()
				if c.home==1 and line>=3 and c.market.loads(line): tip = "Load fruit for the next train away from Cottonwood"
				if c.home==1 and c.market.trees and (c.market.pay(c,c.market.water,line) or (c.market.plan and c.market.plan.front()==line)):
					tip = c.market.caption(c,c.market.water,line)
				if c.opening and line==c.opening.front() and not c.market.plan and not c.troupe.road.plan:
					tip = "Your plan    •    %d left for "%c.opening.size()+c.name_for(c.goal())
				var road = c.troupe.road
				if road.plan and road.line_for(c,road.plan.front())==line:
					tip = road.describe(c,road.sheds,road.plan.front())
				if c.first.bonus(c,line).max(): tip = c.first.TITLES[c.built[0]]+"    •    Includes "+c.quantities(c.first.bonus(c,line))
				if c.yard.collects(c,line): tip = "Collect the wagon from "+c.NAMES[c.yard.origin]
				if c.shift.next(c)==line: tip = c.shift.hint(c)
				if c.plans.target>=0 and c.plans.partner>=0 and c.built.size()<9 and not (c.opening or c.market.plan or road.plan):
					var pinned: Array = c.plans.route_to(c.plans.target)
					if pinned and line==pinned.front():
						tip = "★ Clock in "+c.NAMES[c.plans.target]+"    •    %d left"%pinned.size()
				captions.append("Drive "+c.NAMES[line]+"    /    "+gain+"\n"+cargo(s,line)+"\n"+tip)
			var mesa = ui.game.mesa_line
			var site: int = ui.game.visiting
			if mesa and site in mesa.stops and c.built.size() in range(2,9) and c.built.back()==site and c.built.count(site)==2 and not c.peddler.collected:
				h.mesa.text = "New stop    /    "+mesa.NAMES[site]+"\nShift M    High Mesa"
				h.mesa.show()
			var available := preload("res://works_choice.gd").funded(s)
			if available and c.options().size()==2:
				h.review.text = ("Both sites ready" if available.size()==2 else c.name_for(available.front())+" ready")+"\nShift B    Build options"
				h.review.show()
			# Keep a train available, but offer the funded work before another haul.
			if not c.bid_pin and ready(c,s) and not c.market.plan and not c.troupe.road.plan:
				var town: int = c.goal()
				var task: String = job.TITLES[town] if c.needs_job(town) else "Review construction"
				h.keys = [-4,h.keys.front()]
				var perk: String = c.PERKS[c.built.count(town)] if c.built.size()<8 else c.ENDINGS[c.home]
				captions = [task+"    /    "+c.NAMES[town]+"\n"+c.name_for(town)+"    •    Supplies ready\n"+perk+"    •    "+c.orders.JOBS[town],captions.front()]
			elif c.built and c.built.size()<9 and not c.needs_fair(s) and not c.market.plan and not c.troupe.road.plan:
				var who: int = bids.offer(c,c.goal())
				if who>=0:
					h.keys = [-10,h.keys.front()]
					captions = ["Review "+bids.name_of(c,who)+" offer\n"+c.name_for(c.goal())+"    •    Ready with help\n"+bids.summary(c,who),captions.front()]
			h.build_now.show()
			if venue(s)>=0: h.build_now.text = "Build "+s.fair.VENUES[venue(s)]+"    $70"
			elif not s.fair.opened and s.fair.ready(): h.build_now.text = "Open the valley fair"
			elif c.needs_fair(s): h.build_now.text = "Valley fair    /    %d of 6 guests"%(s.fair.guests[0]+s.fair.guests[1]+s.fair.guests[2])
			elif c.built.size()<9:
				h.build_now.text = ("Pinned    •    " if c.bid_pin else "")+"%d / 9    •    %s    /    %s"%[c.built.size(),c.name_for(c.goal()),c.quantities(c.missing(c.goal()))]
			elif not c.tour.legacy:
				ui.left.text = "Guests %d/9    •    Loads %d/9"%c.tour.cursor.slice(0,2)
				h.build_now.text = "Tour timetable"
			else: h.build_now.text = "Closing tour    /    %d of %d"%[c.finale,c.itinerary().size()]
	if c.connections.returning:
		h.keys = [-26,-1]
		captions = ["Mesa connections\n%d of 8 trains"%c.connections.history.size(),"Valley council\nReturn to town"]
	if ui.game.at_garden():
		ui.instruction.text = "Click a bed or press Return for letters"
		ui.left.text = c.NAMES[c.ditch.hub]+"    /    Headgate"
		if ui.game.headgate.visitors.arms: ui.instruction.text = "Click a guest or bed    •    Return for letters"
		if ui.game.headgate.cabinet.selected>=0: ui.instruction.text = "Click the cabinet, a guest or a bed"
		if ui.game.headgate.toys.selected>=0: ui.instruction.text = "Click the toy train, cabinet, guests or beds"
		if ui.game.at_toys():
			var toys = ui.game.headgate.toys
			var i: int = toys.selected
			h.keys = [-19,-15]
			captions = ["Market days\nBack to the warehouse","Station garden\nVisit the flower beds"]
			ui.left.text = c.markets.DAYS[i]+"    /    %d trains"%toys.records[i]
			ui.instruction.text = "1–6 or ← →    Wagons    •    Return    Story"
			if toys.mail.has(i): ui.instruction.text = "← →    Wagons    •    Return    Story    •    R    Letters"
			if toys.gifts.has(i): ui.instruction.text = "← →    Wagons    •    R    Letters    •    G    Gifts"
			if toys.inspecting(ui.game):
				ui.instruction.text = "← →    Gifts    •    Return    Story    •    Esc    Wagon"
				ui.left.text = toys.Gifts.TITLES[toys.gift]
			var street = toys.village
			if toys.house.here(ui.game):
				h.keys[0] = -24 if toys.house.menu(ui)=="valley_hospital" else -1
				captions[0] = "Valley Hospital\nReview orders" if h.keys[0]==-24 else "Council\nResume a service"
				i = toys.house.selected
				ui.left.text = c.markets.DAYS[i+12]+"    /    "+c.NAMES[c.markets.hospital.hosts[i%2]]
				ui.instruction.text = "1–6 or ← →    Rooms    •    Return    Story"
			elif street.here(ui.game):
				h.keys[0] = -22 if street.menu(ui)=="founders_week" else -1
				captions[0] = "Founders’ Week\nChoose an evening" if h.keys[0]==-22 else "Council\nResume a service"
				i = street.selected
				ui.left.text = street.STREET[i]+"    /    "+c.NAMES[c.markets.week.partners[i%2]]
				ui.instruction.text = "1–6 or ← →    Buildings    •    Return    Story"
		elif ui.game.at_cabinet():
			h.keys = [-14,-15]
			captions = ["Last coach\nReturn to the timetable","Station garden\nVisit the flower beds"]
			ui.left.text = "Keepsakes    /    %d of 6"%(6-c.coach.best.count(0))
			ui.instruction.text = "Click a keepsake    •    1–6 or Return to read"
			if ui.game.headgate.cabinet.lamps:
				ui.instruction.text = "1–6    Keepsakes    •    F    Fair lamps    •    Return    Read"
			if ui.game.headgate.cabinet.founder>=0:
				ui.left.text = "Keepsakes    /    %d of 7"%(7-c.coach.best.count(0))
				ui.instruction.text = "7    Reunion    •    1–6    Keepsakes    •    Return    Read"+("    •    F    Lamps" if ui.game.headgate.cabinet.lamps else "")
		elif ui.game.at_visitors():
			var guests = ui.game.headgate.visitors
			ui.left.text = guests.PEOPLE[guests.focus]+"    /    "+c.NAMES[guests.focus]
			ui.instruction.text = "Click a guest or press Return to read"
	if ui.game.at_night_office():
		ui.instruction.text = "Return    Mail    •    R    Route plates"
		var m = c.mail
		var booth = ui.game.night_office
		if booth.keys.earned: ui.instruction.text = "Return   Mail    •    R   Plates    •    K   Crew keys"
		ui.instruction.text += "    •    L   Letters"
		if booth.letters.current>=0:
			var i: int = booth.letters.current
			ui.instruction.text = booth.letters.caption()
			ui.left.text = m.JOBS[i]+"    /    %d trains"%m.best[i]+("   ★" if m.gold[i] else "")
			h.keys = [-30,-18]
			captions = [("Next letter" if m.delivered.size()>1 else "Read again")+"    /    L\n"+m.NAMES[m.delivered[(m.delivered.find(i)+1)%m.delivered.size()]],"Back to office\nReturn to read"]
		elif booth.keys.current>=0:
			var town: int = booth.keys.current
			var call: String = booth.keys.CALLS[town]
			ui.instruction.text = "Post crew    •    "+call+"    "+booth.keys.CODE[town].replace("|","   /   ")+"    •    K   Next key"
			ui.left.text = c.NAMES[town]+"    /    %d gold of 3"%c.midnight.bonus(town)
			h.keys = [-21,-18]
			captions = ["Tap "+call+" again\n"+c.NAMES[town]+" post crew","Back to office\nReturn for mail"]
		elif booth.selected>=0:
			var i: int = booth.selected
			var ends: Array = booth.ENDS[i]
			ui.instruction.text = booth.caption(c)
			ui.left.text = c.NAMES[ends[0]]+("  /  " if booth.two_way&(1<<i) else " → ")+c.NAMES[ends[1]]
			h.keys = [-17,-18]
			captions = ["Next plate\n"+c.NAMES[3+(i+1)%3],"Back to office    /    R\nPress Return for mail"]
		elif m.delivered.size()>1 and m.job<0 and c.clocks.active<0 and c.outings.host<0 and c.water.job<0 and s.district.pledge<0 and s.album.selected<0:
			var host: int = m.delivered[0]
			ui.left.text = c.NAMES[host]+"    /    Night office"
			h.keys = []
			captions = []
			for town in m.delivered.slice(1):
				var line: int = c.orders.corridor(c,host,town)
				h.keys.append(line)
				captions.append("Drive "+c.NAMES[line]+"\n"+c.NAMES[town]+"    •    +$%d postage"%m.fee(host,town))
			if h.keys.size()==1:
				h.keys.append(-8)
				captions.append("Autumn mail\nFinish the third relay")
	if ui.game.cistern_visit>=0:
		var i: int = ui.game.cistern_visit
		h.keys = [-28,-29]
		captions = ["Open the tap\n"+c.water.wells.TITLES[i],"Back to road cisterns\nReview summer jobs"]
		ui.instruction.text = c.NAMES[i]+"    •    "+("Gold    •    " if c.water.wells.gold[i] else "")+"+$%d freight"%c.water.wells.bonus(i)
		ui.left.text = "← →    Visit cisterns" if c.water.wells.best.count(0)<2 else "Return    Road cisterns"
	var site: int = ui.game.visiting
	if site>=0 and c.orders.ready(c,site):
		ui.instruction.text = c.orders.shipment(site,c.orders.sent[site].size())+"    •    Sign or Return"
	if ui.game.at_route_sign():
		ui.instruction.text = "Shift Return    •    Freight pair"+("    /    Return    •    Pickup" if c.orders.ready(c,site) else "")
		if ui.game.landmarks[site].evening>=0: ui.instruction.text += "    /    Shift E    •    Carving"
	if ui.game.enamel and ui.game.enamel.here(ui.game):
		var art = ui.game.enamel
		var next: int = art.next()
		h.keys = [-31,-32]
		captions = [("Read "+c.NAMES[next]+"’s note" if next>=0 else "See all paintings"),"Back to spring specials"]
		ui.left.text = "Depot paintings" if art.chosen<0 else c.NAMES[art.chosen]+"    •    +$1 per booking"
		ui.instruction.text = "Click a painting to read its note. Each adds $1 per booking." if art.chosen<0 else art.NOTES[c.outings.Special.kind(c)][art.chosen]
	for i in 2:
		h.shunts[i].hide()
		h.trains[i].get_parent().visible = i<captions.size()
		if i<captions.size():
			h.trains[i].text = captions[i] if ui.game.at_cabinet() or ui.game.at_toys() else "%d    "%(i+1)+captions[i]
			h.trains[i].tooltip_text = captions[i]

func choose(ui,line: int,recipient := -1,guest := false):
	if line==-1: ui.open("council")
	elif line==-2: ui.open("fair")
	elif line==-3: ui.chapter.flip()
	elif line==-31: ui.game.enamel.visit(ui.game,ui.game.enamel.next())
	elif line==-32:
		ui.game.reset_view()
		ui.game.update_view()
		ui.open("town_special")
	elif line==-30: ui.game.night_office.letters.cycle(ui.game)
	elif line==-28:
		if ui.game.cistern_visit>=0: ui.game.cisterns[ui.game.cistern_visit].turn(ui.game)
	elif line==-29: ui.game.leave_cistern()
	elif line==-27: ui.open("lantern_fair")
	elif line==-26: ui.open("mesa_connections")
	elif line==-25: ui.open("mixed_shift")
	elif line==-24: ui.open("valley_hospital")
	elif line==-23: ui.open("spring_plan")
	elif line==-22: ui.open("founders_week")
	elif line==-21: ui.game.night_office.keys.ring(ui.game,ui.game.night_office.keys.current)
	elif line==-20: ui.open("sunday_book")
	elif line==-19: ui.open("market_days")
	elif line==-18: ui.s.council.mail.visit(ui)
	elif line==-17: ui.game.night_office.inspect(ui.game,(ui.game.night_office.selected+1)%3)
	elif line==-16: ui.s.council.coach.key(ui,KEY_D)
	elif line==-15: ui.s.council.ditch.visit(ui)
	elif line==-14: ui.open("last_coach")
	elif line==-13: ui.open("acequia")
	elif line==-12: joint.begin(ui)
	elif line==-11: ui.open("midnight_wire")
	elif line==-10: bids.begin(ui)
	elif line==-9: ui.s.council.mail.key(ui,KEY_D)
	elif line==-8: ui.open("autumn_mail")
	elif line==-7: ui.open("water_trains")
	elif line==-6: ui.open("excursions")
	elif line==-5: ui.open("winter")
	elif line==-4:
		var c = ui.s.council
		if not ready(c,ui.s): return
		if c.needs_job(c.goal()): project(ui,c.goal())
		else: ui.open("council")
	else:
		var s = ui.s
		if not s.celebrated or s.done&3 or line not in range(6): return
		var key: int = s.council.pair_for(s,line)
		ui.chapter.depart(key,-1,recipient,guest)
		var cab = ui.game.driver
		# Set the promised points before departure. Settlement still
		# follows the actual route, including a manually changed switch.
		if cab and cab.junction: cab.choose(1 if line==0 else 2)
