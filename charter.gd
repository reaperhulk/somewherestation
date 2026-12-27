extends RefCounted

# A town can hold one half of its current request. The next stamp starts
# a fresh request, so a through train can never carry surplus credit.
const EMPTY := 0
const PEOPLE := 1
const GOODS := 2
const COMPLETE := 3
const LOCAL := [
	["Canyon hikers","Stock hands","Valley musicians"],
	["Printer’s ink","Apple barrels","Brass instruments"]
]
const WAITING := [
	[
		"Marta has her compass out. She needs the stakes to mark the road before the shadows move.",
		"The Ortegas are eating supper on their new porch. They’ve set a bucket under the one patch of open sky.",
		"Edith is setting the first headline by hand. There’s just room for the news that her press has arrived."
	],[
		"Tomás has tied a line between two trees to show where the corral will go. The calves step right over it.",
		"Mrs. Reed’s pupils have claimed the windowsills. Every one of them wants the first desk by the door.",
		"Inés has dug six holes by the creek. The children keep checking to see if the trees have come."
	],[
		"Mr. Bell has the band tuning up on the steps. They all know the first bar. Nobody agrees on the second.",
		"The Diaz brothers have followed the spring down to Main Street. All they need now is a length of pipe.",
		"Dr. Chen has opened the shutters and boiled the kettle. There’s a clean shelf waiting for her supplies."
	]
]
const STORED := [
	[
		"A bundle of stakes lies beside the trail. Somebody has tied a red ribbon to the one meant for the summit.",
		"The tin is stacked on the Ortega porch. A little rain on it and the whole street hears a drumroll.",
		"The press is in the front window. Every passerby stops to read the blank sheet clamped inside it."
	],[
		"The fence posts are lined up at the siding. A meadowlark has already chosen a favorite.",
		"The desks stand in three tidy rows. A fresh pencil waits in the groove of each one.",
		"The depot agent has wrapped the roots in wet sacking. Inés sent word to keep them in the shade."
	],[
		"The band’s new march is here. Our porter can read music, but his whistle only reaches the third line.",
		"The pipes are stacked beside the dry fountain. The children speak into one end and listen at the other.",
		"A white crate has arrived for Dr. Chen. The clinic key hangs beside it on a loop of blue thread."
	]
]

var held := [EMPTY,EMPTY,EMPTY]
var stage_guests := 0

func waiting() -> int:
	return 3-held.count(EMPTY)

func after(s, town: int, p: int, f: int) -> int:
	if s.stamps[town]>=3:
		return EMPTY
	return held[town] | (PEOPLE if town==p else EMPTY) | (GOODS if town==f else EMPTY)

func awards(s, p: int, f: int) -> Array:
	var towns := []
	for town in 3:
		if after(s,town,p,f)==COMPLETE:
			towns.append(s.TOWNS[town])
	return towns

func preview(s, p: int, f: int) -> Array:
	var lines := []
	for town in 3:
		var next := after(s,town,p,f)
		if next==COMPLETE:
			lines.append("Stamp for "+s.TOWNS[town])
		elif next!=held[town]:
			lines.append(s.TOWNS[town]+" needs "+("freight" if next==PEOPLE else "passengers")+" next")
	return lines if lines.size() else ["Regular fares only"]

func story(s, town: int) -> String:
	var index: int = s.stamps[town]
	if index>=3:
		return s.LETTERS[town][2]
	if held[town]==EMPTY:
		return "Send both bookings together or split this request across trains. Either half can arrive first."
	return (WAITING if held[town]==PEOPLE else STORED)[town][index]

# A negative date records a project completed across two departures.
# Two second stamps on one day identify the shared train in old saves too.
func sister_line(c) -> int:
	for line in range(3,6):
		var key: int = c.KEYS[line]
		var day: int = dates[3*(key/3)+1]
		if day<0 and dates[3*(key%3)+1]==day: return line
	return -1

func sister_goods(c,line: int) -> Array:
	if line<3 or c.home<0 or c.built.size()>=9 or line!=sister_line(c): return []
	var key: int = c.KEYS[line]
	var goods := [0,0,0]
	goods[key/3] = 1+mini(2,c.built.count(key%3))
	goods[key%3] = 1+mini(2,c.built.count(key/3))
	return goods

