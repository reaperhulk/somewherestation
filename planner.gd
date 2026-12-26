extends RefCounted

# Cell keys run across the freight columns, then down passenger rows.
var practice
var forecast
var first := -1
var construction: Button
var proposal: Label
var return_page := ""
var watch_return := false
var cells := {}
var selected := -1
var people: Label
var goods: Label
var notes: Label
var confirm: Button
var comparison: Label
var connections := {}
var errand_labels := {}
var inset
var invitations: Button

func effects(s, p: int, f: int) -> Array:
	var result := []
	if not practice and not forecast:
		var town_for_parcel: int = s.parcels.destination(s,p,f)
		if town_for_parcel>0:
			result.append("Local    /    "+s.parcels.GOODS[s.parcels.waiting()]+" to "+s.TOWNS[town_for_parcel])
	if s.sundays.rides(s,p,f): result.append(s.sundays.task(s))
	var play: String = s.register.theatre.job(s,p,f)
	if play: result.append(play)
	if s.letters.rides(s,p,f):
		result.append("Reply to "+s.letters.WRITERS[s.letters.draft/2])
	if s.spares.carries_paper(s,p,f):
		result.append("Local news    /    "+s.spares.headline())
	if s.spares.rides(s,p,f):
		result.append("Second use    /    "+s.spares.task())
		var stories: int = s.spares.delivered(f)
		if stories: result.append(s.spares.news_count(stories))
	if s.yard.openings.rides(s,p,f): result.append("Opening days    /    "+s.yard.openings.task())
	if s.yard.openings.atlas.rides(s,p,f): result.append(s.yard.openings.atlas.task())
	if s.yard.lending.rides(s,p,f): result.append("Lending shelf    /    "+s.yard.lending.task())
	var job: int = s.yard.repairs.pending(s,p,f)
	if job>=0: result.append("Switch crew    /    "+s.yard.repairs.JOBS[job])
	var slide: int = s.yard.pending(s,p,f)
	if slide>=0: result.append("Music for "+s.yard.TITLES_ON_GLASS[slide])
	if s.sketchbook.rides(s,p,f): result.append("Sketchbook    /    Page %d"%(s.sketchbook.pages.size()+1))
	if not s.celebrated:
		return result+s.charter.preview(s,p,f)
	var flag: int = s.fair.flags.aboard(s,p,f)
	if flag>=0: result.append("Pennant · "+s.fair.flags.STORIES[flag][0])
	if s.keepsakes.rides(s,p,f):
		var k = s.keepsakes
		if k.ticket>=0: result.append("Porter’s visit    /    "+k.ADDRESSES[k.ticket][int(k.dates[k.ticket]<0)][0])
		else: result.append("Pass it on    /    "+s.seats.REUNIONS[k.waiting/2][0])
	if s.supper.matches(s,p,f): result.append("Platform supper    /    "+s.supper.DISHES[f])
	if s.cider.rides(s,p,f):
		var c = s.cider
		var cider_note: String = "%s cider +$%d"%[c.FLAVORS[p],c.FEE]
		if c.omit[f]>=0:
			if not c.suggested(f,p): cider_note += "   /   Changes blend"
			elif c.first[f]>=0: cider_note += "   /   Finish bottle %d"%(f*3+c.omit[f]+1)
			else: cider_note += "   /   Next "+c.FLAVORS[3-p-c.omit[f]]
		result.append(cider_note)
	if s.basket.matches(s,p*3+f): result.append("Run east    /    Bring "+s.orchard.FRUIT[s.basket.request])
	if s.relay.next()==p*3+f: result.append("Tender star    /    "+s.relay.GLASS[p])
	var pip: int = s.register.seed_for(p,f)
	if pip>=0: result.append("Windfall    /    "+s.register.PIP_NAMES[pip])
	var leaf: int = s.register.reply(s.day,p,f)
	if leaf>=0: result.append("Cab notebook    /    "+s.register.LEAVES[leaf][0])
	if s.picnic.matches(s,p,f):
		result.append("Picnic    /    "+s.picnic.gift(s,p))
	elif s.introductions.rides(s,p,f):
		result.append("Shared carriage with "+s.introductions.names(s,s.introductions.invited))
	elif s.seats.reunion(s,p,f):
		result.append("Reunion with "+s.letters.WRITERS[p*3+f])
	var d = s.district
	if d.pledge>=0:
		result.append("Donation for "+d.NAMES[d.pledge])
		if d.assignment()==f:
			result.append(s.TOWNS[p]+" Gazette story")
		return result
	if s.makers.available(p,f): result.append(s.makers.task(p,f))
	var row: int = s.glassworks.pending(p,f)
	if row>=0:
		result.append(s.glassworks.ROWS[row]+" row of glass")
	if s.quilt.gift(p,f):
		result.append("Deliver quilt +$%d"%s.quilt.GIFT)
	elif s.quilt.scraps(p,f):
		result.append("New quilt square")
	if s.return_pay(p,f):
		result.append("Return %s +$%d"%[s.lost.ITEMS[s.lost.returned].to_lower(),s.return_pay(p,f)])
	if s.line_pay(p,f):
		if s.line.count()==3 and s.lost.witness<0 and s.lost.returned<6:
			result.append("Find "+s.lost.ITEMS[s.lost.returned].to_lower())
		result.append("%s +$%d"%[s.line.task(),s.line_pay(p,f)])
	var star: int = s.observation(p,f)
	if star>=0:
		result.append("%s +$%d"%[s.stars.NAMES[s.stars.chart][star],s.stars.reward(star)])
	var plant: String = s.garden.action(p,f)
	if plant!="":
		result.append(plant+(" +$%d"%s.garden_pay(f) if s.garden_pay(f) else ""))
	var ink: int = s.print_bonus(p,f)
	if ink:
		result.append("%s  +$%d"%[s.almanac.caption(p,f),ink])
	for kind in 2:
		var town := p if kind==0 else f
		if s.fair.booking(kind,town)!="":
			result.append(s.fair.VENUES[town]+(" guests" if kind==0 else " supplies"))
	if p==f and s.fair.wants_recipe(p):
		result.append(s.fair.CIDER[p][0])
	if s.carries_mail(p):
		result.append("Postage +$%d"%s.POSTAGE)
		if s.postmarks.fresh(s,p,f): result.append("New postmark")
		var round_book = s.postmarks.rounds
		if round_book.pending(s,p,f):
			var moving_bag: bool = round_book.transfer(p)
			result.push_front(("Move the bag    /    " if moving_bag else "")+round_book.hint())
	if s.mail_open and (s.mail_town<0 or s.carries_mail(p)):
		result.append("Next bag for "+s.TOWNS[f])
	for kind in 2:
		var room: int = s.hotel_job(kind,p if kind==0 else f)
		if room>=0:
			result.append(s.hotel.task(room))
			var item: int = s.hotel.making[room] if kind==0 else s.hotel.commission(room,p)
			if item>=0:
				result.append(s.hotel.WORKS[item][0]+" to "+s.TOWNS[f] if kind==0 else "Make "+s.hotel.WORKS[item][0])
				if kind==0:
					var page: String = s.guestbook_preview(p,f)
					if page!="": result.append(page)
	if s.library.bonus(p):
		result.append("Reading +$%d"%s.library.bonus(p))
	if s.library.packed>=0:
		result.append("Send "+s.library.TITLES[s.library.packed] if s.library.sends(p,f) else "Book stays here")
	for town in s.wire.targets(p,f):
		result.append("Wire to "+s.TOWNS[town])
	if s.wire_bonus(p,f):
		result.append("Telegraph +$%d"%s.wire_bonus(p,f))
	var extra: int = s.show_bonus(p,f)
	if extra:
		result.append("Exhibition +$%d"%extra)
	elif s.show.leg:
		result.append("Tour waits")
	if s.album.selected>=0:
		result.append("Photo stop")
	return result

