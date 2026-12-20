extends RefCounted

# Build links from the restored railway. No second list to sync with saves.
const PER_PAGE := 6
var page := 0
var stories := preload("res://line_stories.gd").new()
var trains := preload("res://errand_trains.gd").new()

func collect(ui) -> Array:
	var s = ui.s
	var entries := []
	if s.done==7:
		entries.append(["Return to train    /    Ready to depart    +$%d"%s.quote(),ui.close])
	elif s.day>1:
		entries.append(["Review today’s bookings    /    Fare planner",ui.open.bind("planner")])
	else:
		var kind := int(s.manifest[0]>=0)
		if s.manifest[kind]<0:
			entries.append(["Choose "+s.TASKS[kind].to_lower(),ui.choose.bind(kind)])
		else:
			entries.append(["Return to train    /    Fill the tender",ui.close])
	for town in 3:
		if s.charter.held[town]:
			entries.append([s.TOWNS[town]+"    /    "+s.charter.needs(s,town),ui.read_waybill.bind(town)])
	if s.district.pledge>=0:
		entries.append(["Donated trip    /    "+s.district.NAMES[s.district.pledge],ui.open.bind("town")])
	if s.sundays.invited>=0:
		entries.append(["Sunday lunch    /    "+s.letters.WRITERS[s.sundays.invited],ui.open.bind("sundays")])
	var play = s.register.theatre
	if play.started and play.dates.size()<6:
		entries.append(["Shadow play    /    "+play.PARTS[play.dates.size()/2],ui.open.bind("shadow_play")])
	if play.part_order>=0:
		entries.append(["Shadow play    /    "+("Collect " if play.sent else "Send for ")+play.NAMES[play.next_piece()].to_lower(),ui.open.bind("paper_bills")])
	var porter = s.keepsakes
	var errand: int = porter.next_errand(s)
	if porter.ticket>=0:
		entries.append(["Porter’s ticket    /    "+s.TOWNS[porter.destination(errand)]+" passengers",parcel.bind(ui,errand)])
	elif porter.waiting>=0:
		entries.append(["With the porter    /    "+s.seats.REUNIONS[errand][0],parcel.bind(ui,errand)])
	if s.letters.draft>=0:
		var writer: int = s.letters.draft/2
		entries.append(["Unsent reply    /    "+s.letters.WRITERS[writer],ui.read_letter.bind(writer)])
	if s.spares.edition>=0:
		entries.append(["Local news    /    "+s.spares.headline(),ui.open_paper])
	if s.spares.lead<0 and s.spares.ready_to_print():
		entries.append(["Choose the front page    /    Home edition",ui.home_edition])
	if s.spares.parcel>=0:
		entries.append(["Second use    /    "+s.spares.task(),spare.bind(ui)])
	if s.introductions.invited>=0:
		var i: int = s.introductions.invited
		entries.append(["Shared carriage    /    "+s.introductions.names(s,i),carriage.bind(ui,i)])
	if s.replies==7 and s.postmarks.mask!=511:
		entries.append(["Postmarks    /    %d of 9"%s.postmarks.count(),ui.open.bind("postmarks")])
	var trip = s.picnic
	if not trip.dates.is_empty():
		if trip.target>=0:
			entries.append(["Ticket    /    "+trip.advice(s),ui.open.bind("picnic")])
		elif not trip.finished():
			entries.append(["Crew picnic    /    %d of 3 guests"%[3-trip.dates.count(0)],ui.open.bind("picnic")])
		elif -1 in trip.votes:
			entries.append(["Crew picnic    /    %d of 3 votes"%[3-trip.votes.count(-1)],ui.open.bind("picnic")])
		elif trip.souvenir()>=0 and trip.tickets[trip.souvenir()].is_empty():
			entries.append(["Homeward special    /    "+trip.PLACES[trip.souvenir()/2],ui.open.bind("picnic")])
	if s.makers.number and s.makers.opened()<3:
		entries.append(["Makers’ market    /    %d of 3 stalls"%s.makers.opened(),ui.open.bind("makers")])
	if not s.glassworks.draft.is_empty():
		entries.append(["Stained glass    /    "+s.glassworks.SHOPS[s.glassworks.shop_index()],ui.open.bind("glassworks")])
	if not s.quilt.turns.is_empty():
		entries.append(["Valley quilt    /    %d of 9 squares"%s.quilt.count(),ui.open.bind("quilts")])
	if s.lost.witness>=0:
		entries.append(["Lost and found    /    "+s.lost.ITEMS[s.lost.returned],ui.open.bind("lost")])
	if s.line.site>=0:
		entries.append(["Signal line    /    "+s.line.SITES[s.line.site],ui.open.bind("signals")])
	if s.stars.chart>=0 and s.stars.count()<3:
		entries.append(["Star club    /    %d of 3 charts"%s.stars.count(),ui.open.bind("stars")])
	if s.garden.seed>=0:
		entries.append(["Platform garden    /    "+s.garden.SEEDS[s.garden.seed],ui.open.bind("garden")])
	if s.library.packed>=0:
		entries.append(["Library parcel    /    "+s.library.TITLES[s.library.packed],ui.open.bind("library")])
	for town in 3:
		if s.wire.stage[town]==s.wire.KEY:
			entries.append(["Telegraph call    /    "+s.TOWNS[town],ui.begin_call.bind(town)])
		elif s.wire.stage[town] in [s.wire.FREIGHT,s.wire.PASSENGER]:
			entries.append(["Telegraph line    /    "+s.TOWNS[town],ui.open.bind("wire")])
	if s.show.leg:
		entries.append(["Exhibition    /    %d of 3 legs"%s.show.leg,ui.open.bind("exhibition")])
	if s.album.selected>=0:
		entries.append(["Photograph    /    "+s.album.SCENE[s.album.selected],ui.open.bind("album")])
	for town in 3:
		if s.hotel.rooms[town] in [s.hotel.VISITING,s.hotel.PACKED]:
			entries.append(["Copper Hotel    /    "+s.hotel.task(town),ui.meet_guest.bind(town)])
	if s.scales.count()==9:
		var yard = s.yard
		if yard.loads: entries.append([yard.openings.title(),yard.openings.read.bind(ui,maxi(0,yard.openings.active))])
		if not yard.openings.dates.has(0): entries.append([yard.openings.atlas.title(),ui.open.bind("class_map")])
		if yard.short_runs: entries.append([yard.lending.title(),ui.open.bind("lending")])
		if yard.relays: entries.append([yard.repairs.title(),ui.open.bind("repairs")])
		if yard.tracks!=yard.GOAL and (yard.index in [yard.EXTRA,yard.TOUR,yard.RELAY,yard.SHORT,yard.LONG_LOAD] or yard.in_progress() or (yard.best[0] and 0 in yard.best)):
			entries.append(["Switching yard    /    "+yard.title(),switches.bind(ui)])
		elif yard.best[0] and 0 in yard.best:
			entries.append(["Switching yard    /    %d of 9 lists"%(9-yard.best.count(0)),switches.bind(ui)])
	else:
		for i in 9:
			if s.scales.rear[i]!=3 and not s.scales.balanced(i) and s.scales.available(s,i):
				entries.append(["Freight scales    /    "+s.CARGO[i/3][i%3],slip.bind(ui,i)])
	if s.cider.tasted==511:
		var table = s.supper
		var item: String = "Choose a menu" if table.menu<0 else table.MENUS[table.menu][0]
		entries.append(["Platform supper    /    "+item,ui.platform_supper])
	if s.cider.index>=0 and s.cider.sent!=7:
		entries.append(["Cider order    /    "+s.cider.ORDERS[s.cider.index][0],ui.open.bind("orders")])
	if s.cider.filled()==6 and (s.cider.count()<9 or s.cider.first.max()!=s.cider.CLOSED):
		entries.append(["Cider tastings    /    %d of 9 blends"%s.cider.count(),ui.open.bind("tastings")])
		for town in 3:
			var c = s.cider
			if c.omit[town]<0: continue
			var id: int = town*3+c.omit[town]
			var next: String = ui.blend_pair(id) if c.first[town]<0 else c.FLAVORS[3-c.omit[town]-c.first[town]]
			entries.append(["Bottle %d    /    %s    /    %s"%[id+1,s.TOWNS[town],next],ui.pick_pitcher.bind(town)])
	if s.relay.unlocked(s) and s.relay.days.size()<3:
		entries.append(["Tender stars    /    %d of 3"%s.relay.days.size(),ui.open.bind("relay")])
	if s.register.leaves[s.register.WINDFALL] and s.register.pips.has(0):
		entries.append(["Windfall    /    %d of 2 pips sprouted"%(2-s.register.pips.count(0)),ui.open.bind("pips")])
	if s.basket.unlocked(s) and s.basket.fruit.size()<6:
		var basket: String = s.orchard.FRUIT[s.basket.request] if s.basket.request>=0 else "%d of 6"%s.basket.fruit.size()
		entries.append(["Keeper’s basket    /    "+basket,ui.open.bind("basket")])
	if s.celebrated and s.register.leaves.has(0):
		var pick: int = s.register.suggestion(s)
		var missing: int = s.register.leaves.count(0)
		var detail := "1 page left" if missing==1 else "%d pages left"%missing
		if pick>=0 and pick==s.register.opening(s.day):
			detail = "Reply today    •    "+s.register.LEAVES[pick][0]
		entries.append(["Cab index    /    "+detail,ui.open.bind("cab_index")])
	for slot in s.yard.parked:
		entries.append(["Resume    /    "+s.yard.parked_title(slot),resume_yard.bind(ui,slot)])
	if errand>=0 and porter.ticket<0 and porter.waiting<0:
		var action := "Pass it on" if 0 in porter.dates else "Porter’s visit"
		entries.append([action+"    /    "+s.seats.REUNIONS[errand][0],parcel.bind(ui,errand)])
	if s.day>1: entries.append([s.tags.title(),ui.open.bind("tag_album")])
	return entries

