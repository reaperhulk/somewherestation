extends RefCounted

# A railway has one home and two neighbours. Each act funds two
# neighbouring works and one home work. Only nine of fifteen can coexist.
const LINES := ["west","east","bend","limited","canyon","flyer"]
const MASK := [1,2,4,3,5,6]
const KEYS := [0,4,8,1,2,5]
const NAMES := ["Red Bluff","Cottonwood","Silver Bend","Valley Limited","Canyon Mail","Orchard Flyer"]
const GOODS := ["iron","food","hands"]
const HOMES := ["Iron road","Orchard road","Traveling company"]
const RULES := [
	"Load steel at Red Bluff alone. On the next two-stop run, unload 3 extra supplies at each stop.",
	"Pick fruit at Cottonwood alone. The next train away from the orchard earns 4 extra supplies per stop.",
	"Visit all three towns on different single-stop trains in any order. Every full tour brings 4 of each supply."
]
const WORKS := [
	["Switch forge","Foundry school","Steel viaduct","Western terminal","Engine works","Canyon exchange"],
	["Packing shed","Ice house","Market garden","Fruit express","Seed bank","Valley granary"],
	["Hiring hall","Traveling stage","Opera house","Choir school","Players’ hotel","Grand theatre"]
]
const STORY := [
	["Marta straightens a bent point with the first bar off the hearth.","Edith prints a handbook for a dozen young machinists.","Marta pins the last span above the flood line.","The night crew can change trains without walking the grade.","An engine leaves Red Bluff with a builder’s plate of its own.","Every valley shop now takes orders from the canyon."],
	["Inés grades the first apples under a roof of split pine.","Ice cut last winter keeps the August crop cool.","The pupils grow supper for the crews in the school yard.","The morning harvest makes the evening market.","Inés saves a jar of seeds from each family plot.","Even in lean winters, the mill can feed all three towns."],
	["Mr. Bell finds two fiddlers among the track hands.","The stage folds into the baggage car between shows.","The school choir opens a season of sold-out houses.","Mrs. Reed writes parts for every child in her class.","Touring players leave their trunks in town for the winter.","For the first time, the whole valley fits under one roof."]
]
const PERKS := ["Single stop here +1","Two-stop trains here +1","Other single stops send 1 here","All stops here +1","All two-stop trains bring 1 here","All trains bring 1 here"]
const PRICES := [[5,2,2],[3,6,3],[5,4,6],[7,6,4],[5,8,6],[7,6,9],[9,8,7],[7,10,9],[9,9,11]]
const ENDINGS := ["The golden spike","The harvest supper","One last encore"]
const FINISH := [
	"The tools go back into the tender. Beneath the last spike Marta has tucked the survey from your first day.",
	"Every table on the platform is full. Inés keeps the last two seats for the driver and the fireman.",
	"The whistle answers Mr. Bell across the water. Three towns sing their own verses over the same refrain."
]
const Builders = preload("res://builders_train.gd")
var builders := [-1,-1,-1]
var connections := preload("res://mesa_connections.gd").new()
var cable := preload("res://mesa_freight.gd").new()
var peddler := preload("res://peddler.gd").new()
var workshop_load := []
var first := preload("res://first_work.gd").new()
var yard := preload("res://transfer_yard.gd").new()
var market := preload("res://market_rows.gd").new()
var iron := preload("res://iron_works.gd").new()
var orders := preload("res://work_orders.gd").new()
var shift := preload("res://founders_shift.gd").new()
var outings := preload("res://excursions.gd").new()
var dispatcher := preload("res://seasonal_crew.gd").new()
var midnight := preload("res://midnight_wire.gd").new()
var mail := preload("res://autumn_mail.gd").new()
var coach := preload("res://last_coach.gd").new()
var markets := preload("res://market_days.gd").new()
var ditch := preload("res://acequia.gd").new()
var water := preload("res://water_trains.gd").new()
var winter := preload("res://winter_freight.gd").new()
var clocks := preload("res://town_clocks.gd").new()
var tour := preload("res://closing_tour.gd").new()
var troupe := preload("res://traveling_company.gd").new()
var letters := preload("res://platform_letters.gd").new()
var plans := preload("res://town_plans.gd").new()
var home := -1
const Contract = preload("res://home_contract.gd")
var contract := false
var contract_source := -1
var contract_round := 0
var stock := [0,0,0]
var built := []
var charge := 0
var finale := 0
var report := ""

