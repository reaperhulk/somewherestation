extends RefCounted

# The store buys for the current project. Stamps and open waybills are
# authoritative, including when the timetable forecasts another day.
const COACH := 0
const FREIGHT := 1
const BOTH := 2
const FIRST := 6
const RETURN := 9
const LATE := 4
const TOGETHER := 14
const REQUESTS := [
	[FREIGHT,BOTH,FREIGHT],
	[COACH,FREIGHT,COACH],
	[BOTH,COACH,BOTH]
]
const CALLS := [
	["Stakes before the survey","Roofing tin with the Ortegas","Press before the printers"],
	["Ranch hands before the posts","Desks before the pupils","Inés before the saplings"],
	["Music with the band","Diggers before the pipes","Medicines with the nurses"]
]

const LETTERS := [
	["Send the stakes ahead. I’ll follow the line up the ridge.   — Marta",
	"We’ll sleep dry if the tin rides with us.   — The Ortegas",
	"Send the press ahead. It’ll take a day to set the type.   — Edith"],
	["We’ll mark the fence line before the posts arrive.   — Tomás",
	"Desks first, please. I have twenty names to paint.   — Mrs. Reed",
	"Let me dig the holes before you send the trees.   — Inés"],
	["We’ll bring the music on the train with us.   — Mr. Bell",
	"We’ll dig the trench. Send the pipes after us.   — The Diaz brothers",
	"The medicine chest stays with the nurses.   — Dr. Chen"]
]

static func active(s) -> bool:
	return s.store_orders and s.level in [2,3] and s.stamps.min()<3

static func wants(s, town: int) -> int:
	if town<0 or town>=3 or s.stamps[town]>=3: return -1
	if s.charter.held[town]: return FREIGHT if s.charter.held[town]==s.charter.PEOPLE else COACH
	return REQUESTS[town][s.stamps[town]]

# Only a first car that matched the request earns the full follow-up.
static func follow_up(s, town: int, missing: int) -> int:
	return RETURN if REQUESTS[town][s.stamps[town]]==1-missing else LATE

static func single(s, kind: int, town: int) -> int:
	if wants(s,town)!=kind: return 0
	return follow_up(s,town,kind) if s.charter.held[town] else FIRST

static func together(s, p: int, f: int) -> int:
	return TOGETHER if p==f and active(s) and wants(s,p)==BOTH else 0

static func caption(s, town: int) -> String:
	var kind := wants(s,town)
	if kind<0: return "All requests filled"
	if s.charter.held[town]:
		return "%s wanted    +$%d"%[s.request(kind,town),follow_up(s,town,kind)]
	return "%s    +$%d"%[CALLS[town][s.stamps[town]],TOGETHER if kind==BOTH else FIRST]

# Explain the selected car separately from an unclaimed offer.
static func breakdown(s, kind: int, town: int, other: int) -> String:
	if together(s,town,other): return "Pair bonus +$%d"%TOGETHER if kind==COACH else ""
	var price := single(s,kind,town)
	if price:
		if s.charter.held[town]: return "$%d connection included"%price
		return CALLS[town][s.stamps[town]]+"    •    $%d included"%price
	if town!=other and wants(s,town)>=0: return "Order    /    "+caption(s,town)
	return ""

static func upcoming(s, p: int, f: int) -> String:
	if not active(s): return ""
	var offers := []
	for town in 3:
		var after: int = s.charter.after(s,town,p,f)
		if after==s.charter.held[town]: continue
		if after==s.charter.COMPLETE:
			var stage: int = s.stamps[town]+1
			if stage==3: continue
			var kind: int = REQUESTS[town][stage]
			var item: String = [s.PEOPLE[town][stage],s.CARGO[town][stage],s.TOWNS[town]+" pair"][kind]
			offers.append("%s +$%d"%[item,TOGETHER if kind==BOTH else FIRST])
		else:
			var kind := FREIGHT if after==s.charter.PEOPLE else COACH
			offers.append("%s +$%d"%[s.request(kind,town),follow_up(s,town,kind)])
	return "Tomorrow    /    "+"    •    ".join(offers) if offers else ""
