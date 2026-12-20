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

func pick(ui,site: int):
	var book = ui.s.register.proof.press.copy_61
	if ui.page!="reading_room" or book.days.size()!=3 or site not in range(3): return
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
			ui.label(ui.sheet,PLACES[host].to_upper()+"    /    OPEN TO ALL",18,ui.GREEN,true)
			caption = "Today    •    "+book.READERS[key/3]+" sponsors fresh papers    +$%d"%FEE
		var links := HBoxContainer.new()
		ui.sheet.add_child(links)
		if ready: ui.button(links,caption,pick.bind(ui,host),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if ui.game.paper_porch: ui.button(links,"Visit the room",ui.view.bind(ui.game.porch_view))
	ui.button(ui.sheet,"Back to the letters    /    Esc",ui.open.bind("copy_61"),ui.INK)
