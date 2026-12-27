extends RefCounted

const PAIRS := [[0,1],[0,2],[1,2]]
const TARGETS := ["Snow fences","Winter pantry","Benefit concert"]
const LOADS := [
	["Rails","Posts","Rope"],
	["Stoves","Flour","Blankets"],
	["Lamps","Cider","Costumes"]
]
const LETTERS := [
	"Marta sets the last post before the first drift. The morning mail makes it over the pass.",
	"Inés fills the school pantry. There’s enough flour to bake for every section crew until spring.",
	"Mr. Bell saves three seats in the front row. Tonight’s tickets buy coal for the clinic."
]
var breakfast := preload("res://school_breakfast.gd").new()
var tin := preload("res://tin_puzzles.gd").new()
var trials := preload("res://express_trials.gd").new()
const Snow = preload("res://snow_train.gd")
var snow := -1
var supplied := []
var preferred := []
var volunteer := -1
var job := -1
var tracks := []
# Track identities separately so identical freight still shares a solver state.
var ids := range(9)
var plan := []
# One bit per departure. A shunt consumes its slot without picking up riders.
var held := 0

var runs := 0
var credit := false
var engine_used := false
var star_used := false
var loading_stops := 0
const Guide = preload("res://engine_route.gd")
var reach := 0
var trade_stops := [0,0,0]
var clock_used := false
var reserve_gold := false
var workshop_used := false
const PACT := 3 # Fourth workshop action, after the three town indices.
var pact_partner := -1
const STORE := 4
var store_slots := []
const STAGE := 5 # One action per licensed line, in timetable order.
var stage_swaps := {}
const REUNION := 15
var reunion := []
const RELAY := 16 # Front one, front two, whole row.
var relay := []
const SISTERS := 19
const SIX := 20
var sister_line := -1
var sister_slots := []

# Each pair is exchanged in both the freight and numbered wagon previews.
func fit_sisters(c):
	sister_slots.clear()
	if sister_line not in range(3,6): return
	var towns: Array = PAIRS[sister_line-3]
	var a: int = towns[0]
	var b: int = towns[1]
	sister_slots = [offsets[a],offsets[b]+sizes[b]-1,offsets[b],offsets[a]+sizes[a]-1]
	if c.built.count(a)>=3 and c.built.count(b)>=3:
		sister_slots.append_array([offsets[a]+1,offsets[b]+1])

func sister_route(c,action := SISTERS) -> String:
	var towns: Array = PAIRS[sister_line-3]
	return c.NAMES[towns[0]]+" ↔ "+c.NAMES[towns[1]]+("    /    Swap ends and second wagons" if action==SIX else "    /    Each front for the opposite rear")

# Pair each home slot with one of the last three places in the large
# town. The same exchanges operate on cargo and individual wagon tags.
const PAIRING := [[0,1,2],[2,1,0],[1,2,0]]
const EXCHANGE := ["in order","in reverse","middle, last, first"]
const BAY := 13
const DOUBLE_BAY := 14
var bay := []
var paired_bay := false
const TEAMSTERS := 12
var teamsters := -1
const BUILDERS := 11
var builders := []
# A permutation of recruitment rounds. Only the unserved suffix can change.
var roster := [0,1,2]

func restore_roster(data):
	if data is Array and data.size()==3 and data.all(func(i): return i is int) and [0,1,2].all(func(i): return i in data):
		roster = data.duplicate()

func can_assign(c) -> bool:
	if job>=0 or not c.finished(): return false
	for i in roster.slice(supplied.size()):
		if c.Builders.route(c,i,c.builders[i]): return true
	return false

func assign(c,town: int,round_id: int) -> bool:
	var stage := supplied.size()
	if not can_assign(c) or roster.find(round_id)<stage or town not in range(3) or town in supplied: return false
	roster[roster.find(round_id)] = roster[stage]
	roster[stage] = round_id
	return begin(c,town)

# Without a workplace the short siding stays clear for a mule team.
# The first relief delivery brings the harness. No new save flag needed.
func team_route(c) -> String:
	return c.NAMES[teamsters]+" both for "+c.NAMES[sizes.find(4)]+" middle two"

func builders_route(c) -> String:
	return c.NAMES[builders[0]]+" front two for "+c.NAMES[builders[1]]+" rear two"

# Keep positions rather than cargo here. The solver, wagon tags and
# delivery all have to make precisely the same two exchanges.
func fit_stage(c):
	stage_swaps.clear()
	if not c.plans.driver_badges or sizes.size()!=3: return
	for line in 6:
		if not c.plans.driver_badges & (1<<line): continue
		var town: int = c.plans.stage_source(line)
		if town<0: continue
		var rear: int = offsets[town]+sizes[town]-1
		if line<3:
			stage_swaps[STAGE+line] = [rear-1,offsets[line],rear,offsets[line]+1]
		else:
			var pair: Array = PAIRS[line-3]
			stage_swaps[STAGE+line] = [offsets[town],goal.rfind(pair[0]),rear,goal.rfind(pair[1])]

func stage_route(c,action: int) -> String:
	var line := action-STAGE
	var town: String = c.NAMES[c.plans.stage_source(line)]
	if line<3: return town+" last 2 for "+c.NAMES[line]+" first 2"
	var pair: Array = PAIRS[line-3]
	return town+" front for "+c.NAMES[pair[0]]+" rear    /    "+town+" rear for "+c.NAMES[pair[1]]+" rear"


func fit_reunion(c):
	reunion = []
	relay = []
	var r = c.tour.reunions
	if r.balanced(c) and not r.missing_crews(c):
		relay = [c.home,c.built[0],3-c.home-c.built[0]]
	if c.tour.charter_record and r.earned&r.crew_slots(c):
		reunion = [r.crew_town(c),c.home]

