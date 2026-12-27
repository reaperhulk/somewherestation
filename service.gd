extends RefCounted

const TASKS = ["Passengers", "Freight", "Fill tender"]
const PROJECTS = ["Freight office", "General store", "Copper Hotel", "Main Street lamps"]
const COSTS = [16, 40, 70, 84]
const TOWNS = ["Red Bluff", "Cottonwood", "Silver Bend"]
const PEOPLE = [
	["Marta & her survey crew", "The Ortega family", "Edith & her apprentices"],
	["Tomás & the ranch hands", "Mrs. Reed’s pupils", "Inés & the orchard crew"],
	["Mr. Bell’s brass band", "The Diaz brothers", "Dr. Chen & the nurses"]
]
const CARGO = [
	["Survey stakes", "Roofing tin", "A printing press"],
	["Fence posts", "School desks", "Apple saplings"],
	["Sheet music", "Water pipes", "Medical supplies"]
]
const LETTERS = [
	["Marta has staked out a road to the canyon rim.", "The Ortegas have a roof over their heads.", "Edith sent us the first copy of the Red Bluff Gazette."],
	["Tomás finished the corral before the first frost.", "Every child has a desk in the new schoolhouse.", "Inés planted the last row of trees by the creek."],
	["Mr. Bell’s band is rehearsing for the dedication.", "The Diaz brothers brought running water to Main Street.", "Dr. Chen opened the valley’s first clinic."]
]
const PROJECT_NOTES = [
	"Shunt six freight cars for bonuses and collect $4 more per trip.",
	"Open western freight and town orders. Earn another $4 per trip.",
	"Open Red Bluff to passenger trains. Earn another $4 per trip.",
	"Light the way home and celebrate the opening of the valley railway."
]
var council := preload("res://valley_council.gd").new()
var exchange := preload("res://music_exchange.gd").new()
var little := preload("res://little_limited.gd").new()
var concert := []
var seeds := preload("res://seed_exchange.gd").new()
var packing := preload("res://packing_house.gd").new()
var relay := preload("res://star_relay.gd").new()
var basket := preload("res://keeper_basket.gd").new()
var orchard := preload("res://orchard.gd").new()
var juniper := preload("res://juniper.gd").new()
var ferry := preload("res://ferry_bell.gd").new()
var parcels := preload("res://bluff_parcels.gd").new()
var bluff_street := preload("res://bluff_street.gd").new()
var day := 1
# Record the pickup that earned the lesson. The day-one waybill
# identifies the teacher even after the station dedication.
const CabSchool = preload("res://cab_school.gd")
var cab_grades := 0
var cab_ticket := -1
var first_load := -1

func cab_teacher() -> int:
	return CabSchool.principal(self) if cab_ticket>=0 or cab_grades else -1

var relief := 0
var switches := 0
var funds := 0
var level := 0
const Orders = preload("res://store_orders.gd")
var store_orders := true
# Ice cream cart supplies, completed batches, last flavor.
var churn := [0,0,0]
var meadow := [-1,-1,-1,-1,-1,-1]
var siding := preload("res://ready_track.gd").new()
# A punched ticket records every actual stop, including both platforms
# on a through service. No second set of dates to reconcile on restore.
var shades := preload("res://school_quilt.gd").new()
var rain := preload("res://porch_water.gd").new()
var trestle_paint := 0
var town_lamps := true
const STOPS := {"west":1,"east":2,"bend":4,"limited":3,"canyon":5,"flyer":6,"flats":2}

func lamp_mask() -> int:
	var mask := 0
	for train in register.punches:
		mask |= STOPS.get(train,0)
	return mask

func lamps_left() -> Array:
	var missing := []
	if town_lamps and level<4:
		var mask := lamp_mask()
		for town in 3:
			if not (mask & (1<<town)): missing.append(TOWNS[town])
	return missing

func new_lamps(train: String) -> Array:
	var result := []
	if not town_lamps or level>=4: return result
	var gifts: int = STOPS.get(train,0) & ~lamp_mask()
	for town in 3:
		if gifts & (1<<town): result.append(TOWNS[town])
	return result

func needs_stops() -> bool:
	return town_lamps and level==3 and lamp_mask()!=7

var done := 0
var manifest := [-1,-1]
var stamps := [0,0,0]
# Optional charter reminder [departure day, planner cell, optional project]. Never a booking.
var penciled := []
var letters := preload("res://correspondence.gd").new()
var charter := preload("res://charter.gd").new()
var last_report := ""
var yard := preload("res://switching.gd").new()
var spares := preload("res://second_uses.gd").new()
var scales := preload("res://freight_scales.gd").new()
var picnic := preload("res://picnic.gd").new()
var introductions := preload("res://introductions.gd").new()
var keepsakes := preload("res://pass_it_on.gd").new()
var sketchbook := preload("res://sketchbook.gd").new()
var tags := preload("res://freight_tags.gd").new()
var sundays := preload("res://one_more_place.gd").new()
var seats := preload("res://window_seat.gd").new()
var story_pin := ""
var boat_ports := 0
var birds := preload("res://little_birds.gd").new()
var register := preload("res://register.gd").new()
var mailbag := preload("res://canyon_letters.gd").new()
var players := preload("res://traveling_players.gd").new()
var celebrated := false
var supper := preload("res://supper.gd").new()
var cider := preload("res://cider_orders.gd").new()
var fair := preload("res://fair.gd").new()

var district := preload("res://district.gd").new()

var makers := preload("res://makers.gd").new()
var glassworks := preload("res://glassworks.gd").new()
var quilt := preload("res://quilt.gd").new()
var lost := preload("res://lost_property.gd").new()
var line := preload("res://signal_line.gd").new()
var stars := preload("res://stars.gd").new()
var garden := preload("res://garden.gd").new()
var almanac := preload("res://almanac.gd").new()
var library := preload("res://library.gd").new()
var wire := preload("res://telegraph.gd").new()
var show := preload("res://exhibition.gd").new()
var album := preload("res://album.gd").new()
var hotel := preload("res://hotel.gd").new()

func fund_garden() -> bool:
	if almanac.pages.size()!=9 or garden.funded or funds<garden.COST:
		return false
	funds -= garden.COST
	garden.funded = true
	return true

func line_pay(p: int, f: int) -> int:
	var pay := line.pay(p,f,day) if district.pledge<0 else 0
	return pay+8 if pay and lost.returned==6 else pay

func return_pay(p: int, f: int) -> int:
	if district.pledge>=0 or not lost.matched or p!=lost.witness or f!=lost.OWNERS[lost.returned]:
		return 0
	return lost.reward()

func observation(p: int, f: int) -> int:
	return stars.match_star(p,f,day) if district.pledge<0 else -1

func garden_pay(f: int) -> int:
	return garden.bonus(f) if district.pledge<0 else 0

func fund_almanac() -> bool:
	if library.seen!=511 or almanac.funded or funds<almanac.COST:
		return false
	funds -= almanac.COST
	almanac.funded = true
	return true

func print_bonus(p: int, f: int) -> int:
	return almanac.bonus(p,f,day) if district.pledge<0 else 0

func fund_library() -> bool:
	if wire.active()!=3 or library.funded or funds<library.COST:
		return false
	funds -= library.COST
	library.funded = true
	return true

func fund_line(town: int) -> bool:
	if show.finished!=63 or town not in range(3) or funds<wire.COST or wire.stage[town]!=wire.CLOSED:
		return false
	funds -= wire.COST
	wire.stage[town] = wire.FREIGHT
	last_report = "Send "+wire.GEAR[town]+" by freight to "+TOWNS[town]+"."
	return true

func wire_bonus(p: int, f: int) -> int:
	if district.pledge>=0 or p!=f or p not in range(3) or wire.stage[p]!=wire.LIVE:
		return 0
	return wire.BONUS+(quilt.PREMIUM if p<quilt.given else 0)

func open_gallery() -> bool:
	if album.count()!=3 or show.funded or funds<show.COST:
		return false
	funds -= show.COST
	show.funded = true
	last_report = "The gallery is ready. Choose two different towns to begin the tour."
	return true

func show_bonus(passenger: int, freight: int) -> int:
	return show.bonus(passenger,freight) if district.pledge<0 else 0

func plan_photo(slot: int) -> bool:
	if hotel.signatures()!=3 or slot not in range(-1,3):
		return false
	album.selected = slot
	return true

func furnish(room: int) -> bool:
	if replies!=7 or room not in range(3) or hotel.rooms[room]!=hotel.CLOSED or funds<hotel.COST[room]:
		return false
	funds -= hotel.COST[room]
	hotel.rooms[room] = hotel.READY
	last_report = "Room ready for "+hotel.GUEST[room]+"."
	return true

func hotel_job(kind: int, town: int) -> int:
	return hotel.match_room(kind,town) if district.pledge<0 else -1

func guestbook_preview(p: int, f: int) -> String:
	if f not in range(3) or hotel_job(0,p)<0 or hotel.making[p]<0:
		return ""
	var ending := hotel.last_page(p,f)
	if ending<0: return ""
	return "Guestbook · "+(TOWNS[ending] if ending<3 else "All three towns")

# Preserve the other ticket. For an open slot prefer a second guest,
# then the best fare, using the same quotes as the planner.
func hotel_preview(room: int) -> int:
	if room not in range(3) or hotel.rooms[room]==hotel.CLOSED or district.pledge>=0:
		return -1
	var freight: bool = hotel.rooms[room]==hotel.VISITING
	var other := 0 if freight else 1
	var best := -1
	var best_jobs := -1
	var best_pay := -1
	for i in 3:
		if manifest[other]>=0 and manifest[other]!=i:
			continue
		var p := i if freight else room
		var f: int = hotel.shipment(room) if freight else i
		var jobs := int(hotel_job(other,i)>=0)
		var pay := pair_quote(p,f)
		if jobs>best_jobs or (jobs==best_jobs and pay>best_pay):
			best = p*3+f
			best_jobs = jobs
			best_pay = pay
	return best

const MAIL_COST = 240
const POSTAGE = 12
const REPLIES = [
	"Edith mails a scrap of type to the boy who found the missing R. His name is Ramón.",
	"Inés sends her sister a pressed apple blossom. A seed falls out when she unfolds the page.",
	"Mr. Bell’s mother writes that she heard the band from her porch. He keeps the letter in his horn case."
]
var postmarks := preload("res://postmarks.gd").new()
var mail_open := false
var mail_town := -1
var replies := 0

func open_mail() -> bool:
	if mail_open or district.stories()!=9 or funds<MAIL_COST:
		return false
	funds -= MAIL_COST
	mail_open = true
	last_report = "The mail desk is open. Bring back a bag on a paid freight run."
	return true

func replies_count() -> int:
	return (replies&1)+((replies>>1)&1)+((replies>>2)&1)

func carries_mail(town: int) -> bool:
	return mail_open and town>=0 and town==mail_town and district.pledge<0

func fund(site: int) -> bool:
	if not fair.opened or site not in range(3) or district.stage[site]!=0 or funds<district.COST[site]:
		return false
	funds -= district.COST[site]
	district.stage[site] = 1
	last_report = district.NAMES[site]+" funded. Choose a donation in Town."
	return true

