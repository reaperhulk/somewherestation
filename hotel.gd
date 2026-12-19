extends RefCounted

# Each room serves one route. A guest's freight comes from the next town.
const COST = [170,210,250]
const GUEST = ["Rosa","Julián","Nell"]
const TRADE = ["photographer","violin maker","quilter"]
const PARCEL = ["Glass plates","Maple blanks","Indigo cloth"]
const BONUS = 18
const COAT := ["763548","33576a","497953"]
const HAIR := ["322422","271916","827362"]
const HAT := ["e8bd75","35261f","c77a34"]
const SKIN := ["c7824a","945b32","dea575"]

static func traveler(room: int) -> String:
	return GUEST[room]+" the "+TRADE[room]

const LETTERS = [
	["Save me a seat on the shady side. I’ve a camera on my lap and a whole night crew to fit on one little plate.",
	"The porter has brushed his coat twice. If my glass plates come today, I can catch him before he gets coal dust on it again.",
	"Mind the box on the way home. There are eight men and a dog asleep in there, all wrapped in black paper."],
	["There’s a girl at the hotel who plays by ear. I’d like to hear what she makes of a waltz my mother taught me.",
	"Could you bring my maple blanks? I need a piece just two fingers wide to stand up under those strings.",
	"I’ve put the old bridge in my pocket. I want to show the fellows back home how thin a tune can hang by."],
	["I’ll bring the quilt if you’ll promise me the big table by the window. I’ve got three towns to spread out.",
	"Would you ask after my indigo cloth? I tried a strip of sky for the creek, but that water wants a deeper blue.",
	"All I’m taking home is a bag of scraps. There’s enough left over for a little pillow for the porter’s dog."]
]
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
			var item: int = making[arrivals]
			if item>=0:
				homes[item] = freight
				making[arrivals] = -1
				report.append(WORKS[item][0]+" sent")
				if finished(arrivals)==3: report.append("New guestbook page")
			stays[arrivals] += 1
			rooms[arrivals] = READY
			report.append(GUEST[arrivals]+" signed out")
		else:
			rooms[arrivals] = VISITING
			report.append(GUEST[arrivals]+" checked in")
	if parcel>=0:
		making[parcel] = commission(parcel,passenger)
		if making[parcel]>=0: report.append("Made "+WORKS[making[parcel]][0])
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

# A repeat visitor works from a story brought by the passengers on the
# supply train. Freight on the journey home carries the original away.
const WORKS := [
	["High water","A ferryman points to a nick in the cliff. Rosa sets him on a ladder with his hat level with the flood of ’62."],
	["The pear thief","The orchard boys swear it was a bear. Rosa’s plate shows a mule with one ear through the fence."],
	["Sunday shoes","The band asks for a formal portrait. Below the polished horns Rosa catches twelve pairs of bare feet in the creek."],
	["The ferry bell","A boatman hums the pitch of his old bell. Julián fits a little fiddle with a single low string to match it."],
	["Picking time","A girl taps out the rhythm of the ladders moving along the rows. Julián writes it down in the lid of a fiddle case."],
	["Two bows","A fiddler with a stiff wrist shows Julián his grip. The new short bow weighs less than the ribbon tied around it."],
	["Red steps","A mason sketches the stair he cut into the bluff. Nell pieces each step from a different shade of red."],
	["Late frost","A grower brings a twig of frozen blossoms. Nell leaves half a dozen white knots on the dark blue quilt."],
	["The bend","A conductor draws the river from memory. Nell lets it run off one edge of the quilt and back in at the foot."]
]
const HOMES := [
	["The print hangs by the ferry timetable.","The fruit packers mount it above the scale.","The band puts the picture on its next playbill."],
	["The ferryman’s daughter plays for the last crossing.","The pickers try it out at the harvest dance.","The band makes room for a fiddle in the front row."],
	["It warms the watchman on the night ferry.","The nursery hangs it behind the cradle.","The players spread it on the bank between sets."]
]
var making := [-1,-1,-1]
var homes := [-1,-1,-1,-1,-1,-1,-1,-1,-1]

func finished(room: int) -> int:
	return 3-homes.slice(3*room,3*room+3).count(-1)

# The town with two or more originals sends the last page. With one
# in each town, the guest hears from the whole line instead.
const LAST_PAGES := [
	["The ferry clerk put my pictures on hinges over the timetable. He swears the boat runs just as often. Folks have taken to missing it on purpose.",
	"The packers sent me a photograph of my photographs. Down in the corner, reflected in the glass, there’s a boy on a crate working the shutter with a string.",
	"The band has taken to posing between numbers. They hold still till a little fellow in the front row shouts ‘Next plate!’ Then the cornet comes in.",
	"I got a strip of paper by mail, folded like a little book. Somebody traced the horizon in each of my pictures and joined the three with a single pencil line."],
	["The ferryman’s daughter plays down on the landing now. When her father gets to the far bank he lifts one oar. That means play it again.",
	"The pickers asked me to mend a fiddle with pear juice in it. I shook out two seeds. We planted them by the dance floor.",
	"The band sent me a chair with my name painted on the back. I went down on Sunday to explain I’m a maker. They handed me a bow.",
	"Three envelopes came for the girl upstairs, each with four bars of music. She played them in the order the mail came in. Then she tried the order the trains go out."],
	["The ferry watchman asked for a pocket in every quilt. I sewed him one big enough for his pipe. He sent a drawing of a kitten asleep in it.",
	"The nursery children lie awake counting my stitches. Their teacher says I might leave a nice stretch of plain cloth next time.",
	"The band took my sewing down to the river. By dusk the little ones were asleep on it and the drummer was keeping time with his thumbs.",
	"Three parcels of scraps came back, one from each town. I made the porter’s dog his pillow at last. In the morning he’d dragged it under Rosa’s photograph."]
]

