extends RefCounted

const Bend = preload("res://silver_bend.gd")
const West = preload("res://red_bluff.gd")
const East = preload("res://cottonwood_line.gd")
const Limited = preload("res://through_train.gd")
const PER_PAGE := 3
const TRAINS := {"canyon":"Canyon Mail","local":"Local","bend":"Silver Bend","west":"Red Bluff","east":"Schoolhouse Run","limited":"Valley Limited","flyer":"Orchard Flyer","halt":"Juniper Halt","flats":"Cider Flats"}
const TIMES := {"canyon":"29½","local":"14","bend":"17","west":"26½","east":"26½","limited":"39","flyer":"29½","halt":"26½","flats":"36.6"}
var origin := "atlas"
var page := 0
var selected := {}
var focus := 0
var ticket_origin := "branch_jobs"

# Give dispatch's eligibility checks a proposed manifest and a full
# tender. All project data stays read-only, including tomorrow's plan.
# The departures board needs only the current pair. Keep work shared
# by every service out of its individual route descriptions.
func ranked(s, departures_for := {}) -> Array:
	var departure_key: int = -1 if departures_for.is_empty() else s.manifest[0]*3+s.manifest[1]
	var rows := []
	if s.district.pledge>=0 or s.album.selected>=0: return rows
	var trip := {"celebrated":s.celebrated,"mailbag":s.mailbag,"done":7,"day":s.day,"level":s.level,"stamps":s.stamps,"album":s.album,
		"district":s.district,"little":s.little,"bluff_street":s.bluff_street,
		"parcels":s.parcels,"concert":s.concert,"orchard":s.orchard,"seeds":s.seeds}
	for key in 9:
		if departure_key>=0 and key!=departure_key: continue
		var p := key/3
		var f := key%3
		trip.manifest = [p,f]
		var common := []
		if not s.celebrated:
			for name in s.charter.awards(s,p,f): common.append(name+" stamp")
		var leg: int = s.exchange.pending(trip)
		if leg>=0: common.append("Band exchange with "+s.TOWNS[leg/2])
		var outbound := []
		var delivery: int = s.parcels.dropoff(trip)
		if delivery>=0:
			var message: String = "Deliver "+s.parcels.GOODS[delivery].to_lower()
			if p==0 or f==0: message += " to "+s.TOWNS[s.parcels.destination(trip,p,f)]
			outbound.append(message)
		var collects_last := false
		var finishes_bridge := false
		var west := []
		var east := []
		var through := []
		var visitors := []
		var halt := []
		if West.eligible(trip):
			var street = s.bluff_street
			var shop: int = street.pending(trip)
			if shop>=0: west.append("Open the "+street.SHOPS[shop].to_lower())
			var sign_job: int = s.mailbag.orders.pending(trip,shop)
			if sign_job>=0: west.append("Hang "+s.mailbag.orders.SIGNS[sign_job])
			var pickup: int = s.parcels.pickup(trip)
			if pickup>=0:
				west.append("Collect "+s.parcels.GOODS[pickup].to_lower())
				collects_last = s.parcels.total()==9
			var pipe: int = street.pipes.pending(trip)
			if pipe>=0: west.append("Hang the %s (%s)"%[street.pipes.NAMES[pipe].to_lower(),street.pipes.NOTES[pipe]])
		if East.eligible(trip):
			var fruit: Array = s.orchard.picking(trip)
			finishes_bridge = fruit.size()>0 and s.orchard.count()+fruit.size()==6
			for tree in fruit: east.append("Pick "+s.orchard.FRUIT[tree])
			if s.basket.matches(s,key): east.append("Bring "+s.orchard.FRUIT[s.basket.request]+" for the keeper")
			var book = s.little.requests
			var guest: int = book.pending(trip)
			if guest>=0: visitors.append("Bring "+book.GUESTS[guest]+" to school")
		if Limited.eligible(trip) and s.little.wants(p):
			through.append("Clockwork ticket %d of 6"%(s.little.dates.size()+1))
		var j: int = s.juniper.booking(trip)
		var task: String = s.juniper.work(j)
		if task: halt.append(task)
		if s.celebrated:
			for line in ["west","east","limited"]:
				var act: int = s.players.task(key,line)
				if act>=0:
					var text: String = s.players.title(act)
					if line=="west": west.push_front(text)
					elif line=="east": visitors.push_front(text)
					else: through.push_front(text)
		var change: bool = s.manifest[0] not in [-1,p] or s.manifest[1] not in [-1,f]
		var ordinary := "bend" if Bend.eligible(trip) else "local"
		var jobs := {"west":west,"east":east+visitors,"halt":halt}
		var reel: int = s.seeds.reel.pending(trip) if East.eligible(trip) else -1
		if reel>=0: jobs.east.push_front(s.seeds.reel.JOBS[reel])
		jobs[ordinary] = outbound
		var post = s.mailbag.post
		var kind := -1
		if Limited.mail_ready(trip):
			var mail := []
			var packet: int = s.mailbag.packet(trip)
			if packet>=0: mail.append(s.mailbag.address(s,packet/4,packet%4))
			kind = post.pending(trip)
			if kind>=0: mail.append(post.entry(kind,post.counts()[kind]))
			if mail: jobs.canyon = mail+west
		if s.packing.ready(trip):
			var house = s.packing
			var job: String = house.job()
			jobs.flats = [job]+east+visitors
		var seed: int = s.seeds.dates.size()
		if s.celebrated and seed<4 and key==s.seeds.PAIRS[seed]:
			jobs.flyer = [s.seeds.JOBS[seed]]+east+visitors
		elif s.celebrated and seed==4 and s.seeds.lamps.size()<3 and key in [5,7]:
			jobs.flyer = [s.seeds.lamp_job(key)]+east+visitors
		if Limited.eligible(trip) and (through.size() or (west.size() and east.size())):
			jobs.limited = west+east+through
		if departure_key>=0:
			common.clear()
			# Routes omitted from Town work as duplicates still run.
			jobs.local = outbound
			if not jobs.has("limited"): jobs.limited = west+east+through
			if not jobs.has("canyon"): jobs.canyon = west
			if not jobs.has("flyer"): jobs.flyer = east+visitors
			if not jobs.has("flats"): jobs.flats = east+visitors
		for train in jobs:
			if departure_key>=0 and not departures_for.has(train): continue
			if departure_key<0 and jobs[train].is_empty() and (train!=ordinary or common.is_empty()): continue
			var list: Array = jobs[train]+common
			if train in ["east","flyer","flats"]: list.append_array(outbound)
			if list.is_empty(): continue
			var rank := (0 if change else 1000)+list.size()*10-key
			var offer := {"key":key,"train":train,"items":list,"change":change,"rank":rank}
			if train=="east" and reel>=0: offer.reel = reel
			if train=="canyon" and kind>=0:
				offer.voice = post.VOICES[kind][post.counts()[kind]]
			# The Limited can collect a parcel, but its westbound leg
			# prevents it delivering one held at the depot.
			if collects_last and train in ["west","limited","canyon"]: offer.collect = true
			if delivery>=0 and s.parcels.total()==9 and train in [ordinary,"east","flyer"]:
				offer.juniper = true
				if p==0 or f==0: offer.relay = true
			if finishes_bridge and train in ["east","limited","flyer"]: offer.flats = true
			rows.append(offer)
	rows.sort_custom(func(a,b): return a.rank>b.rank)
	return rows