func sister_hint(c,line: int) -> String:
	var goods := sister_goods(c,line)
	if not goods: return ""
	var crew := "Winter crew hired" if c.winter.sister_line==line else "Two gold stops also hire the winter crew"
	return "Sister towns    /    Two gold stops earn +"+c.quantities(goods)+"\nEach new work increases the other town’s shipment, up to three each.\n"+crew+"    •    Three works in each town let them trade six wagons."

func deliver(s, p: int, f: int, notes: Array) -> String:
	var earned := []
	var letter := ""
	var opened := []
	for town in 3:
		var next := after(s,town,p,f)
		if next==held[town]:
			continue
		if next==COMPLETE:
			dates[town*3+s.stamps[town]] = s.day if held[town]==EMPTY else -s.day
			s.stamps[town] += 1
			s.council.plans.complete(s,town,notes)
			held[town] = EMPTY
			notes.append("%s stamp    •    %d / 3"%[s.TOWNS[town],s.stamps[town]])
			earned.append(s.TOWNS[town])
			letter = s.LETTERS[town][s.stamps[town]-1]
			notes.append(letter)
		else:
			if next==GOODS: early_freight[3*town+s.stamps[town]] = s.day
			held[town] = next
			opened.append(s.TOWNS[town])
			notes.append(s.TOWNS[town]+"    •    "+story(s,town))
	if earned.size()==2:
		if s.stamps[p]==2 and s.stamps[f]==2:
			notes.append("Sister towns    /    "+s.council.NAMES[sister_line(s.council)]+"    •    After choosing home, stop on gold twice for supplies.")
		return "Two stamps    •    "+" and ".join(earned)
	if earned.size()==1:
		return letter
	if opened.size():
		return "Connections in "+" and ".join(opened)+"    •    See Town for waybills."
	return "Regular fares. Your waybills are unchanged."

func restore(data: Variant, stamps: Array):
	if not data is Array or data.size()!=3:
		return
	for i in 3:
		if not data[i] is int or data[i] not in [EMPTY,PEOPLE,GOODS] or (stamps[i]>=3 and data[i]!=EMPTY):
			return
	held = data.duplicate()

func needs(s, town: int) -> String:
	if s.stamps[town]>=3:
		return "All three requests filled"
	if held[town]==PEOPLE:
		return "Needs "+s.CARGO[town][s.stamps[town]].to_lower()
	if held[town]==GOODS:
		return "Waiting for "+s.PEOPLE[town][s.stamps[town]]
	return "Send both together or over two trips"

# A town letter can complete an existing booking, but never displaces it.
func invitation(s, town: int, work: String, train: String) -> Dictionary:
	var stage: int = s.stamps[town]
	if stage>=3 or s.album.selected>=0 or s.district.pledge>=0: return {}
	var key := route(s,town)
	if s.reminder()>=0 and not (s.done&3):
		key = s.reminder()
	elif (s.done&3)==3:
		key = s.manifest[0]*3+s.manifest[1]
	elif held[town]==EMPTY:
		if s.manifest[0]>=0: key = s.manifest[0]*3+town
		elif s.manifest[1]>=0: key = town*3+s.manifest[1]
	var p := key/3
	var f := key%3
	if s.manifest[0] not in [-1,p] or s.manifest[1] not in [-1,f]: return {}
	var next := after(s,town,p,f)
	if next==held[town]: return {}
	var tasks := []
	if next==COMPLETE: tasks.append(work)
	elif next==PEOPLE: tasks.append("Next load    /    "+s.CARGO[town][stage])
	else: tasks.append("Next coach    /    "+s.PEOPLE[town][stage])
	for name in awards(s,p,f):
		if name!=s.TOWNS[town]: tasks.append(name+" stamp")
	return {"key":key,"train":train,"items":tasks,"change":false,"town":town}

