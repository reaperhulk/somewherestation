extends RefCounted

# The writers go home in the order their replies came in. All three
# consignments go to the same address, even on the single-stop ride.
const LINES := ["west","limited","canyon","limited","east","flyer","canyon","flyer","bend"]
const PLACES := ["The barber’s porch","The school cloakroom","The infirmary gallery"]
const LOADS := ["the mirror","a long bench","a lamp with a blue shade"]
const SCENES := [
	["The barber hung his second mirror outdoors. A man waiting on the bench can see when it’s his turn without folding his paper.",
	"Mrs. Reed sent the long bench. Four customers sat down and the littlest one slid along to make room for a hat.",
	"The blue lamp went up at dusk. A moth settled on the price of a shave and the barber let it stay."],
	["The mirror went up above the hooks. The children found they could see Mrs. Reed coming from as far away as the well.",
	"The children carried the bench in sideways. It ran the length of the room. The last boy in had to climb over it.",
	"They hung the lamp on a coat peg. When the blue circle reached the last page, the children turned the bench around."],
	["The barber tilted the glass until the man in bed six could see the train. He now announces arrivals a little ahead of the whistle.",
	"The bench stands under the open windows. Three visitors sat down to wait and stayed to read the paper aloud.",
	"The night nurse turned the lamp down low. A voice behind the screen asked her to turn it up just one more paragraph."]
]
const FEE := 8
# The signed days determine both the bylines and the order of the serial.
# Keep them independently of the seven-day receipts.
var bylines := []
const PEPPER := [
	["On Saturday a dog came in for a shave. He had a passenger ticket tied to his collar and enough soap on his chin to do the job himself.",
	"The smallest scholar brought me a very wet dog. His collar said Pepper. His ticket said RETURN. Where to, the creek had washed away.",
	"At two in the morning a dog shook the creek out of his ears all over bed six. We put his wet ticket between two pages of the register."],
	["I held the ticket to my shaving glass. On the back, in mirror writing, was the price of a newspaper. The ink was still coming off.",
	"The children laid the damp ticket on a slate. In the sun we could read the backward words THE PENNY WHISTLE. Somebody had wrapped a fresh paper round it.",
	"The patient in bed six reads upside down from my chart. Even he needed a glass to make out the newsprint on the ticket. ‘Try the paper boy,’ he said."],
	["Nico came in before I had the towels on the line. ‘You sell a return ticket to a dog,’ he said, ‘you’d think he’d bring back the paper.’",
	"Nico came running at recess. He had paid for Pepper to bring the paper home. We asked how he had explained this to Pepper. There was a long silence.",
	"Nico came to collect his patient. ‘I sent him for a paper,’ he whispered. All six beds were awake to hear what the dog had brought back."]
]
const POSTSCRIPT := [
	"We found the paper under the barber’s bench. Pepper had circled the advertisement for ham with a muddy nose.",
	"Under the school bench lay a perfectly dry paper. The children gave Pepper full marks for delivery and none for punctuality.",
	"The paper was under the infirmary bench. Bed six read it aloud, right down to the train times. Pepper slept through his own departure."
]

var host := -1
var days := []

func ticket(book,index: int) -> int:
	return book.key_at(index,book.route)%3*3+host

func today(book,day: int) -> int:
	if host<0: return -1
	return ticket(book,days.size() if days.size()<3 else posmod(day-days.back()-1,3))

func bonus(book,day: int,p: int,f: int) -> int:
	return FEE if days.size()==3 and f==host and p*3+f==today(book,day) else 0

func restore(s,data: Variant):
	var book = s.register.proof.press.copy_61
	if book.days.size()!=3 or not data is Array or data.size()!=2: return
	if not data[0] is int or data[0] not in range(3): return
	if not data[1] is Array or data[1].size()>3 or not s.integers(data[1],data[1].size(),1): return
	var last: int = book.days.back()
	for i in data[1].size():
		var day: int = data[1][i]
		if day<=last or day>=s.day: return
		var key: int = book.key_at(i,book.route)%3*3+data[0]
		for entry in s.register.entries:
			if entry.day==day and (entry.get("train")!=LINES[key] or entry.pair!=[key/3,key%3]): return
		last = day
	host = data[0]
	days = data[1].duplicate()

