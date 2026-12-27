extends RefCounted

const Meal := preload("res://school_breakfast.gd")
var breakfast_lines := []
var breakfast_guest := -1
var breakfast_stop := -1
const Bay := preload("res://spring_bay.gd")
const Reunion := preload("res://reunion_train.gd")
const Pass := preload("res://works_pass.gd")
const Thanks := preload("res://spring_thanks.gd")
var lender := -1
var bay_seats := []
var reunion_guest := -1
var thanks_ride := -1
var thanks_targets := {}
const RELAY := 7
const DOUBLE := 8
const EXPRESS := 9
const RELIEF := 10
const STORE := 11
const OVERLAND := 12
const Returns = preload("res://feeder_returns.gd")
var signers := [0,0,0]
var feeder_links := [-1,-1,-1]
var feeder_stops := []
var feeder_base := -1
const Special := preload("res://town_special.gd")
var special := -1
var special_ride := -1
var panels := 0

func restore_panels(mask: Variant):
	panels = 0
	for i in 3:
		if best[i] and (records[i]==Special.ID or (mask is int and mask in range(8) and mask&(1<<i))):
			panels |= 1<<i

const PIONEER := 13
var pioneer_stops := []
var invitation := {}
var pioneer_seats := [1,1,1]
var lending := -1

func pioneer_rule(c) -> String:
	var train: int = c.plans.pioneer
	var counts := []
	for town in 3:
		if not c.MASK[train]&(1<<town): continue
		var works_here: int = c.built.count(town)
		counts.append(c.NAMES[town]+" ×"+str(2 if works_here>=2 else 1)+(" (lends)" if works_here>=4 else ""))
	return "Pioneer    /    "+c.NAMES[train]+"    •    "+", ".join(counts)+". Two works add a seat here. Four add one on the other through train and one on the local."

var road_stops := [-1,-1,-1]
var overland_ride := -1
var store_line := -1
var store_stop := -1
var store_town := -1
const ROADS := [RELAY,DOUBLE,EXPRESS,OVERLAND]
var express_line := -1
var express_seats := 0
var store_ride := -1
var express_ride := -1
var stage_origin := -1
var replayed_roads := 0
var pass_pair := []
var pass_host := -1
const EVENTS := ["Canyon picnic","Apple blossom day","Riverside dance"]
const LETTERS := [
	"Marta lays the picnic cloth on a flat rock above the grade. Every time a train comes into view, nine little flags go up.",
	"Inés shows the visitors how to carry pollen on a feather. Each group ties a ribbon on the branch it tended.",
	"Mr. Bell teaches the dancers a new turn. The last couple through the arch takes the next train home."
]
const END := [6,6,6]
var cards := preload("res://spring_cards.gd").new()
var plan := preload("res://spring_plan.gd").new()
var tickets := preload("res://return_tickets.gd").new()
var host := -1
var sponsor := -1
var best := [[],[],[]]
var history := []
var at := [0,0,0]
var stops := []
var parties := []
var doubles := []
var costs := {}
var target := 0
var gold := [false,false,false]
var hint := -1
var boarded := []
var roster := []
var post_card := -1
var writer := -1
# The last departure can end the outing before the driver opens the coach.
var relief_base := -1
var relief_stops := []
var bench_town := -1
var bench_seats := []
# -1 is ordinary service, 0–2 reserve a ruby bench for a town,
# and 3–5 assign the existing line-specific charter or stage.
var charter := -1
var records := [-1,-1,-1]
var hub := -1
var works := 0

func terminal(c) -> int:
	for town in 3:
		if c.built.count(town)>=4: return town
	if c.built.size()==9: return c.built.front()
	return -1

# With three works apiece, the first two distinct towns share a train.
# The last town sends a road coach to meet it at the first works.
func stage(c) -> int:
	if c.built.size()!=9: return -1
	for town in 3:
		if c.built.count(town)!=3: return -1
	var first: int = c.built.front()
	for next in c.built:
		if next!=first: return 3-first-next
	return -1

func routes(c) -> Array:
	var lines := [-1]
	var road := stage(c)
	if road>=0: return [-1,c.MASK.find(7^(1<<road))]
	var city := terminal(c)
	if city>=0:
		for line in range(3,6):
			if c.MASK[line]&(1<<city): lines.append(line)
	return lines

func coach_options(c) -> Array:
	return routes(c)+ruby_towns(c)+(extras(c) if c.built.size()==9 else [])

func extras(c) -> Array:
	var choices := [Pass.ID]
	if c.plans.links: choices.append(road_service(c))
	if c.winter.supplied: choices.append(relief_route(c))
	if c.shift.shop.owner>=0: choices.append(STORE)
	if licensed(c): choices.append(OVERLAND)
	if c.plans.pioneer>=0: choices.append(PIONEER)
	if Bay.available(c): choices.append(Bay.ID)
	if c.feeders.max()>=0: choices.append(Returns.route(c))
	if c.winter.breakfast.gifts: choices.append(Meal.BASE+c.winter.breakfast.gifts)
	return choices

# Store the actual opposite stops in the booking. A later charter can
# extend the network without changing an active outing or its gold time.
const HOMEWARD := 48 # 42–48 are breakfast cars. Masks start at one.

static func relief_links(c,base: int,relays := -1) -> int:
	# Relays and repeat orders from a four-work town run both ways.
	if c.orders.shared_depot(c,base): return 7^(1<<base)
	var links: int = c.orders.winter_stops(c,base)
	for source in 3:
		if c.orders.return_orders(c,source,base).size()==2: links |= 1<<source
	if relays<0: relays = c.tour.relay_stops
	if base==c.built[0]: return links | relays
	if relays&(1<<base): links |= 1<<c.built[0]
	return links

static func relief_route(c) -> int:
	var links := relief_links(c,c.winter.supplied.front())
	return HOMEWARD+links if links else RELIEF

static func is_relief(line: int) -> bool:
	return line==RELIEF or (line>HOMEWARD and line<HOMEWARD+8)

static func valid_relief(c,line: int) -> bool:
	if not is_relief(line) or not c.winter.supplied: return false
	var links := relief_links(c,c.winter.supplied.front())
	return line==RELIEF or (links&(line-HOMEWARD))==line-HOMEWARD

func relief_rule(c,line := -1) -> String:
	var base: int = c.winter.supplied.front()
	if line<0: line = relief_route(c)
	var local := " Its local takes three." if c.built.count(base)>=3 else ""
	var text: String = "Relief coach    •    One to "+c.NAMES[base]+", two to either neighbour."+local
	if line!=RELIEF:
		var names := []
		for town in 3:
			if (line-HOMEWARD)&(1<<town): names.append(c.NAMES[town])
		text += " Or take two home with one to "+" or ".join(names)+"."
	return text

func road_service(c) -> int:
	if c.plans.express_from>=0: return EXPRESS
	return DOUBLE if c.plans.double_stage else RELAY

# A charter must remain reproducible after new licences are earned.
# Only offer this timetable once every direction on the road is licensed.
func licensed(c) -> bool:
	var p = c.plans
	if not p.driver_badges: return false
	var mask := 0
	for line in 6:
		if p.stage_source(line)>=0: mask |= 1<<line
	return mask!=0 and (p.driver_badges&mask)==mask