func route(s, town: int) -> int:
	if s.stamps[town]>=3:
		return -1
	if held[town]==EMPTY:
		return town*4
	var other := 0 if held[town]==PEOPLE else 1
	var best := -1
	var score := -1
	for i in 3:
		if s.manifest[other]>=0 and s.manifest[other]!=i:
			continue
		var p := i if other==0 else town
		var f := town if other==0 else i
		var value: int = s.pair_quote(p,f)
		if i!=town and s.stamps[i]<3:
			if after(s,i,p,f)==COMPLETE:
				value += 100
			elif held[i]==EMPTY:
				value += 50
		if value>score:
			score = value
			best = p*3+f
	return best

# Each small square on the dedication ticket records the day of a stamp.
# A negative day marks a request finished by a connecting train. Zero is
# an undated stamp from an older save, or a request still outstanding.
var dates := [0,0,0,0,0,0,0,0,0]
var dedication := 0

func restore_dates(data: Variant, s):
	if not data is Array or data.size()!=10:
		return
	if not data[9] is int or data[9]<0 or data[9]>s.day or (s.level!=4 and data[9]!=0):
		return
	for i in 9:
		var d = data[i]
		if not d is int or d<=-s.day or d>=s.day:
			return
		if d==0:
			continue
		if i%3>=s.stamps[i/3] or (data[9]>0 and absi(d)>=data[9]):
			return
		if i%3>0 and absi(d)<=absi(data[i-1]):
			return
	dates = data.slice(0,9)
	dedication = data[9]

# A freight-first arrival is the only date missing from the stamp and
# passenger book. Keep it even when the register rolls over.
var early_freight := [0,0,0,0,0,0,0,0,0]

func restore_freight(s, data: Variant):
	if not s.integers(data,9,0): return
	for i in 9:
		var day: int = data[i]
		if not day or day>=s.day or day in early_freight: continue
		if i%3 and day<=absi(dates[i-1]): continue
		if dates[i]<0:
			if day>= -dates[i] or s.seats.days[i]!=-dates[i]: continue
		elif i%3!=s.stamps[i/3] or held[i/3]!=GOODS:
			continue
		early_freight[i] = day

func freight_day(s, i: int) -> int:
	if dates[i]>0: return dates[i]
	if dates[i]<0 and s.seats.days[i]>0 and s.seats.days[i]< -dates[i]:
		return -dates[i]
	return early_freight[i]

# On the back of the ticket, the people who waited get the last word.
# Each row is a through train, passengers first, then freight first.
const MARGINS := [
	["Marta marked the last stake with the stub of her ticket. The road begins where the punch went through.",
	 "Marta used her shadow for the first survey mark. By the time the stakes came, the road had turned a little.",
	 "We left the ribbon on the summit stake. Marta could pick it out from the train before we even stopped."],
	["The boys rode home on the cart with the tin. Elena says you could hear them coming over every rut.",
	 "The Ortegas kept the bucket from that first supper. Now it catches peaches from the porch roof.",
	 "Elena knew which house was hers by the noise the rain made on the stack of tin."],
	["Edith printed one ticket on the new press before we got it off the wagon. It says GOOD FOR ONE PUSH.",
	 "Edith had the type ready. We could read the first headline in the mirror behind the barber’s chair.",
	 "The blank page in the window filled up with penciled news. Edith printed it just as she found it."],
	["Ben rode the last fence post down the ramp. Tomás charged him a nickel for the ride and gave him change.",
	 "The calves stepped over the string. When the posts came, Ben tied it across the gate for a finish line.",
	 "Tomás moved the whole fence a foot to the left so the meadowlark could keep her post."],
	["The class counted the desks through the slats. They counted one twice and had to invent another pupil.",
	 "The children had learned to write on the windowsills. Mrs. Reed put the new desks up against the glass.",
	 "The porter sharpened every pencil. The class gave him all the shavings in a little paper hat."],
	["Inés took the trees down to the creek in the same wagon that carried the pickers. Everyone held a branch.",
	 "The children filled the six holes with water each morning. When the trees came, they had six little ponds.",
	 "The agent brought the wet sacking back to Inés. She cut him a garden apron with a pocket for his watch."],
	["Mr. Bell handed out the march on the train. The drummer had to turn the pages for both horns.",
	 "The band knew one bar by heart. When the music came, Mr. Bell found they’d been playing the ending.",
	 "Our porter knew the first three lines by heart. Mr. Bell gave him the fourth all to himself."],
	["Ramón rolled a marble down the first pipe. His brother caught it in his hat at the fountain.",
	 "The brothers marked the spring with a cup. By the time the pipes came, somebody had added a saucer.",
	 "The children had named both ends of the pipe. Ramón let them decide which town got the fountain."],
	["Dr. Chen and the nurses unpacked the crate on the way. The first bandage went on the porter’s thumb.",
	 "The nurses kept the kettle on while they waited. By sundown the whole block had been in for tea.",
	 "Dr. Chen kept the blue thread from the key. It still marks the page of her first house call."]
]

