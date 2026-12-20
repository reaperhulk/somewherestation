extends RefCounted

# The four pairs with no Red Bluff fare can take the long way around
# once the ten letters arrive. Local dispatch never claims a work party.
const KEYS := [4,5,7,8]
const WORK := ["Painted bench","Tin roof","Station clock","Lanterns"]
const INVITATIONS := [
	"The school carpenters have saved the straightest cottonwood boards for a long bench.",
	"The roofers need a crate of corrugated tin from the Silver Bend shed.",
	"A watch repairer offers to fit a clock if the school sends its old dial.",
	"The night crew will bring two lamps and a can of oil up from the mine."
]
const STORIES := [
	"The children paint the bench creek green. The last place is just wide enough for a lunch pail. By noon a dog has claimed it.",
	"The tin sings in the first shower. A girl who came to see the train stays through two more showers to learn the tune.",
	"The minute hand catches on a penciled seven. The watch repairer rubs it out and leaves a little star where the seven was.",
	"The night crew lights both lanterns. From the last window of the coach they look like two sparks that refuse to go out."
]
const FINISH := [
	"The whole party squeezes onto the bench for Rosa’s photograph. The dog gets the middle.",
	"Everyone brings a cup. They toast the new station with the first rain off the eaves.",
	"The watch repairer waits until the minute hand touches the star. That becomes the hour of the annual picnic.",
	"The miners hang their hats on the pegs. Nobody takes the last train. They sit talking until dawn."
]
const GUESTS := ["Lila","Ben","Inez","Will"]
const DISHES := ["Peach pie","Coffee","Biscuits","Tin cups"]
const PICNIC := [
	"Lila sets a peach pie on the bench she painted. A crescent of green still shows under one thumbnail.",
	"Ben brewed the coffee in a pot made from a scrap of roof tin. It pours better from the wrong side.",
	"Inez cut the biscuits with a spare clock ring. At half past four she breaks one exactly in two.",
	"Will brings the cups up from the mine. A little mica rattles in the last one like a grain of sugar."
]
const AUTOGRAPHS := [
	"Lila tests her pen on the back. A green thumbprint shows through beside the dog.",
	"Ben points to the coffee pot. “Write my name under that. It did most of the work.”",
	"Inez dates the print by the hands on the clock. She gets the minute right.",
	"Will signs in a miner’s square hand. A fleck of mica sticks to the wet ink."
]
var signed_on := [0,0,0,0]

func signatures() -> int:
	return 4-signed_on.count(0)

func signers() -> PackedStringArray:
	var names := PackedStringArray()
	var days := signed_on.duplicate()
	days.sort()
	for day in days:
		if day: names.append(GUESTS[signed_on.find(day)])
	return names

func inscription(i: int) -> String:
	return "Juniper    •    "+GUESTS[i]+" signed Rosa’s print"

func restore_print(s, data: Variant):
	if party()!=4 or not valid_dates(s,data,guests.max()): return
	for row in s.register.entries:
		var i: int = data.find(row.day)
		if i>=0 and (row.get("train","")!="halt" or inscription(i) not in row.notes): return
	signed_on = data.duplicate()

var guests := [0,0,0,0]
var dates := [0,0,0,0]

func count() -> int:
	return 4-dates.count(0)

func valid_dates(s, data: Variant, after: int) -> bool:
	if not s.integers(data,4,0): return false
	for i in 4:
		var date: int = data[i]
		if not date: continue
		if date<=after or date>=s.day or data.count(date)>1: return false
		if not s.parcels.consistent(s,date,KEYS[i]): return false
	return true

func restore(s, data: Variant):
	if s.parcels.total()==10 and valid_dates(s,data,s.parcels.ledger.back()[2]):
		dates = data.duplicate()

func restore_guests(s, data: Variant):
	if count()==4 and valid_dates(s,data,dates.max()):
		guests = data.duplicate()

func party() -> int:
	return 4-guests.count(0)

func booking(s) -> int:
	if s.parcels.total()!=10 or not s.parcels.available(s) or s.done!=7: return -1
	return KEYS.find(s.manifest[0]*3+s.manifest[1])

func work(i: int) -> String:
	if i<0: return ""
	if not dates[i]: return "Build the "+WORK[i].to_lower()
	if count()==4 and not guests[i]: return "Invite "+GUESTS[i]+" to the picnic"
	if party()==4 and not signed_on[i]: return "Bring "+GUESTS[i]+" to sign Rosa’s print"
	return ""

# Snapshot before dispatch clears the fares and stamps today's visit.
func load_name(i: int) -> String:
	if i<0 or not work(i): return "Return visit"
	if not dates[i]: return WORK[i]
	if not guests[i]: return DISHES[i]
	return GUESTS[i]+" signs"

