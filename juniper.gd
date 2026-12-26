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
var plate := ""
var gilt := false

func photo(data: String) -> Image:
	var album := preload("res://album.gd").new()
	album.plates[0] = data
	return album.photo(0)

func restore_photo(data: Variant):
	if party()!=4 or not data is Array or data.size()!=2: return
	if data[0] is String and data[0] and data[1] is bool and photo(data[0]):
		plate = data[0]
		gilt = data[1]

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

# Cottonwood offers a bench to two people boarding together. Silver
# Bend packs two dishes in one crate. Only picnic arrivals share dates.
var sharing := false
const COMPANY := {
	1:"Ben slips a spoon under the crust to keep the pie level. Lila pours his coffee before he can ask.",
	23:"Will sets his cups in a row. Inez finds that every biscuit fits a cup like a lid.",
	2:"Lila and Inez wrap the pie in a warm biscuit cloth. By the bend, the whole car smells of peaches.",
	13:"Will counts four cups. Ben fills five. They spend the ride trying to work out who brought the extra one."
}

func companion(s,i: int) -> int:
	if i<0 or count()!=4 or guests[i]: return -1
	var host: int = s.parcels.relay(s.parcels.ledger)
	if not host: return -1
	var j := i ^ host
	return -1 if guests[j] else j

func together(i: int) -> int:
	if guests[i]:
		for j in 4:
			if i!=j and guests[i]==guests[j]: return j
	return -1

func places() -> Array:
	return [0,2,1,3] if together(0)==2 or together(1)==3 else [0,1,2,3]

func joint_note(i: int,j: int) -> String:
	return "Juniper picnic    •    "+GUESTS[mini(i,j)]+" and "+GUESTS[maxi(i,j)]+" shared a ride"

func restore_guests(s, data: Variant):
	if count()!=4 or not s.integers(data,4,0): return
	var host: int = s.parcels.relay(s.parcels.ledger)
	for i in 4:
		var day: int = data[i]
		if not day: continue
		if day<=dates.max() or day>=s.day: return
		if data.count(day)==1:
			if not s.parcels.consistent(s,day,KEYS[i]): return
			continue
		var j := i ^ host
		if not host or data.count(day)!=2 or data[j]!=day: return
		for row in s.register.entries:
			if row.day!=day: continue
			if row.get("train","")!="halt" or joint_note(i,j) not in row.notes: return
			if row.pair[0]*3+row.pair[1] not in [KEYS[i],KEYS[j]]: return
	guests = data.duplicate()

func share(ui,i: int):
	if ui.game.moving or booking(ui.s)!=i or companion(ui.s,i)<0: return
	sharing = true
	ui.game.run_west(true,true)
	sharing = false

func solo(s,i: int,detail := false) -> String:
	var label := "Run to Juniper"
	if companion(s,i)>=0: label += "    /    "+GUESTS[i]+" alone"
	elif not detail: label += "    /    26½ seconds"
	return label+"    •    +$%d"%s.quote()

func invitation(ui,i: int):
	var j := companion(ui.s,i)
	if j<0: return
	var reason := "Cottonwood saves a bench for passengers from the same town." if (i ^ j)==1 else "Silver Bend packs two dishes at the same freight stop."
	ui.copy(reason+" Ride together for one fare or separately for two.")
	if booking(ui.s)==i:
		ui.button(ui.sheet,"Take "+GUESTS[i]+" and "+GUESTS[j]+"    /    +$%d"%ui.s.quote(),share.bind(ui,i),ui.GREEN)
	else:
		ui.copy("Book this train to bring "+GUESTS[j]+" along with "+GUESTS[i]+".")

func party() -> int:
	return 4-guests.count(0)

func booking(s) -> int:
	if s.parcels.total()!=10 or not s.parcels.available(s) or s.done!=7: return -1
	return KEYS.find(s.manifest[0]*3+s.manifest[1])

func work(i: int) -> String:
	if i<0: return ""
	if calls.pending()==i: return "Bring "+GUESTS[i]+" for the last call"
	if torn.checked==i: return "Return the "+torn.ITEMS[i].to_lower()
	if badge and not badge[i]: return GUESTS[i]+" brings the "+PIECES[i].to_lower()
	if not dates[i]: return "Build the "+WORK[i].to_lower()
	if count()==4 and not guests[i]: return "Invite "+GUESTS[i]+" to the picnic"
	if party()==4 and not signed_on[i]: return "Bring "+GUESTS[i]+" to sign Rosa’s print"
	return ""