func juniper_job(s, key: int) -> String:
	if practice or forecast or s.parcels.total()!=10 or not s.parcels.available(s): return ""
	return s.juniper.work(s.juniper.KEYS.find(key))

func tag(s, p: int, f: int) -> String:
	if s.postmarks.rounds.pending(s,p,f): return "Round letter"
	if s.introductions.rides(s,p,f):
		return "Carriage"
	if s.picnic.matches(s,p,f):
		if s.picnic.reachable() and p==s.picnic.target/2:
			return "Save for last" if s.picnic.dates.count(0)>1 else "Last guest"
		return "Picnic"
	if s.letters.rides(s,p,f):
		return "Reply" if s.celebrated else ["Reply","Reply + stamp","Reply + 2 stamps"][s.charter.awards(s,p,f).size()]
	if s.keepsakes.rides(s,p,f): return "Porter" if s.keepsakes.ticket>=0 else "Keepsake"
	if s.spares.rides(s,p,f): return "Second use"
	if s.yard.openings.rides(s,p,f): return "Opening days"
	if s.yard.openings.atlas.rides(s,p,f): return "Sunday atlas"
	if s.yard.lending.rides(s,p,f): return "Lending shelf"
	if s.yard.repairs.pending(s,p,f)>=0: return "Switch crew"
	if s.yard.pending(s,p,f)>=0: return "Lantern music"
	if s.sketchbook.rides(s,p,f): return "Sketchbook"
	if not s.celebrated:
		var count: int = s.charter.awards(s,p,f).size()
		if count>0:
			return "2 stamps" if count==2 else "Stamp"
		for town in [p,f]:
			if s.charter.after(s,town,p,f)!=s.charter.held[town]:
				return "Connect"
		return "Juniper" if juniper_job(s,p*3+f) else "Regular"
	if s.district.pledge>=0:
		return "Story" if s.district.assignment()==f else "Donation"
	if s.room_pay(p,f): return "Newspapers"
	if s.supper.matches(s,p,f): return "Supper"
	if s.cider.rides(s,p,f): return "Cider order"
	if s.makers.available(p,f): return "Stall" if p==f else "Market"
	if s.glassworks.pending(p,f)>=0: return "Glass"
	if s.quilt.gift(p,f): return "Give quilt"
	if s.quilt.scraps(p,f): return "Square"
	if s.return_pay(p,f):
		return "Return item"
	if s.line_pay(p,f):
		return "Signals"
	if s.observation(p,f)>=0:
		return "Star club"
	if s.garden.action(p,f)!="":
		return "Water" if s.garden.helper>=0 else ("Tend" if s.garden.seed>=0 else "Sow")
	if s.print_bonus(p,f):
		return "Reprint" if s.almanac.pages.size()==9 else ("Bind" if s.almanac.pages.size()%3==2 else "Print")
	if s.library.bonus(p):
		return "Exchange" if s.library.sends(p,f) and p==f else "Reading"
	if s.library.sends(p,f):
		return "Library"
	if not s.wire.targets(p,f).is_empty() or s.wire_bonus(p,f):
		return "Telegraph"
	if s.show_bonus(p,f)>0:
		if s.show.leg:
			return "On tour"
		var route: int = s.show.circuit_for(p,f)
		return "Repeat" if s.show.finished & (1<<route) else "New tour"
	if p==f and s.fair.wants_recipe(p):
		return "Recipe"
	if s.fair.booking(0,p)!="" or s.fair.booking(1,f)!="":
		return "Fair"
	if s.hotel_job(0,p)>=0 or s.hotel_job(1,f)>=0:
		return "Hotel"
	if s.seats.reunion(s,p,f):
		return "Reunion"
	if s.postmarks.fresh(s,p,f): return "Postmark"
	if juniper_job(s,p*3+f): return "Juniper"
	return "Mail" if s.carries_mail(p) else "Regular"

