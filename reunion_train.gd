extends RefCounted

# Bits are construction slots, so two works in one town have separate passes.
# A booked car freezes those bits even if a later charter adds more names.
const BASE := 512
const RULE := "One starred group gets an extra seat on its last leg. The train must serve both its workplace town and its last stop."
var earned := 0
var pins := 0
var spring := false
var prefix := 0
var paths := {}
var chosen := []
var most_guests := false
var forecasts := []
var priority := -1
var estimates := {}

# Home has three works. Only one neighbour can reach four, and its
# third and later works can each sign the winter exchange.
static func crew_slots(c) -> int:
	if c.built.size()!=9: return 0
	var mask := 0
	for i in 9:
		var town: int = c.built[i]
		if c.built.count(town)>=4 and c.built.slice(0,i).count(town)>=2:
			mask |= 1<<i
	return mask

func crew_town(c) -> int:
	var slots := crew_slots(c)
	for i in 9:
		if slots&(1<<i): return c.built[i]
	return -1

static func balanced(c) -> bool:
	return c.built.size()==9 and c.built.count(0)==3 and c.built.count(1)==3

func missing_crews(c,planned := 0) -> Array:
	var towns := [0,1,2]
	for i in c.built.size():
		if (earned|planned)&(1<<i): towns.erase(c.built[i])
	return towns

func winter_note(c) -> String:
	if balanced(c):
		var missing := missing_crews(c)
		if not missing: return "Nine wagons    •    Winter workshop    R then J"
		var names := []
		for i in missing: names.append(c.NAMES[i])
		return ("Next tour    •    " if c.finished() else "")+"R    Reunite crews from "+", ".join(names)
	var town := crew_town(c)
	if town<0: return ""
	var name: String = c.NAMES[town]
	if not earned&crew_slots(c):
		return ("Next tour    •    " if c.finished() else "")+"R    Pair a ◆ "+name+" crew with its cargo for winter"
	if not c.tour.charter_record: return "Finish a charter for the "+name+" winter crew"
	return name+" crew    •    Winter workshop    R then J"

func compare(c):
	var lists := {}
	for bits in paths: lists[bits|prefix] = true
	estimates = preload("res://reunion_forecast.gd").new().compare(c,lists.keys())


static func match_bit(t,at: Array,line: int) -> int:
	if at[0]>=9 or at[1]>=9 or t.next(at,0)!=line: return 0
	return 1<<at[0] if t.queues[0][at[0]]==t.queues[1][at[1]] else 0

static func matches(t,pos: Array,lines: Array) -> int:
	var bits := 0
	for line in lines:
		bits |= match_bit(t,pos,line)
		pos = t.advance(pos,line)
	return bits

func restore(t,value):
	if value is int and value in range(BASE): earned = value
	if t.queues[0]: earned |= matches(t,[0,0],t.runs)

func valid(id: int) -> bool:
	return id>BASE and id<BASE*2 and ((id-BASE)&earned)==id-BASE

static func count(bits: int) -> int:
	var n := 0
	while bits:
		bits &= bits-1
		n += 1
	return n

# Retain one shortest suffix for each exact guest list. A transfer ticket
# is part of the cursor, so routes with different tickets left stay distinct.
func routes(t,pos: Array,cache: Dictionary,loads := false) -> Dictionary:
	if pos==[9,9]: return {0:[]}
	if cache.has(pos): return cache[pos]
	var result := {}
	for line in t.options(pos):
		var reward := match_bit(t,pos,line)
		if loads: reward = 1<<pos[1] if t.meeting(pos) and t.next(pos,0)==line else 0
		var tails := routes(t,t.advance(pos,line),cache,loads)
		for bits in tails:
			var mask: int = bits|reward
			if not result.has(mask) or result[mask].size()>1+tails[bits].size():
				result[mask] = [line]+tails[bits]
	cache[pos] = result
	return result

func best(required: int,most: bool,town := -1,coverage := {},wanted := 0) -> Array:
	var score := 10000
	var choice := []
	for bits in paths:
		if wanted and (coverage[bits]&wanted)!=wanted: continue
		var all: int = bits|prefix
		if (all&required)!=required: continue
		var value: int = paths[bits].size()*(1 if most else 10)-count(all)*(19 if most else 1)
		# One spring train outweighs every possible closing-tour tie.
		if town>=0: value += 200*estimates[all][town]
		if value<score:
			score = value
			choice = [paths[bits],all]
	return choice