func relay_route(c) -> String:
	return c.NAMES[relay[0]]+" → "+c.NAMES[relay[1]]+" → "+c.NAMES[relay[2]]+" → back"

func reunion_route(c) -> String:
	return c.NAMES[reunion[1]]+" trades all three for "+c.NAMES[reunion[0]]+"’s rear three    •    "+EXCHANGE[reunion[0]]

func fit_bay(c):
	bay = []
	paired_bay = false
	var sender: int = c.plans.loan_from
	var lender: int = c.plans.partner
	if sender<0 or lender<0 or sender==lender: return
	bay = [sender,lender,3-sender-lender]
	paired_bay = c.built.count(sender)>=3

func bay_route(c) -> String:
	return c.NAMES[bay[0]]+" rear → "+c.NAMES[bay[1]]+" front → "+c.NAMES[bay[2]]+" rear → back"

func fit_store(c):
	var shop = c.shift.shop
	store_slots = shop.winter_slots(c,shop.owner) if shop.owner>=0 else []

func store_route(c) -> String:
	return c.shift.shop.itinerary(c,store_slots)+" → back"

func workshop_options() -> Array:
	var options := [0,1,2]
	if pact_partner>=0: options.append(PACT)
	if store_slots: options.append(STORE)
	options.append_array(stage_swaps.keys())
	if builders: options.append(BUILDERS)
	if teamsters>=0: options.append(TEAMSTERS)
	if bay: options.append(BAY)
	if paired_bay: options.append(DOUBLE_BAY)
	if reunion: options.append(REUNION)
	if relay: options.append_array([RELAY,RELAY+1,RELAY+2])
	if sister_slots: options.append(SISTERS)
	if sister_slots.size()==6: options.append(SIX)
	return options
var sizes := []
var goal := []
var distances := {}
var starts := []
var offsets := []

func freight_only(line: int) -> bool:
	return held&1 and plan and plan.front()==line

func pack() -> Array:
	var data := [supplied,job,tracks,plan,runs,credit,held]
	if reserve_gold and credit and job>=0: return data+[engine_used,clock_used,workshop_used,true]
	if engine_used or clock_used or workshop_used: data.append(engine_used)
	if clock_used or workshop_used: data.append(clock_used)
	if workshop_used: data.append(true)
	return data

func fee(passenger: int,freight: int) -> int:
	if not freight in supplied: return 0
	if passenger==freight or passenger not in supplied: return 2
	return trials.premium() if supplied.find(passenger)<2 and supplied.find(freight)<2 else 5

func width(line: int) -> int:
	if line<3: return 1
	var pair: Array = PAIRS[line-3]
	return 2 if pair[0] in supplied and pair[1] in supplied else 1

# A local takes the lead wagon to the rear. Through trains exchange
# the leads in order. The inverse local move is only for the route search.
func step(at: Array,line: int,backward := false) -> Array:
	var out := at.duplicate()
	if line<3:
		var first: int = offsets[line]
		var last: int = first+sizes[line]-1
		if backward: out.insert(first,out.pop_at(last))
		else: out.insert(last,out.pop_at(first))
	else:
		var pair: Array = PAIRS[line-3]
		for i in width(line):
			var a: int = offsets[pair[0]]+i
			var b: int = offsets[pair[1]]+i
			out[a] = at[b]
			out[b] = at[a]
	return out

# Reverse breadth-first search. Every position offered to a player has
# a way home, including after a non-optimal departure. At most 1680 states.
static func wagons(works: int) -> int:
	return 2+int(works>=2)+int(works>=5)

func prepare(c):
	sizes.clear()
	offsets.clear()
	goal.clear()
	for town in 3:
		var works: int = c.built.count(town)
		offsets.append(goal.size())
		sizes.append(wagons(works))
		for i in sizes[town]: goal.append(town)
	teamsters = -1
	for town in supplied:
		if town not in c.built and 4 in sizes: teamsters = town
	fit_engine(c)
	fit_stage(c)
	fit_bay(c)
	fit_sisters(c)
	fit_reunion(c)
	var stage := supplied.size()
	builders = c.Builders.route(c,roster[stage],c.builders[roster[stage]]) if stage<3 else []
	prices.clear()
	distances.clear()
	distances[goal] = 0
	var queue := [goal]
	var index := 0
	var depth := 5+2*supplied.size()
	starts.clear()
	while index<queue.size():
		var at: Array = queue[index]
		index += 1
		var n: int = distances[at]
		if n==depth: starts.append(at)
		for line in 6:
			var previous := step(at,line,true)
			if not distances.has(previous):
				distances[previous] = n+1
				queue.append(previous)
	if starts.is_empty(): starts.append(queue.back())

func begin(c,town: int) -> bool:
	if not c.finished() or job>=0 or town not in range(3) or town in supplied: return false
	job = town
	if c.plans.school_town()==town: credit = true
	pact_partner = c.peddler.partners[job]
	fit_store(c)
	engine_used = false
	star_used = false
	clock_used = false
	workshop_used = false
	reserve_gold = false
	prepare(c)
	ids = range(9)
	tracks = initial(c,town)
	runs = 0
	return true

# One paid departure outweighs every move on a simple path (<=1680
# positions). Break ties by moves so a free rotation never cycles.
const TRAIN := 2048
var prices := {}
var siding := -1