# Index by the destination missing from a through train. At a hub the
# first neighboring workplace lends the team for the return journey.
func connections(c) -> Array:
	var changes := [-1,-1,-1]
	var p = c.plans
	if p.stage_hub>=0:
		changes.fill(p.stage_hub)
		for town in c.built:
			if town!=p.stage_hub:
				changes[p.stage_hub] = town
				break
	else:
		for town in 3: changes[town] = p.stage_source(town)
	return changes

func overland_rule(c) -> String:
	var destinations := []
	var changes := connections(c)
	for town in 3:
		if changes[town]>=0: destinations.append(c.NAMES[town])
	var target := "any town" if destinations.size()==3 else " or ".join(destinations)
	return "Overland    •    Send up to two groups by stage to "+target+" with a through train carrying a rail party. A stop with three works takes two rail groups when one goes by stage."

func road_name(line: int) -> String:
	if line==OVERLAND: return "Overland"
	if line==EXPRESS: return "Express stage"
	return "Double stage" if line==DOUBLE else "Road relay"

func relay_rule(c,line: int) -> String:
	if line==OVERLAND: return overland_rule(c)
	if line==EXPRESS:
		var a: int = c.plans.express_from
		var b: int = c.plans.express_to
		var groups := "two groups" if c.built.count(a)>=2 else "one group"
		return c.NAMES[5-b]+"    •    With a rail party aboard, "+groups+" can change at "+c.NAMES[a]+" for "+c.NAMES[b]+". Locals between those towns take one stage group either way."
	if line==RELAY and c.plans.stage_hub>=0:
		return "All three roads open. The "+c.NAMES[c.plans.stage_hub]+" local carries three groups. Two can take the same stage to either neighbour. Other locals take one stage group. One group must stay in town."
	var pairs := []
	for a in 3:
		for b in a:
			if c.plans.linked(a,b): pairs.append(c.NAMES[b]+"–"+c.NAMES[a])
	var route := road_name(line)+"    •    "+", ".join(pairs)+". "
	if line==DOUBLE: return route+"Either local carries three groups. At least one must stay in town. The others can take the stage."
	return route+"A local with riders takes one extra group by stage to a linked town."

func triple_local(c,line: int) -> bool:
	if charter==Bay.ID: return line==c.plans.partner and (line in doubles or Bay.capacity(c)==2)
	if charter==PIONEER: return line<3 and c.MASK[c.plans.pioneer]&(1<<line) and c.built.count(line)>=4
	if charter==Thanks.ID: return line==lender and c.built.count(line)>=2
	if is_relief(charter): return line==c.winter.supplied.front() and c.built.count(line)>=3
	if charter==RELAY: return c.plans.stage_hub==line
	# Each road is stored under the bit of the town it skips.
	return charter==DOUBLE and bool(c.plans.double_stage & ~(1<<line))

func transfer(pos: Array,line: int,seats: Array) -> int:
	if charter==OVERLAND:
		if line>=3:
			for row in seats:
				if stops[6*row+pos[row]]==5-line: return 5-line
		return -1
	if charter==STORE and line==store_line:
		for row in seats:
			if stops[row*6+pos[row]]==store_town: return store_town
	elif charter==EXPRESS and line==express_line:
		for row in seats:
			if stops[row*6+pos[row]]==5-line: return 5-line
	elif charter in ROADS and line in range(3):
		for row in seats:
			var stop: int = stops[row*6+pos[row]]
			if stop!=line: return stop
	return -1

# On the second leg, bring a school party and a group bound for the
# supplier together. One introduction per train, in boarding order.
func school_guest(c,pos: Array,line: int,seats: Array) -> int:
	if charter!=PIONEER or line<3 or seats.size()<2: return -1
	for row in seats:
		if pos[row]%2==0: continue
		var index: int = row*6+pos[row]
		var source: int = stops[index-1]
		if not c.plans.school_supplier(c,stops[index],source): continue
		for other in seats:
			if stops[6*other+pos[other]]==source: return row
	return -1

# Match the guest to the actual seat number before this trip's roster
# disappears. The deal itself depends only on the next train's manifest.
func invite(c,seats: Array):
	if charter!=PIONEER: return
	for row in seats:
		if at[row]%2==0: continue
		var index: int = 6*row+at[row]
		var source: int = stops[index-1]
		var school: int = stops[index]
		if c.markets.accepts(school,source): continue
		var line: int = c.orders.corridor(c,school,source)
		var next := riders(c,at,line)
		if school_guest(c,at,line,next)!=row: continue
		var extra := 1+distance(c,step(at,next))-distance(c,at)
		invitation = {"seat":seats.find(row),"name":names(at,[row]),"line":line,"school":school,"source":source,"extra":extra}
		return

func road_bit(c,pos: Array,line: int,seats: Array) -> int:
	if charter==PIONEER:
		var row := school_guest(c,pos,line,seats)
		if row<0: return 0
		var index: int = 6*row+pos[row]
		return 1<<(3*stops[index]+stops[index-1])
	var town := transfer(pos,line,seats)
	var source: int = c.plans.express_from if charter==EXPRESS and line==express_line else line
	if charter==STORE: source = store_stop
	if charter==OVERLAND and town>=0: source = road_stops[town]
	if charter in range(3,6) and line==charter and works==3:
		source = hub
		for row in seats:
			var stop: int = stops[6*row+pos[row]]
			if not c.MASK[line]&(1<<stop):
				town = stop
				break
	# Only the six neighbouring workplaces sponsor school parcels.
	if town<0 or town==c.home or town not in c.built: return 0
	return 1<<(3*town+source)

func road_reward(c,bit: int) -> String:
	if not bit or c.markets.school_routes&bit: return ""
	for i in 9:
		if bit==(1<<i):
			return c.NAMES[i/3]+" school will take "+c.markets.GOODS[i%3].to_lower()+" or "+c.markets.GOODS[i/3].to_lower()+" on market days."
	return ""

func ruby_towns(c) -> Array:
	var allowed := []
	for town in 3:
		if c.clocks.jewels&(1<<town): allowed.append(town)
	return allowed

func ruby() -> bool:
	return charter>=0 and charter<3

func count() -> int:
	return 3-best.count([])

func fee(town: int) -> int:
	if town not in range(3) or best[town].is_empty(): return 0
	return (4 if town==sponsor else 2)+(2 if gold[town] else 0)+cards.count(cards.mailed[town])+int(bool(panels&(1<<town)))