# Once the corral stands, a pair of mixed locals can finish the
# school and bandstand together. Each town keeps one half overnight.
func school_and_band(s) -> Array:
	if s.planned_build() or s.stamps[1]!=1 or s.stamps[2]!=0 or s.album.selected>=0 or s.district.pledge>=0: return []
	var rows := []
	for key in [5,7]:
		var p: int = key/3
		var f: int = key%3
		if s.manifest[0] not in [-1,p] or s.manifest[1] not in [-1,f]: continue
		if s.reminder() not in [-1,key]: continue
		var ready: bool = s.charter.after(s,p,p,f)==s.charter.COMPLETE and s.charter.after(s,f,p,f)==s.charter.COMPLETE
		if not ready and (s.charter.held[p] or s.charter.held[f]): continue
		var row := {"key":key,"train":"local","change":false,"items":[s.PEOPLE[p][s.stamps[p]],s.CARGO[f][s.stamps[f]]]}
		if ready:
			row.opening = "Open Cottonwood and Silver Bend"
		else:
			if s.reminder(1) not in [-1,f*3+p]: continue
			row.opening = "Two lines    /    "+("Pupils first" if p==1 else "Band first")
			row.tomorrow = f*3+p
		rows.append(row)
	return rows

# Keep the top compatible train for each destination. A single train
# that reaches both milestones gets one ticket even if it ranks lower.
func connections(s) -> Array:
	if s.parcels.total()!=9 and s.orchard.count() not in [4,5]: return []
	var plan: int = s.reminder()
	var west := {}
	var east := {}
	for offer in ranked(s):
		if offer.change or (plan>=0 and offer.key!=plan): continue
		var parcel: bool = offer.has("collect") or offer.has("juniper")
		if parcel and offer.has("flats"): return [offer]
		if parcel and (west.is_empty() or (west.get("relay",false) and not offer.has("relay"))): west = offer
		if offer.has("flats") and east.is_empty(): east = offer
	var tickets := []
	if west: tickets.append(west)
	if east: tickets.append(east)
	return tickets