func print_ticket(s) -> Array:
	if party()!=4 or signatures()==4 or not s.parcels.available(s): return []
	for i in 4:
		var key: int = KEYS[i]
		if signed_on[i] or s.reminder() not in [-1,key]: continue
		if s.manifest[0] not in [-1,key/3] or s.manifest[1] not in [-1,key%3]: continue
		return [{"train":"halt","key":key,"change":false,"items":[work(i)],"signer":i}]
	return []

func dispatch(s, notes: Array):
	var i := booking(s)
	if i<0: return
	if count()==4 and not guests[i]:
		guests[i] = s.day
		notes.append("Juniper picnic    •    %s brings %s    /    %d of 4"%[GUESTS[i],DISHES[i].to_lower(),party()])
		if party()==4: notes.append("Rosa’s picnic portrait    •    6 → Juniper Halt")
		return
	if party()==4 and not signed_on[i]:
		signed_on[i] = s.day
		notes.append(inscription(i))
		if signatures()==4: notes.append("Four signatures    •    See the print at Juniper Halt")
		return
	if dates[i]:
		notes.append("Juniper Halt    •    Return visit")
		return
	dates[i] = s.day
	notes.append("Juniper Halt    •    %s    /    %d of 4"%[WORK[i],count()])

func page(ui):
	var s = ui.s
	ui.heading("Juniper picnic    /    %d of 4"%party() if count()==4 else "Juniper Halt    /    %d of 4"%count())
	if not s.parcels.available(s):
		ui.copy("Finish the donation or photograph before taking the long route.")
	elif party()==4:
		if signatures()==4:
			ui.copy("Four names under the picture. A fifth mark appears in the morning. Rosa measures it against the dog’s paw and decides to leave it.")
		else:
			ui.copy("The dog sneezes on two. Rosa keeps that picture. Bring each guest back on their train to sign the print. The first brings the frame.")
	elif count()==4:
		ui.copy(FINISH[dates.find(dates.max())]+" Invite all four builders back for a picnic. Take each project’s train again.")
	else:
		ui.copy("Ten letters persuaded the railway to lay a platform on the far bend. Pick a project, book both fares and fill the tender. Come back here to take the long route.")
	if booking(s)>=0:
		ui.button(ui.sheet,"Run to Juniper    /    26½ seconds    •    +$%d"%s.quote(),ui.game.run_west.bind(true,true),ui.RED)
	for i in 4:
		var line: String = WORK[i]+"    /    "+("Day %d"%dates[i] if dates[i] else s.TOWNS[KEYS[i]/3]+" + "+s.TOWNS[KEYS[i]%3])
		if count()==4:
			line = WORK[i]+"    /    "+(GUESTS[i]+" brought "+DISHES[i].to_lower() if guests[i] else "Invite "+GUESTS[i])
		if party()==4:
			line = WORK[i]+"    /    "+(GUESTS[i]+" signed" if signed_on[i] else "Bring "+GUESTS[i])
		ui.button(ui.sheet,line,read.bind(ui,i))
	if party()==4:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,"Rosa’s picnic portrait",ui.view.bind(ui.game.picnic_view),ui.RED)
		if signatures(): ui.button(row,"See print    /    %d of 4"%signatures(),ui.view.bind(ui.game.print_view))
	else:
		ui.button(ui.sheet,"Visit the halt",ui.view.bind(ui.game.halt_view))
	ui.button(ui.sheet,"Back to the line",ui.open.bind("west"),ui.INK)

func read(ui, i: int):
	ui.halt_job = i
	ui.open("halt_note")

func note(ui):
	var s = ui.s
	var i: int = ui.halt_job
	ui.heading(WORK[i])
	ui.copy("Day %d    /    "%dates[i]+STORIES[i] if dates[i] else INVITATIONS[i])
	if count()==4:
		if guests[i]:
			ui.copy("Day %d    /    "%guests[i]+PICNIC[i])
			if signed_on[i]: ui.copy("Day %d    /    "%signed_on[i]+AUTOGRAPHS[i])
			elif party()==4: ui.copy("Bring "+GUESTS[i]+" back to sign Rosa’s print.")
			ui.button(ui.sheet,"Visit "+GUESTS[i],ui.view.bind(ui.game.picnic_view.bind(i)))
		else:
			ui.copy("Invite %s back with %s for the picnic."%[GUESTS[i],DISHES[i].to_lower()])
	if i==2 and dates[i]: ui.button(ui.sheet,"Inspect the clock",ui.view.bind(ui.game.juniper_clock_view))
	var key: int = KEYS[i]
	ui.copy("%s passengers and %s freight. Use 6 → Juniper Halt after filling the tender. The local train skips this stop."%[s.TOWNS[key/3],s.TOWNS[key%3]])
	if booking(s)==i:
		ui.button(ui.sheet,"Run to Juniper    /    +$%d"%s.quote(),ui.game.run_west.bind(true,true),ui.RED)
	else:
		ui.button(ui.sheet,"Preview both fares",ui.preview_route.bind(key),ui.RED).disabled = not s.parcels.available(s)
	ui.button(ui.sheet,"Back to Juniper Halt",ui.open.bind("halt"),ui.INK)