func tariff(partner: int):
	if partner==siding and prices.has(goal): return
	siding = partner
	prices.clear()
	if partner<0: return
	prices[goal] = 0
	var queue := [goal]
	var pending := {goal:true}
	var index := 0
	while index<queue.size():
		var at: Array = queue[index]
		index += 1
		pending.erase(at)
		for line in 6:
			var before := step(at,line,true)
			var value: int = prices[at]+1+(0 if line==partner else TRAIN)
			if prices.get(before,2147483647)<=value: continue
			prices[before] = value
			if not pending.has(before):
				queue.append(before)
				pending[before] = true

func economical(at: Array) -> int:
	for line in 6:
		if prices[step(at,line)]+1+(0 if line==siding else TRAIN)==prices[at]: return line
	return -1

func initial(c,town: int) -> Array:
	var seed_index: int = town+3*c.home
	for i in c.built: seed_index = seed_index*3+i
	for i in supplied: seed_index = seed_index*3+i
	if snow>=0 and not supplied: return Snow.rescue(self,c,town,seed_index)
	var load: Array = starts[seed_index%starts.size()].duplicate()
	return Snow.sort_load(self,load,snow) if snow>=0 else load

func preview() -> Array:
	var at := tracks
	for line in plan: at = step(at,line)
	return at

func legal(at: Array,line: int) -> bool:
	if job<0 or at==goal or line not in range(6): return false
	var after := step(at,line)
	return after!=at and distances.has(after)

func suggest(at: Array) -> int:
	for line in 6:
		if distances.get(step(at,line),999)<distances[at]: return line
	return -1

# Partner locals can run in the yard only if no excursion group boards.
# Return indices so the preview and the dispatcher agree even after a hold.
func switches(c,use_credits := false) -> Array:
	var result := []
	if c.plans.partner<0 and not use_credits: return result
	var saved := credit
	var state := tracks
	var o = c.outings
	var pos: Array = o.at if o.host>=0 else o.END
	for i in plan.size():
		var line: int = plan[i]
		var seats: Array = [] if pos==o.END or held&(1<<i) else o.riders(c,pos,line)
		if use_credits:
			var after := step(state,line)
			if not seats and line<3 and (saved or line==c.plans.partner):
				result.append(i)
				if line!=c.plans.partner: saved = false
			elif earns_shunt(o,line,seats.size(),state,after): saved = true
			state = after
		elif not seats and line==c.plans.partner: result.append(i)
		if seats: pos = o.step(pos,seats)
	return result

# A held departure still carries the fiddler, but never a full coach.
func earns_shunt(o,line: int,groups: int,before: Array,after: Array) -> bool:
	if supplied.size()>=2 and after==goal: return false
	if verse==3 and line==fiddle_line: return true
	return groups==3 and o.charter==o.Special.ID and distances[after]<distances[before]

# Among shortest yard plans preserve the outing target, then minimize
# departures (freight moves minus free shunts plus remaining rides).
# Both positions matter because identical sidings can have different riders.
func ride_cost(c,pos: Array,wanted: int) -> int:
	var o = c.outings
	if wanted: return o.cards.solve(c,o,pos,wanted)[0]
	return o.distance(c,pos)

# The last field counts full town specials during freight. A player can
# put these ahead of departure savings without losing either gold target.
func shared_hint(c,at: Array,pos: Array,cache: Dictionary,wanted := 0,full_first := false,saved := -1) -> Array:
	var o = c.outings
	if at==goal or (pos==o.END and c.plans.partner<0 and saved<0):
		var left := ride_cost(c,pos,wanted)
		return [left,left,suggest(at),false,0,0,0]
	# -1 preserves credits, 0 and 1 track the empty or full pocket.
	# Spend on the first unoccupied local. Saving it cannot buy more
	# moves and may waste the next full coach's reward.
	var key := [at,pos,wanted,full_first,saved]
	if cache.has(key): return cache[key]
	var minimum := ride_cost(c,pos,wanted)
	var best := [99,99,-1,false,99,0,0]
	for line in 6:
		var after := step(at,line)
		if distances.get(after,999)>=distances[at]: continue
		var seats: Array = o.riders(c,pos,line)
		for hold in ([false,true] if seats else [false]):
			var board: bool = seats and not hold
			var next: Array = o.step(pos,seats) if board else pos
			# Holding every remaining train always preserves the minimum.
			# Discard any pickup that makes it impossible to match.
			var remaining := wanted
			if board:
				if wanted: remaining &= ~o.cards.stamp(c,o,pos,line,seats)
				if ride_cost(c,next,remaining)!=minimum-1: continue
			var partner: bool = not board and line==c.plans.partner
			var spend := saved==1 and line<3 and not board and not partner
			var pocket := saved
			if spend: pocket = 0
			elif saved==0 and not partner and earns_shunt(o,line,seats.size() if board else 0,at,after): pocket = 1
			var tail := shared_hint(c,after,next,cache,remaining,full_first,pocket)
			var total: int = tail[0]+int(board)
			var holds: int = tail[4]+int(hold)
			var free: int = tail[5]+int(partner or spend)
			var full: int = tail[6]+int(board and seats.size()==3 and o.charter==o.Special.ID)
			if [total,-full if full_first else 0,tail[1]-free,-full,tail[1],holds]<[best[0],-best[6] if full_first else 0,best[1]-best[5],-best[6],best[1],best[4]]:
				best = [total,tail[1],line,hold,holds,free,full]
	cache[key] = best
	return best

