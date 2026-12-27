extends RefCounted

# Newest first. A dispatch is already paid when the train leaves, including
# on a quit mid-journey. Archive its fares before any ongoing jobs advance.
const LIMIT := 7
# Eight possible ticket lines plus six overlapping route bonuses.
# Exhibition and telegraph pay on mutually exclusive town pairs.
# A quilt replaces lost property and can only go on a same-town train.
# A sealed cider cask has its own fee.
# The reading room can sponsor any paid pair after Copy No. 61.
const MAX_CHARGES := 16
# A stall opening follows all quilts and also needs a same-town train.
# Market parcels may add a note alongside a reunion and a photograph.
# A lantern score can travel alongside the other jobs.
# One parcel can ride with the guard.
# One reply in the cab notebook.
# One cider order can ride with the regular load.
# Two copies of a local story earn one reply.
# The porter can also carry a reunion keepsake.
# A switch crew order can ride on a lantern train.
# A sketchbook page may ride on the same service.
# A tagged lending crate can share the freight car.
# One Bluff Street opening, collection or delivery can share a train.
# An eastbound harvest can share a train with a return parcel.
# A visiting musician can bring a case on the same train.
# One through ticket and a second destination delivery.
# One pipe for the Red Bluff dock chimes.
# One rehearsal or premiere for the traveling players.
# A painted trade sign can arrive with a shop opening.
# One post office delivery can accompany a sealed letter.
# One pip from Windfall can sprout alongside another cab reply.
# A requested apple may travel on an eastbound train.
# A maker can bring a tender star alongside any split booking.
# Turning the pass over can add a second encounter.
# One invitation or gift can travel on opening day.
# A shadow play contribution can share a train.
# A sponsored fare can carry a new installment of Pepper’s Return Ticket.
# The serial’s last installment and the first book never share a train.
# A platform delivery can also fill council stores.
# One extra booking between platforms.
# A High Mesa post office letter can travel with the regular load.
const MAX_NOTES := 46
var proof := preload("res://printers_nine.gd").new()
var theatre := preload("res://spare_hour.gd").new()
var entries := []
# Keys stay stable across changes to the printed timetable and tab order.
const LINES := ["local","bend","east","west","limited","canyon","flyer","halt","flats"]
var punches := {}
# The back is filled in reverse punch order. The dates on the front
# never change, so only the new dates need to travel with the save.
var crossings := []

func first_rides() -> Array:
	var trains := punches.keys()
	trains.sort_custom(func(a,b): return punches[a]<punches[b])
	return trains

func homeward() -> String:
	if punches.size()!=LINES.size() or crossings.size()>=LINES.size(): return ""
	return first_rides()[-1-crossings.size()]

func restore_crossings(dates: Variant, today: int):
	crossings.clear()
	if punches.size()!=LINES.size() or not dates is Array: return
	var last: int = punches.values().max()
	for date in dates.slice(0,LINES.size()):
		if not date is int or date<=last or date>=today: break
		crossings.append(date)
		last = date

func line(s, west: bool, east: bool, canyon: bool, water: bool, flyer: bool, bend: bool) -> String:
	if flyer: return "flyer"
	if canyon: return "canyon"
	if west and east: return "limited"
	if water: return "flats"
	if east: return "east"
	if west: return "halt" if s.juniper.booking(s)>=0 else "west"
	return "bend" if bend else "local"

func record(s, charges: Dictionary, train: String, jobs: Array) -> Array:
	var pair: Array = s.manifest.duplicate()
	var loads := [s.request(0,pair[0]),s.request(1,pair[1])]
	var returning := train==homeward() and not train.is_empty()
	if not punches.has(train): punches[train] = s.day
	var entry := {"day":s.day,"train":train,"pair":pair,"loads":loads,"charges":charges,"notes":[]}
	if not jobs.is_empty(): entry.errands = jobs
	if returning:
		crossings.append(s.day)
		entry.notes.append("Second crossings    •    %d of 9    /    Read the back of the conductor’s pass."%crossings.size())
	elif punches.size()==9 and punches.get(train)==s.day:
		entry.notes.append("All nine punches    •    Turn the conductor’s pass over to start home.")
	if returning and crossings.size()==9:
		entry.notes.append("Edith needs a timetable    •    Shift A for The Printer’s Nine.")
	proof.deliver(s,train,entry.notes)
	if charges.get("Reading room")==proof.press.copy_61.room.FEE:
		var book = proof.press.copy_61
		if book.room.wants_column(book,s.day):
			book.room.file_column(book,s.day)
			entry.notes.append("Pepper’s Return Ticket    •    Part %d of 3    /    Shift A, N, C, R, P"%book.room.bylines.size())
	if charges.has("Picture Post"):
		var mail = proof.press.copy_61.room.post
		var report: String = mail.receipt(s,pair[0]*3+pair[1])
		if charges["Picture Post"]==mail.EXCHANGE.back():
			mail.collect(s.day)
			report += "    •    F at a school desk to see the print."
		entry.notes.append(report)
	else:
		proof.press.copy_61.room.move_book(s,entry)
	if not theatre.invitation and jobs.size()>=2: theatre.invitation = s.day
	theatre.deliver(s,pair[0],pair[1],entry.notes)
	entries.push_front(entry)
	if entries.size()>LIMIT:
		entries.pop_back()
	return entry.notes