func donate(site: int, destination := -1) -> bool:
	if not fair.opened or not district.available(site):
		return false
	if destination!=-1 and (not district.publishing() or destination not in range(3)):
		return false
	district.cancel()
	var offer := district.job(site)
	select(offer[0],offer[1] if destination==-1 else destination)
	district.pledge = site
	district.reserved_town = destination
	return true

func build_venue(i: int) -> bool:
	if not celebrated or not fair.can_build(i,funds):
		return false
	funds -= fair.PRICE
	fair.built[i] = true
	if i==2:
		done |= 4
	last_report = fair.PERKS[i]
	return true

func request(kind: int, town: int) -> String:
	if district.matches(kind,town):
		return district.job(district.pledge)[2]
	if kind==1 and town>=0 and district.assignment()==town:
		return district.LOADS[district.pledge][manifest[0]]
	if district.pledge<0 and town in range(3):
		if kind==1 and wire.stage[town]==wire.FREIGHT:
			return ["Brass sounder","Glass insulators","Copper wire"][town]
		if kind==0 and wire.stage[town]==wire.PASSENGER:
			return wire.OPERATOR[town]+" at the key"
	if district.pledge<0 and fair.wants_recipe(town):
		return fair.CIDER[town][kind+1]
	var room := hotel_job(kind,town)
	if room>=0:
		return hotel.traveler(room) if kind==0 else hotel.PARCEL[room]
	if celebrated and fair.booking(kind,town)!="":
		return fair.booking(kind,town)
	if not celebrated and charter.held[town]==(1<<kind):
		return charter.LOCAL[kind][town]
	var index: int = stamps[town] % 3
	if stamps[town]>=3:
		index = (day+town)%3
	return PEOPLE[town][index] if kind==0 else CARGO[town][index]

func fare(kind: int, town: int, receipt: Variant = null) -> int:
	# The two ticket amounts include their own premiums. A donated ticket
	# contributes zero even when its destination has a market day.
	var label: String = TASKS[kind]
	if town<0 or district.matches(kind,town):
		if receipt!=null: receipt[label] = 0
		return 0
	var base := 8+2*level + (6 if fair.built[kind] else 0)
	var market := 0
	var order := 0
	if Orders.active(self): order = Orders.single(self,kind,town)
	elif town==(day+kind)%3: market = 5+kind
	var express := siding.pay(self,town) if kind==1 else 0
	var gazette := district.PREMIUM if kind==1 and district.printed[town]==7 else 0
	var postage := POSTAGE if kind==0 and carries_mail(town) else 0
	var reading := library.bonus(town) if kind==0 and district.pledge<0 else 0
	var guest := hotel.BONUS if kind==0 and hotel_job(kind,town)>=0 and hotel.rooms[town]==hotel.PACKED else 0
	if receipt!=null:
		receipt[label] = base
		if market: receipt[("Passenger" if kind==0 else "Freight")+" market day"] = market
		if order: receipt[("Coach" if kind==0 else "Freight")+" order"] = order
		if express: receipt["Ready track"] = express
		if gazette: receipt["Gazette freight"] = gazette
		if postage: receipt["Postage"] = postage
		if reading: receipt["Library reading"] = reading
		if guest: receipt["Hotel departure"] = guest
	return base+market+order+express+gazette+postage+reading+guest

func room_pay(passenger: int, freight: int) -> int:
	if district.pledge>=0 or album.selected>=0: return 0
	var book = register.proof.press.copy_61
	return book.room.bonus(book,day,passenger,freight)

func pair_quote(passenger: int, freight: int, receipt: Variant = null) -> int:
	var tickets := fare(0,passenger,receipt)+fare(1,freight,receipt)
	if district.pledge<0 and album.selected<0 and passenger in range(3) and freight in range(3) and council.mail.contracts[freight]==passenger:
		tickets += 4
		if receipt!=null: receipt["Wagon parcels"] = 4
	if council.plans.driver_badges and district.pledge<0 and album.selected<0 and passenger in range(3) and freight in range(3):
		var line := council.MASK.find((1<<passenger)|(1<<freight))
		if council.plans.driver_badges & (1<<line) and council.plans.stage_source(line)>=0:
			tickets += 2
			if receipt!=null: receipt["Stage driver"] = 2
	if council.shift.shop.owner>=0 and district.pledge<0 and album.selected<0 and passenger in range(3) and freight in range(3):
		if council.shift.shop.on_line(council,council.MASK.find((1<<passenger)|(1<<freight))):
			tickets += 3
			if receipt!=null: receipt["Company store"] = 3
	if council.home==1 and district.pledge<0 and album.selected<0:
		var ribbon := council.market.fare(passenger)
		tickets += ribbon
		if ribbon and receipt!=null: receipt["Market ribbon"] = ribbon
	if passenger==2 and council.iron.fitted[2]==5 and district.pledge<0 and album.selected<0:
		var premium := council.iron.rate(council,5)
		tickets += premium
		if receipt!=null: receipt["Parlor coach"] = premium
	if council.iron.fitted[1]>=0 and council.built.size()==9 and district.pledge<0 and album.selected<0:
		var rack: int = council.iron.fitted[1]
		if freight==council.iron.sponsor(rack):
			var fee := council.iron.rate(council,rack)
			tickets += fee
			if receipt!=null: receipt["Steel rack"] = fee
	if council.home==2 and district.pledge<0 and album.selected<0:
		var admission := council.troupe.road.fare(passenger)
		tickets += admission
		if admission and receipt!=null: receipt["Road show"] = admission
	if council.built.size()==9 and district.pledge<0 and album.selected<0 and passenger==freight and passenger in range(3):
		var fees := 0
		for i in 3:
			if council.feeders[i]==passenger: fees += 2*council.feeder_load(i)
		tickets += fees
		if fees and receipt!=null: receipt["Feeder trains"] = fees
	if council.built.size()==9 and district.pledge<0 and album.selected<0 and passenger!=freight and passenger in range(3) and freight in range(3):
		var sent = council.orders.sent
		var links: int = council.orders.FARE*(sent[passenger].count(freight)+sent[freight].count(passenger))
		tickets += links
		if links and receipt!=null: receipt["Work orders"] = links
		var season: int = council.coach.works.fee(passenger,freight)
		tickets += season
		if season and receipt!=null: receipt["Works evenings"] = season
	if district.pledge<0 and album.selected<0 and passenger==freight and passenger in range(3):
		var local: int = council.coach.works.local_fee(passenger)
		tickets += local
		if local and receipt!=null: receipt["First workshop"] = local
	if district.pledge<0 and album.selected<0 and freight==council.plans.partner and freight>=0 and passenger in range(3) and passenger!=freight:
		tickets += council.plans.FEE
		if receipt!=null: receipt["Freight partner"] = council.plans.FEE
	if district.pledge<0 and album.selected<0 and council.outings.sponsor>=0:
		var extra := council.outings.fee(passenger)
		tickets += extra
		if extra and receipt!=null: receipt["Excursion coach"] = extra
	if district.pledge<0 and album.selected<0 and council.mail.delivered:
		var postage := council.mail.fee(passenger,freight)
		tickets += postage
		if postage and receipt!=null: receipt["Night mail"] = postage
	if district.pledge<0 and album.selected<0:
		var letters: int = council.markets.pals.fee(passenger,freight)
		tickets += letters
		if letters and receipt!=null: receipt["Pen pals"] = letters
		if passenger in range(3) and freight in range(3) and council.markets.pals.received(freight,passenger):
			tickets += 2
			if receipt!=null: receipt["School replies"] = 2
	if district.pledge<0 and album.selected<0 and freight>=0 and freight==council.markets.supplier:
		var extra := 6-council.markets.best.count(0)
		tickets += extra
		if extra and receipt!=null: receipt["Market days"] = extra
	if district.pledge<0 and album.selected<0 and passenger in range(3):
		var premium := council.connections.fee(passenger)
		tickets += premium
		if premium and receipt!=null: receipt["Mesa passengers"] = premium
	if district.pledge<0 and album.selected<0 and freight in range(3) and council.cable.pay[freight]:
		tickets += council.cable.pay[freight]
		if receipt!=null: receipt["High Mesa"] = council.cable.pay[freight]
	if district.pledge<0 and album.selected<0 and freight>=0 and council.markets.week.partners:
		var bonus := council.markets.week.fee(freight)
		tickets += bonus
		if bonus and receipt!=null: receipt["Founders’ Week"] = bonus
	if district.pledge<0 and album.selected<0 and passenger>=0 and council.markets.hospital.hosts:
		var premium := council.markets.hospital.fee(passenger)
		tickets += premium
		if premium and receipt!=null: receipt["Valley Hospital"] = premium
	if district.pledge<0 and album.selected<0 and council.coach.best.count(0)<6:
		var extra := 6-council.coach.best.count(0)
		tickets += extra
		if receipt!=null: receipt["Last coach"] = extra
		if passenger>=0 and council.coach.fair.best:
			var award: int = council.coach.fair.fee()
			tickets += award
			if receipt!=null: receipt["Lantern Fair"] = award
	if district.pledge<0 and album.selected<0 and council.ditch.hub>=0:
		var extra := council.ditch.fee(freight)
		tickets += extra
		if extra and receipt!=null: receipt["Acequia"] = extra
	if district.pledge<0 and album.selected<0 and council.water.served:
		var extra := council.water.fee(freight)
		tickets += extra
		if extra and receipt!=null: receipt["Water trains"] = extra
		extra = council.water.drill_fee(freight)
		tickets += extra
		if extra and receipt!=null: receipt["Volunteer brigade"] = extra
	if district.pledge<0 and album.selected<0 and council.winter.supplied:
		var tree = council.winter.breakfast
		if tree.watered and passenger in range(3) and freight in range(3) and council.orders.corridor(council,passenger,freight)==tree.garden_train():
			tickets += 2
			if receipt!=null: receipt["Apple blossoms"] = 2
		if council.winter.verse==3 and council.winter.supplied.size()==3 and passenger==2 and freight==council.winter.fiddle_line-4:
			tickets += 3
			if receipt!=null: receipt["Fiddle concert"] = 3
		if freight>=0 and freight==council.winter.snow and freight in council.winter.supplied:
			var premium: int = council.winter.Snow.premium(council,freight)
			tickets += premium
			if receipt!=null: receipt["Snow rescue"] = premium
		var fee := council.winter.fee(passenger,freight)
		tickets += fee
		if fee and receipt!=null: receipt["Winter freight"] = fee
	if district.pledge<0 and album.selected<0 and council.tour.record:
		var dividend := council.tour.bonus()
		tickets += dividend
		if receipt!=null: receipt["Shared trains"] = dividend
		if council.tour.charter_record and passenger in range(3) and freight in range(3) and ((1<<passenger)|(1<<freight))==council.MASK[council.tour.route(council)]:
			tickets += council.tour.premium()
			if receipt!=null: receipt[council.tour.title(council)] = council.tour.premium()
	var joint := Orders.together(self,passenger,freight)
	if joint and receipt!=null: receipt["Together order"] = joint
	var paper := room_pay(passenger,freight)
	var room = register.proof.press.copy_61.room
	var postal := 0
	if room.post.days.size()==6 and district.pledge<0 and album.selected<0 and passenger in range(3) and freight in range(3):
		if passenger*3+freight==room.post.today(room,day): postal = room.post.fee(self)
	var tour := show_bonus(passenger,freight)
	var wire_pay := wire_bonus(passenger,freight)
	var ink := print_bonus(passenger,freight)
	var flowers := garden_pay(freight)
	var gift: int = quilt.GIFT if district.pledge<0 and quilt.gift(passenger,freight) else 0
	var parcel := return_pay(passenger,freight)
	var relay := line_pay(passenger,freight)
	var sale: int = makers.SALE if district.pledge<0 and passenger==freight and makers.available(passenger,freight) else 0
	var sky := stars.reward(observation(passenger,freight))
	var cask: int = cider.FEE if cider.rides(self,passenger,freight) else 0
	if receipt!=null:
		if postal: receipt["Picture Post"] = postal
		if paper: receipt["Reading room"] = paper
		if cask: receipt["Cider order"] = cask
		if sale: receipt["Makers’ market"] = sale
		if tour: receipt["Traveling exhibition"] = tour
		if wire_pay: receipt["Telegraph"] = wire_pay
		if ink: receipt["Almanac reprint" if almanac.pages.size()==9 else "Children’s almanac"] = ink
		if gift: receipt["Valley quilt"] = gift
		if parcel: receipt["Lost and found"] = parcel
		if relay: receipt["Signal line"] = relay
		if sky: receipt["Star club"] = sky
		if flowers: receipt["Platform garden"] = flowers
	return tickets+joint+paper+postal+tour+wire_pay+ink+flowers+sky+relay+parcel+gift+sale+cask

