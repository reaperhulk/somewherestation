extends RefCounted

const GUESTS := [
	["Smiths","Apprentices","Bridge crew","Porters","Engine fitters","Brokers"],
	["Packers","Ice cutters","School gardeners","Fruit buyers","Seed keepers","Millers"],
	["Track hands","Puppeteers","Chorus","Choir pupils","Touring players","Stage crew"]
]
const FREIGHT := [
	["Forge tongs","Training dies","Bridge pins","Station clocks","Driving rods","Assay scales"],
	["Apple crates","Ice blocks","Seedlings","Peach baskets","Seed envelopes","Sacks of flour"],
	["Work gloves","Painted scenery","Footlights","Songbooks","Costume trunks","Velvet curtains"]
]
# The strongest outside town has at least three works. Each new one
# changes what that town can send to the dedication.
const LETTERS := [
	["From the viaduct we could see every carriage. We counted them twice, just to keep the children on the bridge a little longer.",
	"The porters at the western terminal saved the first brass luggage check for you. It bears the number one.",
	"We sent our first engine out of the works this morning. Look under the cab window for your initials.",
	"The exchange has a new board for departures. The first line still reads Somewhere Station, in Marta’s hand."],
	["The school garden sent its first basket of peas. The children shelled half on the train and ate the other half.",
	"Our peaches reached the platform with the morning dew still on them. The first crate is for the night crew.",
	"Inside this envelope are seeds from every orchard on the line. Leave a patch of ground beside the depot for us.",
	"The miller kept a sack of flour from the first grinding. By dawn it will be bread for every crew in the valley."],
	["We left the opera house doors wide open. The people waiting for the late train heard every note.",
	"The smallest pupil taught the choir to sing the sound of your brakes. Ask for it when you come back.",
	"At the players’ hotel we kept a room above the platform. From its window you can see all the way home.",
	"We painted the whole railway on the theatre curtain. At the first whistle the audience stood up and waved."]
]

func letter(c) -> String:
	prepare(c)
	if charter:
		var a: String = c.NAMES[c.built[0]]
		if guild(c): return "“We packed the newest work first. When we reached the old shop, the whole first shift was waiting at the door.”    — "+a+" guild"
		return "“We marked every other crate in chalk. At the depot the children made two long tables, one from each town.”    — "+a+" and "+c.NAMES[c.built[1]]
	var town: int = standard[0][1]
	return "“"+LETTERS[town][c.built.count(town)-3]+"”    — "+["Marta","Inés","Mr. Bell"][town]+", "+c.NAMES[town]

const ABBR := ["Bluff","C’wood","Bend","Limited","Canyon","Flyer"]
var legacy := false
# Per-town prefixes of the order book when the ninth work opened.
# Orders are fulfilled in sequence. Later deliveries cannot move booked trains.
var linked := [0,0,0]
var aboard := []
# Bit 0 is the Limited, 1 Canyon Mail, 2 the Flyer. Keep links even
# when a faster record later replaces the journey that earned one.
var post := 0
var reunions := preload("res://reunion_train.gd").new()

var queues := [[],[]]
var cursor := [0,0]
var runs := []
var plan := []
var record := []
var charter := false
var charter_record := []
var paused := []
var standard := []
var special := []
var costs := {}
var junction := []
var tickets := 0
var pilots := {}
# Keep timetables printed before crew meetings replayable.
var meetings_enabled := true
var meetings := {}
var freight_stars := 0
# The first workplace is common to every qualified line. Remember its
# opposite endpoints even when a later record replaces the winning trip.
var relay_stops := 0
var locals := {}
# Freeze the receiving platforms at the ninth opening. The live feeder
# book can change between tours without invalidating records or a paused plan.
var feeders := []
var calls := []
var has_feeder := false
var partners := [-1,-1,-1]

func connection(at: Array,line: int) -> int:
	if next(at,0)!=line or not carries(at,1,line): return 0
	var a: int = queues[0][at[0]][1]
	var b: int = queues[1][at[1]][1]
	return 0 if a==b else 1<<(a+b-1)

