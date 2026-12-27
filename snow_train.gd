extends RefCounted

const REQUEST := [
	"Marta needs rails for the pass before the next drift covers the track.",
	"Inés has flour for the school, but her wagons are trapped behind the mill.",
	"Mr. Bell wants the concert lamps tonight. The clinic needs the coal money."
]
const THANKS := [
	"Marta sends the plow back with two couplers. “We’ll take the through trains from here.”",
	"The orchard hands roll three cars down the siding before the school bell rings.",
	"Mr. Bell marks a turn and an exchange on the playbill. “Two movements, one dance.”"
]
const HELP := ["Two swaps of 1–2 pairs (max 4 saved)","Three local rotations","A rotation and an exchange"]

static func premium(c,town: int) -> int:
	return clampi(6-c.built.count(town),2,5)

static func eligible(c) -> bool:
	return c.finished() and c.winter.job<0 and not c.winter.supplied

# Preserve the ordinary puzzle seed. The relief crew can work before the
# wagons are numbered, even when its first move alone would cost a train.
static func plow(w,at: Array,line: int) -> Array:
	if line<6: return w.step(at,line)
	var pair: Array = w.PAIRS[line-6]
	var a: int = w.offsets[pair[0]]
	var b: int = w.offsets[pair[1]]
	var out := at.duplicate()
	for i in 2:
		out[a+i] = at[b+i]
		out[b+i] = at[a+i]
	return out

static func sort_load(w,tracks: Array,host: int) -> Array:
	var best := tracks
	# Keep at least three ordinary moves for the player on the middle job.
	var floor_cost: int = w.distances[tracks]-4
	var lines := [3,4,5,6,7,8] if host==0 else [0,1,2] if host==1 else [0,1,2,3,4,5]
	for a in lines:
		var first: Array = plow(w,tracks,a)
		if floor_cost<=w.distances[first] and w.distances[first]<w.distances[best]: best = first
		for b in lines:
			if host==2 and (a<3)==(b<3): continue
			var second: Array = plow(w,first,b)
			if floor_cost<=w.distances[second] and w.distances[second]<w.distances[best]: best = second
			if host==1:
				for d in lines:
					var third: Array = w.step(second,d)
					if w.distances[third]<w.distances[best]: best = third
	return best

static func rescue(w,c,town: int,seed_index: int) -> Array:
	var depth := 4+premium(c,town)
	var choices := []
	for at in w.distances:
		if w.distances[at]==depth: choices.append(at)
	return choices[seed_index%choices.size()].duplicate()

# The first two jobs share a graph. The third depends only on which
# two towns have the express. Keep every projection off the live yard.
static func compare(c) -> Array:
	var model = c.get_script().new()
	model.built = c.built.duplicate()
	model.home = c.home
	var yard = model.winter
	yard.prepare(model)
	var second = yard.get_script().new()
	second.supplied = [0]
	second.prepare(model)
	var last := {}
	var rows := []
	for town in 3:
		yard.snow = town
		yard.supplied = []
		var first: int = yard.distances[yard.initial(model,town)]
		var orders := []
		for direction in [1,2]:
			var next: int = (town+direction)%3
			var end: int = 3-town-next
			second.supplied = [town]
			second.snow = town
			var middle: int = second.distances[second.initial(model,next)]
			if not last.has(end):
				var express = yard.get_script().new()
				express.supplied = [town,next]
				express.prepare(model)
				last[end] = express
			var w = last[end]
			w.supplied = [town,next]
			w.snow = town
			var final: int = w.distances[w.initial(model,end)]
			orders.append([next,end,middle,final])
		rows.append([first,orders])
	return rows

static func page(ui):
	var c = ui.s.council
	if not eligible(c): return
	ui.heading("Snow rescue    /    Choose the first train")
	ui.copy("Press 1–3 for a harder first job. The town helps sort both later loads and pays extra on future inbound freight. Smaller towns need more moves and pay more.").custom_minimum_size.x = 860
	var rows := compare(c)
	for town in 3:
		var first: int = rows[town][0]
		ui.label(ui.sheet,REQUEST[town],17,ui.INK)
		var works: int = c.built.count(town)
		var title := "%d    %s    /    %d work%s    •    %d moves now    •    +$%d per inbound load"%[town+1,c.NAMES[town],works,"" if works==1 else "s",first,premium(c,town)]
		var totals := []
		for order in rows[town][1]:
			totals.append("%s then %s    %d + %d + %d = %d"%[c.NAMES[order[0]],c.NAMES[order[1]],first,order[2],order[3],first+order[2]+order[3]])
		title += "\n"+HELP[town]+" before each later job when useful\n"+"    /    ".join(totals)
		ui.button(ui.sheet,title,choose.bind(ui,town),ui.GREEN)
	ui.copy("Totals count ordinary moves after crew help. You choose the second town later. Free pulls, shunts and workshop moves can save more trains.")
	ui.button(ui.sheet,"Esc    Back to regular freight    /    5 + 7 + 9 = 21 moves",ui.open.bind("winter"),ui.INK)

static func choose(ui,town: int):
	var c = ui.s.council
	if ui.page!="snow_train" or not eligible(c) or town not in range(3): return
	c.winter.snow = town
	c.winter.accept(ui,town)