func quote() -> int:
	return pair_quote(manifest[0],manifest[1])

func available_pair(passenger: int, freight: int) -> bool:
	if passenger not in range(3) or freight not in range(3):
		return false
	if district.pledge<0:
		return true
	return district.matches(0,passenger) or district.matches(1,freight)

# Project the charter through the first arrival, before construction.
# Use the same waybill transitions as dispatch, on independent arrays.
func next_day(key: int):
	if celebrated or level>=4 or key not in range(9): return null
	var future = charter_copy()
	future.funds += pair_quote(key/3,key%3)
	if register.theatre.started:
		future.register.theatre.deliver(self,key/3,key%3,[])
	future.charter.deliver(future,key/3,key%3,[])
	future.siding.depart(siding.pay(self,key%3)>0)
	future.day += 1
	return future

func charter_copy():
	var future = get_script().new()
	future.day = day
	future.level = level
	future.funds = funds
	future.council.plans.partner = council.plans.partner
	future.council.plans.focus = council.plans.focus
	future.stamps = stamps.duplicate()
	future.siding.restore(siding.pack(),manifest[1],day)
	future.store_orders = store_orders
	future.town_lamps = town_lamps
	future.register.punches = register.punches.duplicate()
	future.charter.held = charter.held.duplicate()
	if register.theatre.started: future.register.theatre.restore(register.theatre.pack(),day,[])
	return future

# Optional third field records the proposed building, never a purchase.
func planned_build() -> bool:
	return penciled.size()==3 and penciled[2]==level and level<3

func reminder(offset := 0) -> int:
	if not penciled.is_empty() and penciled[0]==day+offset: return penciled[1]
	return -1

func book_pair(passenger: int, freight: int) -> bool:
	if not available_pair(passenger,freight):
		return false
	# Selecting the donated slot again would cancel its pledge.
	if not district.matches(0,passenger):
		select(0,passenger)
	if not district.matches(1,freight):
		select(1,freight)
	return true

func select(kind: int,town: int) -> bool:
	if kind not in [0,1] or town not in range(3):
		return false
	if district.pledge>=0 and district.job(district.pledge)[0]==kind:
		district.cancel()
	if manifest[kind]!=town and reminder(1)>=0:
		penciled.clear()
	if kind==1 and manifest[1]!=town: siding.booked = -1
	manifest[kind] = town
	done |= 1<<kind
	return true

func serve(index: int) -> bool:
	if index < 0 or index >= TASKS.size() or done & (1 << index):
		return false
	if index<2:
		return select(index,(day-1)%3)
	done |= 1<<index
	return true

func dispatch(west := false, east := false, canyon := false, water := false, flyer := false, bend := false) -> int:
	if done != 7:
		return 0
	var charges := {}
	var town: int = manifest[0]
	# Boarding and delivery consume the jobs shown in the planner.
	var jobs := preload("res://errand_trains.gd").new().errands(self,town,manifest[1])
	var revenue := pair_quote(town,manifest[1],charges)
	picnic.aboard = -1
	seats.board(self,town)
	tags.board(self,manifest[1])
	introductions.board(self,town,manifest[1])
	var leaf := register.reply(day,town,manifest[1]) if celebrated else -1
	var train := register.line(self,west,east,canyon,water,flyer,bend)
	var knew_birds := birds.unlocked(self)
	var gifts := new_lamps(train)
	var notes := register.record(self,charges,train,jobs)
	if charges.has("High Mesa"): council.cable.deliver(council,town,manifest[1],notes)
	birds.deliver(self,train,notes)
	sundays.deliver(self,notes)
	ferry.deliver(self,train,notes)
	ferry.market.deliver(self,train,notes)
	var pip := register.seed_for(town,manifest[1]) if celebrated else -1
	if east and not (west or flyer or water): seeds.reel.deliver(self,notes)
	if flyer and east and not west: seeds.deliver(self,notes)
	if canyon:
		notes.append("Canyon Mail    •    "+mailbag.stamp(self))
		mailbag.post.deliver(self,notes)
	players.travel(self,west,east,notes)
	exchange.travel(self,notes)
	if west and east:
		var part: String = little.ticket(self)
		notes.append("Valley Limited    •    "+(part if part!="" else "Red Bluff and Cottonwood"))
	if east and not west: little.requests.deliver(self,notes)
	if water and east and not west: packing.deliver(self,notes)
	if east: orchard.deliver(self,notes)
	if not west and parcels.handcar>=0:
		parcels.direct(self,parcels.handcar,manifest[1],notes)
	elif west and juniper.booking(self)>=0: juniper.dispatch(self,notes)
	elif bluff_street.count()==5: parcels.dispatch(self,west,notes)
	elif west: bluff_street.deliver(self,notes)
	parcels.handcar = -1
	if west: bluff_street.pipes.deliver(self,notes)
	if west: mailbag.orders.deliver(self,notes)
	if picnic.matches(self,town,manifest[1]):
		notes.append(picnic.deliver(self,town))
	elif introductions.aboard>=0:
		notes.append("Shared carriage    •    "+introductions.names(self,introductions.aboard))
	elif seats.aboard>=0 and seats.reunited[seats.aboard]:
		notes.append("Reunion with "+letters.WRITERS[seats.aboard]+"    •    "+seats.REUNIONS[seats.aboard][0])
	if keepsakes.rides(self,town,manifest[1]): notes.append(keepsakes.deliver(self))
	if spares.carries_paper(self,town,manifest[1]): notes.append(spares.send_paper(self))
	if spares.rides(self,town,manifest[1]): notes.append(spares.deliver(self))
	if sketchbook.rides(self,town,manifest[1]): notes.append(sketchbook.arrive(self))
	if supper.matches(self,town,manifest[1]): notes.append(supper.deliver(town))
	var slide: int = yard.pending(self,town,manifest[1])
	if slide>=0:
		yard.encores[slide] = day
		notes.append("Lantern show    •    "+yard.TITLES_ON_GLASS[slide]+"    /    "+yard.INSTRUMENTS[slide])
	if yard.lending.rides(self,town,manifest[1]): notes.append(yard.lending.deliver(self))
	if yard.openings.rides(self,town,manifest[1]): notes.append(yard.openings.deliver(self))
	if yard.openings.atlas.rides(self,town,manifest[1]): notes.append(yard.openings.atlas.deliver(day))
	var job := yard.repairs.pending(self,town,manifest[1])
	if job>=0: notes.append(yard.repairs.deliver(self,job))
	# District delivery clears the pledge before the register is finished.
	var carries_reply := letters.rides(self,town,manifest[1])
	garden.changed = false
	assert(register.total(0)==revenue)
	if district.pledge>=0:
		last_report = district.deliver(manifest[1],TOWNS)
	elif celebrated:
		fair.flags.deliver(self,town,manifest[1],notes)
		last_report = fair.deliver(town,manifest[1])
		if last_report!="":
			notes.append(last_report)
		if mail_open and (mail_town<0 or carries_mail(town)):
			if mail_town>=0:
				if not (replies & (1<<town)):
					last_report = "New reply from "+TOWNS[town]+". Read it in Town."
				else:
					last_report += ("    " if last_report else "")+"Mail delivered to "+TOWNS[town]+"."
				var receipt: String = "Mail delivered to "+TOWNS[town]+(" with a new reply." if not (replies & (1<<town)) else ".")
				postmarks.rounds.deliver(self,notes)
				if postmarks.fresh(self,town,manifest[1]):
					var key: int = 3*town+manifest[1]
					postmarks.mask |= 1<<key
					receipt += "    •    Postmark    /    "+postmarks.CARDS[key][0]
				notes.append(receipt)
				replies |= 1<<town
			mail_town = manifest[1]
			notes.append("Next mail bag    •    "+TOWNS[mail_town])
		var stay := hotel.settle(town,manifest[1])
		if stay!="":
			last_report = stay
			notes.append(stay)
		if show_bonus(town,manifest[1])>0:
			show.advance(town,manifest[1])
			last_report = "Exhibition in "+TOWNS[town]+"."
			if show.leg==0:
				last_report = "Tour complete! Visit the gallery beside the Copper Hotel."
			notes.append(last_report)
		if wire.built():
			var report: String = wire.deliver(town,manifest[1],TOWNS)
			if report!="":
				last_report = report
				notes.append(report)
		if library.funded:
			var reading: String = library.deliver(town,manifest[1],TOWNS)
			if reading!="":
				last_report = reading
				notes.append(reading)
		if almanac.funded:
			var printed := almanac.deliver(town,manifest[1],day)
			if printed!="":
				last_report = printed
				notes.append(printed)
		if garden.funded:
			var bloom := garden.deliver(town,manifest[1])
			if bloom!="":
				last_report = bloom
				notes.append(bloom)
		var star := observation(town,manifest[1])
		if star>=0:
			last_report = stars.observe(star)
			notes.append(last_report)
		if charges.has("Signal line"):
			var inspecting := line.count()==3
			last_report = line.deliver(town)
			notes.append(last_report)
			if inspecting:
				var found := lost.find_item(town)
				if found:
					last_report = found
					notes.append(found)
		var panes := glassworks.deliver(town,manifest[1])
		if panes!="":
			notes.append(panes)
			last_report = panes
		var stitching := quilt.deliver(town,manifest[1])
		if stitching!="":
			last_report = stitching
			notes.append(stitching)
		if charges.has("Lost and found"):
			notes.append(lost.deliver())
			last_report = "Back home! Read the note in Lost and found."
		var stall := makers.deliver(self,town,manifest[1])
		if stall!="":
			notes.append(stall)
			last_report = stall
		if last_report=="":
			last_report = "Regular valley service."
	else:
		last_report = charter.deliver(self,town,manifest[1],notes)
	if carries_reply:
		var writer: String = letters.WRITERS[letters.draft/2]
		notes.append(letters.deliver(day))
		last_report = "A note from "+writer+"    •    Read it in the Log."
	if notes.is_empty():
		notes.append(last_report)
	siding.depart(charges.has("Ready track"))
	if charges.has("Ready track"):
		if siding.left():
			notes.append("Ready track    •    %d cars left at the freight office"%siding.left())
		else:
			last_report = "Six cars away! See the brass engine above the freight office with T."
			notes.append(last_report)
	if gifts: notes.append("Main Street    •    "+" and ".join(gifts)+(" lamps" if gifts.size()>1 else " lamp"))
	if not knew_birds and birds.unlocked(self):
		notes.append("Dr. Chen has a request    •    Shift B    /    Four Little Birds")
	if charges.has("Cider order"):
		notes.append(cider.deliver(town,manifest[1]))
	if leaf>=0:
		register.leaves[leaf] = day
		notes.append("Cab notebook    •    "+register.LEAVES[leaf][0])
	if pip>=0:
		register.pips[pip] = day
		notes.append("Windfall    •    "+register.PIP_NAMES[pip]+" sprouted by the crane.")
	relay.deliver(self,notes)
	var reunion: bool = charges.has("First workshop") and train==council.LINES[town] and council.coach.reunion_ready(council)
	council.arrive(self,train,notes,level<4 and not celebrated)
	if reunion:
		var guests := []
		for person in 3:
			if person==town or charges["First workshop"]==6:
				council.coach.aboard.append([person,council.coach.works.FOUNDERS+town,town,preload("res://garden_tickets.gd").REUNION])
				guests.append(council.coach.GUESTS[person])
		notes.append("Garden reunion    •    "+", ".join(guests)+"    /    P aboard")
	var connections := council.connections.settle(self,train,notes)
	if connections:
		revenue += connections
		charges["Mesa connections"] = connections
	var shift_bonus := council.markets.mixed.settle(self,train,notes)
	if shift_bonus:
		revenue += shift_bonus
		charges["Mixed shift"] = shift_bonus
	if council.home==1:
		var sale := council.market.arrive(council,council.LINES.find(train),notes)
		if sale:
			revenue += sale
			charges["Apple market"] = sale
	if council.home==2: council.troupe.road.arrive(council,council.LINES.find(train),notes)
	if east: basket.deliver(self,notes)
	last_report += "    +$%d"%revenue
	funds += revenue
	if reminder()>=0: penciled.clear()
	relief = 0
	switches = 0
	day += 1
	done = 4 if fair.built[2] else 0
	manifest = [-1,-1]
	return revenue