func open(ui,outing: bool):
	var c = ui.s.council
	var t = c.tour
	spring = outing
	priority = -1
	estimates = {}
	pins = 0
	most_guests = false
	prefix = earned
	paths = {}
	forecasts = []
	if spring:
		if not earned or c.outings.host>=0: return
		var sample = c.outings.get_script().new()
		sample.sponsor = c.outings.sponsor
		for town in 3:
			sample.prepare(c,town)
			var ordinary: int = sample.target
			sample.prepare(c,town,BASE+earned)
			forecasts.append([ordinary,sample.target])
	else:
		prefix |= matches(t,t.cursor,t.plan)
		paths = routes(t,t.replay(t.runs+t.plan),{})
		compare(c)
	ui.open("reunion_train")

# Keep existing pins and choose one new invitation for each missing town
# along the shortest route with maximum coverage.
func invite(c):
	var score := []
	var mask := 0
	for bits in paths:
		var all: int = bits|prefix
		if (all&pins)!=pins: continue
		var cost := [missing_crews(c,all).size(),paths[bits].size(),-count(all)]
		if not score or cost<score:
			score = cost
			mask = bits
	for town in missing_crews(c,prefix|pins):
		for i in 9:
			if c.built[i]==town and mask&(1<<i):
				pins |= 1<<i
				break
	priority = -1
	most_guests = false

func key(ui,code: int):
	if ui.page!="reunion_train": return
	var c = ui.s.council
	if code==KEY_ESCAPE:
		ui.open("excursions" if spring else "council")
		return
	if spring:
		if code in [KEY_1,KEY_2,KEY_3]: c.outings.start(ui,code-KEY_1,BASE+earned)
		return
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		c.tour.plan.append_array(chosen[0])
		ui.game.store_progress()
		ui.open("council")
		return
	if code==KEY_J and balanced(c): invite(c)
	elif code in [KEY_A,KEY_B,KEY_C]:
		priority = -1 if priority==code-KEY_A else code-KEY_A
		most_guests = false
	elif code==KEY_H:
		most_guests = not most_guests
		priority = -1
	elif code==KEY_X: pins = 0
	elif code-KEY_1 in range(9):
		var bit := 1<<(code-KEY_1)
		if prefix&bit or not best(pins^bit,false): return
		pins ^= bit
	else: return
	ui.open("reunion_train")