func eligible(s, town: int) -> bool:
	return home<0 and town in range(3) and s.stamps[town]>=2

func found(s,town: int) -> bool:
	if not eligible(s,town): return false
	home = town
	if s.first_load>=0: preload("res://first_load.gd").unload(self,s.first_load)
	report = HOMES[home]+" founded"
	return true

func options() -> Array:
	if home<0 or built.size()>=9: return []
	if built.size()%3==2: return [home]
	var rivals := [(home+1)%3,(home+2)%3]
	for town in rivals.duplicate():
		if built.count(town)>=6: rivals.erase(town)
	return rivals

func name_for(town: int) -> String:
	return WORKS[town][built.count(town)]

func price(town: int) -> Array:
	var base: Array = PRICES[built.size()]
	var cost := [0,0,0]
	# The chosen town always supplies the largest share.
	cost[town] = base.max()
	cost[(town+1)%3] = base.min()
	cost[(town+2)%3] = base[0]+base[1]+base[2]-base.max()-base.min()
	return cost

func needs_fair(s) -> bool:
	return built.size()>=3 and not s.fair.opened

# Keep the offer, never a cached price. A pin can guide the railway
# but cannot authorize a purchase or change the standard bill.
var bid_pin := []

func pin_bill(data):
	if not data is Array or data.size()!=4 or not built or built.size()>=9: return
	if not data.all(func(n): return n is int): return
	if data[0]!=built.size() or data[1]!=goal() or data[2] not in range(6): return
	if Bids.bill(self,goal(),data[2],data[3]): bid_pin = data.duplicate()

func planned_price(town: int) -> Array:
	if bid_pin and town==bid_pin[1]: return Bids.bill(self,town,bid_pin[2],bid_pin[3])
	return price(town)

func missing(town: int) -> Array:
	var need := planned_price(town)
	for i in 3: need[i] = maxi(0,need[i]-stock[i])
	return need

func needs_job(town: int) -> bool:
	return built.count(town)%2==0

const Bids = preload("res://works_bids.gd")

func invest(s,town: int,job=null,source := -1,units := 0) -> bool:
	if not s.celebrated or town not in options() or needs_fair(s): return false
	var cost := Bids.bill(self,town,source,units)
	if not cost or Bids.need(self,cost).max(): return false
	if needs_job(town) and (not job or job.town!=town or job.stage!=built.count(town)/2 or not job.solved()): return false
	for i in 3: stock[i] -= cost[i]
	bid_pin.clear()
	report = name_for(town)+" opened"
	opening.clear()
	if sites: sites[built.size()] = town
	var reserved: bool = built.size()==1 and goal()==town and shift.future>=0
	built.append(town)
	shift.clear()
	if reserved:
		shift.ticket = shift.future
		report += "    •    Wagon reserved    /    "+NAMES[shift.next(self)]
	shift.future = -1
	peddler.clear()
	if built.size()<9 and built.count(town)==2: report += "    •    Council → Peddler trains"
	if built.size()<9 and built.count(town)==2 and plans.stage_line(town)>=0:
		report += "    •    "+plans.stage_note(self,plans.stage_line(town))
	if town==plans.loan_from and built.count(town)==3: report += "    •    Winter bay moves six wagons    •    Two spring seats"
	if built.size()==1:
		if first.apprentices&(1<<town):
			first.assign(self,home)
			first.seals = first.trained_seals(town,home)
			report += "    •    "+(first.UNLOCK[town] if first.paired(self) else NAMES[home]+" crew qualified")
		else: report += "    •    Council → "+first.TITLES[town]+" to choose a destination"
		first.apprentices = 0
		first.both_crews = 0
	if Builders.open_run(self): report += "    •    B    Builders’ train before the home opening"
	if built.size()==9:
		sites.clear()
		yard.origin = -1
		tour.feeders = feeders.duplicate()
		for i in 3: tour.linked[i] = orders.sent[i].size()
	focus = sites[built.size()] if sites else -1
	if partnership:
		if built.size()==1 and town==partnership[0] and (not sites or sites[1]==partnership[1]):
			Pair.install(self,partnership)
		partnership = []
	return true

func itinerary() -> Array:
	var partner: int = built[0] if built.count(built[0])>=3 else 3-home-built[0]
	var other := 3-home-partner
	match home:
		0: return [0,partner+2,0,other+2]
		1: return [1,4,1,partner]
	return [partner,other,2,5,2]