func photo(day: int, title: String):
	if not entries.is_empty() and entries[0].day==day:
		entries[0].notes.append("Photograph    •    "+title)

func total(index: int) -> int:
	return entries[index].charges.values().reduce(func(a,b): return a+b,0)

func valid_text(value: Variant, limit: int) -> bool:
	return value is String and not value.is_empty() and value.length()<=limit and not "\n" in value

func valid_errands(items: Variant) -> bool:
	if not items is Array or items.is_empty() or items.size()>32: return false
	for item in items:
		if not valid_text(item,80) or items.count(item)>1: return false
	return true

func valid(row: Variant, today: int) -> bool:
	if not row is Dictionary or not row.has_all(["day","pair","loads","charges","notes"]):
		return false
	if not row.day is int or row.day<1 or row.day>=today:
		return false
	if not row.pair is Array or row.pair.size()!=2 or not row.loads is Array or row.loads.size()!=2:
		return false
	for i in 2:
		if not row.pair[i] is int or row.pair[i] not in range(3) or not valid_text(row.loads[i],64):
			return false
	if not row.charges is Dictionary or not row.charges.has_all(["Passengers","Freight"]):
		return false
	var ordinary: int = row.charges.size()
	if row.charges.has("Company store"):
		if not row.charges["Company store"] is int or row.charges["Company store"]!=3: return false
		ordinary -= 1
	if row.charges.has("Picture Post"):
		if row.charges["Picture Post"] not in preload("res://picture_post.gd").EXCHANGE: return false
		ordinary -= 1
	if row.charges.has("Ready track"):
		if row.charges["Ready track"] not in [8,12]: return false
		ordinary -= 1
	if row.charges.has("Ice cream cart"):
		if row.charges["Ice cream cart"]!=preload("res://cream_run.gd").REWARD: return false
		ordinary -= 1
	if row.charges.has("Smooth stop"):
		var tip: int = preload("res://driving.gd").TIP
		var amount = row.charges["Smooth stop"]
		var through: bool = row.get("train") in ["limited","canyon","flyer"]
		# Fruit springs add 8 plus one per Cottonwood work, up to six.
		if not amount is int: return false
		# Each of three gold lamps can add one dollar to a branch local.
		var lamps := 3 if row.get("train") in ["west","east","bend"] else 0
		if amount not in range(tip,tip+1+lamps) and amount not in range(tip+8,tip+15+lamps):
			if not through or (amount!=2*tip and amount not in range(2*(tip+8),2*(tip+15),2)): return false
		ordinary -= 1
	if row.charges.has("Freight partner"):
		var fee = row.charges["Freight partner"]
		if not fee is int or fee!=3 or row.pair[0]==row.pair[1]: return false
		ordinary -= 1
	if row.charges.has("Excursion coach"):
		var fee = row.charges["Excursion coach"]
		if not fee is int or fee not in [2,4,6]: return false
		ordinary -= 1
	if row.charges.has("Water wagon"):
		var fee = row.charges["Water wagon"]
		if not fee is int or fee not in range(1,14) or not row.charges.has("Smooth stop"): return false
		ordinary -= 1
	if row.charges.has("Night mail"):
		var fee = row.charges["Night mail"]
		if not fee is int or fee not in [4,6,8] or row.pair[0]==row.pair[1]: return false
		ordinary -= 1
	if row.charges.has("Acequia"):
		var fee = row.charges["Acequia"]
		if not fee is int or fee not in [1,2,3,4,6]: return false
		ordinary -= 1
	if row.charges.has("Water trains"):
		var fee = row.charges["Water trains"]
		if not fee is int or fee not in [2,4,5,6,7,8,9,10]: return false
		ordinary -= 1
	if row.charges.has("Winter freight"):
		if not row.charges["Winter freight"] is int or row.charges["Winter freight"] not in [2,5,8]: return false
		ordinary -= 1
	for key in ["Apple market","Market ribbon"]:
		if row.charges.has(key):
			var fee = row.charges[key]
			if not fee is int: return false
			if key=="Apple market" and (row.get("train") not in ["limited","flyer"] or fee not in range(3,52)): return false
			if key=="Market ribbon" and fee not in [2,4,6]: return false
			ordinary -= 1
	if ordinary>MAX_CHARGES:
		return false
	# Older rows still have a fifteen-line ceiling. The extra line is
	# reserved for a paid subscription, never an arbitrary surcharge.
	if ordinary==MAX_CHARGES and row.charges.get("Reading room")!=preload("res://reading_room.gd").FEE:
		return false
	for key in row.charges:
		if not valid_text(key,40) or not row.charges[key] is int or row.charges[key] not in range(1000):
			return false
	if not row.notes is Array or row.notes.is_empty() or row.notes.size()>MAX_NOTES:
		return false
	for note in row.notes:
		if not valid_text(note,220):
			return false
	return true