func deliver(s,train: String,notes: Array):
	if host<0 or days.size()==3 or s.album.selected>=0 or s.district.pledge>=0: return
	var key := today(s.register.proof.press.copy_61,s.day)
	if train!=LINES[key] or s.manifest!=[key/3,key%3]: return
	days.append(s.day)
	var message: String = "Open in "+s.TOWNS[host] if days.size()==3 else "%d of 3 loads"%days.size()
	notes.append("Reading room    •    "+message+"    /    Shift A, N, C, R")

func signed_by(book,day: int) -> int:
	return today(book,day)/3

func wants_column(book,day: int) -> bool:
	if days.size()!=3 or day<=days.back() or bylines.size()>=3: return false
	for previous in bylines:
		if signed_by(book,previous)==signed_by(book,day): return false
	return true

func next_column(book,day: int) -> int:
	for offset in 3:
		if wants_column(book,day+offset): return day+offset
	return -1

func file_column(book,day: int):
	if wants_column(book,day): bylines.append(day)

func restore_serial(s,data: Variant):
	bylines.clear()
	if days.size()!=3: return
	var book = s.register.proof.press.copy_61
	if data is Array and data.size()<=3:
		for day in data:
			if not day is int or day>=s.day or (bylines and day<=bylines.back()) or not wants_column(book,day):
				bylines.clear()
				break
			var valid := true
			for row in s.register.entries:
				if row.day==day and (row.charges.get("Reading room")!=FEE or row.pair!=[signed_by(book,day),host]): valid = false
			if not valid:
				bylines.clear()
				break
			bylines.append(day)
	# Recover recent signed pages when opening a save from before the serial.
	for i in range(s.register.entries.size()-1,-1,-1):
		var row = s.register.entries[i]
		if row.day<=days.back() or (bylines and row.day<=bylines.back()): continue
		if row.charges.get("Reading room")==FEE and row.pair==[signed_by(book,row.day),host]:
			file_column(book,row.day)

func serial(ui):
	var s = ui.s
	var book = s.register.proof.press.copy_61
	ui.heading("Pepper’s Return Ticket    /    %d of 3"%bylines.size())
	ui.sheet.add_theme_constant_override("separation",7)
	if not bylines:
		ui.copy("Nico sent his dog to fetch a newspaper. Three people saw what happened next. Give each a sponsored ride home with the fresh papers to print their account.")
	for i in bylines.size():
		var writer := signed_by(book,bylines[i])
		ui.label(ui.sheet,"PART %d    /    DAY %d    •    %s"%[i+1,bylines[i],book.READERS[writer]],17,ui.RED,true)
		ui.copy(PEPPER[i][writer])
	if bylines.size()==3:
		ui.label(ui.sheet,"A NOTE FROM "+s.TOWNS[host].to_upper(),17,ui.GREEN,true)
		ui.copy(POSTSCRIPT[host])
		ui.button(ui.sheet,"The Traveling Shelf    /    B",ui.open.bind("shelf"),ui.RED)
		if ui.game.paper_porch and ui.game.paper_porch.asleep:
			ui.button(ui.sheet,"Visit Pepper on the bench",ui.view.bind(ui.game.pepper_view),ui.GREEN)
	else:
		var next := next_column(book,s.day)
		var writer: String = book.READERS[signed_by(book,next)]
		if next==s.day and ui.PassTrips.available(s):
			ui.button(ui.sheet,"Next installment    /    "+writer+"    +$%d"%FEE,pick.bind(ui,host),ui.RED)
		else:
			ui.copy("Next writer    •    %s on day %d. A missed train comes round again in three days."%[writer,next])
	ui.button(ui.sheet,"The Reading Room    /    Esc",ui.open.bind("reading_room"),ui.INK)

func pick(ui,site: int):
	var book = ui.s.register.proof.press.copy_61
	if ui.page not in ["reading_room","pepper"] or book.days.size()!=3 or site not in range(3): return
	if not ui.PassTrips.available(ui.s) or (days and host!=site): return
	if host!=site:
		var old := host
		host = site
		if not ui.game.store_progress():
			host = old
			return
	var key := today(book,ui.s.day)
	ui.resume_pass(LINES[key],key)