static func milestone(offer: Dictionary) -> String:
	if offer.has("signer"): return "Juniper Halt    /    "+offer.items[0]
	if offer.has("opening"): return offer.opening
	if offer.has("collect"):
		return "Collect the last parcel"+(" and open Cider Flats" if offer.has("flats") else "")
	if offer.has("juniper"):
		return "Open Juniper Halt"+(" and Cider Flats" if offer.has("flats") else "")
	return "Open Cider Flats" if offer.has("flats") else ""

func turn(ui, step: int):
	page += step
	focus = 0
	ui.open("branch_jobs")

func choose(ui, row: Dictionary):
	ticket_origin = ui.page if ui.page in ["calls","tags","badge","reel","playbill","west","east","crossing","packing","casks","sandwich","joinery","bend","atlas"] else "branch_jobs"
	selected = row
	ui.open("job_ticket")

func build(ui, previous: String):
	var s = ui.s
	var rows := ranked(s)
	var pages := maxi(1,ceili(float(rows.size())/PER_PAGE))
	if previous not in ["branch_jobs","job_ticket","playbill"]:
		page = 0
		origin = previous if previous in ui.MAPS else "atlas"
	focus = 0
	if previous=="job_ticket":
		for i in rows.size():
			if rows[i].key==selected.key and rows[i].train==selected.train:
				page = i/PER_PAGE
				focus = i%PER_PAGE
	page = clampi(page,0,pages-1)
	ui.heading("Town work    /    %d of %d"%[page+1,pages])
	if s.district.pledge>=0: ui.copy("Finish or cancel the donation before planning a paid train.")
	elif s.album.selected>=0: ui.copy("Take the local for your photograph first.")
	elif rows.is_empty():
		ui.copy("No town projects on the board today. Check the map for new lines, or visit Music of the valley for requests and concerts.")
	else:
		ui.copy("Passengers first, freight second. Trains that keep your bookings come first. Choose a train to see the work and fare.")
	for i in range(page*PER_PAGE,mini(rows.size(),(page+1)*PER_PAGE)):
		var row = rows[i]
		var title := "%s   •   %s  /  %s   •   $%d"%[TRAINS[row.train],s.TOWNS[row.key/3],s.TOWNS[row.key%3],s.pair_quote(row.key/3,row.key%3)]
		ui.button(ui.sheet,title,choose.bind(ui,row),ui.RED if row.change else ui.GREEN)
		var line := "    •    ".join(row.items.slice(0,2))
		if row.items.size()>2: line += "    +%d more"%(row.items.size()-2)
		ui.copy(line)
	var nav := HBoxContainer.new()
	ui.sheet.add_child(nav)
	if s.celebrated: ui.button(nav,"The players",ui.open.bind("playbill")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if page: ui.button(nav,"Previous trains",turn.bind(ui,-1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if page+1<pages: ui.button(nav,"Next trains",turn.bind(ui,1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(nav,"Railway map",ui.open.bind(origin),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func book(ui):
	preload("res://planner.gd").reserve_plan(ui,selected.key,selected.get("tomorrow",-1),false)
	ui.open("job_ticket")

func fill(ui):
	ui.game.act(2)
	ui.open("job_ticket")

func depart(ui):
	if ui.game.moving or ui.s.done!=7 or ui.s.manifest!=[selected.key/3,selected.key%3]: return
	if selected.train=="flats" and not ui.s.packing.ready(ui.s): return
	dispatch(ui,selected.train)

func dispatch(ui, train: String):
	match train:
		"canyon": ui.game.run_mail()
		"west": ui.game.run_west()
		"east": ui.game.run_east()
		"flats": ui.game.run_east(false,true)
		"flyer": ui.game.run_flyer()
		"limited": ui.game.run_through()
		"halt": ui.game.run_west(true,true)
		"bend": ui.game.run_bend()
		"local":
			ui.close()
			ui.game.act(3)

func ticket(ui):
	var s = ui.s
	var p: int = selected.key/3
	var f: int = selected.key%3
	ui.heading(TRAINS[selected.train]+"    /    "+TIMES[selected.train]+" seconds")
	ui.copy("%s passengers    •    %s freight    •    +$%d"%[s.TOWNS[p],s.TOWNS[f],s.pair_quote(p,f)])
	if selected.has("opening"):
		ui.label(ui.sheet,"Mrs. Reed and Mr. Bell",19,ui.GREEN,true)
		if selected.has("tomorrow"):
			ui.copy("“The band has promised to play for the first day of school. Can you get us all there by tomorrow?”")
			ui.copy("Tomorrow    /    %s to %s and %s to %s."%[s.PEOPLE[f][s.stamps[f]],s.TOWNS[f],s.CARGO[p][s.stamps[p]].to_lower(),s.TOWNS[p]])
			ui.copy("Open the map after today’s trip to book the second local. Both lines open on its return.")
			ui.label(ui.sheet,"Today’s train",18,ui.GREEN,true)
		else:
			ui.copy("“We’ve laid out the chairs in two rows. One for the children and one for the band.”")
			ui.copy("This local opens the east line to Cottonwood and the lift stop at Silver Bend.")
	if selected.train=="halt" and s.juniper.party()==4 and s.juniper.signatures()<4:
		var names: PackedStringArray = s.juniper.signers()
		ui.label(ui.sheet,"Rosa’s print    /    %d of 4"%names.size(),19,ui.GREEN,true)
		ui.copy("The first guest brings the frame to the platform." if names.is_empty() else "Signed so far    /    "+"   ·   ".join(names))
		ui.copy("Press A during the trip to watch the halt. The local train skips Juniper.")
	if selected.has("reel"):
		var concert = s.seeds.reel
		var first: int = selected.reel if concert.dates.count(0)==3 else concert.lead()
		ui.copy("The Seed Tin Reel    •    The "+concert.LEADS[first]+" plays first.")
	if selected.train=="canyon":
		var post = s.mailbag.post
		if selected.has("voice"):
			var cue := "Delivery %d of 4 adds %s to A Penny a Page."%[post.dates.size()+1,selected.voice.to_lower()]
			if post.dates.is_empty(): cue += " Lucía will paint the counter "+("blue." if p==2 else "red.")
			ui.copy(cue)
		if s.mailbag.selected>=0 and s.mailbag.key(s.mailbag.selected)!=selected.key:
			ui.copy("The sealed letter stays at the depot for the opposite trip.")
	if selected.has("juniper"):
		ui.copy("The tenth parcel earns the last reply. Juniper Halt opens on the western bend when you return.")
	if selected.has("collect"):
		ui.copy("Bring the last parcel back to Somewhere. Open the map again to book its delivery and open Juniper Halt.")
	if selected.has("flats"):
		ui.copy("These apples finish the harvest. When you return, the new bridge carries the east line to Cider Flats.")
	if ticket_origin=="west":
		var street = s.bluff_street
		var shop: int = street.TRAINS.find(selected.key)
		ui.label(ui.sheet,"From "+street.OWNERS[shop],19,ui.GREEN,true)
		ui.copy(street.INVITATIONS[shop])
	if selected.has("note"):
		ui.label(ui.sheet,"From "+selected.sender,19,ui.GREEN,true)
		ui.copy(selected.note)
		if selected.has("hint"): ui.copy(selected.hint)
	if selected.train=="flats":
		var flats = ui.game.flats
		ui.label(ui.sheet,"Water stop, then Cottonwood    •    "+flats.TITLES[flats.score([p,f])],18,ui.GREEN,true)
		ui.copy(s.packing.message())
	for job in selected.items: ui.label(ui.sheet,"•    "+job,18,ui.GREEN,true)
	if selected.has("tomorrow") and s.reminder(1)!=selected.tomorrow:
		var title := "Pencil in tomorrow" if s.manifest==[p,f] else "Book today and pencil in tomorrow"
		ui.button(ui.sheet,title,book.bind(ui),ui.RED)
	elif s.manifest!=[p,f]:
		if selected.change: ui.copy("Booking this train replaces a ticket you already hold.")
		ui.button(ui.sheet,"Book both fares",book.bind(ui),ui.RED)
	elif s.done!=7: ui.button(ui.sheet,"Fill the tender",fill.bind(ui),ui.RED)
	else: ui.button(ui.sheet,"Depart    •    "+TRAINS[selected.train],depart.bind(ui),ui.RED)
	var back := {"calls":"The last call","tags":"Torn tags","badge":"The fifth signature","reel":"The Seed Tin Reel","atlas":"Railway map","bend":"Silver Bend","playbill":"The players","west":"Red Bluff line","east":"East line","crossing":"Cider Flats bridge","packing":"Packing house","casks":"Five casks","sandwich":"The sandwich book","joinery":"The little chair","branch_jobs":"Town work"}
	ui.button(ui.sheet,back[ticket_origin],ui.open.bind(ticket_origin),ui.INK)

# Only check the primary lines on HUD refresh. Through services need
# two of them and Juniper can also take a pair with no western fare.
func has_choice(s) -> bool:
	return s.done==7 and (Bend.eligible(s) or East.eligible(s) or West.eligible(s) or s.juniper.booking(s)>=0)

func stops(s, flats: bool) -> Dictionary:
	var choices := {"local":"Around the valley without a stop"}
	if Bend.eligible(s):
		choices["bend"] = "Freight at the cable lift" if s.manifest[1]==2 else "Passengers below the bandstand"
	if West.eligible(s):
		choices["west"] = "Freight at the Red Bluff dock" if s.manifest[1]==0 else "Passengers at Red Bluff"
	if East.eligible(s):
		choices["east"] = ("Freight" if s.manifest[1]==1 else "Passengers")+" at Cottonwood School"
	if s.juniper.booking(s)>=0: choices["halt"] = "Coach stop at the picnic platform"
	if Limited.mail_ready(s): choices["canyon"] = "Red Bluff, then Silver Bend"
	if s.seeds.ready(s) or preload("res://early_services.gd").flyer(s): choices["flyer"] = "Silver Bend, then Cottonwood"
	if flats and East.eligible(s): choices["flats"] = "Water at Cider Flats, then Cottonwood"
	if Limited.eligible(s): choices["limited"] = "Red Bluff, then Cottonwood"
	return choices

func departures(ui):
	var s = ui.s
	var key: int = s.manifest[0]*3+s.manifest[1]
	var options := stops(s,ui.game.flats!=null)
	ui.heading("Departures    /    Day %d"%s.day)
	ui.label(ui.sheet,"%s passengers    •    %s freight    •    +$%d on any train"%[s.TOWNS[key/3],s.TOWNS[key%3],s.quote()],17,ui.INK)
	var awards: Array = s.charter.awards(s,key/3,key%3)
	if awards: ui.label(ui.sheet,"Stamps on every route    /    "+" and ".join(awards),16,ui.GREEN,true)
	var next: String = s.register.homeward()
	if next in options:
		ui.copy("Second crossings    /    Choose "+TRAINS[next]+" for the next diary entry.")
	else:
		ui.copy("Point or use ↑ ↓ to preview. Click a train or press Return to depart.")
	var work := {}
	for offer in ranked(s,options):
		work[offer.train] = offer.items[0]
	var board = ui.DepartureMap.new()
	board.build(ui,options)
	for train in options:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",16)
		board.rows.add_child(row)
		var choice = ui.button(row,TRAINS[train],leave.bind(ui,train,key),ui.GREEN)
		choice.custom_minimum_size.x = 194
		board.add_train(choice,train)
		var clock = ui.label(row,TIMES[train]+" s",16,ui.RED,true)
		clock.custom_minimum_size.x = 68
		var detail := VBoxContainer.new()
		detail.add_theme_constant_override("separation",1)
		detail.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(detail)
		var gifts: Array = s.new_lamps(train)
		var cargo: String = options[train]
		if gifts: cargo += "    •    +%d lamp%s"%[gifts.size(),"" if gifts.size()==1 else "s"]
		ui.label(detail,cargo,16,ui.INK)
		if work.has(train): ui.label(detail,work[train],15,ui.GREEN,true)
	ui.button(ui.sheet,"Keep my tickets    /    Esc",ui.close,ui.INK)

func leave(ui, train: String, key: int):
	if ui.page!="departures" or ui.game.moving or ui.s.done!=7 or ui.s.manifest!=[key/3,key%3]: return
	if train in stops(ui.s,ui.game.flats!=null): dispatch(ui,train)