func arrive(c,line: int,notes: Array):
	breakfast.arrive(c,line,notes)
	if verse==3 and line==fiddle_line and not credit and supplied.size()<3:
		if supplied.size()<2 or not plan or plan.front()!=line or step(tracks,line)!=goal:
			credit = true
			notes.append(c.NAMES[line]+"    •    The fiddler paid for a gold shunt.")
	if job<0 or not plan or plan.front()!=line: return
	notes.append(waybill(c).replace("\n","    •    "))
	var o = c.outings
	if not credit and not freight_only(line) and o.host>=0 and o.charter==o.Special.ID and o.riders(c,o.at,line).size()==3:
		var after := step(tracks,line)
		if earns_shunt(o,line,3,tracks,after):
			credit = true
			notes.append(o.Special.TITLES[o.special]+"    •    Full coach earned a free shunt. Press S with a local first in the yard.")
	runs += 1
	c.report = TARGETS[job]+"    •    "+c.NAMES[line]+" arrived"
	apply_move(c,notes)

func can_shunt(c) -> bool:
	return job>=0 and not plan.is_empty() and plan.front()<3 and (credit or plan.front()==c.plans.partner)

func shunt(c) -> bool:
	if not can_shunt(c) or not c.finished(): return false
	if plan.front()!=c.plans.partner: credit = false
	c.report = c.NAMES[plan.front()]+"    •    Crew moved "+loads()[0][0].to_lower()+" to the rear"
	apply_move(c,[])
	return true

func apply_move(c,notes: Array):
	held >>= 1
	ids = step(ids,plan.front())
	tracks = step(tracks,plan.pop_front())
	check_delivery(c,notes)

# A runaround track lets the switch engine bring a selected wagon to
# the head without rotating the other wagons. The first three-work town
# lends its engine once per consignment. Other moves spend a gold shunt.
static func engine_home(sites: Array) -> int:
	var counts := [0,0,0]
	for town in sites:
		counts[town] += 1
		if counts[town]==3: return town
	return -1

# A relay lets both ends borrow the same engine once per consignment.
func fit_engine(c):
	for town in 3: trade_stops[town] = c.orders.engine_sidings(c,town)
	loading_stops = c.tour.loading_stops(c.tour.freight_stars)
	reach = c.tour.relay_stops
	if reach: reach |= 1<<c.built[0]

func shared_stops() -> int:
	return reach | (trade_stops[job] if job>=0 else 0)

func engine_stops(sites: Array) -> int:
	return shared_stops() | (1<<engine_home(sites))

func engine_names(c) -> String:
	return stop_names(c,engine_stops(c.built))

func stop_names(c,mask: int) -> String:
	var towns := []
	for i in 3:
		if mask&(1<<i): towns.append(c.NAMES[i])
	return " / ".join(towns)

# Spend a fixed clock pull before a mobile loan. Keep the old order
# when the engine still has only one siding.
func use_loan(mask: int,town: int,clock: int) -> bool:
	return bool(mask&(1<<town)) and (town!=clock or mask==(1<<town))

func clock_ready(c) -> bool:
	return c.plans.host>=0 and not clock_used

func star_ready() -> bool:
	return loading_stops!=0 and not star_used

func free_pulls(c) -> int:
	return (0 if engine_used else Guide.LOAN) | (Guide.STAR if star_ready() else 0) | (Guide.CLOCK if clock_ready(c) else 0)

# Spend the more restricted crew first. Use the same rule in live play,
# route search and the timetable so the next pull stays executable.
func pull_source(left: int,stops: int,town: int,host: int) -> int:
	var loan := bool(left&Guide.LOAN and stops&(1<<town))
	var clock := bool(left&Guide.CLOCK and town==host)
	if clock and not (loan and stops==1<<town): return Guide.CLOCK
	if left&Guide.STAR and loading_stops&(1<<town):
		if not loan or (stops&loading_stops==loading_stops and stops!=loading_stops): return Guide.STAR
	return Guide.LOAN if loan else Guide.GOLD

func courtesy(c,town: int) -> bool:
	return pull_source(free_pulls(c),engine_stops(c.built),town,c.plans.host)!=Guide.GOLD

func pull_preview(c,town: int,slot: int) -> Array:
	if job<0 or plan or town not in range(3): return []
	if not (courtesy(c,town) or (credit and c.built.count(town)>=3)) or slot<=0 or slot>=sizes[town]: return []
	return front(tracks,town,slot)

func front(at: Array,town: int,slot: int) -> Array:
	var after := pull_order(at,town,slot)
	return after if after!=at and distances.has(after) else []

# Apply the exact same permutation to temporary wagon numbers in the
# preview. Only the cargo state participates in legality and route search.
func pull_order(at: Array,town: int,slot: int) -> Array:
	var after := at.duplicate()
	var first: int = offsets[town]
	var cargo = after.pop_at(first+slot)
	after.insert(first,cargo)
	return after

func pull(c,town: int,slot: int) -> bool:
	if not c.finished(): return false
	var after := pull_preview(c,town,slot)
	if not after: return false
	match pull_source(free_pulls(c),engine_stops(c.built),town,c.plans.host):
		Guide.LOAN: engine_used = true
		Guide.STAR: star_used = true
		Guide.CLOCK: clock_used = true
		_: credit = false
	ids = pull_order(ids,town,slot)
	tracks = after
	c.report = c.NAMES[town]+"    •    "+LOADS[job][tracks[offsets[town]]]+" moved to the front"
	check_delivery(c,[])
	return true

# Each first workplace keeps one crew on call for each winter delivery.
# The forge reaches past the leads, the shed trades its reserve and
# the hiring hall sends two crews to turn the rows in opposite directions.
func workshop_move(owner: int,town: int,start: Array) -> Array:
	if start==goal: return []
	var after := crew_order(owner,town,start)
	return after if after and after!=start and distances.has(after) else []