func page(ui):
	var s = ui.s
	var book = s.register.proof.press.copy_61
	ui.heading("The Reading Room    /    "+(s.TOWNS[host] if days else "Choose a home"))
	var ready: bool = ui.PassTrips.available(s)
	if not ready: ui.copy("Finish your photograph or donation before booking a reading room train.")
	if not days:
		ui.copy("“There’s only one handwritten copy. Where shall we put it so anybody can come in and read?”    — Nico")
		ui.copy("Send each reader home in the order the letters came back. All three loads go to your chosen town. The first delivery fixes the address.")
		ui.copy("Once the room opens, a different reader pays $%d extra each day for a coach home and fresh papers for the room."%FEE)
		if ready:
			for i in 3:
				ui.button(ui.sheet,"%d    •    %s    /    %s"%[i+1,s.TOWNS[i],PLACES[i]],pick.bind(ui,i),ui.RED if host==i else ui.GREEN)
	else:
		ui.sheet.add_theme_constant_override("separation",7)
		for i in days.size():
			var reader := ticket(book,i)/3
			ui.label(ui.sheet,"DAY %d    /    %s    •    %s"%[days[i],book.READERS[reader],LOADS[reader]],17,ui.RED,true)
			ui.copy(SCENES[host][reader])
		var key := today(book,s.day)
		var caption: String = "Send "+LOADS[key/3]+" to "+PLACES[host].to_lower()
		if days.size()==3:
			if bylines.size()==3:
				ui.button(ui.sheet,"The Traveling Shelf    /    B    •    %d of 6"%shelf.size(),ui.open.bind("shelf"),ui.GREEN)
			else: ui.label(ui.sheet,PLACES[host].to_upper()+"    /    OPEN TO ALL",18,ui.GREEN,true)
			caption = "Today    •    "+book.READERS[key/3]+" sponsors fresh papers    +$%d"%FEE
		var links := HBoxContainer.new()
		ui.sheet.add_child(links)
		if ready: ui.button(links,caption,pick.bind(ui,host),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if ui.game.paper_porch: ui.button(links,"Visit the room",ui.view.bind(ui.game.porch_view))
		if days.size()==3: ui.button(links,"Pepper %d/3    /    P"%bylines.size(),ui.open.bind("pepper"),ui.GREEN)
	ui.button(ui.sheet,"Back to the letters    /    Esc",ui.open.bind("copy_61"),ui.INK)


# One book for each directed pair. The coach brings a reader back to
# the town lending the next volume. The freight car carries it onward.
const VOLUMES := {
	1:["A Book of Knots","The children tied the whole class together. Only the smallest girl had read the chapter on getting loose."],
	2:["A Shave at Sea","Bed six asked to hear the storm again. This time the barber finished both cheeks before the ship rolled."],
	3:["Sums for a Rainy Day","The barber put a problem in the window. Two men stayed past closing to disagree about the price of a pear."],
	5:["Birds Along the Creek","The nurse held the book up to the window. A wren settled on the sill beside its own picture."],
	6:["The Night Watch","The barber read until the last lamp went out. In the morning he found a second bookmark two pages ahead."],
	7:["A Pocket Atlas","Mrs. Reed let each child add one place the mapmaker had missed. The first was the cool side of the schoolhouse."]
}
const LAST_PAGE := [
	"The barber gives a free trim to anyone who can tell him what happens on the missing page. So far every ending has been different.",
	"Mrs. Reed put six borrowing cards in a tin. By noon she needed a bigger tin.",
	"The nurse keeps a list of unfinished chapters by each pillow. Whoever takes the next watch knows just where to begin."
]
var shelf := []

# Each receiving town keeps one of its two loans. Rows store the day and
# the return fare, with the reader in the coach and the book in freight.
var keeps := []
var dispatch_return := -1
const INSCRIPTIONS := {
	1:"Mrs. Reed sewed a loop into the cover. The children hang the book on the very knot it taught them.",
	2:"Bed six gave the barber a name. Someone wrote it on the flyleaf in a remarkably steady hand.",
	3:"The barber put the pear problem beside his prices. His youngest customer spotted an error in both.",
	5:"The nurse penciled in the dates of the first wren each spring. The second year she left the pencil there.",
	6:"A little square has been cut in the front shutter. Now the first customer can see four o’clock.",
	7:"Mrs. Reed stitched an extra fold into the atlas. On it the children drew paths too short for a train."
}

func return_options() -> Array:
	if shelf.size()!=6 or keeps.size()>=3: return []
	var order := []
	for row in shelf:
		var town: int = row[1]%3
		if town not in order: order.append(town)
	var result := []
	for row in shelf:
		if row[1]%3==order[keeps.size()]: result.append(reverse_fare(row[1]))
	return result

func reverse_fare(key: int) -> int:
	return key%3*3+key/3

func kept(key: int) -> int:
	# The three town indices sum to three.
	return (3-key/3-key%3)*3+key/3

func restore_keeps(s,data: Variant):
	keeps.clear()
	dispatch_return = -1
	if shelf.size()!=6 or not data is Array or data.size()>3: return
	var previous: int = shelf.back()[0]
	for row in data:
		if not s.integers(row,2,1) or row[0]<=previous or row[0]>=s.day or row[1] not in return_options():
			keeps.clear()
			return
		var key: int = row[1]
		for entry in s.register.entries:
			if entry.day==row[0] and (entry.pair!=[key/3,key%3] or entry.get("train")!=LINES[key]):
				keeps.clear()
				return
		keeps.append(row.duplicate())
		previous = row[0]

func choose_keep(ui,index: int):
	var choices := return_options()
	if ui.page!="keeps" or index not in range(choices.size()) or not ui.PassTrips.available(ui.s): return
	var key: int = choices[index]
	ui.resume_pass(LINES[key],key,true)

func listen_trio(ui):
	ui.view(ui.game.porch_view)
	ui.game.inspect_bindings()
	ui.game.paper_porch.play_trio(ui.game)

func keeps_page(ui):
	ui.heading("One to Keep    /    %d of 3"%keeps.size())
	ui.sheet.add_theme_constant_override("separation",6)
	for row in keeps:
		var volume := kept(row[1])
		ui.label(ui.sheet,"DAY %d    •    %s    /    %s"%[row[0],ui.s.TOWNS[volume%3],VOLUMES[volume][0]],16,ui.GREEN,true)
		ui.copy(INSCRIPTIONS[volume])
	var choices := return_options()
	if choices:
		var town: String = ui.s.TOWNS[choices[0]/3]
		ui.copy(town+" can keep one book. Send the other home by freight. The choice is final when you leave on this page’s Scenic ride.")
		if ui.PassTrips.available(ui.s):
			for i in choices.size():
				ui.button(ui.sheet,"%d    •    Keep %s"%[i+1,VOLUMES[kept(choices[i])][0]],choose_keep.bind(ui,i),ui.RED)
		else: ui.copy("Finish your photograph or donation before booking.")
	else:
		ui.copy("Three books have new addresses. At the depot Nico writes ‘Reference copies’ above the six on the bench. Pepper has already put a paw on the atlas.")
		ui.button(ui.sheet,"School by Rail    /    S",ui.open.bind("rail_school"),ui.INK)
		if ui.game.paper_porch:
			ui.button(ui.sheet,"Visit the six books",ui.view.bind(ui.game.porch_view),ui.GREEN)
			ui.button(ui.sheet,"Play Three Ribbons",listen_trio.bind(ui),ui.RED).disabled = ui.game.porch_music.unavailable(ui.game)
	ui.button(ui.sheet,"The Traveling Shelf    /    Esc",ui.open.bind("shelf"),ui.INK)

func lender() -> int:
	return host if shelf.is_empty() else shelf.back()[1]%3

func used() -> int:
	var mask := 0
	for row in shelf: mask |= 1<<row[1]
	return mask

func can_finish(town: int,mask: int,left: int) -> bool:
	if not left: return town==host
	for dest in 3:
		var bit := 1<<(town*3+dest)
		if town!=dest and not (mask&bit) and can_finish(dest,mask|bit,left-1): return true
	return false

func accepts(key: int) -> bool:
	if bylines.size()!=3 or shelf.size()>=6 or not VOLUMES.has(key) or key/3!=lender(): return false
	var mask := used()
	if mask&(1<<key): return false
	return can_finish(key%3,mask|(1<<key),5-shelf.size())

func move_book(s,entry: Dictionary):
	if bylines.size()!=3 or s.day<=bylines.back() or s.album.selected>=0 or s.district.pledge>=0: return
	var key: int = entry.pair[0]*3+entry.pair[1]
	if key==dispatch_return and lessons.size()==3:
		post.deliver(self,s,entry,key)
		return
	if key==dispatch_return and key in lesson_options() and entry.train==LINES[key]:
		lessons.append([s.day,key])
		entry.notes.append("School by Rail    •    %s to %s    /    %s to %s"%[class_for(key/3)[0],s.TOWNS[key/3],class_for(key%3)[1],s.TOWNS[key%3]])
		return
	if key==dispatch_return and key in return_options() and entry.train==LINES[key]:
		keeps.append([s.day,key])
		entry.notes.append("One to Keep    •    %s keeps %s    /    %d of 3"%[s.TOWNS[key/3],VOLUMES[kept(key)][0],keeps.size()])
		return
	if not accepts(key) or entry.train!=LINES[key]: return
	shelf.append([s.day,key])
	entry.notes.append("The Traveling Shelf    •    %s    /    %d of 6    /    Shift A, N, C, R, B"%[VOLUMES[key][0],shelf.size()])

func restore_shelf(s,data: Variant):
	shelf.clear()
	if bylines.size()!=3 or not data is Array or data.size()>6: return
	var previous: int = bylines.back()
	for row in data:
		if not s.integers(row,2,1) or row[0]<=previous or row[0]>=s.day or not accepts(row[1]):
			shelf.clear()
			return
		var key: int = row[1]
		for entry in s.register.entries:
			if entry.day==row[0] and (entry.pair!=[key/3,key%3] or entry.get("train")!=LINES[key]):
				shelf.clear()
				return
		shelf.append(row.duplicate())
		previous = row[0]

func lend(ui,dest: int):
	if ui.page!="shelf" or dest not in range(3) or not ui.PassTrips.available(ui.s): return
	var key := lender()*3+dest
	if accepts(key): ui.resume_pass(LINES[key],key,true)

func shelf_page(ui):
	var s = ui.s
	var book = s.register.proof.press.copy_61
	ui.heading("The Traveling Shelf    /    %d of 6"%shelf.size())
	ui.sheet.add_theme_constant_override("separation",6)
	if not shelf:
		ui.copy("“We can’t send the bench round the valley. We could send the books.”    — Nico")
		ui.copy("Use every cross-town fare once. Take a reader home by coach and send a book to the other town. That town lends next. Finish in "+s.TOWNS[host]+".")
	for row in shelf:
		var key: int = row[1]
		ui.label(ui.sheet,"DAY %d    •    %s → %s    /    %s"%[row[0],s.TOWNS[key/3],s.TOWNS[key%3],VOLUMES[key][0]],16,ui.RED,true)
	if shelf:
		ui.copy(VOLUMES[shelf.back()[1]][1])
	if shelf.size()==6:
		ui.copy(LAST_PAGE[host])
		ui.button(ui.sheet,"One to Keep    /    K    •    %d of 3"%keeps.size(),ui.open.bind("keeps"),ui.RED)
		if ui.game.paper_porch: ui.button(ui.sheet,"Visit the six books",ui.view.bind(ui.game.porch_view),ui.GREEN)
	else:
		var town := lender()
		ui.label(ui.sheet,"COACH    /    "+book.READERS[town]+" to "+s.TOWNS[town],17,ui.GREEN,true)
		if not ui.PassTrips.available(s):
			ui.copy("Finish your photograph or donation before booking a library train.")
		else:
			for dest in 3:
				var key := town*3+dest
				if dest==town or used()&(1<<key): continue
				var choice: String = "%d    •    %s to %s"%[dest+1,VOLUMES[key][0],s.TOWNS[dest]]
				if accepts(key): ui.button(ui.sheet,choice,lend.bind(ui,dest),ui.RED)
				else: ui.copy(s.TOWNS[dest]+" would leave books behind. Save this trip for later.")
	ui.button(ui.sheet,"The Reading Room    /    Esc",ui.open.bind("reading_room"),ui.INK)


const EXCERPTS := {
	1:["Tie the two ends of your string together. Put the loop round the post. Now ask your brother to hold the post.",
		"Walk home with the string. If your brother comes with you, the knot has held. If the post comes too, inform the fence man."],
	2:["At the first roll of the ship Captain Wells lost his hat. At the second he lost his left whisker. At the third the barber put down his razor.",
		"“I can wait,” said the captain. “So can I,” said the barber. They went ashore at Galveston still holding opposite ends of the same towel."],
	3:["A pear costs three cents. Two boys have a nickel between them. The fruit man, who went to school with their father, cuts away a bruise and sells them the pear for two cents.",
		"How much money is left? How much pear? Show your work on the tablecloth before washing up."],
	5:["If you hear a little wheel going round in a dry bush, sit down. A canyon wren has begun at the top of his ladder and is coming down a step at a time.",
		"When he reaches the bottom there will be a moment of quiet. That is the time to turn the page."],
	6:["My father could name the hour by the sounds in the yard. At one the horses stirred. At two the wind took the loose pane in the shed. At three the cook lit a match.",
		"Once I asked what four sounded like. He took my hand and led me to the east window. There on the sill was the first square of light."],
	7:["This map folds along the river. Be careful opening it in the wind. The last time we did so, half the county went over the bridge.",
		"We found the county in a cottonwood. When we spread it out to dry, a small green leaf marked the very spot where we stood."]
}

func read_book(ui,index: int):
	if not shelf or not ui.game.at_porch(): return
	ui.volume = posmod(index,shelf.size())
	ui.game.desk_sound(ui.game.LEAF)
	ui.open("bookplate")

func read_page(ui):
	var row: Array = shelf[ui.volume]
	var key: int = row[1]
	ui.heading(VOLUMES[key][0])
	ui.label(ui.sheet,"THE TRAVELING SHELF    /    %d of %d    •    DAY %d"%[ui.volume+1,shelf.size(),row[0]],17,ui.GREEN,true)
	for paragraph in EXCERPTS[key]: ui.copy(paragraph)
	ui.label(ui.sheet,"LENT BY "+ui.s.TOWNS[key/3].to_upper()+"    /    READ IN "+ui.s.TOWNS[key%3].to_upper(),16,ui.RED,true)
	ui.copy(VOLUMES[key][1])
	for choice in keeps:
		if kept(choice[1])==key: ui.copy(INSCRIPTIONS[key])
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	if shelf.size()>1:
		ui.button(links,"Previous    [",read_book.bind(ui,ui.volume-1))
		ui.button(links,"Next    ]",read_book.bind(ui,ui.volume+1))
	ui.button(links,"Music on / off    R",ui.game.paper_porch.toggle.bind(ui.game,true),ui.GREEN).disabled = ui.game.porch_music.unavailable(ui.game)
	ui.button(links,"Close book    /    Esc",ui.close,ui.INK)


# Each book supplies a guest, a shipment and two possible lessons.
# The first arrival sets the scene. The second lets the class finish.
const WORKSHOPS := {
	1:["A roper","hemp cord",
		"The roper borrowed six bootlaces. When the cord arrived, the whole class could tie a bowline. Nobody could find a matching pair of laces.",
		"The children stretched the cord from desk to desk. The roper showed them how to loosen the whole web with one pull."],
	2:["A sailor","a tin basin",
		"The sailor taught the ward to sway together. By the time the basin came, even the man with a broken leg could make a wave.",
		"The nurse floated a shaving brush in the basin. The sailor made a little sail for it out of his discharge papers."],
	3:["A grocer","a crate of pears",
		"The grocer drew a pear on the mirror. When the crate came, the barber rubbed out his sums and divided the fruit by the number of hands.",
		"The pears ripened on the sill. The grocer arrived just in time to teach fractions with the last one."],
	5:["A bird caller","a reed whistle",
		"The caller taught the night nurse to sing through her teeth. The whistle went to a little boy who had just lost both front ones.",
		"The whistle woke the whole ward. The caller taught them the quiet half of a wren’s song, the long pause before it begins again."],
	6:["A watchmaker","a brass dial",
		"The watchmaker marked a shadow on the porch every hour. When the dial came, the barber hung it beside the marks to check its work.",
		"The barber put the dial over his door. The watchmaker fitted one hand, long enough to point at the next customer."],
	7:["A surveyor","a measuring chain",
		"The surveyor paced the yard in small shoes and large ones. When the chain came, the children discovered why their two maps disagreed.",
		"Mrs. Reed laid the chain along the creek. The surveyor helped the children draw every bend, including the one behind the outhouse."]
}
const SCHOOL_FARES := [1,2,3,5,6,7]
var lessons := []
var post := preload("res://picture_post.gd").new()

func class_for(town: int) -> Array:
	for row in keeps:
		if row[1]/3==town: return WORKSHOPS[kept(row[1])]
	return []

func arrival(town: int,coach: bool) -> int:
	for row in lessons:
		if (row[1]/3 if coach else row[1]%3)==town: return row[0]
	return 0

func lesson_options() -> Array:
	if keeps.size()!=3 or lessons.size()==3: return []
	var options := []
	for key in SCHOOL_FARES:
		if arrival(key/3,true) or arrival(key%3,false): continue
		# Reversing the first train would leave both loads for the same stop.
		if lessons and key==reverse_fare(lessons[0][1]): continue
		options.append(key)
	return options

func restore_lessons(s,data: Variant):
	lessons.clear()
	if keeps.size()!=3 or not data is Array or data.size()>3: return
	var previous: int = keeps.back()[0]
	for row in data:
		if not s.integers(row,2,1) or row[0]<=previous or row[0]>=s.day or row[1] not in lesson_options():
			lessons.clear()
			return
		var key: int = row[1]
		for entry in s.register.entries:
			if entry.day==row[0] and (entry.pair!=[key/3,key%3] or entry.get("train")!=LINES[key]):
				lessons.clear()
				return
		lessons.append(row.duplicate())
		previous = row[0]

func plan_class(ui,index: int):
	var options := lesson_options()
	if ui.page!="rail_school" or index not in range(options.size()) or not ui.PassTrips.available(ui.s): return
	var key: int = options[index]
	ui.resume_pass(LINES[key],key,true)

func inspect_class(ui,town: int):
	if ui.page!="rail_school" or lessons.size()!=3 or town not in range(3): return
	ui.view(ui.game.homework_view.bind(town))

func school_page(ui):
	ui.heading("School by Rail    /    %d of 3"%lessons.size())
	ui.sheet.add_theme_constant_override("separation",5)
	if not lessons:
		ui.copy("Each town needs a teacher and supplies on separate trains. Which arrives first changes the lesson from the book they kept.")
	for town in 3:
		var coach := arrival(town,true)
		var freight := arrival(town,false)
		var lesson := class_for(town)
		var status := "%s    /    %s"%[lesson[0],lesson[1]]
		if coach and freight: status = "Class held on day %d"%maxi(coach,freight)
		elif coach: status = lesson[0]+" needs "+lesson[1].to_lower()
		elif freight: status = lesson[1]+" delivered    /    Needs "+lesson[0].to_lower()
		ui.label(ui.sheet,ui.s.TOWNS[town]+"    •    "+status,17,ui.GREEN,true)
		if coach and freight: ui.copy(lesson[2 if coach<freight else 3])
	var options := lesson_options()
	if options:
		if not ui.PassTrips.available(ui.s): ui.copy("Finish your photograph or donation before booking.")
		else:
			for i in options.size():
				var key: int = options[i]
				var text := "%d    •    Coach to %s    /    Freight to %s"%[i+1,ui.s.TOWNS[key/3],ui.s.TOWNS[key%3]]
				ui.button(ui.sheet,text,plan_class.bind(ui,i),ui.RED)
	else:
		ui.copy("Nico puts three damp sheets of foolscap on the counter. ‘They sent us their homework.’")
		var links := HBoxContainer.new()
		ui.sheet.add_child(links)
		for site in 3:
			ui.button(links,"%d   %s"%[site+1,ui.s.TOWNS[site]],inspect_class.bind(ui,site),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(ui.sheet,"The Picture Post    /    P",ui.open.bind("picture_post"),ui.RED)
	ui.button(ui.sheet,"One to Keep    /    Esc",ui.open.bind("keeps"),ui.INK)