# Snapshot before dispatch clears the fares and stamps today's visit.
func load_name(i: int) -> String:
	if i<0 or not work(i): return "Return visit"
	if calls.pending()==i: return calls.VOICES[i]
	if torn.checked==i: return torn.ITEMS[i]
	if badge: return PIECES[i]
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
		var j := companion(s,i) if sharing else -1
		guests[i] = s.day
		if j>=0:
			guests[j] = s.day
			notes.append(joint_note(i,j))
			notes.append(GUESTS[j]+" brings "+DISHES[j].to_lower())
		notes.append("Juniper picnic    •    %s brings %s    /    %d of 4"%[GUESTS[i],DISHES[i].to_lower(),party()])
		if party()==4: notes.append("Rosa’s picnic portrait    •    6 → Juniper Halt")
		return
	if party()==4 and not signed_on[i]:
		signed_on[i] = s.day
		notes.append(inscription(i))
		if signatures()==4: notes.append("Four signatures    •    See the print at Juniper Halt")
		return
	if badge and not badge[i]:
		badge[i] = s.day
		notes.append(badge_note(i))
		return
	if torn.checked==i:
		torn.deliver(s,i,notes)
		return
	if calls.pending()==i:
		calls.deliver(s,i,notes)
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
	elif pieces()==4:
		ui.copy(NAMES[namesake()]+" has found four things left on the train. Can you read the torn tags?" if torn.total()<4 else "The porter listens for the last train. Give him a tune to bring it home.")
	elif party()==4:
		if signatures()==4:
			ui.copy("Four names under the picture. A fifth mark appears in the morning. Rosa measures it against the dog’s paw and decides to leave it.")
		elif plate:
			ui.copy("Rosa has your photograph. Bring each guest back on their train to sign it." + (" The first brings the frame." if not signatures() else ""))
		else:
			ui.copy("The dog sneezes on two. Rosa keeps that picture. Bring each guest back on their train to sign the print. The first brings the frame.")
	elif count()==4:
		ui.copy(FINISH[dates.find(dates.max())]+" Invite the builders back for a picnic.")
	else:
		ui.copy("Ten letters persuaded the railway to lay a platform on the far bend. Pick a project, book both fares and fill the tender. Come back here to take the long route.")
	if pieces()==4:
		var papers := HBoxContainer.new()
		ui.sheet.add_child(papers)
		ui.button(papers,"Torn tags    /    %d of 4"%torn.total(),ui.open.bind("tags")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if torn.total()==4:
			ui.button(papers,"The last call    /    %d of 4"%calls.days.size(),ui.open.bind("calls"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if booking(s)>=0:
		ui.button(ui.sheet,solo(s,booking(s)),ui.game.run_west.bind(true,true),ui.RED)
		invitation(ui,booking(s))
	for i in 4:
		var line: String = WORK[i]+"    /    "+("Day %d"%dates[i] if dates[i] else s.TOWNS[KEYS[i]/3]+" + "+s.TOWNS[KEYS[i]%3])
		if count()==4:
			line = WORK[i]+"    /    "+(GUESTS[i]+" brought "+DISHES[i].to_lower() if guests[i] else "Invite "+GUESTS[i])
		if party()==4:
			line = WORK[i]+"    /    "+(GUESTS[i]+" signed" if signed_on[i] else "Bring "+GUESTS[i])
		if count()==4 and not guests[i]:
			var j := companion(s,i)
			if j>=0: line += "    /    Can bring "+GUESTS[j]
		ui.button(ui.sheet,line,read.bind(ui,i))
	if party()==4:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		if signatures()==4: ui.button(row,"Fifth signature",ui.open.bind("badge"))
		ui.button(row,"Rosa’s picnic portrait",ui.view.bind(ui.game.picnic_view),ui.RED)
		var action := "Retake photograph" if plate else "Take photograph"
		if gilt: action += "    /    Gilt border earned"
		ui.button(ui.sheet,action,ui.game.portrait_session)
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
			var j := together(i)
			if j>=0:
				ui.copy(COMPANY[mini(i,j)*10+maxi(i,j)])
				ui.button(ui.sheet,"Visit "+GUESTS[i]+" and "+GUESTS[j],ui.view.bind(ui.game.picnic_pair_view.bind(i,j)))
			if signed_on[i]: ui.copy("Day %d    /    "%signed_on[i]+AUTOGRAPHS[i])
			elif party()==4: ui.copy("Bring "+GUESTS[i]+" back to sign Rosa’s print.")
			ui.button(ui.sheet,"Visit "+GUESTS[i],ui.view.bind(ui.game.picnic_view.bind(i)))
		else:
			ui.copy("Invite %s back with %s for the picnic."%[GUESTS[i],DISHES[i].to_lower()])
			invitation(ui,i)
	if i==2 and dates[i]: ui.button(ui.sheet,"Inspect the clock",ui.view.bind(ui.game.juniper_clock_view))
	var key: int = KEYS[i]
	ui.copy("%s passengers and %s freight. Use 6 → Juniper Halt after filling the tender. The local train skips this stop."%[s.TOWNS[key/3],s.TOWNS[key%3]])
	if booking(s)==i:
		ui.button(ui.sheet,solo(s,i,true),ui.game.run_west.bind(true,true),ui.RED)
	else:
		ui.button(ui.sheet,"Preview both fares",ui.preview_route.bind(key),ui.RED).disabled = not s.parcels.available(s)
	ui.button(ui.sheet,"Back to Juniper Halt",ui.open.bind("halt"),ui.INK)

# Four pieces for the halt dog's badge. The first delivery settles the
# name. An empty array keeps return visits ordinary until the player opts in.
const NAMES := ["Peaches","Copper","Tick","Mica"]
const RIBBONS := ["ed7840","a63b21","28726f","4051a1"]
const PIECES := ["Pattern","Buckle","Punches","Brass"]
const BADGE_STORY := [
	"Lila draws round the paw print on a pie wrapper. The dog eats one corner but leaves all five toes.",
	"Ben bends the buckle round the handle of his coffee pot. The dog holds the strap while he works.",
	"Inez brings her letter punches. She tests the spacing on a stopped watch and gives it to the smallest pupil.",
	"Will cuts a disc from a cracked pit lamp. One side still shines like the day he went underground."
]
var badge := []
var calls := preload("res://juniper_calls.gd").new()
var torn := preload("res://torn_tags.gd").new()

func pieces() -> int:
	return badge.size()-badge.count(0)

func namesake() -> int:
	if not pieces(): return -1
	var first := 0
	for day in badge:
		if day and (not first or day<first): first = day
	return badge.find(first)

func badge_note(i: int) -> String:
	return "Fifth signature    •    "+GUESTS[i]+" brought the "+PIECES[i].to_lower()

func restore_badge(s, data: Variant):
	if signatures()!=4 or not valid_dates(s,data,signed_on.max()): return
	for row in s.register.entries:
		var i: int = data.find(row.day)
		if i>=0 and (row.get("train","")!="halt" or badge_note(i) not in row.notes): return
	badge = data.duplicate()

func enlist(ui):
	if signatures()!=4 or not badge.is_empty(): return
	badge = [0,0,0,0]
	ui.open("badge")
	ui.game.store_progress()

func badge_ticket(ui, i: int):
	var key: int = KEYS[i]
	var change: bool = ui.s.manifest[0] not in [-1,key/3] or ui.s.manifest[1] not in [-1,key%3]
	ui.branch_jobs.choose(ui,{"key":key,"train":"halt","items":[work(i)],"change":change,
		"sender":GUESTS[i],"note":"My vote is "+NAMES[i]+". The first delivery decides his name." if not pieces() else "I’ll bring the "+PIECES[i].to_lower()+" for "+NAMES[namesake()]+"."})

func badge_page(ui):
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("The fifth signature")
	if badge.is_empty():
		ui.copy("Rosa puts the photograph beside the morning register. The dog sets a damp paw on the very next line.")
		ui.copy("“Looks like we’ve hired a porter,” says Will. “Better make him a badge.”")
		ui.copy("Each builder has a piece to bring and a name in mind. The first to arrive names the dog. Bring all four to finish his badge.")
		ui.button(ui.sheet,"Hire the porter",enlist.bind(ui))
	else:
		var first := namesake()
		if first<0:
			ui.copy("Who gets to name the porter? Choose a builder to preview the fares. The first train you send to Juniper decides.")
		elif pieces()<4:
			ui.copy("%s ties a ribbon round his neck. “%s!” He looks up. Only %d more piece%s for his badge."%[GUESTS[first],NAMES[first],4-pieces(),"" if pieces()==3 else "s"])
		else:
			ui.copy("%s has his brass badge. A child drops a mitten from the last coach. He carries it home on the next train, still warm."%NAMES[first])
		var available: bool = ui.s.parcels.available(ui.s)
		if not available and pieces()<4: ui.copy("Finish the donation or photograph before taking the long route.")
		for i in 4:
			if badge[i]:
				ui.copy("Day %d    /    "%badge[i]+BADGE_STORY[i])
			else:
				var label: String = GUESTS[i]+"    /    "+PIECES[i]
				if first<0: label += "    •    "+NAMES[i]
				ui.button(ui.sheet,label,badge_ticket.bind(ui,i)).disabled = not available
	ui.button(ui.sheet,"Visit "+(NAMES[namesake()] if pieces() else "the dog"),ui.view.bind(ui.game.puppy_view),ui.RED)
	ui.button(ui.sheet,"Back to Juniper Halt    ·    Esc",ui.open.bind("halt"),ui.INK)