func crew_order(owner: int,town: int,start: Array) -> Array:
	if town in [SISTERS,SIX]:
		var count := 6 if town==SIX else 4
		if job<0 or sister_slots.size()<count: return []
		var out := start.duplicate()
		for i in count: out[sister_slots[i]] = start[sister_slots[i^1]]
		return out
	if town>=RELAY:
		if job<0 or not relay or town>RELAY+2: return []
		var out := start.duplicate()
		for i in 3:
			for slot in town-RELAY+1:
				out[offsets[relay[i]]+slot] = start[offsets[relay[i-1]]+slot]
		return out
	if town==REUNION:
		if job<0 or not reunion: return []
		var source: int = reunion[0]
		var swapped := start.duplicate()
		for i in 3:
			var a: int = offsets[reunion[1]]+i
			var b: int = offsets[source]+sizes[source]-3+PAIRING[source][i]
			swapped[a] = start[b]
			swapped[b] = start[a]
		return swapped
	if town in [BAY,DOUBLE_BAY]:
		if job<0 or not bay or (town==DOUBLE_BAY and not paired_bay): return []
		var width := 2 if town==DOUBLE_BAY else 1
		var a: int = offsets[bay[0]]+sizes[bay[0]]-width
		var b: int = offsets[bay[1]]
		var d: int = offsets[bay[2]]+sizes[bay[2]]-width
		var rotated := start.duplicate()
		for i in width:
			rotated[b+i] = start[a+i]
			rotated[d+i] = start[b+i]
			rotated[a+i] = start[d+i]
		return rotated
	if town in [BUILDERS,TEAMSTERS]:
		if job<0: return []
		var a: int
		var b: int
		if town==TEAMSTERS:
			if teamsters<0: return []
			a = offsets[teamsters]
			b = offsets[sizes.find(4)]+1
		else:
			if not builders: return []
			a = offsets[builders[0]]
			b = offsets[builders[1]]+sizes[builders[1]]-2
		var swapped := start.duplicate()
		for i in 2:
			swapped[a+i] = start[b+i]
			swapped[b+i] = start[a+i]
		return swapped
	if town>=STAGE:
		if job<0 or not stage_swaps.has(town): return []
		var slots: Array = stage_swaps[town]
		var swapped := start.duplicate()
		for i in 4: swapped[slots[i]] = start[slots[i^1]]
		return swapped
	if town==STORE:
		if not store_slots or job<0: return []
		var rotated := start.duplicate()
		var slots := []
		for slot in store_slots:
			slots.append(offsets[slot%3]+(sizes[slot%3]-1 if slot>=3 else 0))
		for i in 3: rotated[slots[i]] = start[slots[i-1]]
		return rotated
	if town==PACT:
		if job<0 or pact_partner<0: return []
		var rear: int = offsets[job]+sizes[job]-1
		var other: int = offsets[pact_partner]+sizes[pact_partner]-1
		if start[rear]==start[other]: return []
		var swapped := start.duplicate()
		swapped[rear] = start[other]
		swapped[other] = start[rear]
		return swapped
	if town not in range(3) or owner==town: return []
	var after := start.duplicate()
	if owner==2:
		after = step(step(start,owner),town,true)
	else:
		var a: int = offsets[owner]+(1 if owner==0 else sizes[owner]-1)
		var b: int = offsets[town]+int(owner==0)
		after[a] = start[b]
		after[b] = start[a]
	return after

func call_workshop(c,town: int) -> bool:
	if job<0 or plan or workshop_used or not c.finished(): return false
	var owner: int = c.built[0]
	var after := workshop_move(owner,town,tracks)
	if not after: return false
	ids = crew_order(owner,town,ids)
	tracks = after
	workshop_used = true
	if town in [SISTERS,SIX]: c.report = "Sister towns    •    "+sister_route(c,town)
	elif town>=RELAY: c.report = "Relay ×%d    •    "%[3*(town-RELAY+1)]+relay_route(c)
	elif town==REUNION: c.report = "Reunion    •    "+reunion_route(c)
	elif town in [BAY,DOUBLE_BAY]: c.report = ("Six wagons" if town==DOUBLE_BAY else "Three wagons")+"    •    "+bay_route(c)
	elif town==TEAMSTERS: c.report = "Teamsters    •    "+team_route(c)
	elif town==BUILDERS: c.report = "Builders    •    "+builders_route(c)
	elif town>=STAGE: c.report = "Stage crew    •    "+stage_route(c,town)
	elif town==STORE: c.report = "Store crew    •    "+store_route(c)
	elif town==PACT: c.report = c.NAMES[job]+"    •    Traded rear wagons with "+c.NAMES[pact_partner]
	else: c.report = c.WORKS[owner][0]+"    •    Moved wagons with "+c.NAMES[town]
	check_delivery(c,[])
	return true

# Explore ordinary prefixes in order of length. The existing reverse
# distance table prices every suffix after the single special move.
func workshop_route(owner: int,crews := []) -> Dictionary:
	var best := {"moves":distances[tracks],"path":[],"town":-1}
	var seen := {tracks:true}
	var options := workshop_options() if crews.is_empty() else crews
	var queue := [[tracks,[]]]
	for item in queue:
		var pos: Array = item[0]
		var path: Array = item[1]
		if path.size()>=best.moves: break
		for town in options:
			var after := workshop_move(owner,town,pos)
			if after and path.size()+distances[after]<best.moves:
				best = {"moves":path.size()+distances[after],"path":path,"town":town}
		if path.size()+1>=best.moves: continue
		for line in 6:
			var next := step(pos,line)
			if not seen.has(next) and distances.has(next) and next!=goal:
				queue.append([next,path+[line]])
				seen[next] = true
	return best