# Find a train for the next Main Street project. Prioritize missing stamps,
# then fares, keeping reserved seats, loads and today’s reminder.
func project_train() -> int:
	if level>=4 or ready_to_build(): return -1
	if reminder()>=0 and not (done&3): return reminder()
	var best := -1
	var best_progress := -1
	var unlit := lamps_left() if level>=2 else []
	var needed := remaining(level,stamps)
	var orders := Orders.active(self)
	var best_fare := -1
	for key in 9:
		var p := key/3
		var f := key%3
		if manifest[0]>=0 and manifest[0]!=p: continue
		if manifest[1]>=0 and manifest[1]!=f: continue
		var progress := 0
		var revenue := pair_quote(p,f)
		if level:
			var projected := stamps.duplicate()
			for town in 3:
				if stamps[town]>=3: continue
				var held: int = charter.held[town]
				var halves := int(p==town and not (held&1))+int(f==town and not (held&2))
				if charter.after(self,town,p,f)==charter.COMPLETE: projected[town] += 1
				if needed>0: progress += halves
				if level==2 and not stamps[town]: progress += 3*halves
			var left := remaining(level,projected)
			# While several projects remain, the store values two first
			# deliveries as much as a pair. Prefer finishing the last one.
			if not orders or left==0: progress += 10*(needed-left)
			if orders: progress = progress*100+revenue
		# Break equal stamp scores in favor of trains that could
		# collect one or two lamps. Only the chosen route earns them.
		progress *= 3
		for town in 3:
			if town!=p and town!=f: continue
			if TOWNS[town] not in unlit: continue
			if town==0 and f!=0 and level<3: continue
			if town==1 and stamps[1]<2: continue
			if town==2 and stamps[2]<1: continue
			progress += 1
		if progress>best_progress or (progress==best_progress and revenue>best_fare):
			best = key
			best_progress = progress
			best_fare = revenue
	return best

const BUILD_RULES := ["","3 projects including Marta’s road","6 projects across all three towns","All 9 projects"]

static func remaining(stage: int, counts: Array) -> int:
	var total: int = counts[0]+counts[1]+counts[2]
	match stage:
		1: return maxi(3-total,int(counts[0]==0))
		2: return maxi(6-total,counts.count(0))
		3: return maxi(9-total,0)
	return 0

func project_need() -> String:
	var n := remaining(level,stamps)
	if not n: return ""
	var result := "%d more project%s"%[n,"" if n==1 else "s"]
	if level==1 and not stamps[0]: return result+" incl. Marta’s road"
	if level==2 and stamps.has(0):
		var towns := []
		for i in 3:
			if not stamps[i]: towns.append(TOWNS[i])
		return result+" incl. "+" & ".join(towns)
	return result

func ready_to_build() -> bool:
	return level<PROJECTS.size() and funds>=COSTS[level] and remaining(level,stamps)==0 and not needs_stops()

func improve() -> bool:
	if not ready_to_build():
		return false
	funds -= COSTS[level]
	last_report = "%s opened. Fares increased by $4 per trip."%PROJECTS[level]
	if level==0: last_report = "Freight office opened. Shift 2 to pull your first car.    +$4 per trip"
	if town_lamps and level==1: last_report = "General store opened. Drive Red Bluff freight to bring home a lamp.    +$4 per trip"
	if store_orders and level==1: last_report = "General store opened. Press R for town orders. Take Red Bluff freight over the trestles."
	if town_lamps and level==2: last_report = "Copper Hotel opened. Red Bluff now takes passengers too.    +$4 per trip"
	if planned_build(): penciled.resize(2)
	level += 1
	if level==4:
		penciled.clear()
		council.morning.clear()
		council.morning_orders.clear()
		council.held_supply = -1
		charter.dedication = day
		council.plans.sisters.pinned = -1
	return true