func finished() -> bool:
	return built.size()==9 and (finale>=itinerary().size() if tour.legacy else tour.cursor==[9,9])

func power() -> String:
	match home:
		0: return "Steel aboard • run two stops" if charge else "Load steel at Red Bluff"+(" or "+NAMES[iron.sponsor(iron.fitted[1])] if iron.fitted[1]>=0 else "")
		1: return "Fruit aboard • leave the orchard" if charge else "Pick fruit at Cottonwood"
		2:
			var places := []
			for i in 3:
				if not charge&(1<<i): places.append(NAMES[i])
			return "Tour left • "+", ".join(places)
	return ""

static func quantities(values: Array) -> String:
	var words := []
	for i in 3:
		if values[i]: words.append("%d %s"%[values[i],"hand" if i==2 and values[i]==1 else GOODS[i]])
	return "  ·  ".join(words) if words else "Ready"

# Quotes and settlement use the identical route calculation. A ticket
# without a platform call cannot collect supplies from that town.
func winter_crew(line: int) -> bool:
	return letters.crew(line) or yard.crew(self,line) or plans.roadside_crew(line)

func visit_mask(line: int,early := false) -> int:
	if early and home==2 and line==4: return MASK[line]
	return MASK[line] if line<3 else troupe.road.credit(self,line)

func contracted_supplier(line: int) -> int:
	if not contract or built.size()>=9: return -1
	var town := Contract.supplier(self)
	return town if line==Contract.line_for(town) else -1

var feeders := [-1,-1,-1]

func feeder_load(source: int) -> int:
	return 3 if built.count(source)>=4 else 2

func yield_for(line: int,early := false) -> Array:
	var cargo := letters.bonus(line-3) if line>=3 else [0,0,0]
	if home==1 and market.trees and line in [3,5]:
		var crates := market.goods(self,market.water,line)
		for i in 3: cargo[i] += crates[i]
	if home==0 and line in [1,2] and iron.steel(line):
		cargo[0] += iron.rate(self,iron.fitted[1])
	if line>=3:
		var links := orders.bonus(self,line)
		for i in 3: cargo[i] += links[i]
	var source := contracted_supplier(line)
	if source>=0:
		cargo[source] += Contract.rate(self,source)
	var mask: int = MASK[line]
	var single := line<3
	for i in 3:
		var rank := built.count(i)
		if single and feeders[i]==line: cargo[i] += feeder_load(i)
		if mask&(1<<i):
			cargo[i] += 2 if single else 1
			if rank>=1 and single: cargo[i] += 1
			if rank>=2 and not single: cargo[i] += 1
			if rank>=4: cargo[i] += 1
			if home==0 and charge and not single: cargo[i] += 3
			if home==1 and charge and not mask&2: cargo[i] += 4
		elif rank>=3 and single: cargo[i] += 1
		if rank>=5 and not single: cargo[i] += 1
		if rank>=6: cargo[i] += 1
		if home==2 and (charge|visit_mask(line,early))==7: cargo[i] += 4+troupe.bonus(i)
	if first.active(self):
		var extra := first.bonus(self,line)
		for i in 3: cargo[i] += extra[i]
	shift.apply(self,line,cargo)
	yard.apply(self,line,cargo)
	plans.apply(self,line,cargo)
	var extra_source := plans.pioneer_source(self,line)
	if extra_source>=0: cargo[extra_source] += plans.pioneer_units(self,extra_source)
	if plans.stage_source(line)>=0:
		var stage := plans.stage_load(self,line)
		for i in 3: cargo[i] += stage[i]
	return cargo