func margin(s, i: int) -> String:
	if dates[i]>0: return MARGINS[i][0]
	if dates[i]<0 and s.seats.days[i]:
		return MARGINS[i][2 if s.seats.days[i]==-dates[i] else 1]
	return s.LETTERS[i/3][i%3]

func connections() -> int:
	return dates.filter(func(d): return d<0).size()

const NIGHT := [
	["Edith saved the first Gazette for you. The ink still comes off on your thumb.",
	 "Edith has set both arrival dates in type beneath the picture of her press."],
	["Inés points out the orchard. Each little tree has a white rag tied to it against the deer.",
	 "Inés kept the tag from the saplings. On the back she wrote the date the crew arrived."],
	["A lamp shines in the clinic window. Dr. Chen has left it burning for the night nurse.",
	 "Dr. Chen waves a blue ribbon from the supply crate. Her nurses have one apiece."]
]

func caption(s, index: int) -> Array:
	var d: int = dates[index]
	var place: String = s.TOWNS[index/3]
	if d:
		place += "    /    Day %d"%absi(d)
	if d<0:
		place += connection_label(s,index)
	var reply: int = s.letters.latest(index/3)
	if reply>=0:
		return [s.TOWNS[index/3]+"    /    "+s.letters.WRITERS[reply]+"    /    Day %d"%absi(s.letters.dates[reply]),s.letters.outcome(reply)]
	var seat: int = s.seats.latest(index/3)
	if seat>=0:
		var name_tag: String = s.TOWNS[index/3]+"    /    "+s.letters.WRITERS[seat]
		if s.seats.days[seat]:
			name_tag += "    /    Day %d"%s.seats.days[seat]
		return [name_tag,s.seats.outcome(seat)]
	return [place,night_story(s,index)]

# The last stop belongs to a passenger the player remembers, even if a
# later letter has taken their place in one of the three town scenes.
var tales := preload("res://lantern_tales.gd").new()
var lamp_guest := -1
var town_views := 0
var tiles := 0
var shards := [0,0,0,0,0,0,0,0,0]

func can_mend(s, writer: int) -> bool:
	return s.level==4 and writer in range(9) and not (tiles & (1<<writer)) and not tales.postscript(s,writer).is_empty()

func fit_shard(s, writer: int, piece: int) -> bool:
	if piece not in range(6) or not can_mend(s,writer) or shards[writer] & (1<<piece): return false
	shards[writer] |= 1<<piece
	if shards[writer]==63:
		tiles |= 1<<writer
		shards[writer] = 0
	return true

func restore_shards(s, data: Variant):
	if not data is Array or data.size()!=9: return
	for i in 9:
		if data[i] is int and data[i]>0 and data[i]<63 and can_mend(s,i):
			shards[i] = data[i]

func set_tile() -> bool:
	if lamp_guest<0 or tiles & (1<<lamp_guest): return false
	tiles |= 1<<lamp_guest
	shards[lamp_guest] = 0
	return true

func restore_tiles(s, value: Variant):
	if s.level!=4 or not value is int or value not in range(512): return
	for i in 9:
		if s.seats.choices[i]>=0:
			tiles |= value & (1<<i)

func tile_count() -> int:
	var count := 0
	for i in 9:
		count += (tiles>>i)&1
	return count