func check_delivery(c,notes: Array):
	if tracks==goal:
		engine_used = false
		star_used = false
		clock_used = false
		workshop_used = false
		reserve_gold = false
		supplied.append(job)
		if job not in c.built and supplied.size()<3:
			notes.append(c.NAMES[job]+"    •    Our siding is clear. We’ll bring the mules for the next delivery.")
		if supplied.size()==3: credit = false
		c.report = TARGETS[job]+"    •    Delivered in %d trains"%runs
		notes.append(LETTERS[job])
		if job==snow:
			notes.append(Snow.THANKS[job])
			c.report += "    •    "+Snow.HELP[job]+" on later jobs"
		job = -1
		pact_partner = -1
		tracks = []
		ids = range(9)
		distances.clear()
		prices.clear()
		starts.clear()
		runs = 0
	notes.append(c.report)

func restore_crews(c,data: Variant) -> bool:
	# A return engagement suspends the yard until the next closing night.
	if c.built.size()!=9 or not data is Array or data.size() not in range(5,12): return false
	if not data[0] is Array or data[0].size()>3: return false
	var done := []
	for town in data[0]:
		if not town is int or town not in range(3) or town in done: return false
		done.append(town)
	supplied = done
	return true

func restore(c,data: Variant,numbers: Variant = []):
	if not restore_crews(c,data): return
	credit = data.size()>=6 and data[5] is bool and data[5] and supplied.size()<3
	if not data[1] is int or data[1] not in range(3) or data[1] in supplied: return
	if not data[2] is Array or data[2].size()!=9 or not data[2].all(func(i): return i is int and i in range(3)): return
	if not data[4] is int or data[4]<0 or data[4]>1000000: return
	prepare(c)
	if data[2]==goal or not distances.has(data[2]): return
	job = data[1]
	pact_partner = c.peddler.partners[job]
	fit_store(c)
	tracks = data[2].duplicate()
	ids = range(9)
	if numbers is Array and numbers.size()==9 and numbers.all(func(i): return i is int) and ids.all(func(i): return i in numbers):
		ids = numbers.duplicate()
	runs = data[4]
	engine_used = data.size()>=8 and data[7] is bool and data[7]
	reserve_gold = data.size()==11 and credit and data[10] is bool and data[10]
	workshop_used = data.size()>=10 and data[9] is bool and data[9]
	clock_used = data.size()>=9 and data[8] is bool and data[8] and c.plans.host>=0
	if not data[3] is Array or data[3].size()>18: return
	var at := tracks
	for line in data[3]:
		if not line is int or not legal(at,line): return
		at = step(at,line)
	plan = data[3].duplicate()
	if c.outings.host>=0 and data.size()>=7 and data[6] is int and data[6]>=0 and data[6]<(1<<plan.size()):
		held = data[6]

func accept(ui,town: int):
	if begin(ui.s.council,town):
		ui.game.store_progress()
		ui.open("winter")

# Try each crew on a separate railway. A running outing keeps its own
# assignment and, when it ends, determines the sponsor for later trips.
func trade_links(c) -> bool:
	for town in 3:
		if c.orders.winter_stops(c,town): return true
	return false

func relief_targets(c) -> Array:
	var model = c.get_script().new()
	model.home = c.home
	model.built = c.built.duplicate()
	var o = model.outings
	o.sponsor = c.outings.sponsor if c.outings.sponsor>=0 else c.outings.host
	model.tour.relay_stops = c.tour.relay_stops
	model.tour.linked = c.tour.linked.duplicate()
	model.orders.sent = c.orders.sent.duplicate(true)
	var rows := []
	for base in 3:
		model.winter.supplied = [base]
		var counts := []
		for host in 3:
			o.prepare(model,host,o.relief_route(model))
			counts.append(o.target)
		rows.append(counts)
	return rows

const REWARDS := ["Snow fence","School pantry","Concert footlights"]
const LOOK := [Vector3(.72,.51,1.33),Vector3(0,.855,.876),Vector3(0,.994,1.04)]

func team_view(site,town: int) -> Vector3:
	return site.to_global(site.team.FEET[town]+Vector3(.38,.63,0))

func at_team(g) -> bool:
	for town in supplied:
		var site = g.landmarks[town]
		if site and site.team and g.focus.is_equal_approx(team_view(site,town)): return true
	return false

func team_key(g,code: int) -> bool:
	var town := viewing(g)
	if town<0: return false
	var site = g.landmarks[town]
	if g.reunion_box:
		if code==KEY_TAB: visit(g.desk,town)
		else: g.reunion_box.wind()
		return true
	if code==KEY_TAB and reunion and town==reunion[0]:
		g.leave_pantry()
		g.reunion_box = preload("res://reunion_box.gd").new()
		g.add_child(g.reunion_box)
		g.reunion_box.build(g,town)
		g.camera.attributes.dof_blur_near_distance = g.distance*.42
		return true
	if not site.team: return false
	var team = site.team
	var close: bool = g.focus.is_equal_approx(team_view(site,town))
	if code==KEY_TAB:
		if close: visit(g.desk,town)
		else:
			g.focus = team_view(site,town)
			g.distance = 2.74
			g.yaw = [-.5,PI+.27,.32][town]
			g.pitch = .212
			g.update_view()
			g.desk.instruction.text = team.NAMES[town]+"    •    Space    Offer an apple    /    Tab    "+REWARDS[town]+"    /    Return    Freight"
		return true
	if not close: return false
	if team.feed():
		site.set_process(true)
		g.desk_sound(preload("res://audio/atlas_bell.wav"),1.37)
		g.desk.instruction.text = team.TALES[town][(team.bites-1)%2]+"    •    Space    Again    /    Tab    Back"
	return true

func work_view(site,town: int) -> Vector3:
	return site.to_global(Vector3(0,.66,1.32) if site.chimes else LOOK[town])