# Each round of building fills one queue. Each party visits its workplace
# and the outing. Local hosts exchange visits with the other two towns.
func prepare(c,town: int,line := -1):
	charter = line
	special = Special.kind(c) if line==Special.ID else -1
	breakfast_lines = c.winter.breakfast.lines(c,line) if Meal.booked(line) else []
	lender = Thanks.crew(c,town) if line==Thanks.ID else -1
	feeder_links = Returns.links(line)
	if line==PIONEER:
		lending = -1
		for i in 3:
			pioneer_seats[i] = 2 if c.built.count(i)>=2 else 1
			if triple_local(c,i): lending = i
	if line==OVERLAND: road_stops = connections(c)
	if line==STORE:
		var shop = c.shift.shop
		store_line = shop.line(c,shop.owner)
		store_stop = shop.spring_stop(c,shop.owner)
		store_town = c.built[shop.owner]
	express_line = 5-c.plans.express_to if line==EXPRESS else -1
	express_seats = 2 if line==EXPRESS and c.built.count(c.plans.express_from)>=2 else 1
	plan.clear()
	cards.reset()
	tickets.clear()
	hub = terminal(c)
	works = c.built.count(hub)
	host = town
	history = []
	at = [0,0,0]
	parties = []
	stops = []
	doubles = []
	hint = -1
	costs.clear()
	for i in 3:
		if c.built.count(i)>=3 or i==charter or i==sponsor or (sponsor<0 and i==town): doubles.append(i)
	var ranks := [0,0,0]
	for i in 9:
		var origin: int = c.built[i]
		var rank: int = ranks[origin]
		ranks[origin] += 1
		parties.append(c.tour.GUESTS[origin][rank])
		var other := origin if origin!=town else (town+1+rank%2)%3
		stops.append_array([other,town] if (i/3+rank)%2==0 else [town,other])
	target = distance(c,at)

func begin(c,town: int,line := -1):
	if not c.finished() or host>=0 or town not in range(3): return
	if line==Thanks.ID:
		if Thanks.crew(c,town)<0: return
	elif line>=Reunion.BASE:
		if not c.tour.reunions.valid(line): return
	elif line!=Special.ID and line not in coach_options(c): return
	prepare(c,town,line)

func pioneer_run(c,line: int) -> bool:
	return charter==PIONEER and (line==c.plans.pioneer or (lending>=0 and c.MASK[line]&(1<<lending)))

func return_label(c,pos: Array,line: int,seats: Array) -> String:
	if charter<=Returns.BASE or charter>=Bay.ID or line>=3: return ""
	var towns := []
	for row in seats:
		var town: int = stops[row*6+pos[row]]
		if town!=line and town not in towns: towns.append(town)
	if not towns: return ""
	if towns.size()==1: return c.NAMES[line]+" → "+c.NAMES[towns[0]]
	return c.tour.ABBR[line]+" → "+c.tour.ABBR[towns[0]]+" + "+c.tour.ABBR[towns[1]]

func riders(c,pos: Array,line: int) -> Array:
	var seats := []
	if line not in range(6): return seats
	var available: int = c.MASK[line]
	if charter==Special.ID:
		var shared := Special.board(c,self,pos,available)
		if shared: return shared
	if breakfast_lines and breakfast_lines[line]>=0:
		var room := [1,1,1]
		if line in doubles: room[line] = 2
		room[breakfast_lines[line]] += 1
		for row in 3:
			if pos[row]==6: continue
			var stop: int = stops[6*row+pos[row]]
			if available&(1<<stop) and room[stop]>0:
				room[stop] -= 1
				seats.append(row)
		return seats
	if charter==Bay.ID and available&(1<<c.plans.partner): return Bay.board(c,self,pos,line)
	if charter>=Reunion.BASE: return Reunion.riders(c,self,pos,line)
	if charter==Thanks.ID and Thanks.triple(c,self,pos,line): return [0,1,2]
	if Returns.BASE<charter and charter<Bay.ID and line<3 and line in feeder_links:
		var room := [0,0,0]
		room[line] = 2 if line in doubles else 1
		for i in 3:
			if feeder_links[i]==line: room[i] = 2 if c.built.count(i)>=4 else 1
		var local := false
		for row in 3:
			if pos[row]==6: continue
			var stop: int = stops[6*row+pos[row]]
			if room[stop]>0:
				local = local or stop==line
				room[stop] -= 1
				seats.append(row)
		return seats if local else []
	if pioneer_run(c,line):
		var room := [1,1,1]
		if line==c.plans.pioneer: room = pioneer_seats.duplicate()
		else: room[lending] = 3 if line<3 else 2
		for row in 3:
			if pos[row]==6: continue
			var stop: int = stops[6*row+pos[row]]
			if available&(1<<stop) and room[stop]>0:
				room[stop] -= 1
				seats.append(row)
		return seats
	if charter==OVERLAND and line>=3 and road_stops[5-line]>=0:
		# The spare rail bench is conditional on an actual transfer.
		# Without one, fall back to ordinary through boarding.
		var shared := []
		var missing := 5-line
		var taken := [0,0,0]
		for row in 3:
			if pos[row]==6: continue
			var town: int = stops[6*row+pos[row]]
			if taken[town] and (taken[town]==2 or (town!=missing and c.built.count(town)<3)): continue
			taken[town] += 1
			shared.append(row)
		if taken[missing] and taken[missing]<shared.size(): return shared
	if charter==STORE and line==store_line:
		# A store passenger must accompany the returning wagon. A guild
		# can add a second local rider only when the stage actually runs.
		var stage_riders := 0
		var meeting := 0
		var other := 0
		var shared := []
		for row in 3:
			if pos[row]==6: continue
			var town: int = stops[6*row+pos[row]]
			if town==store_town and stage_riders<2: stage_riders += 1
			elif town==store_stop and meeting<(2 if line<3 else 1): meeting += 1
			elif town!=store_stop and available&(1<<town) and not other: other += 1
			else: continue
			shared.append(row)
		if meeting and stage_riders: return shared
	if is_relief(charter):
		# The crew rides home with one party. Both spare benches go to
		# the other stop. Ordinary boarding applies unless all three fit.
		var base: int = c.winter.supplied.front()
		if available&(1<<base) and 6 not in pos:
			var homebound := 0
			var serving := true
			for row in 3:
				var town: int = stops[6*row+pos[row]]
				if town==base: homebound += 1
				elif not available&(1<<town): serving = false
			var returning: bool = homebound==2 and charter!=RELIEF and (charter-HOMEWARD)&available
			if serving and (homebound==1 or returning or (homebound==3 and triple_local(c,line))):
				return [0,1,2]
	if charter==Pass.ID:
		var shared := Pass.riders(c,self,pos,available)
		if shared: return shared
	# An extra place is reserved for the ruby town on either through
	# train. Keep the original queue order even when two rows match.
	if ruby() and line>=3 and available&(1<<charter):
		var reserved := 2
		for row in 3:
			if pos[row]==6: continue
			var town: int = stops[row*6+pos[row]]
			if not available&(1<<town): continue
			seats.append(row)
			if town==charter:
				reserved -= 1
				if reserved: continue
			available &= ~(1<<town)
		return seats
	# A stage ticket needs at least one rail party on the same train.
	# One party per destination, with the usual priority for earlier rows.
	if charter>=3 and line==charter and works==3:
		var seen := 0
		for row in 3:
			if pos[row]==6: continue
			var bit := 1<<int(stops[6*row+pos[row]])
			if seen&bit: continue
			seen |= bit
			seats.append(row)
		return seats if seen&available else []
	# The reserved bench can take two parties for the terminal and
	# one for the other stop. A fifth work opens the reverse seating.
	if charter in range(3,6) and (line==charter or (works==6 and line==hub)):
		var here := 0
		for row in 3:
			if pos[row]==6: break
			var dest: int = stops[6*row+pos[row]]
			if not available&(1<<dest): break
			if dest==hub: here += 1
			if row==2 and (line==hub or here==2 or (here==1 and works>=5)):
				return [0,1,2]
	if charter==EXPRESS and line==express_line:
		# The train serves both rail stops. The stage meets it at the
		# founding town and carries parties to the missing third stop.
		var transfers := 0
		for row in 3:
			if pos[row]==6: continue
			var stop: int = stops[row*6+pos[row]]
			if stop==c.plans.express_to:
				if transfers==express_seats: continue
				transfers += 1
			elif available&(1<<stop):
				available &= ~(1<<stop)
			else: continue
			seats.append(row)
		return seats if seats.size()>transfers else []
	if charter in [RELAY,DOUBLE,EXPRESS] and line<3:
		# At least one group must stay on the train to the local stop.
		# A second stage ticket must be for the same upgraded road.
		var capacity := 2 if line in doubles else 1
		if triple_local(c,line): capacity = 3
		var locals := 0
		var road := -1
		for row in 3:
			if pos[row]==6: continue
			var stop: int = stops[row*6+pos[row]]
			if stop==line:
				if locals<capacity:
					seats.append(row)
					locals += 1
			elif road<0 and c.plans.linked(line,stop):
				road = stop
				seats.append(row)
			elif road==stop and ((charter==RELAY and c.plans.stage_hub==line) or (charter==DOUBLE and c.plans.double_stage&(1<<(3-line-stop)))):
				seats.append(row)
		return seats if locals else []
	for row in 3:
		if pos[row]==6: continue
		var bit := 1<<int(stops[row*6+pos[row]])
		if available&bit:
			seats.append(row)
			if seats.size()==2: break
			if line not in doubles: available &= ~bit
	return seats

