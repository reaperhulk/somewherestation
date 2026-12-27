extends RefCounted

# A line is a paid departure (0..5), a shunt (6..8) or a pull
# (9..17, numbered by the wagon's position when the engine arrives).
const SHUNT := 6
const PULL := 9
const WORK := 18 # 18..20 for the first workplace, 21 for a circuit pact, 22 for a store, 23..28 for stage roads, 29 for builders, 30 for teamsters, 31..32 for the partner bay, 33 for reunions, 34..36 for relays, 37..38 for sister towns
const STAR := 16
const WORKSHOP := 8
const LOAN := 1
const GOLD := 2
const CLOCK := 4
var trains := 0
var ordinary := 0
var route := []
var keep := 0
var expanded := 0

func base_cost(yard,at: Array) -> int:
	if yard.siding>=0: return yard.prices[at]
	return yard.distances[at]*(yard.TRAIN+1)

# A pull or local rotation never corrects a wagon in the wrong town.
# Ordinary exchanges fix at most two. The express can fix four, but
# every wrong wagon at the third town still needs a separate train.
func lower_bound(w,at: Array,outside: int) -> int:
	var wrong := 0
	var singles := 0
	for i in 9:
		if at[i]==w.goal[i]: continue
		wrong += 1
		if w.goal[i]==outside: singles += 1
	if outside<0: return (wrong+1)/2
	return singles+(maxi(0,wrong-2*singles)+3)/4

func find(c,combine := false,save_gold := false,cancel: Semaphore = null):
	var w = c.winter
	w.tariff(c.plans.partner)
	var stops: int = w.engine_stops(c.built)
	var available: int = w.free_pulls(c) | (GOLD if w.credit and not save_gold else 0)
	if combine and not w.workshop_used: available |= WORKSHOP
	var initial := base_cost(w,w.tracks)
	ordinary = initial/w.TRAIN
	var best := [ordinary,0,initial%w.TRAIN]
	var tail: Array = w.tracks
	route = []
	keep = available
	expanded = 0
	# Within one breadth layer every path has the same number of moves.
	# Only a cheaper arrival with the same remaining credits can improve it.
	var outside: int = 3-w.supplied[0]-w.supplied[1] if w.supplied.size()==2 else -1
	var seen := []
	for mask in available+1: seen.append({})
	var crews: Array = w.workshop_options()
	var queue := [[w.tracks,available,0,[]]]
	seen[available][w.tracks] = 0
	var index := 0
	while index<queue.size():
		if cancel and index%128==0 and cancel.try_wait():
			cancel.post()
			return
		var item: Array = queue[index]
		index += 1
		var at: Array = item[0]
		var left: int = item[1]
		var paid: int = item[2]
		var path: Array = item[3]
		if paid>best[0] or paid>seen[left][at]: continue
		var cost := base_cost(w,at)
		var score := [paid+cost/w.TRAIN,(available-left)&GOLD,path.size()+cost%w.TRAIN]
		if score<best:
			best = score
			tail = at
			route = path
			keep = left
		if not left or at==w.goal: continue
		var minimum := lower_bound(w,at,outside)
		# The forge and packing shed can make one cross-town exchange
		# without a train. The hiring hall only rotates local rows.
		# A three-way rotation can replace two single exchanges.
		if left&WORKSHOP and w.relay: minimum = 0
		elif left&WORKSHOP and w.paired_bay: minimum = maxi(0,minimum-4)
		elif left&WORKSHOP and (w.reunion or w.sister_slots.size()==6): minimum = maxi(0,minimum-3)
		elif left&WORKSHOP and (w.sister_slots or w.bay or w.store_slots or w.stage_swaps or w.builders or w.teamsters>=0): minimum = maxi(0,minimum-2)
		elif left&WORKSHOP and (c.built[0]!=2 or w.pact_partner>=0): minimum = maxi(0,minimum-1)
		if [paid+minimum,(available-left)&GOLD,path.size()+minimum]>=best: continue
		expanded += 1
		if left&WORKSHOP:
			for town in crews:
				var after: Array = w.workshop_move(c.built[0],town,at)
				if after and paid<seen[left-WORKSHOP].get(after,999):
					seen[left-WORKSHOP][after] = paid
					queue.append([after,left-WORKSHOP,paid,path+[WORK+town]])
		for town in 3:
			var token: int = w.pull_source(left,stops,town,c.plans.host)
			if not left&token or (token==GOLD and c.built.count(town)<3): continue
			for slot in range(1,w.sizes[town]):
				var after: Array = w.front(at,town,slot)
				if after and paid<seen[left-token].get(after,999):
					seen[left-token][after] = paid
					queue.append([after,left-token,paid,path+[PULL+w.offsets[town]+slot]])
		for line in 6:
			var free: bool = line==w.siding
			var spend: bool = not free and line<3 and left&GOLD
			if not free and not spend and paid>=best[0]: continue
			var after: Array = w.step(at,line)
			if after==at: continue
			if spend and paid<seen[left-GOLD].get(after,999):
				seen[left-GOLD][after] = paid
				queue.append([after,left-GOLD,paid,path+[SHUNT+line]])
			var fare := paid+int(not free)
			if fare<=best[0] and fare<seen[left].get(after,999):
				seen[left][after] = fare
				queue.append([after,left,fare,path+[SHUNT+line if free else line]])
	trains = best[0]
	# The remaining ordinary moves already have an exact solution.
	while tail!=w.goal:
		var line: int = w.economical(tail) if w.siding>=0 else w.suggest(tail)
		route.append(SHUNT+line if line==w.siding else line)
		tail = w.step(tail,line)

func summary() -> String:
	var codes := []
	for move in route:
		if move==WORK+20: codes.append("R·C Sisters6")
		elif move==WORK+19: codes.append("R·X Sisters4")
		elif move>=WORK+16: codes.append("R·Relay%d"%[3*(move-WORK-15)])
		elif move==WORK+15: codes.append("R·Reunion")
		elif move==WORK+14: codes.append("R·Bay6")
		elif move==WORK+13: codes.append("R·Bay3")
		elif move==WORK+12: codes.append("R·Team")
		elif move==WORK+11: codes.append("R·Builders")
		elif move>=WORK+5: codes.append("R·Stage"+str(move-WORK-4))
		elif move>=WORK: codes.append("R·"+["Bluff","Cottonwood","Bend","Pact","Store"][move-WORK])
		elif move>=PULL: codes.append("W"+str(move-PULL+1))
		elif move>=SHUNT: codes.append("S"+str(move-SHUNT+1))
		else: codes.append(str(move+1))
	return "Trains    %d → %d    /    "%[ordinary,trains]+"  ".join(codes)