func restore(data: Variant, today: int, stamps: Variant = {}):
	punches.clear()
	crossings.clear()
	if stamps is Dictionary:
		for train in LINES:
			var date = stamps.get(train,0)
			if date is int and date>0 and date<today and date not in punches.values():
				punches[train] = date
	entries.clear()
	if data is Array:
		for row in data.slice(0,LIMIT):
			if valid(row,today):
				# A bad optional route must never cost the player a receipt.
				var train = row.get("train")
				if train is String and train in LINES:
					if row.day<punches.get(train,today) and row.day not in punches.values():
						punches[train] = row.day
				else:
					row.erase("train")
				if row.has("errands") and not valid_errands(row.errands):
					row.erase("errands")
				entries.append(row)
				today = row.day

# Each leaf starts with a passenger row and freight column. On tomorrow's
# train the engineer gets to see what the fireman spotted on the first run.
const LEAVES := [
	["The high mark","Someone’s drawn a chalk line across the bluff. From here it looks level with my cap.","We stopped under it today. I stood on the cab roof and still came up short by a hat."],
	["Two shadows","A little girl at the crossing ran a stick along our shadow all the way to the orchard.","She caught mine on the way back. There’s a charcoal likeness of my nose on the gate."],
	["The fourth beat","Three hammer blows from the canyon every time we pass. I’ve been answering with my shovel.","Found the fourth beat at Silver Bend. The smith waits for us now, hammer in the air."],
	["Windfall","An apple rolled down the footplate on the grade. I put it in the empty lunch pail.","Cut it in two at the summit. We’ve each saved a pip for the bare patch by the water crane."],
	["A green flag","A green flag at the orchard fence today. I leaned out for a better look and it vanished.","Green apron. The cook waves it when the pies come out. We took on two at the crossing."],
	["The bell rope","A length of red yarn hung from the bell rope this morning. I tied it round my wrist.","A boy at Silver Bend held up the other end of a ball. His first scarf is just long enough for a whistle."],
	["A borrowed star","A star came along beside the tender in broad daylight. Lost it halfway up the grade.","A pocket mirror on the survey hill flashed again. I tipped the lid of my watch and sent it back."],
	["The quiet mile","For one mile past the bend, all I could hear above the wheels was a high, clear note.","We coasted past the orchard today. Wind in an empty bottle on a fence post. I left it there."],
	["Sunday shoes","A pair of fine black shoes rode on the toolbox today. Nobody claimed them at the bend.","They’re mine. I’ve been teaching myself the waltz while you take on water. Mind the next turn."]
]
var leaves := [0,0,0,0,0,0,0,0,0]

const WINDFALL := 3
const PIP_ROUTES := [5,7]
const PIP_NAMES := ["Fireman’s pip","Engineer’s pip"]
var pips := [0,0]

func seed_for(p: int, f: int) -> int:
	if not leaves[WINDFALL]: return -1
	var i := PIP_ROUTES.find(p*3+f)
	return i if i>=0 and not pips[i] else -1

func restore_pips(data: Variant, today: int):
	pips.fill(0)
	if not leaves[WINDFALL] or not data is Array or data.size()!=2: return
	for i in 2:
		var date = data[i]
		if date is int and leaves[WINDFALL]<date and date<today and not pips.has(date):
			pips[i] = date

func opening(day: int) -> int:
	if entries.is_empty() or entries[0].day!=day-1: return -1
	return entries[0].pair[0]*3+entries[0].pair[1]

func reply(day: int, p: int, f: int) -> int:
	var leaf := f*3+p
	return leaf if opening(day)==leaf and leaves[leaf]==0 else -1

func restore_leaves(data: Variant, today: int):
	leaves.fill(0)
	if not data is Array or data.size()!=9: return
	for i in 9:
		var date = data[i]
		if date is int and date>=2 and date<today and not leaves.has(date):
			leaves[i] = date

static func reverse_route(key: int) -> int:
	return key%3*3+key/3

# A same-town page needs two runs. For two opposite pages, A-B-A
# finishes both in three runs. Yesterday may already supply the first.
func trips_left(last: int) -> int:
	var trips := 0
	for i in 9:
		if leaves[i]: continue
		trips += 1
		var other := reverse_route(i)
		if other>=i or leaves[other]: trips += 1
	if last>=0 and not leaves[last]: trips -= 1
	return trips

# Prefer an immediate answer, then an opening that can share today's
# bookings or another passenger story. A pledge always takes priority.
func suggestion(s) -> int:
	var last := opening(s.day)
	var best := -1
	var score := -1
	for i in 9:
		if leaves[i]: continue
		var key := reverse_route(i) if i==last else i
		var p := key/3
		var f := key%3
		if not s.available_pair(p,f): continue
		if i==last: return i
		var value := int(s.manifest[0]==p)+int(s.manifest[1]==f)
		if s.picnic.matches(s,p,f) or s.introductions.rides(s,p,f) or s.seats.reunion(s,p,f):
			value += 1
		if value>score:
			best = i
			score = value
	return best