func step(pos: Array,seats: Array) -> Array:
	var after := pos.duplicate()
	for i in seats: after[i] += 1
	return after

func distance(c,pos: Array) -> int:
	if pos==END: return 0
	var key: int = pos[0]*49+pos[1]*7+pos[2]
	if not costs.has(key):
		# A departure serves up to three groups and advances each row
		# at most once. Stop as soon as a route meets both lower bounds.
		var remaining: int = 18-pos[0]-pos[1]-pos[2]
		var capacity := 3 if charter>=0 else 2
		var limit := maxi((remaining+capacity-1)/capacity,6-pos.min())
		var n := 19
		var singles := 0
		for line in [3,4,5,0,1,2]:
			var seats := riders(c,pos,line)
			if seats.size()==1:
				singles |= 1<<int(seats[0])
			elif seats.size()>=2:
				n = mini(n,1+distance(c,step(pos,seats)))
				if n==limit: break
		# Several trains can carry the same lone group. Check each row
		# once and only if a single could still improve on the best shared ride.
		var single_limit := maxi(limit,1+(remaining+capacity-2)/capacity)
		for row in 3:
			if n<=single_limit: break
			if singles&(1<<row): n = mini(n,1+distance(c,step(pos,[row])))
		costs[key] = n
	return costs[key]

func suggest(c) -> int:
	return suggest_from(c,at)

func suggest_from(c,pos: Array) -> int:
	var left := distance(c,pos)
	for line in [3,4,5,0,1,2]:
		var seats := riders(c,pos,line)
		if seats and distance(c,step(pos,seats))<left: return line
	return -1

func names(pos: Array,seats: Array) -> String:
	var group := []
	for i in seats: group.append(parties[3*i+pos[i]/2])
	return " + ".join(group)

# Forecast a shared timetable without boarding anyone. Freight-only
# departures do not count against the excursion's gold ticket.
func forecast(c,lines: Array,held := 0) -> Dictionary:
	if host<0: return {}
	var pos := at.duplicate()
	var trains := history.size()
	var requests := cards.wanted
	for i in lines.size():
		if held&(1<<i): continue
		var seats := riders(c,pos,lines[i])
		if not seats: continue
		if requests: requests &= ~cards.stamp(c,self,pos,lines[i],seats)
		pos = step(pos,seats)
		trains += 1
		if pos==END: break
	var remaining := distance(c,pos)
	var arrived: int = pos[0]/2+pos[1]/2+pos[2]/2
	var result := {"pos":pos,"trains":trains,"arrived":arrived,"left":remaining,"extra":trains+remaining-target}
	if cards.wanted:
		result.requests = requests
		result.with_cards = cards.solve(c,self,pos,requests)[0] if requests else remaining
	return result

func breakfast_seat(pos: Array,line: int,seats: Array) -> int:
	if not breakfast_lines or line not in range(6) or breakfast_lines[line]<0: return -1
	var left := 2 if line in doubles else 1
	for i in seats.size():
		var row: int = seats[i]
		if stops[6*row+pos[row]]!=breakfast_lines[line]: continue
		if not left: return i
		left -= 1
	return -1

func clear_coach():
	special_ride = -1
	breakfast_guest = -1
	breakfast_stop = -1
	invitation = {}
	pioneer_stops = []
	store_ride = -1
	overland_ride = -1
	express_ride = -1
	feeder_base = -1
	feeder_stops = []
	bay_seats = []
	reunion_guest = -1
	thanks_ride = -1
	relief_base = -1
	relief_stops = []
	post_card = -1
	writer = -1
	pass_host = -1
	pass_pair = []
	bench_town = -1
	bench_seats = []
	boarded = []
	roster = []