# Least total departures subject to opening one more mail route.
# The unearned mask is fixed until the first successful connection.
func mail_hint(at: Array,known: int,cache: Dictionary) -> Array:
	return link_hint(at,known,cache,false)

func link_hint(at: Array,known: int,cache: Dictionary,engine: bool) -> Array:
	if known==7 or at[0]==9 or at[1]==9: return []
	if cache.has(at): return cache[at]
	var best := []
	for line in options(at):
		var after := advance(at,line)
		var link := connection(at,line)&~known
		if engine:
			var stop := relay_stop(at,line)
			link = (1<<stop)&~known if stop>=0 else 0
		var cost := 1
		if link:
			cost += remaining(after)
		else:
			var later := link_hint(after,known,cache,engine)
			if not later: continue
			cost += later[0]
			link = later[2]
		if not best or cost<best[0]: best = [cost,line,link]
	cache[at] = best
	return best

func post_names(mask: int) -> String:
	var names := []
	for i in 3:
		if mask&(1<<i): names.append(ABBR[3+i])
	return ", ".join(names)

func prepare(c):
	if queues[0] or c.built.size()!=9: return
	calls = c.MASK
	if not feeders: feeders = c.feeders.duplicate()
	has_feeder = feeders.max()>=0
	partners = c.peddler.partners.duplicate()
	if c.yard.host>=0:
		tickets = mini(2,c.built.count(c.yard.host))
		junction.append(c.yard.host)
		for line in range(3,6):
			if c.yard.crew(c,line): junction.append(line)
	var first: int = c.built[0]
	for town in 3:
		if c.shift.school.crews&(1<<town):
			locals[town] = [(town+1)%3,(town+2)%3] if guild(c) else [3-town-c.home]
		if town!=first and c.first.qualified(town):
			pilots[c.orders.corridor(c,first,town)] = [first,town]
	var partner: int = first if c.built.count(first)>=3 else 3-c.home-first
	var lots := [[],[],[]]
	for town in c.built:
		var rank: int = lots[town].size()
		var peer: int = partner if town==c.home else c.home
		var line: int = town if rank%2==0 else c.MASK.find((1<<town)|(1<<peer))
		if rank<linked[town]:
			var other: int = c.orders.sent[town][rank]
			line = c.orders.corridor(c,town,other)
			if meetings_enabled and c.orders.crew_link(c,town,other):
				meetings[town*6+rank] = c.orders.meeting_line(c,town,other,bool(c.orders.returns[town]&(1<<rank)))
		elif c.plans.host>=0 and line<3 and town in [c.plans.partner,c.plans.host]:
			line = c.orders.corridor(c,c.plans.partner,c.plans.host)
		var call := [line,town,rank]
		queues[0].append(call)
		lots[town].append(call)
	# Collect the full consignments of the principal supplier first.
	# Save the last home delivery for the celebration.
	standard = lots[partner]+lots[c.home].slice(0,2)+lots[3-c.home-partner]+[lots[c.home].back()]
	var a: int = c.built[0]
	var b: int = c.built[1]
	if guild(c):
		special = lots[a].duplicate()
		special.reverse()
		special.append_array(lots[3-c.home-a])
	else:
		# The home depot supplies the empty crates for the relay.
		special.append(lots[c.home][0])
		for rank in 6:
			for town in [a,b]:
				if rank<lots[town].size(): special.append(lots[town][rank])
	special.append_array(lots[c.home].slice(0 if guild(c) else 1))
	queues[1] = standard

static func guild(c) -> bool:
	return c.built[0]==c.built[1]

static func title(c) -> String:
	return "Guild express" if guild(c) else "Co-op relay"

static func route(c) -> int:
	return c.built[0] if guild(c) else c.orders.corridor(c,c.built[0],c.built[1])

func premium() -> int:
	return 0 if not charter_record else 18-charter_record.size()

func select_schedule(use_charter: bool):
	charter = use_charter
	queues[1] = special if charter else standard
	costs.clear()

func pack() -> Array:
	var data := [runs,record,plan,linked]
	if charter or charter_record or paused: data.append([charter,charter_record,paused])
	return data

