extends RefCounted

# Each queue position includes spent tickets. Keep the shortest itinerary for
# every exact set of links so selecting one town pair never hides another.
var at := []
var known := 0
var wanted := 0
var choices := []
var all := {}
var selected := []
var loans
var winter_costs := {}

func via(t,pos: Array,line: int,memo: Dictionary,with_loans := false) -> Dictionary:
	var bit: int = t.connection(pos,line)
	if with_loans:
		var town: int = t.relay_stop(pos,line)
		if town>=0: bit |= 1<<(3+town)
		# Equal mail and engine territory can still earn different winter crews.
		var star: int = t.star_at(pos,line)
		if star: bit |= t.loading_stops(star)<<6
	var tails := routes(t,t.advance(pos,line),memo,with_loans)
	var best := {}
	for bits in tails:
		var mask: int = bits|bit
		if not best.has(mask) or best[mask].size()>1+tails[bits].size():
			best[mask] = [line]+tails[bits]
	return best

func routes(t,pos: Array,memo: Dictionary,with_loans := false) -> Dictionary:
	if pos==[9,9]: return {0:[]}
	if memo.has(pos): return memo[pos]
	var best := {}
	for line in t.options(pos):
		var paths := via(t,pos,line,memo,with_loans)
		for mask in paths:
			if not best.has(mask) or best[mask].size()>paths[mask].size():
				best[mask] = paths[mask]
	memo[pos] = best
	return best

func best_for(paths: Dictionary,required: int,collect := false) -> Array:
	var score := 1000
	var result := []
	for mask in paths:
		var links: int = mask|known
		if (links&required)!=required: continue
		var count := int(bool(links&1))+int(bool(links&2))+int(bool(links&4))
		var value: int = paths[mask].size()*(1 if collect else 4)-count*(19 if collect else 1)
		if value<score:
			result = [paths[mask],links]
			score = value
	return result

func begin(ui,pos: Array,future: int):
	var t = ui.s.council.tour
	loans = null
	winter_costs.clear()
	at = pos.duplicate()
	known = future
	wanted = 0
	var memo := {}
	all = routes(t,at,memo)
	choices.clear()
	for line in t.options(at): choices.append(via(t,at,line,memo))
	ui.open("tour_routes")

func key(ui,code: Key):
	if loans:
		loans.key(ui,code)
		return
	var c = ui.s.council
	if code==KEY_W and c.tour.pilots and c.winter.supplied.size()<3:
		loans = preload("res://tour_loans.gd").new()
		loans.compare(c,self,winter_costs)
		ui.open("tour_routes")
		return
	if code==KEY_ESCAPE:
		ui.open("council")
		return
	if code in [KEY_1,KEY_2,KEY_3]:
		var bit := 1<<(code-KEY_1)
		if known&bit or not best_for(all,wanted^bit): return
		wanted ^= bit
	elif code==KEY_X: wanted = 0
	elif code==KEY_H: wanted = best_for(all,0,true)[1]&~known
	elif code in [KEY_A,KEY_B]:
		var index := code-KEY_A
		if index>=selected.size() or not selected[index]: return
		ui.s.council.tour.plan.append_array(selected[index][0])
		ui.game.store_progress()
		ui.open("council")
		return
	else: return
	ui.open("tour_routes")

func page(ui):
	if loans:
		loans.page(ui,self)
		return
	var c = ui.s.council
	var t = c.tour
	ui.sheet.add_theme_constant_override("separation",5)
	ui.heading("Autumn mail    /    Choose your connections")
	ui.copy("Pin two-way autumn mail links. Pair guests and freight from different towns to earn them. Your shortest tour sets the bonus for %s."%((c.NAMES[t.route(c)]+" bookings") if t.charter else "regular bookings"))
	var fastest: int = t.remaining(at)
	for i in 3:
		var bit := 1<<i
		var pair: Array = c.winter.PAIRS[i]
		var title: String = "%d    %s    /    %s ↔ %s    •    "%[i+1,c.NAMES[3+i],c.NAMES[pair[0]],c.NAMES[pair[1]]]
		var path := best_for(all,wanted|bit)
		if t.post&bit: title += "Earned"
		elif known&bit: title += "In plan"
		elif wanted&bit: title += "Pinned   ✓"
		elif not path: title += "Conflicts with pins" if best_for(all,bit) else "Out of reach"
		else:
			var extra: int = path[0].size()-fastest
			title += "No extra trains" if not extra else ("+1 train" if extra==1 else "+%d trains"%extra)
		var b = ui.button(ui.sheet,title,key.bind(ui,KEY_1+i),ui.RED if wanted&bit else ui.GREEN)
		b.disabled = bool(known&bit) or not path
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if t.pilots and c.winter.supplied.size()<3:
		ui.button(row,"W    Compare winter loans",key.bind(ui,KEY_W),ui.RED)
	ui.button(row,"H    Most links",key.bind(ui,KEY_H),ui.INK)
	ui.button(row,"X    Clear pins",key.bind(ui,KEY_X),ui.INK)
	ui.button(row,"Esc    Back",key.bind(ui,KEY_ESCAPE),ui.INK)
	var done: int = t.runs.size()+t.plan.size()
	ui.label(ui.sheet,"Train %d    /    Pick a departure to pencil in the rest of the tour"%(done+1),18,ui.GREEN,true)
	selected.clear()
	for i in choices.size():
		var pick := best_for(choices[i],wanted)
		selected.append(pick)
		var line: int = t.options(at)[i]
		var loads := []
		for kind in 2:
			if t.carries(at,kind,line): loads.append(t.load_name(kind,at[kind]))
		var how := "Coach alone" if line==t.next(at,0) else "Freight alone"
		if loads.size()==2:
			how = "Same train"
			if t.transfer(at): how = "Loading crew" if t.meeting(at) else "Free pact" if t.pact(at) else "Feeder at "+t.ABBR[t.feeder(at)] if t.feeder(at)>=0 else ("Free relay" if t.pilot(at) else "Spend yard ticket")
		var title: String = ("B" if i else "A")+"    "+c.NAMES[line]+"    /    "+" + ".join(loads)+"    •    "+how
		var b = ui.button(ui.sheet,title,key.bind(ui,KEY_A+i),ui.GREEN)
		b.disabled = not pick
		var detail := "This departure misses a pinned link."
		if pick:
			var total: int = done+pick[0].size()
			var prior: int = t.premium() if t.charter else t.bonus()
			detail = "%d trains total    •    +$%d per booking    •    Mail ↔ "%[total,maxi(prior,18-total)]+(t.post_names(pick[1]) if pick[1] else "none")
		ui.label(ui.sheet,detail,17,ui.INK)