func save_game(path: String, quality: int, backup := "") -> Error:
	var data := ConfigFile.new()
	data.set_value("station","format",1)
	if cab_grades: data.set_value("station","cab_grades",cab_grades)
	if first_load>=0: data.set_value("station","first_load",first_load)
	if cab_ticket>=0: data.set_value("station","cab_ticket",cab_ticket)
	if relief: data.set_value("station","relief",[relief,switches])
	if council.plans.sisters.pinned>=3:
		data.set_value("station","sister_plan",council.plans.sisters.pinned)
		if council.plans.sisters.flags: data.set_value("station","sister_flags",true)
	data.set_value("station","town_plans",[council.plans.focus,council.plans.partner,council.plans.loaded,council.plans.visits,council.plans.target])
	if council.plans.driver_badges: data.set_value("station","driver_badges",council.plans.driver_badges)
	if council.plans.trained_road>=0: data.set_value("station","trained_road",council.plans.trained_road)
	if council.plans.bay_draft and (council.home<0 or council.plans.loan_from<0): data.set_value("station","bay_draft",council.plans.bay_draft)
	if council.plans.road_pin>=0: data.set_value("station","road_pin",council.plans.road_pin)
	if council.home>=0:
		data.set_value("station","council",council.pack())
		if council.bid_pin: data.set_value("station","bid_pin",council.bid_pin)
		if not council.built and council.first.apprentices:
			data.set_value("station","apprentices",council.first.apprentices)
			if council.first.both_crews: data.set_value("station","paired_apprentices",council.first.both_crews)
		if council.built.size()==9 and council.first.seals:
			data.set_value("station","tour_pilots",council.first.seals)
		if council.first.active(council):
			data.set_value("station","first_work",[council.first.target,council.first.reserve,council.first.last,council.first.seals])
		if council.yard.host>=0: data.set_value("station","transfer_yard",[council.yard.host,council.yard.origin])
		var links = council.connections
		if links.number>1 or links.history or links.plan: data.set_value("station","mesa_connections",links.pack())
		if council.cable.job>=0 or council.cable.best.max(): data.set_value("station","mesa_freight",council.cable.pack())
		if council.peddler.partners.max()>=0: data.set_value("station","circuit_partners",council.peddler.partners)
		if council.peddler.used or council.peddler.collected: data.set_value("station","peddler",council.peddler.pack(council))
		if council.shift.school.crews: data.set_value("station","wagon_crews",council.shift.school.crews)
		if council.shift.passes.max()>=0: data.set_value("station","founders_passes",council.shift.passes)
		if council.shift.step==1 and council.shift.deck.moves: data.set_value("station","wagon_deck",council.shift.deck.moves)
		var shop = council.shift.shop
		if shop.owner>=0 or shop.diverted: data.set_value("station","company_store",[shop.owner,shop.opened,shop.diverted])
		if council.shift.ticket>=0: data.set_value("station","founders_shift",[council.built.size(),council.shift.ticket,council.shift.step])
		if council.orders.guests: data.set_value("station","guest_list",council.orders.guests)
		if council.sites: data.set_value("station","works_plan",council.sites)
		if council.winter.volunteer>=0: data.set_value("station","volunteer_town",council.winter.volunteer)
		if council.winter.preferred: data.set_value("station","winter_order",council.winter.preferred)
		if council.contract: data.set_value("station","home_contract",[council.home,council.Contract.supplier(council),council.contract_round])
		if council.held_supply>=0: data.set_value("station","held_supply",council.held_supply)
		if council.morning:
			data.set_value("station","morning_trains",council.morning)
			if council.morning_orders: data.set_value("station","morning_orders",council.morning_orders)
		if council.shift.future>=0: data.set_value("station","first_wagon",[council.goal(),council.first.target,council.shift.future])
		if council.partnership: data.set_value("station","opening_pair",council.partnership)
		if council.opening: data.set_value("station","first_services",council.opening)
		if council.home==1: data.set_value("station","market_rows",council.market.pack())
		if council.home==0: data.set_value("station","iron_works",[council.iron.proven,council.iron.fitted])
		if council.builders.max()>=0: data.set_value("station","builders",council.builders)
		if council.feeders.max()>=0: data.set_value("station","feeders",council.feeders)
		data.set_value("station","work_orders",council.orders.sent)
		if council.orders.returns.max(): data.set_value("station","return_wagons",council.orders.returns)
		if council.outings.host>=0 or council.outings.sponsor>=0:
			data.set_value("station","excursions",council.outings.pack())
			if council.outings.panels: data.set_value("station","depot_enamel",council.outings.panels)
			if council.mail.seals.max(): data.set_value("station","spring_seals",council.mail.seals)
			if council.outings.signers.max(): data.set_value("station","spring_signers",council.outings.signers)
			if council.markets.school_routes: data.set_value("station","school_routes",council.markets.school_routes)
			var cards = council.outings.cards
			if cards.wanted or cards.mailed.max(): data.set_value("station","spring_cards",cards.mailed+[cards.wanted])
			if council.outings.plan.steps: data.set_value("station","spring_plan",council.outings.plan.steps)
		if council.markets.supplier>=0:
			data.set_value("station","market_days",council.markets.pack())
			if council.markets.pals.replies: data.set_value("station","school_replies",council.markets.pals.replies)
			if council.markets.pals.earned: data.set_value("station","pen_pals",council.markets.pals.earned)
			var mixed = council.markets.mixed
			if mixed.lanterns: data.set_value("station","hospital_lanterns",mixed.lanterns)
			if mixed.number>1 or mixed.history or mixed.plan or mixed.pupils or mixed.sidings or mixed.night_stage or mixed.visiting: data.set_value("station","mixed_shift",mixed.pack())
		if council.coach.job>=0 or council.coach.best.count(0)<6 or council.coach.fleet>=3 or council.coach.works.best.max():
			data.set_value("station","last_coach",council.coach.pack())
			if council.coach.plan.steps: data.set_value("station","coach_plan",council.coach.plan.steps)
		if council.ditch.hub>=0:
			data.set_value("station","acequia",council.ditch.pack())
		if council.midnight.visits:
			data.set_value("station","midnight_wire",council.midnight.pack())
		if council.mail.job>=0 or council.mail.delivered:
			data.set_value("station","autumn_mail",council.mail.pack())
			if council.mail.receipts.signed.max(): data.set_value("station","freight_receipts",council.mail.receipts.signed)
			if council.mail.parcels.handoff: data.set_value("station","parcel_handoff",council.mail.parcels.handoff)
			if council.mail.contracts.max()>=0: data.set_value("station","parcel_contracts",council.mail.contracts)
			var riders = council.mail.riders
			if riders.first>=0 or riders.earned or riders.requests: data.set_value("station","post_riders",[riders.earned,riders.first,riders.phase,riders.requests])
		if council.water.job>=0 or council.water.served:
			data.set_value("station","summer_water",council.water.pack())
		if council.winter.sister_line>=3: data.set_value("station","sister_crew",council.winter.sister_line)
		if council.winter.job>=0 or council.winter.supplied or council.winter.credit:
			data.set_value("station","winter_freight",council.winter.pack())
			if council.winter.snow>=0: data.set_value("station","snow_train",council.winter.snow)
			var meal = council.winter.breakfast
			if council.winter.swing_line>=0: data.set_value("station","porch_swing",[council.winter.swing_line,council.winter.swing_ready])
			if council.winter.fiddle_line>=0: data.set_value("station","spring_fiddle",[council.winter.fiddle_line,council.winter.verse])
			if council.winter.arrival_call: data.set_value("station","arrival_call",council.winter.arrival_call)
			if meal.seed_train>=0: data.set_value("station","apple_fence",[meal.seed_train,meal.plot,meal.watered])
			if meal.packed>=0 or meal.gifts: data.set_value("station","school_breakfast",[meal.gifts,meal.packed])
			var tin: Array = council.winter.tin.pack()
			if tin: data.set_value("station","tin_railway",tin)
			if council.winter.roster!=[0,1,2]: data.set_value("station","builder_roster",council.winter.roster)
			if council.winter.job>=0:
				data.set_value("station","winter_tags",council.winter.ids)
				if council.winter.star_used: data.set_value("station","winter_star_used",true)
			data.set_value("station","express_seals",council.winter.trials.medals)
		var bells = council.clocks
		if bells.awards or bells.active>=0:
			data.set_value("station","town_clocks",[bells.awards,bells.repeat,bells.active,bells.routes,bells.jewels])
		if council.built.size()==9 and not council.tour.legacy:
			data.set_value("station","closing_tour",council.tour.pack())
			if council.tour.meetings_enabled: data.set_value("station","crew_meetings",true)
			if council.tour.feeders and council.tour.feeders.max()>=0:
				data.set_value("station","tour_feeders",council.tour.feeders)
			if council.tour.reunions.earned: data.set_value("station","reunion_seats",council.tour.reunions.earned)
			if council.tour.freight_stars: data.set_value("station","freight_stars",council.tour.freight_stars)
			if council.tour.relay_stops: data.set_value("station","relay_stops",council.tour.relay_stops)
			if council.tour.post: data.set_value("station","tour_post",council.tour.post)
		if council.home==2:
			data.set_value("station","road_show",council.troupe.road.pack())
			data.set_value("station","troupe",[council.troupe.cast,council.troupe.shows])
		data.set_value("station","platform_letters",council.letters.choices)
	data.set_value("station","store_orders",store_orders)
	if churn[0] or churn[1]: data.set_value("station","churn",churn)
	if meadow.max()>=0: data.set_value("station","meadow",meadow)
	data.set_value("station","siding",siding.pack())
	if shades.hung or shades.draft: data.set_value("station","class_quilt",[shades.hung,shades.draft])
	if rain.harvest: data.set_value("station","peach_day",rain.harvest)
	elif rain.packing: data.set_value("station","peach_tray",rain.packing)
	if rain.trail: data.set_value("station","rain",rain.record())
	if trestle_paint: data.set_value("station","trestle_paint",trestle_paint)
	data.set_value("station","town_lamps",town_lamps)
	data.set_value("station","service",[day,funds,level,done,quality])
	data.set_value("station","manifest",manifest)
	if story_pin!="": data.set_value("station","story_pin",story_pin)
	if little.dates.size():
		data.set_value("station","clockwork",little.dates)
		data.set_value("station","cylinders",little.flips)
	if little.requests.count():
		data.set_value("station","school_visits",little.requests.days)
		data.set_value("station","school_parts",little.requests.voices)
	if concert.size()==8:
		data.set_value("station","concert",concert)
		data.set_value("station","musicians",exchange.dates)
	if seeds.dates.size(): data.set_value("station","seed_exchange",seeds.dates)
	if seeds.reel.dates.count(0)<3: data.set_value("station","seed_reel",seeds.reel.dates)
	if seeds.lamps.size(): data.set_value("station","street_flowers",seeds.lamps)
	if seeds.dates.size()==4: data.set_value("station","harvest_parts",seeds.parts)
	if packing.casks.mask or packing.casks.dates: data.set_value("station","casks",[packing.casks.dates,packing.casks.mask])
	if packing.chair.keys or packing.chair.choice>=0:
		data.set_value("station","joinery",[packing.chair.keys,packing.chair.dates,packing.chair.choice])
	if sundays.guests or sundays.invited>=0: data.set_value("station","sundays",[sundays.guests,sundays.days,sundays.invited])
	if packing.book_open(): data.set_value("station","sandwich",[packing.book.dates,packing.book.picks])
	if packing.verses: data.set_value("station","cup_verses",packing.verses)
	if packing.dates.size(): data.set_value("station","packing",packing.dates)
	if orchard.count():
		data.set_value("station","orchard",orchard.dates)
		if orchard.count()==6: data.set_value("station","apple_tune",orchard.order)
	if juniper.badge: data.set_value("station","juniper_badge",juniper.badge)
	if juniper.calls.order:
		data.set_value("station","juniper_calls",[juniper.calls.order,juniper.calls.days])
	if juniper.torn.total() or juniper.torn.checked>=0:
		data.set_value("station","juniper_tags",juniper.torn.dates+[juniper.torn.checked+1])
	if juniper.plate: data.set_value("station","juniper_photo",[juniper.plate,juniper.gilt])
	if juniper.signatures(): data.set_value("station","juniper_print",juniper.signed_on)
	if juniper.party(): data.set_value("station","picnic_guests",juniper.guests)
	if juniper.count(): data.set_value("station","juniper",juniper.dates)
	if ferry.foundry: data.set_value("station","ferry_bell",[ferry.foundry]+ferry.dates)
	if ferry.dates.size()==4:
		var trips := ferry.crossing.pack()
		if trips: data.set_value("station","last_ferry",trips)
		if ferry.market.slips: data.set_value("station","market_day",ferry.market.slips)
	if not parcels.ledger.is_empty(): data.set_value("station","bluff_parcels",parcels.ledger)
	if bluff_street.pipes.count(): data.set_value("station","dock_chimes",bluff_street.pipes.dates)
	if bluff_street.papers: data.set_value("station","paper_round",bluff_street.papers+(32 if bluff_street.gold else 0))
	if bluff_street.count(): data.set_value("station","bluff_street",bluff_street.dates)
	if not penciled.is_empty(): data.set_value("station","penciled",penciled)
	data.set_value("station","stamps",stamps)
	if charter.waiting():
		data.set_value("station","connections",charter.held)
	data.set_value("station","letter",last_report)
	if letters.count() or letters.draft>=0:
		data.set_value("station","answers",letters.dates+[letters.draft])
	data.set_value("station","charter_dates",charter.dates+[charter.dedication])
	if charter.stage_guests: data.set_value("station","stage_guests",charter.stage_guests)
	if charter.early_freight.count(0)<9:
		data.set_value("station","early_freight",charter.early_freight)
	if charter.tales.printed:
		data.set_value("station","lantern_tales",charter.tales.printed)
	if charter.shards.count(0)<9: data.set_value("station","tile_shards",charter.shards)
	if charter.town_views: data.set_value("station","town_views",charter.town_views)
	if charter.tiles:
		data.set_value("station","lamp_tiles",charter.tiles)
	if charter.lamp_guest>=0:
		data.set_value("station","first_lamp",charter.lamp_guest)
	if scales.count()==9 and (yard.in_progress() or yard.best[0]):
		data.set_value("station","yard",yard.pack())
		if not yard.parked.is_empty(): data.set_value("station","parked",yard.parked)
		if yard.loads: data.set_value("station","opening_days",yard.openings.pack())
		if not yard.openings.dates.has(0): data.set_value("station","sunday_atlas",yard.openings.atlas.pack())
		if yard.short_runs: data.set_value("station","lending",yard.lending.pack())
		if yard.repairs.dates.count(0)<6:
			data.set_value("station","switch_crew",yard.repairs.dates)
		if yard.encores.count(0)<6:
			data.set_value("station","encores",yard.encores)
	if spares.edition>=0 or not spares.replies.is_empty():
		data.set_value("station","papers",{"edition":spares.edition,"replies":spares.replies,"lead":spares.lead})
	if spares.choices.count(-1)<9:
		data.set_value("station","spares",spares.choices+spares.dates+[spares.parcel])
	if scales.rear.count(3)<9:
		data.set_value("station","scales",scales.rear)
	if sketchbook.packed>=0 or not sketchbook.pages.is_empty():
		data.set_value("station","sketchbook",[sketchbook.packed]+sketchbook.pages)
	if tags.choices.count(-1)<9:
		data.set_value("station","freight_tags",tags.choices)
	if seats.days.count(0)<9 or seats.choices.count(-1)<9:
		data.set_value("station","seats",seats.days+seats.choices)
	if introductions.invited>=0 or introductions.dates.count(0)<9:
		data.set_value("station","introductions",introductions.dates+[introductions.invited])
	if seats.reunited.count(0)<9:
		data.set_value("station","reunions",seats.reunited)
	if keepsakes.ticket>=0 or keepsakes.visits.count(0)<9:
		data.set_value("station","porter_visits",keepsakes.visits+[keepsakes.ticket])
	if keepsakes.waiting>=0 or keepsakes.dates.count(0)<9:
		data.set_value("station","keepsakes",keepsakes.dates+[keepsakes.waiting])
	if mailbag.post.dates.size(): data.set_value("station","hill_post",mailbag.post.dates)
	if mailbag.post.letters.choices.count(-1)<3:
		data.set_value("station","arroyo_letters",mailbag.post.letters.choices)
	if mailbag.total() or mailbag.selected>=0:
		data.set_value("station","canyon_letters",mailbag.dates)
		if mailbag.orders.mask(): data.set_value("station","trade_orders",mailbag.orders.dates)
		data.set_value("station","canyon_seal",mailbag.selected)
		if mailbag.motif: data.set_value("station","return_call",mailbag.motif)
	if players.dates.max() or players.prep.max():
		data.set_value("station","players",players.dates+players.prep)
	data.set_value("station","register",register.entries)
	if register.theatre.invitation: data.set_value("station","shadow_play",register.theatre.pack())
	data.set_value("station","route_pass",register.punches)
	if boat_ports: data.set_value("station","boat_ports",boat_ports)
	if birds.pia.solved or birds.pia.days: data.set_value("station","pia",[birds.pia.days,birds.pia.solved,birds.pia.tables])
	if birds.count() or birds.turns!=birds.START: data.set_value("station","birds",[birds.dates,birds.order,birds.turns])
	if register.crossings.size()==9:
		var proof = register.proof
		data.set_value("station","printers_nine",[proof.lines,proof.printed,proof.days])
		if proof.press.dates or proof.press.solved:
			data.set_value("station","traveling_press",[proof.press.dates,proof.press.solved])
			var copy_61 = proof.press.copy_61
			if copy_61.room.host>=0: data.set_value("station","reading_room",[copy_61.room.host,copy_61.room.days])
			if copy_61.room.post.days: data.set_value("station","picture_post",copy_61.room.post.days)
			if copy_61.room.post.prints: data.set_value("station","class_prints",copy_61.room.post.prints)
			if copy_61.room.lessons: data.set_value("station","rail_school",copy_61.room.lessons)
			if copy_61.room.keeps: data.set_value("station","keeps",copy_61.room.keeps)
			if copy_61.room.shelf: data.set_value("station","traveling_shelf",copy_61.room.shelf)
			if copy_61.room.bylines: data.set_value("station","pepper",copy_61.room.bylines)
			if copy_61.route>=0: data.set_value("station","copy_61",[copy_61.route,copy_61.days])
	if register.crossings: data.set_value("station","crossings",register.crossings)
	if register.leaves.count(0)<9:
		data.set_value("station","cab_notes",register.leaves)
		if register.pips.max(): data.set_value("station","apple_pips",register.pips)
	if relay.first>=0: data.set_value("station","star_relay",relay.pack())
	if basket.request>=0 or basket.fruit.size(): data.set_value("station","basket",[basket.fruit,basket.days,basket.request])
	data.set_value("station","celebrated",celebrated)
	data.set_value("station","fair",fair.pack())
	data.set_value("station","fair_flags",[fair.flags.dates,fair.flags.commission])
	data.set_value("station","recipes",fair.recipes)
	if cider.filled()==6: data.set_value("station","tastings",[cider.tasted]+cider.first)
	if supper.menu>=0: data.set_value("station","supper",[supper.menu,supper.served]+supper.guests+[supper.gifts])
	if cider.omit.max()>=0: data.set_value("station","cider_plans",cider.omit)
	if cider.index>=0: data.set_value("station","cider_orders",[cider.index,cider.sent]+cider.labels)
	data.set_value("station","district",[district.stage,district.rides,district.pledge])
	if not picnic.dates.is_empty():
		data.set_value("station","picnic",picnic.dates+picnic.visits)
		data.set_value("station","picnic_votes",picnic.votes)
		if picnic.songs: data.set_value("station","picnic_songs",picnic.songs)
		if picnic.duets: data.set_value("station","picnic_duets",picnic.duets)
		if picnic.target>=0: data.set_value("station","ticket_target",picnic.target)
		if picnic.collected():
			data.set_value("station","homeward",picnic.tickets)
	if introductions.punched:
		data.set_value("station","specials",introductions.punched)
	data.set_value("station","editions",district.printed)
	data.set_value("station","clippings",district.clippings.sent)
	if postmarks.mask==511:
		data.set_value("station","rounds",[postmarks.rounds.active]+postmarks.rounds.dates)
	if postmarks.mask: data.set_value("station","postmarks",postmarks.mask)
	if mail_open:
		data.set_value("station","mail",[mail_town,replies])
	if replies==7:
		data.set_value("station","hotel",[hotel.rooms,hotel.stays])
		if hotel.making.count(-1)<3 or hotel.homes.count(-1)<9:
			data.set_value("station","workroom",[hotel.making,hotel.homes])
	if hotel.signatures()==3:
		data.set_value("station","album",[album.selected,album.plates])
	if show.funded:
		data.set_value("station","exhibition",[show.route,show.leg,show.finished,show.circuits])
	if wire.built():
		data.set_value("station","telegraph",[wire.stage,wire.typed])
	if library.funded:
		data.set_value("station","library",[library.held,library.packed,library.seen])
	if not glassworks.windows.is_empty() or not glassworks.draft.is_empty():
		data.set_value("station","glassworks",[glassworks.windows,glassworks.draft,glassworks.delivered,glassworks.replacement])
		if glassworks.windows.size()==3:
			data.set_value("station","latest_door",glassworks.latest)
	if makers.number:
		data.set_value("station","makers",[makers.number,makers.orders,makers.catalog])
	if quilt.given or not quilt.turns.is_empty():
		data.set_value("station","quilt",[quilt.given,quilt.turns])
	if lost.witness>=0 or lost.returned:
		data.set_value("station","lost",[lost.returned,lost.witness,lost.matched])
	if line.site>=0 or line.count():
		data.set_value("station","line",[line.built,line.site,line.first,line.leg])
	if stars.chart>=0:
		data.set_value("station","stars",[stars.chart,stars.marks])
	if garden.funded:
		data.set_value("station","garden",garden.pack())
	if almanac.funded:
		data.set_value("station","almanac",almanac.pages)
	# A truncated config can still parse cleanly after a full line.
	# Keep this section last so we can distinguish it from a legacy save.
	data.set_value("checkpoint","complete",true)
	var bytes := data.encode_to_text().to_utf8_buffer()
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return FileAccess.get_open_error()
	var written := file.store_buffer(bytes)
	file.close()
	if not written: return ERR_FILE_CANT_WRITE
	file = FileAccess.open(path+".tmp",FileAccess.READ)
	if not file: return FileAccess.get_open_error()
	var size := file.get_length()
	file.close()
	if size!=bytes.size(): return ERR_FILE_CANT_WRITE
	var target := ProjectSettings.globalize_path(path)
	# Rotate only a known good primary. If the second rename is interrupted
	# the previous railway is still loadable from the recovery path.
	if backup!="" and FileAccess.file_exists(path):
		var result := DirAccess.rename_absolute(target,ProjectSettings.globalize_path(backup))
		if result!=OK: return result
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),target)