func remember():
	var best := charter_record if charter else record
	if best and runs.size()>=best.size(): return
	best.assign(runs)


func next(at: Array,kind: int) -> int:
	return queues[kind][at[kind]][0] if at[kind]<9 else -1

# A third cursor value counts transfer tickets used. It can be omitted
# before the first transfer and is discarded at the end of the tour.
func left(at: Array) -> int:
	return tickets-(at[2] if at.size()==3 else 0)

# A qualified crew can relay freight in either direction between
# its through service and one local. Always preserve a yard ticket.
func pilot(at: Array) -> bool:
	if not pilots and not locals: return false
	var coach := next(at,0)
	var freight := next(at,1)
	if locals.has(coach) and freight in locals[coach]: return true
	return (pilots.has(coach) and freight in pilots[coach]) or (pilots.has(freight) and coach in pilots[freight])

func relay_stop(at: Array,line: int) -> int:
	if not pilots or line!=next(at,0): return -1
	var freight := next(at,1)
	if pilots.has(line) and freight in pilots[line]: return pilots[line][1]
	if pilots.has(freight) and line in pilots[freight]: return pilots[freight][1]
	return -1

func relay_aboard() -> int:
	if aboard.size()!=2: return -1
	var at := [cursor[0]-1,cursor[1]-1]
	return relay_stop(at,next(at,0))

func star_at(at: Array,line: int) -> int:
	if not meeting(at) or line!=next(at,0): return 0
	var call: Array = queues[1][at[1]]
	return 1<<(6*call[1]+call[2])

func recover_relays(saved: Variant,stars: Variant = 0):
	if not pilots and not meetings: return
	if stars is int and stars>=0 and stars<(1<<18):
		for slot in meetings: freight_stars |= stars&(1<<slot)
	if saved is int and saved in range(8):
		for ends in pilots.values(): relay_stops |= saved&(1<<ends[1])
	# Only walk validated histories, never a draft or an unrun suffix.
	var active := charter
	for entry in [[active,runs],[false,record],[true,charter_record],[true,paused[0] if paused else []]]:
		if not entry[1]: continue
		select_schedule(entry[0])
		var at := [0,0]
		for line in entry[1]:
			freight_stars |= star_at(at,line)
			var town := relay_stop(at,line)
			if town>=0: relay_stops |= 1<<town
			at = advance(at,line)
	select_schedule(active)

func pact(at: Array) -> bool:
	if at[0]>=9 or at[1]>=9 or shared(at): return false
	var guests: int = queues[0][at[0]][1]
	return partners[guests]==queues[1][at[1]][1]

func feeder(at: Array) -> int:
	if not has_feeder or at[0]>=9 or at[1]>=9 or shared(at): return -1
	var source: int = queues[1][at[1]][1]
	var stop: int = feeders[source]
	if stop>=0 and calls[next(at,0)]&(1<<stop): return stop
	return -1

func feeder_aboard() -> int:
	if aboard.size()!=2: return -1
	var at := [cursor[0]-1,cursor[1]-1]
	return -1 if pact(at) else feeder(at)

func meeting_line(call: Array) -> int:
	return meetings.get(call[1]*6+call[2],-1)

func meeting(at: Array) -> bool:
	if not meetings or at[0]>=9 or at[1]>=9: return false
	var coach := next(at,0)
	return coach>=3 and coach==meeting_line(queues[1][at[1]])

func free_relay(at: Array) -> bool:
	return meeting(at) or pilot(at) or pact(at) or (has_feeder and feeder(at)>=0)

func transfer(at: Array) -> bool:
	if free_relay(at): return true
	return left(at)>0 and next(at,0)!=next(at,1) and next(at,0) in junction and next(at,1) in junction

func carries(at: Array,kind: int,line: int) -> bool:
	return next(at,kind)==line or (kind==1 and next(at,0)==line and transfer(at))

func advance(at: Array,line: int) -> Array:
	var after := [at[0]+int(next(at,0)==line),at[1]+int(carries(at,1,line))]
	if tickets and after!=[9,9]:
		var used := tickets-left(at)+int(line==next(at,0) and not free_relay(at) and transfer(at))
		if used: after.append(used)
	return after