func viewing(g) -> int:
	if not supplied or g.moving or g.follow or g.distance>7.5 or job>=0 or not g.service.council.finished(): return -1
	for town in supplied:
		var site = g.landmarks[town]
		if site and (g.focus.is_equal_approx(work_view(site,town)) or (site.team and g.focus.is_equal_approx(team_view(site,town)))): return town
	return -1

func visit(ui,town: int):
	var g = ui.game
	if town not in supplied or job>=0 or g.moving: return
	ui.close()
	g.leave_porch()
	g.reset_view()
	g.fit_works()
	fit_reunion(ui.s.council)
	var site = g.landmarks[town]
	g.focus = work_view(site,town)
	g.yaw = [.35,PI-.078,-.16][town]
	g.pitch = [.32,.242,.20][town]
	g.distance = 5.12 if site.chimes else [2.84,1.93,4.28][town]
	if town==2:
		if arrival_call:
			g.porch_music.silence()
			site.chimes.start(site,g)
		else: g.porch_music.begin(g,g.porch_music.BEND)
	g.update_view()
	ui.instruction.text = REWARDS[town]+"    •    Return    Winter freight"
	if reunion and town==reunion[0]: ui.instruction.text = "Tab    Wind-up railway    •    Return    Winter freight"
	if site.chimes: ui.instruction.text += "    /    G    Play bells"
	if site.team: ui.instruction.text += "    /    Tab    Meet "+site.team.NAMES[town]
	if town==1:
		g.pantry_dock = preload("res://pantry_dock.gd").new()
		g.pantry_dock.build(ui)