func arrive(s, train: String, notes: Array,early := false):
	workshop_load = []
	tour.aboard = []
	coach.aboard = []
	coach.shuttle.leg = []
	coach.lender = -1
	var line := LINES.find(train)
	if morning and early:
		if morning.front()==line:
			morning.pop_front()
			if morning_orders:
				morning_orders.pop_front()
				if not (0 in morning_orders or 1 in morning_orders): morning_orders.clear()
		else:
			morning.clear()
			morning_orders.clear()
	if home==2 and s.celebrated: troupe.arrive(self,line,notes)
	if finished():
		clocks.arrive(self,line,notes)
		var hold := winter.freight_only(line)
		winter.arrive(self,line,notes)
		if hold: outings.clear_coach()
		else: outings.arrive(self,line,notes)
		if outings.host<0: winter.held = 0
		water.arrive(self,line,notes)
		coach.arrive(self,line,notes)
		markets.arrive(self,line,notes)
		ditch.arrive(self,line,notes)
		mail.arrive(self,line,notes)
		return
	outings.clear_coach()
	if home<0: return
	if line<0: return
	if built.size()==9:
		if not tour.legacy:
			if tour.arrive(self,line):
				finale = tour.runs.size()
				notes.append(report)
			return
		if line!=itinerary()[finale]: return
		finale += 1
		report = ENDINGS[home]+"    "+str(finale)+" / "+str(itinerary().size())
	else:
		var gain := yield_for(line,early)
		var stage := plans.stage_note(self,line)
		if stage: notes.append(stage)
		var opening_load := plans.pioneer_note(self,line)
		if opening_load: notes.append(opening_load)
		var receiving := plans.destination(line)
		var contest := plans.host<0
		if first.active(self):
			var extra := first.bonus(self,line)
			if extra.max(): workshop_load = extra
		peddler.arrive(s,line,gain,notes)
		shift.arrive(self,line,notes)
		first.arrive(self,line)
		yard.arrive(self,line,notes)
		plans.arrive(self,line,notes)
		for i in 3: stock[i] += gain[i]
		if home==0:
			if iron.steel(line) or (early and line==3 and not charge): charge = 1
			elif line>=3: charge = 0
		if home==1:
			if market.loads(line): charge = 1
			elif not MASK[line]&2: charge = 0
		if home==2:
			charge |= visit_mask(line,early)
			if charge==7: charge = 0
		if opening:
			if not missing(goal()).max(): opening.clear()
			elif s.celebrated:
				if opening.front()==line: opening.pop_front()
				else: opening.clear()
		report = NAMES[line]+"  +  "+quantities(gain)
		var desk := "Orders" if built else "Compare works"
		if contest and receiving>=0:
			report = NAMES[receiving]+(" won the clock" if plans.host>=0 else "    •    Clock delivery 1 of 2")+"    /    "+desk
			if plans.loaded: report = NAMES[receiving]+" reloaded    •    Repeat for the clock or switch towns"
		elif plans.partner>=0 and plans.host<0 and plans.loaded:
			report = "Freight aboard    •    "+desk+" → Run for the clock"
	notes.append(report)

func pack() -> Array:
	return [home,stock,built,charge,finale,report,focus]

func restore(s, data: Variant):
	if not data is Array or data.size()!=7 or not data[0] is int or not eligible(s,data[0]): return
	if not s.integers(data[1],3,0) or data[1].max()>s.day*10: return
	if not data[2] is Array or data[2].size()>9 or (data[2] and not s.celebrated): return
	if not data[3] is int or data[3] not in range(7 if data[0]==2 else 2): return
	if not data[4] is int or data[4]<0 or not data[5] is String or data[5].length()>160: return
	home = data[0]
	for i in data[2]:
		if not i is int or i not in options():
			built.clear()
			home = -1
			return
		built.append(i)
	if data[4] and built.size()==9: finale = mini(data[4],itinerary().size())
	stock = data[1].duplicate()
	charge = data[3]
	report = data[5]
	if data[6] is int and data[6] in options(): focus = data[6]

var sites := []

func prioritize(town: int):
	if town not in options(): return
	if goal()!=town:
		bid_pin.clear()
		shift.future = -1
		partnership = []
		opening.clear()
		morning.clear()
		morning_orders.clear()
	focus = town
	if sites: sites[built.size()] = town

func restore_sites(data):
	if home<0 or built.size()>=9 or not data is Array or data.size()!=9: return
	for i in 9:
		if not data[i] is int or data[i] not in range(3) or (data[i]==home)!=(i%3==2): return
		if i<built.size() and data[i]!=built[i]: return
	if data[built.size()]!=goal(): return
	sites = data.duplicate()

const Pair = preload("res://opening_pair.gd")
var partnership := []
var opening := []
var morning := []
var morning_orders := []
var held_supply := -1

func held_label() -> String:
	if held_supply<0: return ""
	return "Gold at "+NAMES[held_supply]+"    /    +1 "+("hand" if held_supply==2 else GOODS[held_supply])
var focus := -1

func goal() -> int:
	var choices := options()
	if not choices: return -1
	return focus if focus in choices else choices[0]