func practice_total(cash: int, stamps: int) -> String:
	return "$%d    •    %d %s"%[cash,stamps,"stamp" if stamps==1 else "stamps"]

# The row or column for a missing delivery doubles as a shortcut.
# Leave the other fare where the player put it, even on a local train.
func town_heading(ui, grid: GridContainer, s, kind: int, town: int):
	var due: bool = s.charter.held[town]==(s.charter.GOODS if kind==0 else s.charter.PEOPLE)
	if not practice and not s.celebrated and due:
		var link: Button = ui.button(grid,"%d  %s"%[town+1,s.TOWNS[town]],connect_town.bind(ui,town))
		link.focus_mode = Control.FOCUS_NONE
		link.custom_minimum_size.y = 34
		link.add_theme_font_size_override("font_size",15)
		link.tooltip_text = "Preview %s to %s"%[s.request(kind,town),s.TOWNS[town]]
		for state in ["normal","hover","pressed"]:
			link.add_theme_stylebox_override(state,ui.box({"normal":ui.GREEN,"hover":"34665a","pressed":ui.INK}[state],5,4))
		if kind==1: link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		connections[town] = link
		return
	var title: Label = ui.label(grid,s.TOWNS[town],15,ui.GREEN,true)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if kind==1:
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func connect_town(ui, town: int):
	if ui.planner!=self or ui.page not in ["planner","tomorrow"] or not connections.has(town):
		return
	var service = forecast if forecast else ui.s
	var key := town*3+selected%3 if service.charter.held[town]==service.charter.GOODS else selected/3*3+town
	if cells.has(key):
		cells[key].grab_focus()