func page(ui):
	var c = ui.s.council
	if not c.finished(): return
	ui.sheet.add_theme_constant_override("separation",7)
	if job>=0:
		preload("res://winter_board.gd").new().setup(ui)
		return
	ui.heading("Winter freight    /    %d of 3 supplied"%supplied.size()+("    •    Free shunt ready" if credit else ""))
	if snow>=0:
		var note := "%s    •    +$%d on inbound freight"%[c.NAMES[snow],Snow.premium(c,snow)]
		if supplied.size()<3: note += "    •    "+Snow.HELP[snow]+" before each job when useful"
		ui.label(ui.sheet,note,16,ui.GREEN,true)
	if c.plans.partner>=0 and supplied.size()<3:
		ui.copy("Your freight partner in "+c.NAMES[c.plans.partner]+" moves local wagons free. Use S to skip the train or drive to take passengers.")
	if c.plans.host>=0 and supplied.size()<3:
		ui.copy("At noon the clock in "+c.NAMES[c.plans.host]+" clears the siding for one extra free pull per job. Press W before planning.")
	if supplied.size()>=2:
		var express: int = c.orders.corridor(c,supplied[0],supplied[1])
		ui.copy(c.NAMES[express]+" is your permanent express. Its two crews exchange two wagons and earn $%d extra per paid booking together."%trials.premium())
		if supplied.size()==3: ui.copy("The pass stayed open all winter. Other through bookings pay $5 extra and local freight pays $2 extra.")
		else: ui.copy("Finish the last delivery to earn $5 extra between the last town and either express stop.")
	elif supplied:
		ui.copy("Choose a second town to link with "+c.NAMES[supplied.front()]+". The two stops will carry mail both ways and earn an $8 express. On the last job their crews swap two wagons at a time.")
	else:
		ui.copy("Choose who gets a new loading crew first. Sort all three sidings for each delivery. The first two towns will swap two wagons at a time on the last job.")
		ui.copy("First town lends a spring relief coach and hosts the fire brigade. The first two earn an $8 express and carry mail both ways.")
	fit_reunion(c)
	for i in supplied:
		var crew: int = c.builders[roster[supplied.find(i)]]
		var signature: String = c.NAMES[crew]+" crew    •    Spring thank-you train" if crew>=0 else "Local workshop"
		if reunion and i==reunion[0]: signature = "Wind-up railway    •    "+signature
		if i not in c.built: signature = "Meet "+preload("res://mule_team.gd").NAMES[i]+"    •    "+signature
		ui.button(ui.sheet,"%d    Visit "%(7+i)+c.NAMES[i]+"    /    "+REWARDS[i]+"    •    "+signature,visit.bind(ui,i),ui.GREEN)
		if i==1:
			ui.copy(breakfast.status(c)+"    •    Visit with 8, then 1–3 to pack jam or read a thank-you note.")
			continue
		ui.copy("Our siding is clear. Press R then T on the next delivery to call our teamsters." if i not in c.built and supplied.size()<3 else LETTERS[i])
	var targets := []
	if not supplied:
		targets = relief_targets(c)
		var sponsor: int = c.outings.sponsor if c.outings.sponsor>=0 else c.outings.host
		var condition: String = "each outing first" if sponsor<0 else c.NAMES[sponsor]+" first"
		var caption := "Relief coach    /    Trains to picnic, blossoms, dance    •    "+condition
		if c.tour.relay_stops or trade_links(c): caption = "Spring trains    /    Picnic, blossoms, dance    •    Two home seats two local groups and one neighbour."
		ui.label(ui.sheet,caption,16,ui.GREEN,true)
	if can_assign(c):
		var slot: int = roster[supplied.size()]
		var crew: Array = c.Builders.route(c,slot,c.builders[slot])
		var offer: String = c.NAMES[crew.front()]+" front two for "+c.NAMES[crew.back()]+" rear two" if crew else "Local workshop only"
		ui.button(ui.sheet,"B    Assign builders    /    Compare deliveries    •    Default    /    "+offer,ui.open.bind("builder_roster"),ui.INK)
	var next := -1
	for town in preferred:
		if town not in supplied:
			next = town
			break
	var relief
	if snow>=0 and supplied.size() in [1,2]:
		relief = get_script().new()
		relief.supplied = supplied.duplicate()
		relief.snow = snow
		relief.prepare(c)
	for town in 3:
		if town not in supplied:
			var extra := ""
			if not supplied: extra = "    /    %d  ·  %d  ·  %d"%targets[town]+("    •    Triple local" if c.built.count(town)>=3 else "")
			if not supplied and c.outings.relief_links(c,town): extra += "    •    Two home → "+["Swing","Seeds","Fiddle"][town]
			if supplied.size()==1: extra = "    •    $8 express on "+c.NAMES[c.orders.corridor(c,town,supplied.front())]
			if c.peddler.partners[town]>=0: extra += "    •    Pact with "+c.NAMES[c.peddler.partners[town]]
			if c.plans.school_town()==town and not credit: extra += "    •    Free shunt"
			if town not in c.built and supplied.size()<2: extra += "    •    Teamsters for later jobs"
			if relief:
				var moves: int = relief.distances[relief.initial(c,town)]
				var saved := 5+2*supplied.size()-moves
				extra += "    •    %d move%s"%[moves,"" if moves==1 else "s"]
				if saved: extra += " (%d saved)"%saved
			var sidings: int = c.orders.winter_stops(c,town)
			if c.orders.shared_depot(c,town): extra += "\nShared depot    /    Free engine pull at any siding"
			elif sidings: extra += "\nTrade sidings    /    "+stop_names(c,sidings)
			if town==next: extra += "    ★    Planned next"
			ui.button(ui.sheet,c.NAMES[town]+"    /    "+TARGETS[town]+extra,accept.bind(ui,town),ui.RED if town==next else ui.GREEN)
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	if not supplied: ui.button(links,"N    Snow rescue",ui.open.bind("snow_train"),ui.RED)
	var stories = ui.chapter.board.planner.stories
	if stories.available(c): ui.button(links,"T    Town stories",stories.open.bind(ui),ui.RED)
	if swing_line>=0: ui.button(links,"G    Porch swing"+("    ★" if swing_ready else ""),porch.bind(ui),ui.RED)
	if fiddle_line>=0: ui.button(links,"G    Spring fiddle"+("    ★" if verse==3 else "    %d/3"%verse),stage.bind(ui),ui.RED)
	if breakfast.seed_train>=0: ui.button(links,"G    "+breakfast.garden_label(c),breakfast.garden.bind(ui),ui.RED)
	if c.plans.partner>=0 and not supplied:
		ui.button(links,"W    Delivery order",ui.open.bind("clock_study"),ui.GREEN)
	if supplied.size()<2:
		var express = ui.chapter.board.planner.express
		ui.button(links,"E    Compare expresses    /    Mail and Last Coach",express.open.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif supplied.size()==3:
		ui.button(links,"E    Express trials",ui.open.bind("express_trials"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(links,"Back to council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Keep a copy of both outgoing consignments before dispatch mutates the yard.
func loads(numbered := false) -> Array:
	if job<0 or not plan: return []
	var line: int = plan.front()
	var origins: Array = [line] if line<3 else PAIRS[line-3]
	var result := []
	for town in origins:
		var cart := []
		for i in width(line):
			var slot: int = offsets[town]+i
			cart.append(ids[slot] if numbered else LOADS[job][tracks[slot]])
		result.append(cart)
	return result

func waybill(c) -> String:
	var parcels := loads()
	if not parcels: return ""
	var numbers := loads(true)
	for i in parcels.size():
		for j in parcels[i].size():
			parcels[i][j] = "#%d %s"%[numbers[i][j]+1,parcels[i][j]]
	if parcels.size()==1: return parcels[0][0]+" to the back of "+c.NAMES[plan.front()]
	var pair: Array = PAIRS[plan.front()-3]
	return " + ".join(parcels[0])+" → "+c.NAMES[pair[1]]+"\n"+" + ".join(parcels[1])+" → "+c.NAMES[pair[0]]

func staged(c,manifest: Array) -> Array:
	if not plan or not c.finished(): return []
	var key: int = c.KEYS[plan.front()]
	if manifest!=[-1,-1] and manifest!=[key/3,key%3]: return []
	return loads()

var swing_line := -1
var swing_ready := false

func restore_swing(c,data):
	if not data is Array or data.size()!=2 or not data[0] is int or not data[1] is bool: return
	if data[0] not in [3,4] or not supplied or supplied.front()!=0: return
	if not c.outings.relief_links(c,0)&(1<<(data[0]-2)): return
	swing_line = data[0]
	swing_ready = data[1]

func porch(ui):
	if swing_line<0 or job>=0 or ui.game.moving: return
	ui.close()
	ui.game.leave_porch()
	ui.game.reset_view()
	preload("res://swing_dock.gd").new().build(ui)

var arrival_call := []
var fiddle_line := -1
var verse := 0

func restore_fiddle(c,data,melody = []):
	if not data is Array or data.size()!=2 or not data[0] is int or not data[1] is int: return
	if data[0] not in [4,5] or data[1]<0 or data[1]>3 or not supplied or supplied.front()!=2: return
	if not c.outings.relief_links(c,2)&(1<<(data[0]-4)): return
	fiddle_line = data[0]
	verse = data[1]
	if verse==3 and melody is Array and melody.size()==4 and melody.all(func(i): return i is int and i in range(3)):
		arrival_call = melody.duplicate()

func stage(ui):
	if fiddle_line<0 or job>=0 or ui.game.moving: return
	ui.close()
	ui.game.leave_porch()
	ui.game.reset_view()
	ui.game.fit_works()
	preload("res://bell_duet.gd").new().build(ui)