const FIRST_LIGHT := [
	["Marta holds your tracing up to the lamp. The light fits exactly in that little dip.",
	 "Marta unfolds her map around the lamp. A tiny mountain range rises on the depot wall."],
	["Elena lights the lamp. On the blue step at home, her boy and the dog are waiting side by side.",
	 "Elena turns up the wick. “There. Just the color of the flame under my little square of sky.”"],
	["Edith holds your ticket to the light. The apprentice has printed VENING after that first E.",
	 "Edith opens the timetable by lamplight. A fresh E marks the first eastbound train after dark."],
	["Tomás lights the wick. Ben opens his palm to show the last oat, saved for the ride home.",
	 "Tomás cups the flame. All down the platform, the children whisper good evening to the horses."],
	["Mrs. Reed lights the lamp. In its glow a chalk mouse drives eight wheels across the platform.",
	 "Mrs. Reed lifts the lamp on the beat. Nine little pencils stop just in time for the whistle."],
	["Inés holds a slice up to the lamp. Five points of light fall on the engineer’s sleeve.",
	 "Inés lights the lamp with a curl of apple peel still hanging from her coat like a watch chain."],
	["Mr. Bell turns down the wick. A cornet plays in the dark, and everybody looks out the window.",
	 "Mr. Bell lights the lamp. The girl plays your wrong note first. This time it belongs in the tune."],
	["Ramón lights the lamp. Two more wink back, one at each spring along the cottonwoods.",
	 "Ramón raises the lamp over a row of hoofprints. The mule has found the water tower."],
	["Dr. Chen lights the lamp. The nurse slips two mints into your palm and takes three for herself.",
	 "Dr. Chen lifts the lamp. The nurse calls every child by name as they step down into the light."]
]

func invite(s, guest: int) -> bool:
	if s.level!=4 or guest< -1 or guest>=9: return false
	if guest>=0 and s.seats.choices[guest]<0: return false
	lamp_guest = guest
	return true

# Keep the original connecting scenes for freight-first deliveries and
# older tickets where the station never recorded who arrived first.
const PUNCHES := [
	["Marta taps the window. On the ridge, a lantern hangs from the very first survey stake.",
	 "Marta tied that red ribbon to the last stake. From here it looks like a tiny flag on the moon."],
	["Elena opens the door to let us hear the rain on her new roof. It’s the boys up there with peas.",
	 "Elena kept a strip of roofing tin. Tonight her boy is playing it with two wooden spoons."],
	NIGHT[0],
	["Tomás counts the calves by lantern light. One, two, three, four. The fifth is asleep on his boot.",
	 "The meadowlark has a whole fence to choose from now. Tomás says she still prefers the first post."],
	["Mrs. Reed’s pupils push their desks together. A paper train rolls down the long aisle by candlelight.",
	 "A pencil rolls along a desk. Mrs. Reed catches it. “That’s how we know you’re coming.”"],
	NIGHT[1],
	["Mr. Bell has written a rest into the march. The engineer fills it with one long whistle.",
	 "The porter whistles three bars from our sheet music. On the fourth, the whole band comes in."],
	["Ramón floats a folded timetable in the fountain. It makes one slow circuit with us.",
	 "The children have an ear to the new water pipe. Ramón taps out the rhythm of our wheels."],
	NIGHT[2]
]

const PASSENGERS_FIRST := [
	"Marta points to the bend she marked with her shadow. Tonight the moon lays it straight across the road.",
	"Elena’s boy holds up the old rain bucket. He’s punched holes in it. A hundred stars turn on the porch.",
	"Edith brings the line of type she set while she waited. Read in the window glass it says PRESS ARRIVES.",
	"Tomás has strung lanterns along the old corral string. Ben ducks under it. The calves still step over.",
	"Mrs. Reed opens the school windows. Nine names in chalk on the sills, nine little lamps on the desks.",
	"Inés shows us six moons in the creek. The children have dug a little pond beside each new tree.",
	"Mr. Bell raises his hands. The band plays the one bar they knew before the music came. A perfect ending.",
	"Ramón sets the old tin cup under the fountain. We hear it fill just as the wheels go quiet.",
	"Dr. Chen has the kettle on again. All the neighbors who came for tea are back to wash the cups."
]

func connection_label(s, i: int) -> String:
	var label := "    /    Connecting train"
	if s.seats.days[i]>0 and s.seats.days[i]< -dates[i]: return label+"    •    Passengers first"
	if s.seats.days[i]==-dates[i] or early_freight[i]>0: return label+"    •    Freight first"
	return label