func arrive(c,line: int,notes: Array):
	clear_coach()
	if host<0: return
	var seats := riders(c,at,line)
	if not seats: return
	hint = -1
	breakfast_guest = breakfast_seat(at,line,seats)
	if breakfast_guest>=0:
		breakfast_stop = breakfast_lines[line]
		notes.append("Breakfast car    •    "+names(at,[seats[breakfast_guest]])+"    /    "+Meal.BAKING[breakfast_stop])
	if charter==Bay.ID and c.MASK[line]&(1<<c.plans.partner):
		var reserved := []
		Bay.board(c,self,at,line,reserved)
		for row in reserved: bay_seats.append(seats.find(row))
		if reserved: notes.append("Return bay    •    "+names(at,reserved))
	var connection := return_label(c,at,line,seats)
	if connection:
		feeder_base = line
		notes.append("Feeder returns    •    "+connection)
		var gain := Returns.recruit(c,self,at,line,seats)
		signers[host] |= gain
		for town in 3:
			if Returns.signer(gain,town)>=0:
				notes.append(c.mail.JOBS[host]+"    •    "+c.NAMES[town]+" will also sign at "+c.NAMES[line]+".")
	if charter>=Reunion.BASE:
		reunion_guest = Reunion.guest(c,self,line,seats)
		if reunion_guest>=0: notes.append("Reserved spring seat    •    "+names(at,[seats[reunion_guest]]))
	if charter==Thanks.ID and seats.size()==3:
		thanks_ride = host
		relief_base = lender
	if is_relief(charter) and seats.size()==3: relief_base = c.winter.supplied.front()
	for row in seats:
		var site: int = row*3+at[row]/2
		var city: int = c.built[site]
		boarded.append(city)
		roster.append([city,c.built.slice(0,site).count(city)])
		var town: int = stops[6*row+at[row]]
		if feeder_base>=0: feeder_stops.append(town)
		if relief_base>=0: relief_stops.append(town)
		if pioneer_run(c,line): pioneer_stops.append(town)
		if ruby() and town==charter:
			bench_seats.append(roster.size()-1)
		if (charter==STORE or charter in ROADS or (line==charter and works==3 and charter>=3)) and not c.MASK[line]&(1<<town):
			stage_origin = line if charter in ROADS else hub
			if charter==OVERLAND:
				overland_ride = line
				stage_origin = road_stops[town]
			if charter==STORE:
				store_ride = line
				stage_origin = store_stop
			if line==express_line:
				express_ride = line
				stage_origin = c.plans.express_from
			roster.back().append(town)
			notes.append(names(at,[row])+" change at "+c.NAMES[stage_origin]+" for the "+c.NAMES[town]+" stage.")
	var road := road_bit(c,at,line,seats)
	var reward := road_reward(c,road)
	if reward:
		c.markets.school_routes |= road
		notes.append(("Pioneer coach" if charter==PIONEER else "Spring stage")+"    •    "+reward)
	if bench_seats.size()==2: bench_town = charter
	else: bench_seats.clear()
	if ruby() and seats.size()==3:
		notes.append("The "+c.NAMES[charter]+" ruby bench brought all three groups aboard.")
	if thanks_ride>=0:
		notes.append(c.NAMES[lender]+" builders    •    Thank-you train for "+c.winter.REWARDS[host].to_lower())
	elif relief_base>=0:
		notes.append(c.NAMES[relief_base]+" relief coach    •    All three groups aboard")
		if relief_base==2 and relief_stops.count(2)==2 and c.winter.fiddle_line<0:
			c.winter.fiddle_line = line
			notes.append("Silver Bend    •    The fiddler is back. Winter freight → G to play the bells for "+c.NAMES[line]+".")
		if relief_base==0 and relief_stops.count(0)==2 and c.winter.swing_line<0:
			c.winter.swing_line = line
			notes.append("Red Bluff    •    The porch swing is up. Winter freight → G to teach the "+c.NAMES[line]+" crew to brake.")
		if relief_base==1 and relief_stops.count(1)==2 and c.winter.breakfast.seed_train<0:
			c.winter.breakfast.seed_train = line
			notes.append("Apple seeds    •    Visit Winter freight and press G to plant them by the corral.")
	if charter==Pass.ID:
		pass_pair = Pass.pair(c,at,seats)
		if pass_pair:
			pass_host = host
			var partners := [seats[pass_pair[0]],seats[pass_pair[1]]]
			notes.append(Pass.title(c)+"    •    "+names(at,partners)+" share a seat.")
	if charter==Special.ID and seats.size()==3:
		special_ride = special
		notes.append(Special.TITLES[special]+"    •    All three groups on "+c.NAMES[line])
	if pioneer_stops.size()==3: notes.append("Pioneer coach    •    All three groups on "+c.NAMES[line])
	var guests := names(at,seats)
	notes.append(EVENTS[host]+"    /    "+guests)
	# Keep the writer with the manifest even if this is the final ride.
	post_card = cards.board(c,self,line,seats,notes)
	if post_card>=0: writer = seats.find(cards.site(host,line-3)/3)
	plan.arrive(line)
	tickets.board(c,self,line,seats,notes)
	history.append(line)
	at = step(at,seats)
	invite(c,seats)
	if at!=END:
		c.report = guests+"    •    "+c.NAMES[line]
		return
	if sponsor<0: sponsor = host
	if charter==Special.ID and not (panels&(1<<host)):
		panels |= 1<<host
		notes.append(c.NAMES[host]+" sent a painting for the depot. +$1 per passenger booking here. Spring specials → V to visit.")
	var won := history.size()==target
	# Keep an earned ticket even if a faster charter misses its stricter par.
	if not best[host] or (won and not gold[host]) or (won==gold[host] and history.size()<best[host].size()):
		best[host] = history.duplicate()
		records[host] = charter
		gold[host] = won
	charter = -1
	c.report = EVENTS[host]+("    •    Gold" if gold[host] else "")+"    /    +$%d per passenger booking"%fee(host)
	notes.append(LETTERS[host])
	cards.reset()
	host = -1
	history = []
	costs.clear()

func pack() -> Array:
	var data := [sponsor,best,host,history]
	if charter>=0 or records.max()>=0 or tickets.earned: data.append(records+[charter])
	if tickets.earned: data.append(tickets.earned)
	return data

# Check every departure against this railway's actual construction order.
func replay(c,town: int,runs: Variant,route := -1) -> bool:
	if is_relief(route) and not valid_relief(c,route): return false
	if Meal.booked(route) and not c.winter.breakfast.valid(route): return false
	if route>=Reunion.BASE and not c.tour.reunions.valid(route): return false
	if route==Thanks.ID and Thanks.crew(c,town)<0: return false
	if not runs is Array or runs.size()>18: return false
	prepare(c,town,route)
	for line in runs:
		if not line is int: return false
		var seats := riders(c,at,line)
		if not seats: return false
		replayed_roads |= road_bit(c,at,line,seats)
		if history.size()==runs.size()-1: tickets.board(c,self,line,seats,[])
		history.append(line)
		at = step(at,seats)
	return true

func restore(c,data: Variant,service = null):
	if c.built.size()!=9 or not data is Array or data.size() not in [4,5,6]: return
	var assignments := [-1,-1,-1,-1]
	if data.size()>=5 and data[4] is Array and data[4].size()==4:
		var allowed := coach_options(c)+[Thanks.ID,Special.ID]
		# Original one-seat bookings keep their target, even when the
		# railway already had two dated waybills before this upgrade.
		if DOUBLE in allowed or EXPRESS in allowed: allowed.append(RELAY)
		for i in 4:
			if data[4][i] is int and (data[4][i] in allowed or valid_relief(c,data[4][i]) or c.winter.breakfast.valid(data[4][i]) or c.tour.reunions.valid(data[4][i]) or Returns.valid(service,data[4][i])): assignments[i] = data[4][i]
	if not data[0] is int or data[0] not in range(-1,3): return
	if not data[1] is Array or data[1].size()!=3: return
	var check = get_script().new()
	check.sponsor = data[0]
	for i in 3:
		var runs = data[1][i]
		if runs==[]: continue
		if check.sponsor<0 or not check.replay(c,i,runs,assignments[i]) or check.at!=END: return
		check.records[i] = assignments[i]
		check.gold[i] = runs.size()==check.target
	if check.sponsor>=0 and data[1][check.sponsor]==[]: return
	sponsor = data[0]
	best = data[1].duplicate(true)
	gold = check.gold.duplicate()
	records = check.records.duplicate()
	# Older saves retain best runs and any outing still in progress.
	c.markets.school_routes |= check.replayed_roads
	replayed_roads = 0
	if data.size()==6 and data[5] is int and data[5] in range(8): tickets.earned = data[5]
	if data[2] is int and data[2] in range(3):
		if not replay(c,data[2],data[3],assignments[3]) or at==END:
			charter = -1
			host = -1
			history = []
		else: c.markets.school_routes |= replayed_roads

func start(ui,town: int,line := -1):
	begin(ui.s.council,town,line)
	ui.game.store_progress()
	ui.open("excursions")

func drive(ui,line: int):
	# An explicit passenger booking overrides the matching yard hold.
	var w = ui.s.council.winter
	if w.freight_only(line): w.held &= ~1
	ui.chapter.board.choose(ui,line)

