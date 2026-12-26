extends RefCounted

# Each completed job freezes its own crew in the served part of the
# winter roster. Later assignments cannot change a booked spring ride.
const ID := 14 # Feeder routes start at 15.
const TALK := [
	["The first drift buried our lunch pail.","We found it this morning under the fence.","I told you those biscuits would keep."],
	["The school sent back six empty jars.","Seven. I found one in the caboose.","Look inside. The children left us a note."],
	["We lit those lamps with one match left.","You could see the stage from the clinic.","You could hear them singing back, too."]
]

static func crew(c,town: int) -> int:
	var job: int = c.winter.supplied.find(town)
	if job<0: return -1
	var slot: int = c.winter.roster[job]
	return c.builders[slot]

static func rule(c,town: int,source: int) -> String:
	var name: String = c.NAMES[source]
	var route: String = "Either through line to "+name+" takes two groups there and one to the other stop."
	if source!=town:
		route = c.NAMES[c.orders.corridor(c,town,source)]+" takes three groups split either way between "+name+" and "+c.NAMES[town]+"."
	if c.built.count(source)>=2: route += " The "+name+" local takes three."
	return route

static func triple(c,o,pos: Array,line: int) -> bool:
	if 6 in pos: return false
	var source: int = o.lender
	if source<0: return false
	if line<3:
		if line!=source or c.built.count(source)<2: return false
	elif not (c.MASK[line]&(1<<source) and c.MASK[line]&(1<<o.host)): return false
	var home := 0
	for row in 3:
		var dest: int = o.stops[6*row+pos[row]]
		if not c.MASK[line]&(1<<dest): return false
		if dest==source: home += 1
	if line<3: return home==3
	return home==2 if source==o.host else home in [1,2]

static func offer(ui,c,o,row,town: int,source: int):
	var key := [town,source,o.sponsor,c.built]
	if not o.thanks_targets.has(key):
		var sample = o.get_script().new()
		sample.sponsor = o.sponsor
		sample.prepare(c,town)
		var first: int = sample.target
		sample.prepare(c,town,ID)
		o.thanks_targets[key.duplicate(true)] = [first,sample.target]
	var normal: int = o.thanks_targets[key][0]
	var target: int = o.thanks_targets[key][1]
	var name: String = c.NAMES[source]
	var text: String = "%d    Thank-you train    /    "%(7+town)+name+" crew\n%d ordinary → %d trains"%[normal,target]
	var b = ui.button(row,text,o.start.bind(ui,town,ID),ui.RED if target<normal else ui.INK)
	b.custom_minimum_size.x = 316
	b.tooltip_text = rule(c,town,source)