func parcel(ui, i: int):
	ui.first_ride = false
	ui.seat_return = "passenger_book"
	ui.seat_index = i
	ui.open("keepsake")

func carriage(ui, i: int):
	ui.seat_return = ""
	ui.show_carriage(i)

func spare(ui):
	ui.scale_return = ""
	ui.spare_slip(ui.s.spares.parcel)

func slip(ui, i: int):
	ui.scale_return = ""
	ui.next_slip(i)

func resume_yard(ui, slot: int):
	ui.scale_return = ""
	ui.scale_index = ui.s.scales.next(ui.s)
	ui.yard_list(slot)

func switches(ui):
	ui.scale_return = ""
	ui.scale_index = ui.s.scales.next(ui.s)
	ui.open_yard()

func visit(ui, action: Callable):
	if ui.cover.visible: ui.cover.enter_station()
	else: ui.close()
	action.call()

func turn(ui, offset: int):
	page += offset
	ui.open("notes")

func build(ui, previous: String):
	if previous!="notes": page = 0
	var entries := collect(ui)
	var pages := ceili(float(entries.size())/PER_PAGE)
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Station notes    /    Day %d"%ui.s.day)
	var towns := []
	for i in 2:
		var town: int = ui.s.manifest[i]
		towns.append(ui.s.TOWNS[town] if town>=0 else "Open")
	ui.label(ui.sheet,"Passengers    /    "+towns[0]+"     •     Freight    /    "+towns[1],17,ui.GREEN,true)
	ui.label(ui.sheet,("Tender full" if ui.s.done&4 else "Needs water")+"    •    $%d on hand"%ui.s.funds,17,ui.RED,true)
	var routes := trains.ranked(ui.s).size() if page==0 else 0
	var along := page==0 and not stories.rows(ui).is_empty()
	if routes==0 and not along: ui.copy("Choose a note to return to work. Your train waits until you dispatch it.")
	for index in range(page*PER_PAGE,mini(entries.size(),(page+1)*PER_PAGE)):
		var entry: Array = entries[index]
		ui.button(ui.sheet,entry[0],visit.bind(ui,entry[1]),ui.RED if index==0 else ui.GREEN)
	if routes or along:
		var links := HBoxContainer.new()
		ui.sheet.add_child(links)
		if routes: ui.button(links,"Errands by train    /    %d route%s"%[routes,"" if routes==1 else "s"],ui.open.bind("errands"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if along: ui.button(links,"Along the line    ·    Shift G",ui.open.bind("line_stories"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if pages>1:
		ui.label(ui.sheet,"Page %d of %d"%[page+1,pages],16,ui.GREEN,true)
		if page+1<pages: ui.button(ui.sheet,"Next page",turn.bind(ui,1))
		if page>0: ui.button(ui.sheet,"Previous page",turn.bind(ui,-1))
	if ui.cover.visible:
		ui.button(ui.sheet,"Back to title    /    Esc",ui.cover.return_to_cover,ui.INK)
	else:
		ui.button(ui.sheet,"Back to ledger    /    Esc",ui.open.bind("menu"),ui.INK)