func night_story(s, i: int) -> String:
	if dates[i]<0 and s.seats.days[i]>0 and s.seats.days[i]< -dates[i]:
		return PASSENGERS_FIRST[i]
	return PUNCHES[i][int(dates[i]<0)]

func punch_story(s, index: int) -> Array:
	var d: int = dates[index]
	var name_tag: String = s.TOWNS[index/3]+"    /    "+s.letters.WRITERS[index]
	if d: name_tag += "    /    Day %d"%absi(d)
	if d<0: name_tag += connection_label(s,index)
	return [name_tag,night_story(s,index) if d else s.LETTERS[index/3][index%3]]

func night_order() -> Array:
	# Read the three towns in the order they earned their final stamp.
	# On a tie put the earlier first request first.
	var towns := [0,1,2]
	towns.sort_custom(func(a,b):
		var a_day := absi(dates[3*a+2])
		var b_day := absi(dates[3*b+2])
		if a_day!=b_day:
			return a_day<b_day
		return absi(dates[3*a])<absi(dates[3*b]))
	return towns

func memories(s, picks := [-1,-1,-1]) -> Array:
	var lines := []
	for town in night_order():
		var index: int = picks[town]
		lines.append(punch_story(s,index) if index>=0 else caption(s,3*town+2))
	if lamp_guest>=0 and s.seats.choices[lamp_guest]>=0:
		lines.append(["The first lamp    /    "+s.letters.WRITERS[lamp_guest],FIRST_LIGHT[lamp_guest][s.seats.choices[lamp_guest]]])
	else:
		lines.append(["Somewhere Station    /    1887","All aboard for home. The lamps will stay lit until the last of you is in."])
	return lines

# All nine painted tiles make one invitation. Each guest remembers the
# stationmaster’s answer, even on a railway saved before this ride existed.
const DAY_OFF := -2
const RELIEF := [
	["Marta traces your pass.", "Marta folds a paper mountain."],
	["Elena’s dog guards the step.", "Elena packs hot tortillas."],
	["Edith prints your ticket. E for Excused.", "Edith marks you off the timetable."],
	["Ben feeds the team.", "Ben whispers to the team."],
	["Mrs. Reed counts eight wheels.", "Mrs. Reed taps the glass."],
	["Inés passes you an apple star.", "Inés pins a curl of peel to your coat."],
	["A cornet plays behind you.", "The cornet starts on your wrong note."],
	["Ramón points out both springs.", "Ramón spots the mule."],
	["The nurse shares her mints.", "The nurse calls the roll."]
]

# The first charter passenger takes the key and the last one sends
# the stationmaster home. Use boarding dates, even on split deliveries.
const TAKE_KEY := [
	["Marta inks her name in your ledger.", "Marta props the ledger on a paper ridge."],
	["Ben holds out a palm for the key.", "Ben whispers, “I can lock up.”"],
	["The girl faces the window to call the train.", "The girl hums as she sorts the mail."]
]
const SEND_HOME := [
	["Edith grins. “E for early supper.”", "Edith says, “We’ll see the eastbound off.”"],
	["Inés saves you five seeds for home.", "Inés tugs your ribbon. “Home for supper!”"],
	["The nurse rattles the empty tin. “Hungry?”", "The nurse says, “You’re excused till dawn.”"]
]

func supper(s) -> String:
	var days: Array = s.seats.days
	if 0 not in days:
		var first := days.find(days.min())
		var last := days.find(days.max())
		if first%3==0 and last%3==2:
			return TAKE_KEY[first/3][s.seats.choices[first]]+" "+SEND_HOME[last/3][s.seats.choices[last]]
	return "You reach for the key. Nine hands wave you on down the platform. “We’ve got the evening train too.”"

func day_off(s) -> Array:
	if tiles!=511 or -1 in s.seats.choices: return []
	var lines := []
	for town in 3:
		var voices := PackedStringArray()
		for i in range(town*3,town*3+3):
			voices.append(RELIEF[i][s.seats.choices[i]])
		lines.append([s.TOWNS[town]+"    /    "+["At the counter","Your window seat","The last bend"][town]," ".join(voices)])
	lines.append(["Suppertime    /    The evening shift",supper(s)])
	return lines
