extends RefCounted

# Each room serves one route. A guest's freight comes from the next town.
const COST = [170,210,250]
const GUEST = ["Rosa","Julián","Nell"]
const TRADE = ["photographer","violin maker","quilter"]
const PARCEL = ["Glass plates","Maple blanks","Indigo cloth"]
const BONUS = 18
const ARRIVAL = [
	"Rosa wants a portrait of the night crew. They’ve only ever been the blur behind the train.",
	"Julián hears a fiddle through the wall. Its owner has been playing with a cracked bridge since spring.",
	"Nell unfolds a quilt with a gap in its center. Each square came from a different family along the line."
]
const DEPARTURE = [
	"The crew held still for eight seconds. Even the porter’s dog managed six.",
	"At dawn a clear high note wakes the hotel. Julián is already downstairs with his bag.",
	"Nell stitches the river in blue across the last square. The whole valley fits on one bed."
]
const ENTRY = [
	"“The dog came out twice. I’ve promised him both prints.”    — Rosa",
	"“The girl upstairs paid me with a tune. I whistled it all the way home.”    — Julián",
	"“I left the quilt in the lobby. Look for the tiny red caboose.”    — Nell"
]
enum { CLOSED, READY, VISITING, PACKED }
var rooms := [CLOSED,CLOSED,CLOSED]
var stays := [0,0,0]

func signatures() -> int:
	return 3-stays.count(0)

func shipment(room: int) -> int:
	return (room+1)%3

func match_room(kind: int, destination: int) -> int:
	if destination not in range(3):
		return -1
	if kind==0:
		return destination if rooms[destination] in [READY,PACKED] else -1
	var room := (destination+2)%3
	return room if rooms[room]==VISITING else -1

func task(room: int) -> String:
	match rooms[room]:
		READY: return "Welcome "+GUEST[room]
		VISITING: return PARCEL[room]+" for "+GUEST[room]
		PACKED: return "%s home    •    $%d included"%[GUEST[room],BONUS]
	return ""

func settle(passenger: int, freight: int) -> String:
	# Resolve both bookings before changing either room. A guest must
	# spend at least one night here before receiving their parcel.
	var arrivals := match_room(0,passenger)
	var parcel := match_room(1,freight)
	var report := []
	if arrivals>=0:
		if rooms[arrivals]==PACKED:
			stays[arrivals] += 1
			rooms[arrivals] = READY
			report.append(GUEST[arrivals]+" signed out")
		else:
			rooms[arrivals] = VISITING
			report.append(GUEST[arrivals]+" checked in")
	if parcel>=0:
		rooms[parcel] = PACKED
		report.append(GUEST[parcel]+" received a parcel")
	return "    •    ".join(report)

func restore(data: Variant):
	if not data is Array or data.size()!=2:
		return
	for row in data:
		if not row is Array or row.size()!=3:
			return
		for value in row:
			if not value is int or value<0:
				return
	for room in 3:
		if data[0][room]>PACKED or (data[0][room]==CLOSED and data[1][room]>0):
			return
	rooms = data[0]
	stays = data[1]