func build(ui, previous: int):
	var s = practice if practice else (forecast if forecast else ui.s)
	ui.sheet.add_theme_constant_override("separation",6)
	if forecast:
		ui.heading("Tomorrow    /    Day %d"%s.day)
		ui.copy("Today    /    %s passengers, %s freight    +$%d"%[s.TOWNS[first/3],s.TOWNS[first%3],s.funds-ui.s.funds])
		proposal = ui.label(ui.sheet,"",16,ui.GREEN)
	elif practice:
		ui.heading("Practice    /    Train %d of 2"%s.day)
		if s.day==1:
			ui.copy("Choose a passenger row and a freight column. Try the highlighted split. Practice won’t change your railway.")
		elif ui.prior_receipt:
			comparison = ui.label(ui.sheet,"",17,ui.INK)
		elif s.charter.waiting():
			var pair: Array = s.register.entries[0].pair
			ui.copy("You earned $%d. For two stamps, take passengers to %s and freight to %s."%[s.funds,s.TOWNS[pair[1]],s.TOWNS[pair[0]]])
		else:
			ui.copy("You earned $%d and a stamp. Match towns for another stamp or split this load between two towns."%s.funds)
	else:
		ui.heading("Trip planner    /    Day %d"%s.day)
		instructions(ui,s)
	build_grid(ui,s,previous)

func instructions(ui,s):
	var finder = ui.notes.trains
	if finder.return_key>=0 and not finder.wanted.is_empty():
		if finder.wanted.size()==2: ui.sheet.add_theme_constant_override("separation",3)
		for job in finder.wanted:
			errand_labels[job] = ui.label(ui.sheet,"",16,ui.GREEN,true)
	elif s.district.pledge>=0:
		ui.copy("Your donated booking is fixed. Choose the other fare or cancel the donation in Town.")
	elif s.Orders.active(s):
		ui.copy("Send the priority car first for $6, then the other for $9. A requested pair pays $14. T previews tomorrow.")
	elif not s.celebrated and s.charter.waiting():
		ui.copy("Click a numbered town or press its number to preview the missing passengers or freight.")
	elif s.picnic.target>=0:
		ui.copy("Picnic    /    "+s.picnic.advice(s)+"    •    I for details")
	elif s.introductions.punched==7:
		ui.copy("Choose a passenger row and a freight column. Press I for the crew picnic.")
	elif s.fair.opened and s.fair.flags.count()<18:
		ui.copy("Gold flags count new pennants. Select a fare and press U for guests.")
	elif s.library.funded:
		ui.copy("Choose a passenger row and a freight column to preview a trip.")
	else:
		ui.copy("Choose a passenger row and a freight column. Select a fare to see what the trip will deliver.")