func options(at: Array) -> Array:
	var lines := []
	for i in 2:
		var line := next(at,i)
		if line>=0 and line not in lines: lines.append(line)
	return lines

# Minimum remaining departures over the two ordered lists.
func remaining(at: Array) -> int:
	if at==[9,9]: return 0
	var key: int = left(at)*100+at[0]*10+at[1]
	if not costs.has(key):
		var best := 19
		for line in options(at): best = mini(best,1+remaining(advance(at,line)))
		costs[key] = best
	return costs[key]

func choices(c) -> Array:
	prepare(c)
	return options(cursor)

func recommended(at := cursor) -> int:
	var lines := options(at)
	if not lines: return -1
	if lines.size()==2 and remaining(advance(at,lines[1]))<remaining(advance(at,lines[0])):
		return lines[1]
	return lines[0]

func load_name(kind: int,at: int) -> String:
	var call: Array = queues[kind][at]
	return (GUESTS if kind==0 else FREIGHT)[call[1]][call[2]]

func cargo(line: int) -> String:
	var parts := []
	for kind in 2:
		if carries(cursor,kind,line): parts.append(load_name(kind,cursor[kind]))
	return "  +  ".join(parts)

func shared(at: Array) -> bool:
	return next(at,0)>=0 and next(at,0)==next(at,1)

func hint(line: int) -> String:
	if cursor[0]==9 or cursor[1]==9: return "Last calls    •    "+("Freight" if cursor[0]==9 else "Coach")
	if meeting(cursor): return "Loading crew    •    Take both" if line==next(cursor,0) else "Freight only    •    Hold coach"
	if pact(cursor): return "Pact    •    Take both free" if line==next(cursor,0) else "Freight only    •    Hold coach"
	var stop := feeder(cursor)
	if stop>=0: return "Feeder at "+ABBR[stop]+"    •    Both" if line==next(cursor,0) else "Freight only    •    Hold coach"
	if pilot(cursor): return "Free relay    •    Take both" if line==next(cursor,0) else "Freight only    •    Hold coach"
	if transfer(cursor): return "Yard    •    Take both" if line==next(cursor,0) else "Freight only    •    Hold coach"
	if shared(cursor): return "Together    •    One train serves both"
	var then := advance(cursor,line)
	if then[0]==9 or then[1]==9: return "Then finish the "+("freight runs" if then[0]==9 else "coach runs")
	if meeting(then): return "Then meet the loading crew"
	if pact(then): return "Then share with a circuit partner"
	if feeder(then)>=0: return "Then collect at "+ABBR[feeder(then)]
	if pilot(then): return "Then share with a qualified crew"
	if transfer(then): return "Then share via "+ABBR[junction[0]]+" yard"
	if shared(then): return "Next    •    Share the "+ABBR[next(then,0)]+" train"
	return "Then "+ABBR[next(then,0)]+" or "+ABBR[next(then,1)]

func reunion_aboard() -> bool:
	return aboard.size()==2 and aboard[0][0]==aboard[1][0] and aboard[0][1]==aboard[1][1]

func loading_stops(stars: int) -> int:
	var stops := 0
	for call in queues[0]:
		if stars&(1<<(6*call[1]+call[2])) and meeting_line(call)>=0:
			stops |= calls[call[0]] & calls[meeting_line(call)]
	return stops

func loading_crew() -> int:
	if aboard.size()!=2 or not meeting([cursor[0]-1,cursor[1]-1]): return -1
	var freight: Array = queues[1][cursor[1]-1]
	# The loading town is the single stop shared by the two through lines.
	var mask: int = calls[freight[0]] & calls[meeting_line(freight)]
	return calls.find(mask)

func pact_aboard() -> bool:
	if aboard.size()!=2: return false
	# Both queues advanced on this trip. A normal same-line match
	# doesn't spend a transfer or call on a circuit partner.
	return pact([cursor[0]-1,cursor[1]-1])