func last_page(room: int, freight := -1) -> int:
	var destinations := homes.slice(room*3,room*3+3)
	# Project the packed original onto a copy while browsing fares.
	if freight>=0 and making[room]>=0:
		destinations[making[room]%3] = freight
	if -1 in destinations: return -1
	for town in 3:
		if destinations.count(town)>=2: return town
	return 3

func commission(room: int, passenger: int) -> int:
	var item := room*3+passenger
	if rooms[room]==VISITING and stays[room]>0 and homes[item]<0: return item
	return -1

func restore_work(data: Variant):
	if not data is Array or data.size()!=2: return
	var current = data[0]
	var places = data[1]
	if not current is Array or current.size()!=3 or not places is Array or places.size()!=9: return
	for i in 9:
		if not places[i] is int or places[i] not in range(-1,3): return
	for room in 3:
		var item = current[room]
		if not item is int: return
		if item!=-1:
			if item not in range(9) or item/3!=room or rooms[room]!=PACKED or stays[room]<1 or places[item]!=-1: return
		var count: int = 3-places.slice(room*3,room*3+3).count(-1)
		if count>maxi(0,stays[room]-1): return
	making = current
	homes = places

const RETURN_NOTES := [
	["The porter’s dog knows my step now. Leave the key with him if you like.",
	"Send the glass plates on a train with good company. I’d like to hear what they saw on the way here.",
	"I’ve wrapped the lens in my shawl again. Remind me to unpack it before the wind gets up."],
	["Has the girl upstairs learned another waltz? I’ve worn the first one out.",
	"I need maple blanks and a little conversation. A fellow can hear a tune in the way people talk.",
	"I’ll take the early train. I promised to tune a piano before supper."],
	["Save a corner of that table for me. I’ll bring my own lamp this time.",
	"Send along the indigo cloth. Ask the passengers what they’d put beside it.",
	"I’ve swept up every scrap and still there’s a blue thread on your sleeve."]
]

func letter(room: int) -> String:
	if making[room]>=0:
		return "I’ve finished ‘%s’. Give it a good home, will you? I’ll see it onto the freight car myself."%WORKS[making[room]][0]
	var notes := RETURN_NOTES if stays[room]>0 else LETTERS
	return notes[room][rooms[room]-READY]

# Each town writes back about the original. The copy on the flower box
# preserves both the work and the destination of the homeward freight.
const THANKS := [
	["He says the water was higher. We gave him a pencil and let him put a mark on the frame.",
	"Our tallest picker stood beside the ladder in the picture. He could have saved the ferryman a rung.",
	"The old cornet player remembers that flood. His horn came downriver in a wash tub, still in its case."],
	["The mule came across on Tuesday. We knew him by the ear and charged him a pear.",
	"We’ve moved the fence back a foot. He’s taken to waiting at the gate with a basket.",
	"We called the dance The Pear Thief. At the end of every figure you trade partners and keep the pear."],
	["We found a pair of boots in the reeds. Ask the third man from the left if he takes a ten.",
	"Our crew posed for a picture too. We kept our boots on and hung our hats in the trees.",
	"People bring towels to our concerts now. We play the last number standing ankle deep."],
	["She can fool the boatman with that low note. Twice he’s put out from shore with nobody aboard.",
	"It sounds just like the dinner bell. We’ve agreed to save that string for the end of the dance.",
	"With that low note under the horns you can almost feel the deck move."],
	["She plays the ladder tune a little slower. The oars fall in with it all the way across.",
	"The girl who taught you the tune has added a verse. It takes a whole row of trees to sing it.",
	"We left a bar for the sound of the ladder. Our drummer brings a little wooden step."],
	["The short bow fits in her coat. She plays on the way home while her father rows.",
	"Our fiddler played all evening. This morning he could still button his own cuffs.",
	"The fellow with the stiff wrist took the solo. He came back for an encore without the ribbon."],
	["The watchman counted the steps. You even got the chipped one just above the landing.",
	"The little ones climb the red steps with two fingers. At the top they turn around and try the other hand.",
	"On picnic days the smallest player sits on the top step. He calls it the best seat in the house."],
	["He runs a thumb over the six knots on cold nights. He says it helps him count the hours till dawn.",
	"The first blossom on the nursery tree opened today. We put a seventh knot beside yours.",
	"Someone left real blossoms on the quilt after rehearsal. We pressed them in the book of marches."],
	["He folds the quilt till the two ends of the river meet. That way the boat always comes home.",
	"The children sail a walnut shell along the blue strip. A button at the far end marks the landing.",
	"We laid it out beside the creek. The conductor got the bend exactly right, down to the little island."]
]