func advise(ui):
	hint = suggest(ui.s.council)
	ui.open("excursions")

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",4 if count()==3 and host<0 else 6)
	if host<0:
		ui.heading("Spring excursions    /    %d of 3"%count())
		ui.copy("Take nine groups on two-stop outings. Match the minimum train count to earn a gold ticket and another $2 per booking.")
		if sponsor<0:
			ui.copy("Your first host gets a second local coach, $4 per passenger booking and an autumn mail departure from the depot. Others earn $2.")
		else:
			ui.copy(c.NAMES[sponsor]+" keeps the double local. Base bonuses are $4 here and $2 at other hosts.")
		for i in 3:
			var action := "Start outing"
			if best[i]:
				ui.copy(LETTERS[i])
				action = ("Gold ticket" if gold[i] else "Ride again")+"    /    Best %d    •    +$%d"%[best[i].size(),fee(i)]
			if records[i] in ROADS: action += "    •    "+road_name(records[i])
			elif records[i]==Special.ID: action += "    •    "+Special.TITLES[Special.kind(c)]
			elif records[i]==Thanks.ID: action += "    •    Thank-you train"
			elif records[i]>=Reunion.BASE: action += "    •    Reunion car"
			elif Meal.booked(records[i]): action += "    •    Breakfast car"
			elif records[i]==Bay.ID: action += "    •    Return bay"
			elif is_relief(records[i]): action += "    •    Relief coach"
			elif records[i]>Returns.BASE: action += "    •    Feeder returns"
			elif records[i]==PIONEER: action += "    •    Pioneer coach"
			elif records[i]==STORE: action += "    •    Store stage"
			elif records[i]==Pass.ID: action += "    •    "+Pass.title(c)
			elif records[i]>=0: action += ("    •    Ruby    /    " if records[i]<3 else "    •    ")+c.NAMES[records[i]]
			if cards.mailed[i]: action += "    •    %d cards"%cards.count(cards.mailed[i])
			var crew := Thanks.crew(c,i)
			var row = ui.sheet
			if crew>=0:
				row = HBoxContainer.new()
				ui.sheet.add_child(row)
			var ticket: Button = ui.button(row,EVENTS[i]+"    •    "+c.NAMES[i]+"\n"+action,start.bind(ui,i),ui.GREEN if not best[i] else ui.INK)
			var guide = ui.chapter.board.guide
			var photo := AtlasTexture.new()
			photo.atlas = load("res://art/home_"+guide.PHOTOS[i]+".jpg")
			photo.region = guide.CROPS[i]
			ticket.icon = photo
			ticket.add_theme_constant_override("icon_max_width",102)
			ticket.add_theme_constant_override("h_separation",18)
			ticket.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if crew>=0:
				ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				Thanks.offer(ui,c,self,row,i,crew)
		var footer := HBoxContainer.new()
		ui.sheet.add_child(footer)
		if terminal(c)>=0:
			var options := "C    Stagecoach or works pass" if stage(c)>=0 else "C    Assign coach or works pass"
			if c.clocks.jewels: options = "C    Compare coaches and benches"
			if c.plans.links: options = "C    Coaches and "+road_name(road_service(c)).to_lower()
			if licensed(c): options = "C    Coaches and Overland"
			if c.feeders.max()>=0: options = "C    Coaches and feeders"
			ui.button(footer,options,ui.open.bind("spring_coaches"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c.tour.reunions.earned: ui.button(footer,"R    Reunion car",c.tour.reunions.open.bind(ui,true),ui.GREEN)
		ui.button(footer,"A    Postcards    %d/9"%cards.total(),cards.album.bind(ui),ui.GREEN)
		if tickets.earned: ui.button(footer,"B    Coach brakes",ui.game.inspect_brakes,ui.GREEN)
		ui.button(footer,"Back to council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	ui.heading(EVENTS[host]+"    /    Trains run    %d"%history.size())
	var towns := []
	for i in doubles:
		if not triple_local(c,i): towns.append(c.NAMES[i])
	if breakfast_lines:
		ui.copy(c.winter.breakfast.rule(c,charter))
	elif charter==Special.ID:
		ui.copy(Special.rule(special))
	elif charter==Thanks.ID:
		ui.copy("Thank-you train    •    "+Thanks.rule(c,host,lender))
	elif charter>=Reunion.BASE:
		ui.copy(Reunion.RULE)
	elif charter==Bay.ID:
		ui.copy(Bay.rule(c))
	elif Returns.BASE<charter and charter<Bay.ID:
		ui.copy(Returns.rule(c,charter))
	elif charter==PIONEER:
		ui.copy(pioneer_rule(c))
	elif charter==OVERLAND:
		ui.copy(overland_rule(c))
	elif charter==STORE:
		ui.copy(c.shift.shop.spring_rule(c,c.shift.shop.owner))
	elif is_relief(charter):
		ui.copy(relief_rule(c,charter)+(" Double locals at "+", ".join(towns)+"." if towns else ""))
	elif charter in ROADS:
		ui.copy(relay_rule(c,charter)+(" Double locals at "+", ".join(towns)+"." if towns else ""))
	elif charter==Pass.ID:
		var offer: String = " Press P when a pair boards to choose a stamp for "+c.mail.JOBS[host]+"." if c.mail.open_for_stamp(host) else ""
		ui.copy(Pass.rule(c)+" Double locals at "+", ".join(towns)+"."+offer)
	elif ruby():
		ui.copy(c.NAMES[charter]+" ruby bench    •    Either through train can take two groups to "+c.NAMES[charter]+" plus one to the other stop. Double locals at "+", ".join(towns)+".")
	elif charter>=3 and works==3:
		ui.copy(rule(c,hub)+" All locals take two.")
	elif charter>=0:
		ui.copy(c.NAMES[charter]+" carries three groups. "+rule(c,hub)+" Double locals at "+", ".join(towns)+".")
	else:
		ui.copy("The green groups board from top to bottom, one per stop. Locals take two at towns with three works or the first host. Double seats today at "+", ".join(towns)+".")
	var ticket := "R    Return tickets    •    Ride the same line twice with one group for stronger brakes"
	if tickets.pending>=0: ticket = "R    "+tickets.group+" need "+c.NAMES[tickets.pending]+" again    •    Earn +10% braking"
	elif tickets.earned==7: ticket = "R    All three through lines have stronger brakes    •    +10%"
	ui.button(ui.sheet,ticket,ui.open.bind("return_tickets"),ui.RED if tickets.pending>=0 else ui.INK)
	for row in 3:
		var strip := HBoxContainer.new()
		ui.sheet.add_child(strip)
		for col in 3:
			var index := row*3+col
			var done: bool = at[row]>=col*2+2
			var current: bool = at[row]/2==col
			var card = ui.panel(strip,ui.GREEN if current else ("756654" if done else ui.INK),9)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.custom_minimum_size.x = 292
			var route: String = c.NAMES[stops[index*2]]+" → "+c.NAMES[stops[index*2+1]]
			if done: route = "Arrived"
			elif current and at[row]%2==1: route = "Last stop    •    "+c.NAMES[stops[index*2+1]]
			var name: String = parties[index]
			if charter==Bay.ID and c.built[index]==c.plans.loan_from: name = "★ "+name
			if charter>=Reunion.BASE and charter&(1<<index): name = "★ "+name+"   •   "+c.tour.ABBR[c.built[index]]
			if charter==Special.ID: name += "   •   "+c.tour.ABBR[c.built[index]]
			if charter==Pass.ID and c.built[index] in [c.built[0],c.built[1]]: name += "   •   "+c.NAMES[c.built[index]]
			ui.label(card,name+"\n"+route,15,ui.CREAM,true)
	var left := distance(c,at)
	var pace := "Gold still possible" if left+history.size()==target else "Try again for gold after this outing"
	ui.label(ui.sheet,"Gold in %d trains    •    At least %d left    •    "%[target,left]+pace,17,ui.RED,true)
	for j in 2:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for k in 3:
			var line := j*3+k
			var seats := riders(c,at,line)
			var text: String = "Drive "+c.NAMES[line]+"    ·    "+str(line+1)+"\n"+(names(at,seats) if seats else "No riders")
			if seats.size()==3:
				var extra := "Return bay    •    " if charter==Bay.ID and c.MASK[line]&(1<<c.plans.partner) else "Reunion car    •    " if charter>=Reunion.BASE else "Thank-you train    •    " if charter==Thanks.ID else "Ruby bench    •    " if ruby() else "Relief coach    •    " if is_relief(charter) else ""
				text = "Drive "+c.NAMES[line]+"    ·    "+str(line+1)+"\n"+extra+"All three groups"
			if charter==Special.ID and seats.size()==3:
				text = c.NAMES[line]+"    ·    "+str(line+1)+"\n"+Special.TITLES[special]+"    •    All three groups"
			if charter==Pass.ID and Pass.pair(c,at,seats):
				text = c.NAMES[line]+"    ·    "+str(line+1)+"\n"+Pass.title(c)+("    •    All three groups" if seats.size()==3 else "    •    Pair")
			if charter>=3 and line==charter and works==3 and seats:
				for seat in seats:
					if stops[6*seat+at[seat]]==stage(c):
						text = c.NAMES[line]+" + stage    ·    "+str(line+1)+"\n"+("All three groups" if seats.size()==3 else names(at,seats))
			var change := transfer(at,line,seats)
			if change>=0: text = c.NAMES[line]+"    ·    "+str(line+1)+"    •    Stage to "+c.NAMES[change]+"\n"+names(at,seats)
			if (line==express_line or charter in [STORE,OVERLAND]) and change>=0:
				text = c.NAMES[line]+"    ·    "+str(line+1)+"    →    "+c.NAMES[change]+"\n"+("All three groups" if seats.size()==3 else names(at,seats))
			var connection := return_label(c,at,line,seats)
			var gain := Returns.recruit(c,self,at,line,seats) if connection else 0
			if connection:
				var summary := "All three groups" if seats.size()==3 else names(at,seats)
				if gain: summary = "%d groups   •   Autumn signatures"%seats.size()
				text = connection+"   ·   "+str(line+1)+"\n"+summary
			var reward := road_reward(c,road_bit(c,at,line,seats))
			if charter==PIONEER and reward:
				var guest := school_guest(c,at,line,seats)
				var school: int = stops[6*guest+at[guest]]
				text = "%d    "%(line+1)+c.NAMES[line]+"\n"+c.NAMES[school]+" school trade"
			if breakfast_seat(at,line,seats)>=0:
				text = c.NAMES[line]+"    ·    "+str(line+1)+"    •    Breakfast car\n"+("All three groups" if seats.size()==3 else names(at,seats))
			var b: Button = ui.button(row,text,drive.bind(ui,line),ui.RED if hint==line else ui.GREEN if seats.size()>=2 else ui.INK)
			if seats.size()==3 or (seats and charter==Pass.ID): b.tooltip_text = names(at,seats)
			if charter==Special.ID and seats.size()==3: b.tooltip_text += "\nPress P aboard for the three paintings and a story."
			if reward: b.tooltip_text = names(at,seats)+"\n"+reward
			if connection:
				b.tooltip_text = names(at,seats)
				for town in 3:
					if Returns.signer(gain,town)>=0:
						b.tooltip_text += "\n"+c.mail.JOBS[host]+"    •    "+c.NAMES[town]+" will also sign at "+c.NAMES[line]+"."
				if gain: b.tooltip_text += "\nThe first junction keeps the signer for this letter."
			b.add_theme_font_size_override("font_size",14)
			b.custom_minimum_size.x = 292
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not seats
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	var draft := "P    Plan trains" if not plan.steps else "P    %d planned"%plan.steps.size()
	ui.button(tools,draft,ui.open.bind("spring_plan"),ui.GREEN)
	if charter==PIONEER and hint<0 and c.winter.job<0:
		var schools = ui.chapter.board.planner.schools
		var offer: Array = schools.proposal(c)
		if offer:
			var button = ui.button(tools,"S    Both schools" if offer[0]==2 else "S    School trade",schools.book.bind(ui),ui.GREEN)
			button.tooltip_text = "Plan a shortest connection    /    "+schools.sequence(offer[1])
	ui.button(tools,"Suggest a train    ·    H" if hint<0 else "Try "+c.NAMES[hint],advise.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if hint>=0:
		ui.button(tools,"See passengers",inspect.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.winter.job>=0:
		ui.button(tools,"Plan with freight",ui.open.bind("winter"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(tools,"Back to the railway",ui.close,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Stage one representative per group. A manual switch can change the seats.
func colors(c,line: int) -> Array:
	if host<0 or not c.finished() or c.winter.freight_only(line): return []
	var badges := []
	for row in riders(c,at,line):
		badges.append(c.built[row*3+at[row]/2])
	return badges

func inspect(ui):
	ui.close()
	var game = ui.game
	game.platform_view(0)
	for i in game.party.actors.size():
		var actor: Array = game.party.actors[i]
		game.loading[0].pose(actor,actor[0],PI+(i-1)*.21,0.,0.,.81 if i==2 else 0.)
	game.focus = Vector3(.36,1.,6.23)
	game.yaw = PI-.18
	game.pitch = .16
	game.distance = 3.36
	game.update_view()

func staged(c,manifest: Array) -> Array:
	if hint>=0 and manifest==[-1,-1]: return colors(c,hint)
	if host<0 or manifest.min()<0: return []
	var a: int = manifest[0]
	var b: int = manifest[1]
	return colors(c,a if a==b else c.orders.corridor(c,a,b))

func rule(c,city: int) -> String:
	match c.built.count(city):
		3: return c.NAMES[routes(c)[1]]+" takes one group per town. At "+c.NAMES[city]+", the stage takes the "+c.NAMES[stage(c)]+" group if a rail party also boards."
		4: return "Take two groups to "+c.NAMES[city]+" and one to the other stop."
		5: return "Take two groups to either stop and one to the other."
	return "Take two groups to either stop and one to the other. The "+c.NAMES[city]+" local takes three."

func coach_rule(c,line: int) -> String:
	if line>=Reunion.BASE: return Reunion.RULE
	if Meal.booked(line): return c.winter.breakfast.rule(c,line)
	if line==Bay.ID: return Bay.rule(c)
	if Returns.BASE<line and line<Bay.ID: return Returns.rule(c,line)
	if line==PIONEER: return pioneer_rule(c)
	if line==STORE: return c.shift.shop.spring_rule(c,c.shift.shop.owner)
	if is_relief(line): return relief_rule(c,line)
	if line in ROADS: return relay_rule(c,line)
	if line==Pass.ID: return Pass.rule(c)
	if line<0: return "Ordinary trains take one group per stop. The first host and towns with three works take two on their locals."
	if line<3: return "Ruby bench    •    Take two groups to "+c.NAMES[line]+" and one to the other stop. The local takes two."
	return c.NAMES[line]+"    •    "+rule(c,terminal(c))

func coaches(ui,c,practice: bool):
	ui.sheet.add_theme_constant_override("separation",3)
	var city := terminal(c)
	ui.heading("Spring coaches    /    "+c.NAMES[c.home]+" railway")
	ui.copy("Gold targets    •    "+("Each outing goes first." if sponsor<0 else c.NAMES[sponsor]+" keeps the double local."))
	var road := stage(c)
	var detail: Label
	var feeders: bool = c.feeders.max()>=0 and not practice
	var meals: bool = c.winter.breakfast.gifts>0 and not practice
	if meals:
		detail = ui.copy(c.winter.breakfast.rule(c,Meal.BASE+c.winter.breakfast.gifts))
		detail.custom_minimum_size = Vector2(797,72)
	elif feeders:
		detail = ui.copy(Returns.rule(c,Returns.route(c)))
		detail.custom_minimum_size = Vector2(797,72)
	elif Bay.available(c) and not practice:
		detail = ui.copy(Bay.rule(c))
		detail.custom_minimum_size = Vector2(797,72)
	elif c.plans.pioneer>=0 and not practice:
		detail = ui.copy(pioneer_rule(c))
		detail.custom_minimum_size = Vector2(797,72)
	elif licensed(c) and not practice:
		detail = ui.copy(overland_rule(c))
		detail.custom_minimum_size = Vector2(797,72)
	elif c.shift.shop.owner>=0 and not practice:
		detail = ui.copy(coach_rule(c,STORE))
		detail.custom_minimum_size.y = 72
	elif c.winter.supplied and not practice:
		detail = ui.copy(relief_rule(c))
		detail.custom_minimum_size.y = 78
	elif road>=0:
		ui.copy("Three works each. "+rule(c,city))
	elif city<0: return
	else:
		ui.copy("%d works in "%c.built.count(city)+c.NAMES[city]+" provide a third seat. "+rule(c,city))
	if practice:
		if road>=0: ui.copy("Your first two towns share the train. The third sends the stage. All locals take two groups regardless of host.")
		else: ui.copy("Try a first host to give its local a second seat. Other towns need three works for a double local and four to offer through charters.")
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in range(-1,3):
			var choice: String = "Each outing first" if i<0 else c.NAMES[i]+" first"
			var button = ui.button(row,choice,ui.chapter.board.planner.preview.bind(ui,i),ui.RED if i==sponsor else ui.INK)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif not detail:
		if c.clocks.jewels:
			ui.copy("Ruby benches take two to their town and one to the other stop.")
		else: ui.copy("The stage meets this train for the whole outing." if road>=0 else "Extra coaches stay on the chosen line for the whole outing.")
	if not detail:
		ui.copy(Pass.rule(c))
		if c.plans.links: ui.copy(relay_rule(c,road_service(c)))
	var compact := feeders or meals or Bay.available(c)
	var grid := GridContainer.new()
	grid.add_theme_constant_override("v_separation",2)
	grid.columns = 4
	ui.sheet.add_child(grid)
	for title in ["Coach assignment"]+EVENTS:
		ui.label(grid,title,16,ui.INK,true).custom_minimum_size.x = 186
	var sample = get_script().new()
	sample.sponsor = sponsor
	var regular := []
	var breakfast_pick: Button
	var best_saving := -100
	for line in coach_options(c):
		var name: String = "Breakfast car" if Meal.booked(line) else "Return bay" if line==Bay.ID else "Feeder returns" if Returns.BASE<line and line<Bay.ID else "Pioneer coach" if line==PIONEER else "Store stage" if line==STORE else "Two home" if is_relief(line) and line!=RELIEF else "Relief coach" if line==RELIEF else road_name(line) if line in ROADS else Pass.title(c) if line==Pass.ID else "Ordinary trains" if line<0 else c.NAMES[line]+(" + stage" if road>=0 else "")
		if line in range(3): name = "Ruby    /    "+c.NAMES[line]
		ui.label(grid,name,17,ui.RED if line in range(3) else ui.GREEN,true)
		for town in 3:
			sample.prepare(c,town,line)
			var n: int = sample.target
			if line<0: regular.append(n)
			var saved: int = regular[town]-n
			var caption := "%d trains"%n
			if Meal.booked(line): caption = "%d   ·   "%(town+4)+caption
			if line>Returns.BASE and line<Bay.ID and not practice: caption = "%d   ·   "%(town+1)+caption
			if saved: caption += "   (%+d)"%(-saved)
			var tint = ui.GREEN if saved>0 else ui.INK
			if practice:
				var count = ui.label(grid,caption,17,tint,true)
				count.custom_minimum_size.y = 24 if compact or c.feeders.max()>=0 else 28 if c.plans.pioneer>=0 else 32 if licensed(c) else 40
				count.tooltip_text = coach_rule(c,line)
				count.mouse_filter = Control.MOUSE_FILTER_STOP
			else:
				var offer = ui.button(grid,caption,start.bind(ui,town,line),tint)
				if Meal.booked(line) and saved>best_saving:
					breakfast_pick = offer
					best_saving = saved
				offer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if detail:
					var explain = detail.set_text.bind(coach_rule(c,line))
					offer.mouse_entered.connect(explain)
					offer.focus_entered.connect(explain)
				if detail or c.plans.links:
					offer.custom_minimum_size.y = 24 if compact else 29 if c.plans.pioneer>=0 else 32
					for state in ["normal","pressed","hover","focus","disabled"]:
						var style = offer.get_theme_stylebox(state)
						style.content_margin_top = 1 if compact else 2 if c.plans.pioneer>=0 else 3
						style.content_margin_bottom = style.content_margin_top
	if breakfast_pick: breakfast_pick.name = "BreakfastPick"
	if city>=0:
		if practice and c.plans.pioneer>=0: ui.copy(pioneer_rule(c))
		elif practice: ui.copy("Green counts save trains. A fifth work lets either stop take the pair. A sixth also gives the local three seats." if road<0 else "Green counts save trains over ordinary service.")
		elif meals: ui.copy("4–6 book the breakfast car. Green counts save trains. Hover or focus to compare.")
		elif feeders: ui.copy("Select a count to book. Green saves trains. Press 1, 2 or 3 to book a feeder return.")
		elif detail: ui.copy("Hover or focus a count to compare coaches. Green saves trains. Select to book.")
		else: ui.copy("Green saves trains. Choose a count to book. You keep earned gold.")
	var controls := HBoxContainer.new()
	ui.sheet.add_child(controls)
	if c.built.size()==9:
		ui.button(controls,"T    "+Special.TITLES[Special.kind(c)]+" special",ui.open.bind("special_forecast" if practice else "town_special"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if practice and c.plans.pioneer>=0:
		ui.button(controls,"S    School deliveries",ui.chapter.board.planner.schools.open.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(controls,"Back to nine works",ui.open.bind("works_plan"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	ui.button(controls,"Back to nine works" if practice else "Back to outings",ui.open.bind("works_plan" if practice else "excursions"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