func page(ui):
	var c = ui.s.council
	var t = c.tour
	ui.heading("Reunion car    /    "+("Spring outings" if spring else "Closing tour"))
	var winter := crew_slots(c)
	var guide := "Send a guest with cargo from the very same workplace to reserve a spring seat. Pin the groups you want. Earlier bookings stay put."
	if winter: guide = "Pin guests to ride with their own cargo for spring seats. One ◆ reunion and a finished charter earn a six-wagon winter exchange."
	chosen = [[],earned] if spring else best(pins,most_guests,priority)
	if balanced(c):
		var places := []
		for i in missing_crews(c,chosen[1]): places.append(c.NAMES[i])
		guide = "Pair guests with their own cargo in each town to rotate all nine winter wagons. "
		guide += "Still needed    /    "+", ".join(places) if places else "All three crews covered."
	ui.copy(RULE if spring else guide)
	ui.sheet.add_theme_constant_override("separation",6)
	var grid := GridContainer.new()
	grid.columns = 3
	ui.sheet.add_child(grid)
	for i in 9:
		var call: Array = t.queues[0][i]
		var bit := 1<<i
		var title: String = "%d    %s    /    %s"%[i+1,c.NAMES[call[1]],c.WORKS[call[1]][call[2]]]
		var note := "Reserved" if earned&bit else "In plan" if prefix&bit else "Pinned" if pins&bit else "Included" if chosen[1]&bit else "Pin" if not spring and best(pins|bit,false) else "Unavailable"
		if winter&bit: title = "◆ "+title
		var guest: String = t.GUESTS[call[1]][call[2]]
		var cargo: String = t.FREIGHT[call[1]][call[2]]
		if spring:
			var card := PanelContainer.new()
			grid.add_child(card)
			card.custom_minimum_size.x = 300
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel",ui.box(ui.GREEN if earned&bit else "e5cea4",6,10))
			var nameplate: String = ("★    " if earned&bit else "")+guest
			ui.label(card,nameplate+"\n"+c.NAMES[call[1]]+"    /    "+("Reserved" if earned&bit else "Regular"),16,ui.CREAM if earned&bit else ui.INK,true)
			continue
		var b = ui.button(grid,title+"\n"+guest+" + "+cargo+"\n"+note,key.bind(ui,KEY_1+i),ui.RED if pins&bit else ui.GREEN if chosen[1]&bit else ui.INK)
		b.custom_minimum_size.x = 310
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = note=="Unavailable"
		if winter&bit: b.tooltip_text = winter_note(c)
	if spring:
		for i in 3:
			ui.button(ui.sheet,"%d    %s    /    %s    •    %d ordinary → %d trains"%[i+1,c.NAMES[i],c.outings.EVENTS[i],forecasts[i][0],forecasts[i][1]],key.bind(ui,KEY_1+i),ui.GREEN)
		ui.button(ui.sheet,"Esc    Back to excursions",key.bind(ui,KEY_ESCAPE),ui.INK)
		return
	var post: int = t.post
	var pos: Array = t.cursor
	for line in t.plan+chosen[0]:
		post |= t.connection(pos,line)
		pos = t.advance(pos,line)
	var total: int = t.runs.size()+t.plan.size()+chosen[0].size()
	ui.label(ui.sheet,"%d of 9 reserved after tour    •    %d trains    •    Mail ↔ %s"%[count(chosen[1]),total,t.post_names(post) if post else "none"],18,ui.GREEN,true)
	var sponsor: int = c.outings.sponsor if c.outings.sponsor>=0 else c.outings.host
	var context: String = "each town hosting first" if sponsor<0 else c.NAMES[sponsor]+" as first host"
	ui.copy("Spring trains with "+context+". Choose a town for its shortest outing. Select again to clear.")
	var offers := HBoxContainer.new()
	ui.sheet.add_child(offers)
	var shortest: int = best(pins,false)[0].size()
	for i in 3:
		var alt := best(pins,false,i)
		var current: int = estimates[chosen[1]][i]
		var possible: int = estimates[alt[1]][i]
		var extra: int = alt[0].size()-shortest
		var title: String = "ABC"[i]+"    "+c.NAMES[i]+"    /    "+str(current)
		if current!=possible: title += " → "+str(possible)
		title += " in spring"
		var cost := "No extra tour trains" if not extra else "+1 tour train" if extra==1 else "+%d tour trains"%extra
		var b = ui.button(offers,title+"\n"+cost,key.bind(ui,KEY_A+i),ui.RED if priority==i else ui.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "Forecast for the next outing. The cost is relative to the shortest tour with your pinned groups."
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if balanced(c): ui.button(row,"J    All towns",key.bind(ui,KEY_J),ui.GREEN)
	for entry in [[KEY_H,"H    "+("Fewest trains" if most_guests else "Most reunions")],[KEY_X,"X    Clear pins"],[KEY_ESCAPE,"Esc    Back"],[KEY_ENTER,"Return    Pencil in route"]]:
		ui.button(row,entry[1],key.bind(ui,entry[0]),ui.RED if entry[0]==KEY_ENTER else ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# When two parties want the same stop, either may supply the reservation.
# The eligible guest need not be the last party to board.
static func eligible(c,o,pos: Array,line: int,row: int) -> bool:
	var slot: int = 3*row+pos[row]/2
	return pos[row]%2 and o.charter&(1<<slot) and c.MASK[line]&(1<<c.built[slot])

static func riders(c,o,pos: Array,line: int) -> Array:
	var seats := []
	var regular := [0,0,0]
	var extra := [false,false,false]
	var spare := true
	var limit := 2 if line in o.doubles else 1
	for row in 3:
		if pos[row]>=6: continue
		var town: int = o.stops[6*row+pos[row]]
		if not c.MASK[line]&(1<<town): continue
		if eligible(c,o,pos,line,row): extra[town] = true
		if regular[town]<limit: regular[town] += 1
		elif spare and extra[town]: spare = false
		else: continue
		seats.append(row)
	return seats

static func guest(c,o,line: int,seats: Array) -> int:
	var stops := []
	for row in seats: stops.append(o.stops[6*row+o.at[row]])
	var limit := 2 if line in o.doubles else 1
	for i in seats.size():
		if stops.count(stops[i])>limit and eligible(c,o,o.at,line,seats[i]): return i
	return -1

const STORIES := [
	["The boy who rode with the tongs has his own forge now.", "We still stamp every ticket with the die from that train.", "I knew the pin would hold. I sat over it the whole ride.", "All those clocks and we missed dinner by an hour.", "The rods rode first class. We sat on the tool chest.", "The clerk weighed my lunch before he let me board."],
	["I can still smell apples in the seat cushions.", "When we unpacked the ice, a violet was frozen inside.", "The seedlings from our train are taller than the school fence.", "We saved one peach for the engineer. He kept the stone.", "My grandmother drew her garden on each packet.", "We took a sack of flour out and brought a wedding cake home."],
	["My gloves went on tour a day before I did.", "We painted a little train in the canyon after that ride.", "One of our lamps is still hanging in the baggage car.", "I found a new verse pencilled inside my songbook.", "We had to buy a ticket for the queen’s hat.", "The old curtain came back as six little red coats."]
]