func pair_for(s,line: int) -> int:
	var key: int = KEYS[line]
	if line<3 or s.fair.opened: return key
	var p := key/3
	var f := key%3
	# Carry the guests of an open venue and building supplies for its neighbour.
	if s.fair.loads[p]<s.fair.loads[f] or (s.fair.built[f] and s.fair.guests[f]<2 and not s.fair.built[p]): return f*3+p
	return key

func score(s,line: int,shortage := []) -> int:
	var key := pair_for(s,line)
	var value := 0
	if not s.fair.opened:
		if s.fair.loads[key%3]<2: value += 3
		if s.fair.built[key/3] and s.fair.guests[key/3]<2: value += 3
		if needs_fair(s): value *= 20
	var need := missing(goal()) if shortage.is_empty() else shortage
	var gain := yield_for(line)
	if plans.picks_up(line) and not plans.loaded: value += 4
	# A pickup and a home charge together score ten. They must never
	# outrank completing the bill, or the two can alternate forever.
	var completes: bool = need.max()>0
	for i in 3:
		value += mini(need[i],gain[i])*4
		if gain[i]<need[i]: completes = false
	if completes and not needs_fair(s): value += 11
	if home==0 and not charge and iron.steel(line): value += 6
	if home==1 and not charge and market.loads(line): value += 6
	if home==2 and visit_mask(line)&~charge: value += 6
	return value

func suggestions(s,shortage := []) -> Array:
	if built.size()==9:
		if finished(): return []
		return [itinerary()[finale]] if tour.legacy else tour.choices(self)
	var ranks := []
	for i in 6: ranks.append(score(s,i,shortage))
	var preferred := ranks.find(ranks.max())
	if shift.next(self)>=0: preferred = shift.next(self)
	if plans.target>=0 and plans.partner>=0 and plans.host<0:
		preferred = plans.route_to(plans.target).front()
	if opening: preferred = opening.front()
	if home==1 and market.plan: preferred = market.plan.front()
	if home==2 and troupe.road.plan:
		preferred = troupe.road.line_for(self,troupe.road.plan.front())
	ranks[preferred] = -1
	return [preferred,ranks.find(ranks.max())]

func season_title() -> String:
	if clocks.active>=0: return "Noon bells    •    "+clocks.TITLES[clocks.active] if clocks.awards!=7 else "Noon bells    •    Sunday concert"
	if winter.job>=0 and outings.host>=0:
		return winter.TARGETS[winter.job]+"    +    "+outings.EVENTS[outings.host]
	if winter.job>=0: return winter.TARGETS[winter.job]+"    •    %d trains planned"%winter.plan.size()
	if outings.host>=0 and outings.plan.steps: return outings.EVENTS[outings.host]+"    •    %d planned"%outings.plan.steps.size()
	if outings.host>=0: return outings.EVENTS[outings.host]+"    •    %d trains run"%outings.history.size()
	if water.job>=0: return water.JOBS[water.job]
	if mail.job>=0: return mail.JOBS[mail.job]
	if markets.available(self):
		if markets.job>=12: return "Valley Hospital    •    "+markets.DAYS[markets.job]
		if markets.job>=6: return "Founders’ Week    •    "+markets.DAYS[markets.job]
		if markets.job>=0: return "Market days    •    "+markets.DAYS[markets.job]
		if not 0 in markets.best: return "The Sunday book    •    "+markets.Register.next(markets)
		return "Market days    •    %d of 6"%(6-markets.best.count(0))
	if coach.available(self):
		if coach.job>=0: return "Last coach    •    "+coach.TITLES[coach.job]
		return "Last coach    •    %d of 6 evenings"%(6-coach.best.count(0))
	if midnight.available(self) and ditch.unlocked(self):
		if ditch.job>=0: return ditch.title(ditch.job)
		return "The acequia    •    %d of 9 projects"%ditch.count()
	if midnight.available(self): return "Midnight wire    •    %d of 9 lamps"%midnight.visits.size()
	if mail.delivered.size()==3: return "Spring excursions    •    %d of 3 for Midnight wire"%outings.count()
	if mail.unlocked(self): return "Autumn mail    •    %d of 3"%mail.delivered.size()
	if water.available(self): return "Summer water    •    %d of 3"%water.served.size()
	if winter.supplied.size()==3: return "Spring excursions    •    One outing opens summer"
	return "Winter freight    •    %d of 3 supplied"%winter.supplied.size()