func build_grid(ui,s,previous: int):
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	if not s.celebrated and s.level<4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",16)
		ui.sheet.add_child(row)
		grid.custom_minimum_size.x = 515
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(grid)
		inset = preload("res://charter_map.gd").new()
		inset.title = ui.title_font
		row.add_child(inset)
	else:
		ui.sheet.add_child(grid)
	ui.label(grid,"FREIGHT  →",13,ui.RED)
	for f in 3:
		town_heading(ui,grid,s,1,f)
	var best := -1
	for p in 3:
		town_heading(ui,grid,s,0,p)
		for f in 3:
			var key := p*3+f
			var available: bool = s.available_pair(p,f)
			var amount: int = s.pair_quote(p,f) if available else 0
			var caption := "$%d\n%s"%[amount,tag(s,p,f)] if available else "—"
			var cell: Button = ui.button(grid,caption,preview.bind(ui,key))
			cell.add_theme_font_size_override("font_size",15)
			cell.disabled = not available
			if not available:
				cell.focus_mode = Control.FOCUS_NONE
				continue
			cells[key] = cell
			cell.focus_entered.connect(preview.bind(ui,key))
			cell.tooltip_text = "Passengers to %s, freight to %s"%[s.TOWNS[p],s.TOWNS[f]]
			if s.fair.opened:
				var count: int = s.fair.flags.openings(s,p,f).size()
				if count:
					var badge := preload("res://fair_train.gd").new()
					badge.count = count
					cell.add_child(badge)
					cell.tooltip_text += "    /    %d new pennant%s    ·    U"%[count,"" if count==1 else "s"]
			# Honour existing tickets first. Prefer the star club, garden, a page, an active tour,
			# then the highest fare. Previewing never spends or reserves anything.
			var score := amount
			if not s.celebrated and s.charter.waiting():
				score += s.charter.awards(s,p,f).size()*100
			if s.manifest[0]==p: score += 1000
			if s.manifest[1]==f: score += 1000
			if (s.show.leg and s.show_bonus(p,f)) or s.district.assignment()==f: score += 200
			if s.print_bonus(p,f): score += 300
			if s.garden.action(p,f)!="": score += 400
			if s.observation(p,f)>=0: score += 500
			if s.return_pay(p,f): score += 600
			if score>best:
				best = score
				selected = key
	if s.introductions.invited>=0 and not (s.done&3) and s.district.pledge<0:
		selected = s.introductions.route(s,s.introductions.invited)
	elif not practice and not (s.done&3) and s.district.pledge<0:
		var guest: int = s.picnic.next_guest()
		if guest>=0: selected = guest*3+s.picnic.freight(s,guest)
	if not practice and not forecast and not (s.done&3) and cells.has(s.reminder()):
		selected = s.reminder()
	if s.fair.flags.commission>=0 and not (s.done&3) and s.district.pledge<0:
		var flag: int = s.fair.flags.commission
		selected = flag/6*3+flag%3
	if cells.has(previous):
		selected = previous
	people = ui.label(ui.sheet,"",16,ui.INK)
	goods = ui.label(ui.sheet,"",16,ui.INK)
	notes = ui.label(ui.sheet,"",16,ui.GREEN)
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Reserve four lines once reading and printing can overlap with fares,
	# hotel jobs, tours and a photograph. Keep the grid still while browsing.
	notes.custom_minimum_size = Vector2(515,60)
	if s.district.pledge<0:
		if s.library.funded:
			notes.custom_minimum_size = Vector2(684,101)
		elif s.hotel.making.count(-1)<3:
			# The third shipment can add a guestbook preview before the library opens.
			notes.custom_minimum_size = Vector2(684,80)
	confirm = ui.button(ui.sheet,"",book.bind(ui),ui.RED)
	if forecast:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		if s.level<3 and s.ready_to_build():
			construction = ui.button(row,"",toggle_project.bind(ui))
			construction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(row,"Change today    /    Esc",ui.open.bind("planner"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if construction and previous>=0 and ui.s.planned_build():
			forecast.improve()
			update_fares()
		return
	if practice:
		ui.button(ui.sheet,"Back to guide",ui.open.bind("welcome"),ui.INK)
		return
	var links = ui.sheet
	if s.celebrated or s.level<4:
		links = HBoxContainer.new()
		ui.sheet.add_child(links)
	if s.level<4:
		ui.button(links,"Plan tomorrow    ·    T",ui.open.bind("tomorrow")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not s.penciled.is_empty():
			ui.button(links,"Erase note",erase_note.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif s.celebrated:
		var book: Button = ui.button(links,"Passenger book    ·    W",ui.open_passenger_book)
		book.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var index: Button = ui.button(links,"Cab index    ·    C",ui.open.bind("cab_index"))
		index.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var projects: Button = ui.button(links,"Station projects    ·    J",ui.open.bind("projects"))
	projects.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	ui.button(footer,"Compare    ·    F",ui.open.bind("compare")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if s.fair.opened and s.district.pledge<0 and s.fair.flags.count()<18:
		invitations = ui.button(footer,"Fair guests    ·    U",invite.bind(ui))
		invitations.custom_minimum_size.x = 240
		invitations.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if s.level<4:
		ui.button(footer,"Building estimate    ·    B",ui.open.bind("estimate")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if return_page:
		var back := "Back to playbills" if return_page=="paper_bills" else "Back to the play"
		if return_page in ["sunday_guest","sundays"]: back = "Sunday lunch"
		if return_page=="rail_growth": back = "Railway growth"
		ui.button(footer,back,ui.open.bind(return_page),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif ui.notes.trains.return_key>=0:
		ui.button(footer,"Back to errands",ui.open.bind("errands"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		ui.button(footer,"Back to the train",ui.close,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func update_fares():
	for key in cells:
		cells[key].text = "$%d\n%s"%[forecast.pair_quote(key/3,key%3),tag(forecast,key/3,key%3)]

func toggle_project(ui):
	if ui.planner!=self or ui.page!="tomorrow" or not construction: return
	if forecast.level==ui.s.level:
		if not forecast.improve(): return
	else:
		forecast = ui.s.next_day(first)
	update_fares()
	preview(ui,selected)
	cells[selected].grab_focus()

func focus_grid(choices: Array):
	for key in cells:
		var cell: Button = cells[key]
		cell.focus_next = cell.get_path_to(confirm)
		cell.focus_previous = cell.get_path_to(choices[-1])
		cell.focus_neighbor_top = cell.get_path_to(cells.get(key-3,choices[-1]))
		cell.focus_neighbor_bottom = cell.get_path_to(cells.get(key+3,confirm))
		cell.focus_neighbor_left = cell.get_path_to(cells.get(key-1,cell) if key%3>0 else cell)
		cell.focus_neighbor_right = cell.get_path_to(cells.get(key+1,cell) if key%3<2 else cell)
	cells[selected].grab_focus()

func preview(ui, key: int):
	if ui.planner!=self or ui.page not in ["planner","practice","tomorrow"] or not cells.has(key):
		return
	var s = practice if practice else (forecast if forecast else ui.s)
	var p := floori(key/3.0)
	var f := key%3
	cells[selected].add_theme_stylebox_override("normal",ui.box(ui.GREEN,6,11))
	selected = key
	for town in connections:
		var included: bool = p==town if s.charter.held[town]==s.charter.GOODS else f==town
		connections[town].add_theme_stylebox_override("normal",ui.box(ui.RED if included else ui.GREEN,5,4))
	var cell: Button = cells[key]
	cell.add_theme_stylebox_override("normal",ui.box(ui.RED,6,11))
	confirm.focus_previous = confirm.get_path_to(cell)
	confirm.focus_neighbor_top = confirm.focus_previous
	var back: Button = ui.sheet.get_child(-1).get_child(-1) if not practice else ui.sheet.get_child(-1)
	back.focus_next = back.get_path_to(cell)
	back.focus_neighbor_bottom = back.focus_next
	people.text = "Passengers    /    %s    •    %s    +$%d"%[s.TOWNS[p],s.request(0,p),s.fare(0,p)]
	goods.text = "Freight    /    %s    •    %s    +$%d"%[s.TOWNS[f],s.request(1,f),s.fare(1,f)]
	if s.Orders.active(s):
		var coach: String = s.Orders.breakdown(s,0,p,f)
		var load_note: String = s.Orders.breakdown(s,1,f,p)
		if coach: people.text += "    /    "+coach
		if load_note: goods.text += "    /    "+load_note
	if not errand_labels.is_empty():
		var jobs: Array = ui.notes.trains.errands(s,p,f)
		for job in errand_labels:
			var fits: bool = job in jobs
			var label: Label = errand_labels[job]
			label.text = ("On this train    /    " if fits else "Left behind    /    ")+job
			label.add_theme_color_override("font_color",Color(ui.GREEN if fits else ui.RED))
	if invitations:
		var count: int = s.fair.flags.openings(s,p,f).size()
		invitations.text = ("Fair guests    ·    %d new"%count if count else "Fair guests    ·    Sewn")+"    /    U"
	var details := effects(s,p,f)
	if invitations and s.fair.flags.commission>=0 and s.fair.flags.aboard(s,p,f)<0:
		details.push_front("Pennant waits · "+s.fair.flags.STORIES[s.fair.flags.commission][0])
	var halt := juniper_job(s,key)
	if halt: details.push_front("Juniper Halt    /    "+halt)
	if inset:
		inset.project(ui.s if forecast else s,s,p,f,forecast!=null)
	if forecast:
		var cash: int = ui.s.pair_quote(first/3,first%3)+s.pair_quote(p,f)
		var balance: int = s.funds+s.pair_quote(p,f)
		var project: String = s.PROJECTS[ui.s.level]
		var cost: int = s.COSTS[ui.s.level]
		if construction:
			var building: bool = s.level>ui.s.level
			construction.text = ("Defer "+project if building else "Include "+project)+"    /    B"
			proposal.text = ("%s  −$%d    •    +$4 tomorrow"%[project,cost] if building else "%s deferred  ($%d)"%[project,cost])+"    •    $%d left"%balance
		else:
			proposal.text = "$%d left after both trips    •    "%balance+("%s ends the charter"%project if s.ready_to_build() else "%s    $%d    %s"%[project,cost,s.project_need()])
		if s.needs_stops(): proposal.text = "$%d after both trips    •    Lamps still in "%balance+", ".join(s.lamps_left())
		var stamps: int = ui.s.charter.awards(ui.s,first/3,first%3).size()+s.charter.awards(s,p,f).size()
		notes.text = "    •    ".join(details)+"\nBoth days    /    "+practice_total(cash,stamps)
		confirm.text = "Book today    •    Pencil in tomorrow"
		return
	if practice:
		if comparison:
			var last = ui.prior_receipt
			var before := practice_total(last.funds,last.stamps.reduce(func(a,b): return a+b))
			var count: int = s.stamps.reduce(func(a,b): return a+b)+s.charter.awards(s,p,f).size()
			var after := practice_total(s.funds+s.pair_quote(p,f),count)
			comparison.text = "Both trains last time    /    "+before+"\nWith this return trip    /    "+after
		notes.text = "\n".join(details)
		confirm.text = "Send practice train    /    +$%d"%s.pair_quote(p,f)
		return
	if s.reminder()==key:
		details.push_front("Penciled in")
		if s.planned_build(): details.append("Build "+s.PROJECTS[s.level]+" for +$4    /    B")
	if s.reminder(1)>=0 and s.manifest==[p,f]:
		var next: int = s.reminder(1)
		details.append("Tomorrow    /    %s passengers, %s freight"%[s.TOWNS[next/3],s.TOWNS[next%3]])
	notes.text = "    •    ".join(details) if not details.is_empty() else "Regular valley service"
	var upcoming: String = s.Orders.upcoming(s,p,f)
	if upcoming: notes.text += "\n"+upcoming
	confirm.text = ("Keep bookings" if s.manifest==[p,f] else "Book this trip")+"    /    +$%d"%s.pair_quote(p,f)

func invite(ui):
	if ui.planner!=self or ui.page!="planner" or not invitations or ui.game.moving: return
	ui.invite_return = return_page
	ui.invite_cart = watch_return
	ui.open("fair_train")

func erase_note(ui):
	if ui.planner!=self or ui.page!="planner" or ui.game.moving: return
	ui.s.penciled.clear()
	ui.open("planner")
	ui.game.store_progress()

func book(ui):
	if ui.planner!=self:
		return
	if practice and ui.page=="practice":
		ui.practice_trip(selected)
		return
	if ui.page not in ["planner","tomorrow"] or ui.game.moving:
		return
	var today := first if forecast else selected
	reserve_plan(ui,today,selected if forecast else -1,forecast!=null and forecast.level>ui.s.level,watch_return)

static func reserve_plan(ui, today: int, tomorrow: int, build_first: bool, follow_cart := false):
	var s = ui.s
	var old: Array = s.manifest.duplicate()
	if not s.book_pair(today/3,today%3):
		return
	if tomorrow>=0:
		s.penciled = [s.day+1,tomorrow]
		if build_first: s.penciled.append(s.level)
	if follow_cart and s.return_pay(s.manifest[0],s.manifest[1]):
		ui.game.platform_view(2)
	for kind in 2:
		if old[kind]!=s.manifest[kind]:
			ui.game.loading[kind].begin()
	ui.game.play_effect(preload("res://audio/clack.wav"))
	ui.close()
	ui.game.store_progress()