func arrive(c,line: int) -> bool:
	aboard = []
	if line not in choices(c): return false
	for kind in 2:
		if carries(cursor,kind,line):
			var call: Array = queues[kind][cursor[kind]]
			aboard.append([call[1],call[2],kind])
	if plan:
		if plan.front()==line: plan.pop_front()
		else: plan.clear()
	var stop := relay_stop(cursor,line)
	var extended := stop>=0 and not relay_stops&(1<<stop)
	if extended:
		relay_stops |= 1<<stop
		if c.winter.job>=0: c.winter.fit_engine(c)
	var earned := connection(cursor,line)&~post
	var reserved := reunions.match_bit(self,cursor,line)&~reunions.earned
	reunions.earned |= reserved
	post |= earned
	var star := star_at(cursor,line)
	freight_stars |= star
	if star and c.winter.job>=0: c.winter.fit_engine(c)
	c.report = cargo(line)+" arrived"
	cursor = advance(cursor,line)
	runs.append(line)
	if reserved and c.winter.job>=0: c.winter.fit_reunion(c)
	if cursor==[9,9]:
		remember()
		c.winter.fit_reunion(c)
		c.report = (title(c) if charter else c.ENDINGS[c.home])+"    •    "+str(18-runs.size())+" shared trains"
	if extended: c.report += "    •    Winter engine reaches "+c.NAMES[c.built[0]]+" and "+c.NAMES[stop]
	if reserved: c.report += "    •    Spring seat for "+GUESTS[aboard[0][0]][aboard[0][1]]
	if earned: c.report += "    •    Two-way mail on "+post_names(earned)
	return true

func pause_charter():
	if not charter or cursor==[9,9] or not record: return
	paused = [runs.duplicate(),plan.duplicate()]
	select_schedule(false)
	runs = record.duplicate()
	plan.clear()
	cursor = [9,9]

func restart(use_charter := false):
	if use_charter and not record: return
	select_schedule(use_charter)
	legacy = false
	runs.clear()
	plan.clear()
	cursor = [0,0]
	if charter and paused:
		runs = paused[0]
		plan = paused[1]
		cursor = replay(runs)
		paused = []

func bonus() -> int:
	return 0 if not record else 18-record.size()

func replay(history: Variant) -> Array:
	if not history is Array or history.size()>18: return []
	var at := [0,0]
	for line in history:
		if not line is int or line not in options(at): return []
		at = advance(at,line)
	return at

func restore(c,data: Variant):
	if c.built.size()!=9: return
	if data is Array and data.size() in [4,5] and data[3] is Array and data[3].size()==3:
		var valid := true
		for i in 3:
			var n = data[3][i]
			if not n is int or n<0 or n>c.orders.sent[i].size(): valid = false
		if valid: linked = data[3].duplicate()
	prepare(c)
	if not data is Array or data.size() not in [2,3,4,5]:
		legacy = data==null and c.finale>0
		return
	# Validate each best run under its own manifest, including transfer tickets.
	if replay(data[1])==[9,9]:
		record = data[1].duplicate()
	elif not data[1] is Array or data[1]:
		c.finale = 0
		return
	if data.size()==5:
		var extra = data[4]
		if not record or not extra is Array or extra.size()!=3 or not extra[0] is bool:
			c.finale = 0
			return
		select_schedule(true)
		if replay(extra[1])==[9,9]: charter_record = extra[1].duplicate()
		if not extra[0]:
			var hold = extra[2]
			if hold is Array and hold.size()==2 and hold[0] is Array and hold[1] is Array:
				var pos := replay(hold[0])
				if pos and pos!=[9,9] and hold[1].size()<=18 and replay(hold[0]+hold[1]):
					paused = hold.duplicate(true)
			select_schedule(false)
	var at := replay(data[0])
	if not at:
		c.finale = 0
		return
	cursor = at
	runs = data[0].duplicate()
	if data.size()>=3 and data[2] is Array and data[2].size()<=18 and replay(runs+data[2]):
		plan = data[2].duplicate()
	if cursor==[9,9]: remember()
	c.finale = runs.size()