func integers(values: Variant, length: int, minimum: int) -> bool:
	if not values is Array or values.size()!=length:
		return false
	for value in values:
		if not value is int or value<minimum:
			return false
	return true

func restore(path: String) -> int:
	var tier := try_restore(path)
	return 1 if tier<0 else tier

# A valid Balanced save and an unreadable file used to both return 1.
# Reject incomplete saves before changing any campaign state.
func try_restore(path: String) -> int:
	var data := ConfigFile.new()
	if data.load(path) != OK:
		return -1
	if data.has_section_key("station","format"):
		if not is_same(data.get_value("station","format"),1) or not is_same(data.get_value("checkpoint","complete",false),true):
			return -1
	var state = data.get_value("station","service",[])
	if not integers(state,5,0) or state[0]<1 or state[2]>4 or state[3]>7 or state[4]>2:
		return -1
	# Old saves only tracked the four building levels and the service bitmask.
	var credit: int = maxi(0,state[2]-1)
	var routes = data.get_value("station","stamps",[credit,credit,credit])
	var destination: int = (state[0]-1)%3
	var chosen = data.get_value("station","manifest",[destination if state[3]&1 else -1,destination if state[3]&2 else -1])
	if not integers(routes,3,0) or not integers(chosen,2,-1):
		return -1
	for i in 2:
		if chosen[i]>2 or (chosen[i]!=-1)!=bool(state[3]&(1<<i)):
			return -1
	day = state[0]
	var paint = data.get_value("station","trestle_paint",0)
	trestle_paint = paint if state[2]>=2 and paint is int and paint in [1,2] else 0
	store_orders = is_same(data.get_value("station","store_orders",false),true)
	town_lamps = is_same(data.get_value("station","town_lamps",false),true)
	var pin = data.get_value("station","story_pin","")
	story_pin = pin if pin is String and pin in ["west","east","creek","letters","bend","fair","pass"] else ""
	register.restore(data.get_value("station","register",[]),day,data.get_value("station","route_pass",{}))
	register.theatre.restore(data.get_value("station","shadow_play",[]),day,register.entries)
	register.restore_crossings(data.get_value("station","crossings",[]),day)
	register.proof = preload("res://printers_nine.gd").new()
	register.proof.restore(self,data.get_value("station","printers_nine",[]))
	register.proof.press.restore(self,data.get_value("station","traveling_press",[]))
	register.proof.press.copy_61.restore(self,data.get_value("station","copy_61",[]))
	register.proof.press.copy_61.room.restore(self,data.get_value("station","reading_room",[]))
	register.proof.press.copy_61.room.restore_serial(self,data.get_value("station","pepper",[]))
	register.proof.press.copy_61.room.restore_shelf(self,data.get_value("station","traveling_shelf",[]))
	register.proof.press.copy_61.room.restore_keeps(self,data.get_value("station","keeps",[]))
	register.proof.press.copy_61.room.restore_lessons(self,data.get_value("station","rail_school",[]))
	register.proof.press.copy_61.room.post.restore(register.proof.press.copy_61.room,self,data.get_value("station","picture_post",[]))
	register.proof.press.copy_61.room.post.restore_prints(self,data.get_value("station","class_prints",0))
	funds = state[1]
	level = state[2]
	bluff_street = preload("res://bluff_street.gd").new()
	bluff_street.restore(self,data.get_value("station","bluff_street",[]))
	bluff_street.restore_round(data.get_value("station","paper_round",0))
	bluff_street.pipes.restore(self,data.get_value("station","dock_chimes",[]))
	ferry = preload("res://ferry_bell.gd").new()
	ferry.restore(self,data.get_value("station","ferry_bell",[]))
	if ferry.dates.size()==4:
		ferry.crossing.restore(data.get_value("station","last_ferry",[]))
		ferry.market.restore(self,data.get_value("station","market_day",[]))
	parcels = preload("res://bluff_parcels.gd").new()
	parcels.restore(self,data.get_value("station","bluff_parcels",[]))
	juniper = preload("res://juniper.gd").new()
	juniper.restore(self,data.get_value("station","juniper",[]))
	juniper.restore_guests(self,data.get_value("station","picnic_guests",[]))
	juniper.restore_photo(data.get_value("station","juniper_photo",[]))
	juniper.restore_print(self,data.get_value("station","juniper_print",[]))
	juniper.restore_badge(self,data.get_value("station","juniper_badge",[]))
	juniper.torn.restore(self,data.get_value("station","juniper_tags",[]))
	juniper.calls.restore(self,data.get_value("station","juniper_calls",[]))
	done = state[3]
	stamps = routes
	var ports = data.get_value("station","boat_ports",0)
	boat_ports = ports if stamps[2]>=2 and ports is int and ports in range(4) else 0
	shades.restore(self,data.get_value("station","class_quilt",[]))
	rain = preload("res://porch_water.gd").new()
	if stamps[0]>=2: rain.restore(data.get_value("station","rain",[]))
	var harvest = data.get_value("station","peach_day",0)
	if rain.planted and stamps[2] and harvest is int and harvest>=3 and harvest<day:
		rain.harvest = harvest
	elif rain.planted and stamps[2] and data.has_section_key("station","peach_tray"):
		var tray := preload("res://peach_tray.gd").new(rain.planted)
		tray.resume(data.get_value("station","peach_tray"))
		if tray.fruit!=tray.START[tray.layout]: rain.packing = tray.fruit
	birds = preload("res://little_birds.gd").new()
	birds.restore(self,data.get_value("station","birds",[]))
	birds.pia.restore(self,data.get_value("station","pia",[]))
	var cornets = data.get_value("station","concert",[])
	concert = cornets if stamps[2] and integers(cornets,8,0) and cornets.max()<=2 else []
	manifest = chosen
	siding = preload("res://ready_track.gd").new()
	churn = [0,0,0]
	preload("res://cream_run.gd").restore(self,data.get_value("station","churn",[]))
	meadow.fill(-1)
	var plants = data.get_value("station","meadow",[])
	if integers(plants,6,-1) and plants.max()<3 and 6-plants.count(-1)<day:
		meadow = plants.duplicate()
	siding.restore(data.get_value("station","siding",[]),manifest[1],day)
	penciled = []
	var plan = data.get_value("station","penciled",[])
	if integers(plan,3,0) and (plan[2]!=level or level>=3):
		plan = plan.slice(0,2)
	if level<4 and (integers(plan,2,0) or integers(plan,3,0)) and plan[1]<9:
		if plan[0]==day or (plan[0]==day+1 and (done&3)==3): penciled = plan
	last_report = str(data.get_value("station","letter",""))
	charter = preload("res://charter.gd").new()
	charter.restore_dates(data.get_value("station","charter_dates",false),self)
	exchange = preload("res://music_exchange.gd").new()
	exchange.restore(self,data.get_value("station","musicians",[]))
	little = preload("res://little_limited.gd").new()
	little.restore(self,data.get_value("station","clockwork",[]),data.get_value("station","cylinders",0))
	little.requests.restore(self,data.get_value("station","school_visits",[]),data.get_value("station","school_parts",-1))
	orchard = preload("res://orchard.gd").new()
	orchard.restore(self,data.get_value("station","orchard",[]),data.get_value("station","apple_tune",[]))
	packing = preload("res://packing_house.gd").new()
	packing.restore(self,data.get_value("station","packing",[]))
	if packing.dates.size()==3: packing.casks.restore(self,packing.dates.back(),data.get_value("station","casks",[]))
	var verses = data.get_value("station","cup_verses",0)
	if packing.dates.size()==3 and verses is int and verses in range(4): packing.verses = verses
	if packing.book_open(): packing.book.restore(self,packing.casks.dates.back(),data.get_value("station","sandwich",[]))
	letters = preload("res://correspondence.gd").new()
	letters.restore(self,data.get_value("station","answers",false))
	if level<4 and day>1:
		charter.restore(data.get_value("station","connections",false),stamps)
	scales = preload("res://freight_scales.gd").new()
	scales.restore(self,data.get_value("station","scales",false))
	yard = preload("res://switching.gd").new()
	if scales.count()==9:
		yard.restore(data.get_value("station","yard",false))
		if yard.loads: yard.openings.restore(self,data.get_value("station","opening_days",[]))
		if not yard.openings.dates.has(0): yard.openings.atlas.restore(self,data.get_value("station","sunday_atlas",[]))
		yard.restore_parked(data.get_value("station","parked",false))
		yard.lending.restore(yard.short_runs,data.get_value("station","lending",[]))
		yard.repairs.restore(yard.relays,day,data.get_value("station","switch_crew",[]))
		yard.restore_encores(data.get_value("station","encores",false),day)
	tags = preload("res://freight_tags.gd").new()
	tags.restore(self,data.get_value("station","freight_tags",[]))
	sketchbook = preload("res://sketchbook.gd").new()
	sketchbook.restore(self,data.get_value("station","sketchbook",[]))
	seats = preload("res://window_seat.gd").new()
	var guests = data.get_value("station","stage_guests",0)
	if guests is int and guests in range(512): charter.stage_guests = guests
	seats.restore(self,data.get_value("station","seats",false))
	charter.restore_freight(self,data.get_value("station","early_freight",false))
	var guest = data.get_value("station","first_lamp",-1)
	if guest is int: charter.invite(self,guest)
	charter.tales.restore(self,data.get_value("station","lantern_tales",0))
	var views = data.get_value("station","town_views",0)
	charter.town_views = views if level==4 and views is int and views in range(512) else 0
	charter.restore_tiles(self,data.get_value("station","lamp_tiles",0))
	charter.restore_shards(self,data.get_value("station","tile_shards",[]))
	celebrated = level==4 and data.get_value("station","celebrated",false)==true
	council = preload("res://valley_council.gd").new()
	council.restore(self,data.get_value("station","council",[]))
	council.pin_bill(data.get_value("station","bid_pin",[]))
	var contract = data.get_value("station","home_contract",-1)
	council.Contract.restore(council,contract)
	council.peddler.restore_partners(council,data.get_value("station","circuit_partners",[]))
	council.peddler.restore(council,data.get_value("station","peddler",[]))
	council.cable.restore(council,data.get_value("station","mesa_freight",[]))
	council.shift.restore(council,data.get_value("station","founders_shift",[]))
	council.shift.shop.restore(council,data.get_value("station","company_store",[]))
	council.shift.school.restore(council,data.get_value("station","wagon_crews",0))
	council.shift.restore_passes(council,data.get_value("station","founders_passes",[]))
	council.shift.deck.restore(council,data.get_value("station","wagon_deck",[]))
	council.orders.Lists.restore(council,data.get_value("station","guest_list",[]))
	council.restore_sites(data.get_value("station","works_plan",[]))
	council.plans.sisters.restore(self,data.get_value("station","sister_plan",-1))
	if council.plans.sisters.pinned>=3 and is_same(data.get_value("station","sister_flags",false),true):
		council.plans.sisters.flags = true
	council.plans.restore(self,data.get_value("station","town_plans",[]))
	first_load = -1
	cab_ticket = -1
	cab_grades = 0
	CabSchool.restore(self,data.get_value("station","cab_grades",0))
	var lesson = data.get_value("station","cab_ticket",-1)
	if lesson is int and lesson in range(9) and charter.dates[lesson]>1 and preload("res://flag_stops.gd").founder(self)>=0:
		cab_ticket = lesson
		var gift = data.get_value("station","first_load",-1)
		if gift is int and gift in [cab_teacher(),3]: first_load = gift
	var badges = data.get_value("station","driver_badges",0)
	if badges is int and badges in range(64):
		for line in 6:
			if council.plans.stage_source(line)>=0: council.plans.driver_badges |= badges & (1<<line)
	var trained = data.get_value("station","trained_road",-1)
	if trained is int and trained in range(9) and day>=2: council.plans.trained_road = trained
	if council.home<0 or council.plans.loan_from<0: council.plans.restore_bay(data.get_value("station","bay_draft",[]))
	var road_pin = data.get_value("station","road_pin",-1)
	if road_pin is int and road_pin in range(9): council.plans.road_pin = road_pin
	var pair_draft = data.get_value("station","opening_pair",[])
	if council.Pair.valid(council,pair_draft): council.partnership = pair_draft.duplicate()
	var services = data.get_value("station","first_services",[])
	if council.home>=0 and council.built.size()<=1 and services is Array and services.size()<=6 and services.all(func(line): return line is int and line in range(6)):
		council.opening = services.duplicate()
	var held = data.get_value("station","held_supply",-1)
	if level<4 and council.home>=0 and charter.sister_line(council)>=3 and held is int and held in range(3):
		council.held_supply = held
	var morning = data.get_value("station","morning_trains",[])
	if level<4 and council.home>=0 and morning is Array and morning.size()<=6:
		if morning.all(func(line): return line is int and line in range(6) and not preload("res://early_services.gd").platform(self,line,council.home)):
			council.morning = morning.duplicate()
			preload("res://sister_schedule.gd").restore(self,data.get_value("station","morning_orders",[]))
	council.market.restore(council,data.get_value("station","market_rows",[]))
	council.iron.restore(council,data.get_value("station","iron_works",[]))
	council.Builders.restore(council,data.get_value("station","builders",[]))
	CabSchool.Feeder.restore(self,data.get_value("station","feeders",[]))
	council.orders.restore(council,data.get_value("station","work_orders",[]))
	if council.home>=0 and not council.built:
		var trained_sites = data.get_value("station","apprentices",0)
		if trained_sites is int and trained_sites in range(8):
			council.first.apprentices = trained_sites&~(1<<council.home)
			var paired_sites = data.get_value("station","paired_apprentices",0)
			if paired_sites is int and paired_sites in range(8):
				for site in 3:
					if council.first.double_trial(self,site):
						council.first.both_crews |= paired_sites&council.first.apprentices&(1<<site)
	council.first.restore(council,data.get_value("station","first_work",[]))
	var wagon = data.get_value("station","first_wagon",[])
	if council.built.size()==1 and council.first.active(council) and wagon is Array and wagon.size()==3 and wagon.all(func(n):return n is int):
		if wagon[0]==council.goal() and wagon[1]==council.first.target and wagon[2] in [0,1]: council.shift.future = wagon[2]
	if council.built.size()==9:
		var pilots = data.get_value("station","tour_pilots",0)
		if pilots is int and pilots in range(8): council.first.seals = pilots&~(1<<council.built[0])
	council.orders.restore_returns(council,data.get_value("station","return_wagons",[]))
	council.yard.restore(council,data.get_value("station","transfer_yard",[]))
	if council.built.size()==9:
		council.tour.feeders = CabSchool.Feeder.valid_links(self,data.get_value("station","tour_feeders",[]))
	if council.built.size()==9 and data.has_section_key("station","closing_tour"):
		council.tour.meetings_enabled = data.get_value("station","crew_meetings",false)==true
	council.tour.restore(council,data.get_value("station","closing_tour") if data.has_section_key("station","closing_tour") else null)
	if council.built.size()==9 and not council.tour.legacy:
		council.tour.recover_relays(data.get_value("station","relay_stops",0),data.get_value("station","freight_stars",0))
		council.tour.reunions.restore(council.tour,data.get_value("station","reunion_seats",0))
	var post = data.get_value("station","tour_post",0)
	if council.built.size()==9 and post is int and post in range(8): council.tour.post = post
	# Passenger replay needs the winter base. Freight holds in turn
	# depend on whether replay restored a live passenger booking.
	var crew = data.get_value("station","sister_crew",-1)
	if council.home>=0 and crew is int and crew==charter.sister_line(council): council.winter.sister_line = crew
	var winter_data = data.get_value("station","winter_freight",[])
	council.winter.restore_crews(council,winter_data)
	council.winter.breakfast.restore(council.winter,data.get_value("station","school_breakfast",[]))
	council.winter.restore_swing(council,data.get_value("station","porch_swing",[]))
	council.winter.restore_fiddle(council,data.get_value("station","spring_fiddle",[]),data.get_value("station","arrival_call",[]))
	council.winter.breakfast.restore_tree(council,data.get_value("station","apple_fence",[]))
	council.winter.restore_roster(data.get_value("station","builder_roster",[]))
	council.clocks.restore(council,data.get_value("station","town_clocks",[]))
	council.outings.restore(council,data.get_value("station","excursions",[]),self)
	council.outings.restore_panels(data.get_value("station","depot_enamel",0))
	council.outings.Returns.restore(self,data.get_value("station","spring_signers",[]))
	council.markets.restore_roads(council,data.get_value("station","school_routes",0))
	council.outings.cards.restore(council.outings,data.get_value("station","spring_cards",[]))
	council.outings.plan.restore(council,data.get_value("station","spring_plan",[]))
	council.winter.restore(council,winter_data,data.get_value("station","winter_tags",[]))
	var rescue = data.get_value("station","snow_train",-1)
	if rescue is int and rescue in range(3) and rescue==(council.winter.supplied.front() if council.winter.supplied else council.winter.job):
		council.winter.snow = rescue
	if council.winter.job>=0 and council.winter.loading_stops:
		council.winter.star_used = data.get_value("station","winter_star_used",false)==true
	if data.has_section_key("station","tin_railway"):
		var yard = council.winter
		yard.fit_reunion(council)
		if yard.reunion and yard.reunion[0] in yard.supplied:
			yard.tin.restore(yard.PAIRING[yard.reunion[0]],data.get_value("station","tin_railway"))
	var volunteer = data.get_value("station","volunteer_town",-1)
	if council.home>=0 and volunteer is int and volunteer in range(3): council.winter.volunteer = volunteer
	var order = data.get_value("station","winter_order",[])
	if council.home>=0 and order is Array and order.size()==3 and order.all(func(i): return i is int) and order in preload("res://clock_routes.gd").Orders:
		council.winter.preferred = order.duplicate()
	council.winter.trials.restore(council.winter,data.get_value("station","express_seals",0))
	council.water.restore(council,data.get_value("station","summer_water",[]))
	council.mail.restore_seals(council,data.get_value("station","spring_seals",[]))
	council.mail.restore(council,data.get_value("station","autumn_mail",[]))
	council.mail.receipts.restore(council,data.get_value("station","freight_receipts",[]))
	council.mail.restore_contracts(council,data.get_value("station","parcel_contracts",[]))
	council.mail.parcels.restore(council.mail,data.get_value("station","parcel_handoff",0))
	council.mail.riders.restore(council,data.get_value("station","post_riders",[]))
	council.midnight.restore(council,data.get_value("station","midnight_wire",[]))
	council.ditch.restore(council,data.get_value("station","acequia",[]))
	council.coach.restore(council,data.get_value("station","last_coach",[]))
	council.markets.restore(council,data.get_value("station","market_days",[]))
	council.markets.pals.restore(council.markets,data.get_value("station","pen_pals",0))
	council.markets.pals.restore_replies(data.get_value("station","school_replies",0))
	council.connections.restore(council,data.get_value("station","mesa_connections",[]),day)
	council.markets.mixed.restore(council,data.get_value("station","mixed_shift",[]),day)
	council.markets.mixed.restore_lanterns(council,data.get_value("station","hospital_lanterns",0))
	council.coach.plan.restore(council,data.get_value("station","coach_plan",[]))
	council.troupe.restore(self,data.get_value("station","troupe",[]))
	council.troupe.road.restore(council,data.get_value("station","road_show",[]))
	council.letters.restore(self,data.get_value("station","platform_letters",[]))
	sundays = preload("res://one_more_place.gd").new()
	sundays.restore(self,data.get_value("station","sundays",[]))
	if sundays.guests.size()==9: packing.chair.restore(self,data.get_value("station","joinery",[]))
	seeds = preload("res://seed_exchange.gd").new()
	seeds.restore(self,data.get_value("station","seed_exchange",[]),data.get_value("station","harvest_parts",15))
	seeds.reel.restore(self,data.get_value("station","seed_reel",[]))
	seeds.restore_lamps(self,data.get_value("station","street_flowers",[]))
	mailbag = preload("res://canyon_letters.gd").new()
	mailbag.restore(self,data.get_value("station","canyon_letters",[]),data.get_value("station","canyon_seal",-1))
	mailbag.restore_call(self,data.get_value("station","return_call",[]))
	mailbag.post.restore(self,data.get_value("station","hill_post",[]))
	mailbag.post.letters.restore(self,data.get_value("station","arroyo_letters",[]))
	mailbag.orders.restore(self,data.get_value("station","trade_orders",[]))
	players = preload("res://traveling_players.gd").new()
	players.restore(self,data.get_value("station","players",[]))
	register.restore_leaves(data.get_value("station","cab_notes",[]) if celebrated else [],day)
	relief = 0
	switches = 0
	var ticket = data.get_value("station","relief",[])
	if ticket is Array and ticket.size()==2 and ticket[0] is int and ticket[0] in [1,2,3] and ticket[1] is int and ticket[1]>=0 and ticket[1]<(1<<24):
		relief = ticket[0]
		if preload("res://flag_stops.gd").unfinished(self): switches = ticket[1]
		else: relief = 0
	register.restore_pips(data.get_value("station","apple_pips",[]),day)
	relay.restore(self,data.get_value("station","star_relay",[]))
	basket.restore(self,data.get_value("station","basket",[]))
	spares = preload("res://second_uses.gd").new()
	spares.restore(self,data.get_value("station","spares",false))
	spares.restore_papers(day,data.get_value("station","papers",false))
	seats.restore_reunions(self,data.get_value("station","reunions",false))
	keepsakes = preload("res://pass_it_on.gd").new()
	keepsakes.restore(self,data.get_value("station","keepsakes",false))
	keepsakes.restore_visits(self,data.get_value("station","porter_visits",false))
	introductions = preload("res://introductions.gd").new()
	introductions.restore(self,data.get_value("station","introductions",false))
	introductions.restore_punches(data.get_value("station","specials",0))
	picnic = preload("res://picnic.gd").new()
	picnic.restore(self,data.get_value("station","picnic",false))
	picnic.restore_votes(data.get_value("station","picnic_votes",false))
	picnic.restore_songs(data.get_value("station","picnic_songs",0))
	picnic.restore_duets(data.get_value("station","picnic_duets",0))
	picnic.restore_tickets(self,data.get_value("station","homeward",false))
	picnic.mark(data.get_value("station","ticket_target",-1))
	supper = preload("res://supper.gd").new()
	cider = preload("res://cider_orders.gd").new()
	fair = preload("res://fair.gd").new()
	if celebrated:
		fair.unpack(data.get_value("station","fair",[]))
		fair.flags.restore(self,data.get_value("station","fair_flags",[]))
		if fair.built[2]:
			done |= 4
	district = preload("res://district.gd").new()
	show = preload("res://exhibition.gd").new()
	makers = preload("res://makers.gd").new()
	glassworks = preload("res://glassworks.gd").new()
	quilt = preload("res://quilt.gd").new()
	lost = preload("res://lost_property.gd").new()
	line = preload("res://signal_line.gd").new()
	stars = preload("res://stars.gd").new()
	garden = preload("res://garden.gd").new()
	almanac = preload("res://almanac.gd").new()
	library = preload("res://library.gd").new()
	wire = preload("res://telegraph.gd").new()
	album = preload("res://album.gd").new()
	hotel = preload("res://hotel.gd").new()
	postmarks = preload("res://postmarks.gd").new()
	mail_open = false
	mail_town = -1
	replies = 0
	if fair.opened:
		var recipes = data.get_value("station","recipes",0)
		if recipes is int and recipes in range(8):
			fair.recipes = recipes
			if recipes==7:
				cider.restore(data.get_value("station","cider_orders",[]))
				cider.restore_tastings(data.get_value("station","tastings",[]))
				cider.restore_plans(data.get_value("station","cider_plans",[]))
				supper.restore(cider,data.get_value("station","supper",[]))
		district.restore(data.get_value("station","district",[]),manifest,data.get_value("station","editions",[]))
		district.clippings.restore(district,data.get_value("station","clippings",0))
		var mail = data.get_value("station","mail",[])
		if district.stories()==9 and integers(mail,2,-1) and mail[0]<=2 and mail[1] in range(8) and (mail[0]>=0 or mail[1]==0):
			mail_open = true
			mail_town = mail[0]
			replies = mail[1]
			if replies==7:
				postmarks.restore(data.get_value("station","postmarks",0))
				postmarks.rounds.restore(self,data.get_value("station","rounds",[]))
				hotel.restore(data.get_value("station","hotel",[]))
				hotel.restore_work(data.get_value("station","workroom",[]))
	if hotel.signatures()==3:
		album.restore(data.get_value("station","album",[]))
	if album.count()==3:
		show.restore(data.get_value("station","exhibition",[]))
	if show.finished==63:
		wire.restore(data.get_value("station","telegraph",[]))
	if wire.active()==3:
		library.restore(data.get_value("station","library",[]))
	if library.seen==511:
		almanac.restore(data.get_value("station","almanac",false))
	if almanac.pages.size()==9:
		garden.restore(data.get_value("station","garden",false))
	if garden.history.size()==6:
		stars.restore(data.get_value("station","stars",false))
	if stars.count()==3:
		line.restore(data.get_value("station","line",false))
	if line.count()==3:
		lost.restore(data.get_value("station","lost",false))
	if lost.returned==6:
		quilt.restore(data.get_value("station","quilt",false))
	if quilt.given==3:
		glassworks.restore(data.get_value("station","glassworks",false),data.get_value("station","latest_door",-1))
	makers.restore(self,data.get_value("station","makers",false))
	return state[4]
