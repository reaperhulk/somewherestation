extends RefCounted

# Passenger town by freight town. Each possible Sunday is a permutation
# of the freight columns, with one coach from each row.
const TABLES := [[0,4,8],[0,5,7],[1,3,8],[1,5,6],[2,3,7],[2,4,6]]
const ROLES := ["Set the table","Tell a story","Write in the book"]
const TASKS := ["sets the table","tells a story","writes in the book"]
const GIFTS := ["a roll of maps","a blue tile","a tray of type","a coil of rope","a box of chalk","a basket of apples","a cornet","a jug of spring water","a tin of mints"]
# Each guest can take any role. The last guest signs the blank page.
const SCENES := [
	["Marta unrolls a map for a tablecloth. She puts the water jug where the river ought to be.",
	"Marta tells of the night she slept on her map. She woke with the whole valley printed on her cheek.",
	"“I measured the distance between our chairs twice. It got shorter while we ate.”"],
	["Elena lays a blue tile under the hot pan. A little square of sky shows at each corner.",
	"Elena’s son once hid his supper under a loose tile. The dog has checked that floor every evening since.",
	"“I’ll make a tile for the empty place. Leave a little room for a paw print.”"],
	["Edith sets each name in type. The children read them in the backs of their spoons.",
	"Edith remembers the day her apprentice printed a train time upside down. Six people came at nine and stayed to help.",
	"“Save me the last line. I have a new word to print here. Ours.”"],
	["Tomás loops a rope around the legs of the wobbly chair and cinches it tight.",
	"Tomás tells how Ben rode a mile with his lunch on the saddle. When he turned around the pony was chewing the paper.",
	"“Ben says a knot holds best when both ends pull. He means us, I think.”"],
	["Mrs. Reed draws a place in chalk for everyone, including a tiny saucer by the baseboard.",
	"Mrs. Reed tells of a mouse who went to school in a lunch pail. He learned to count to three crumbs.",
	"“I asked the class how many places we needed. They said one more. They always do.”"],
	["Inés fits an apple into each cup. Nobody can have a drink until they’ve taken a bite.",
	"Inés tells of a tree that grew through a fence. Two families spent years returning the fruit to one another.",
	"“If a seed falls into the binding, leave it. Perhaps we’ll have shade next Sunday.”"],
	["Mr. Bell props his cornet against the salt cellar. A folded napkin peeks out of the bell.",
	"Mr. Bell remembers playing for a wedding in the rain. The drops on the tin roof took every other verse.",
	"“We held the last note until the cook came out. She deserved to hear it too.”"],
	["Ramón pours three glasses of spring water and a fourth for whoever comes down the trail.",
	"Ramón tells how his mule found the old spring. Everyone else had walked past it with wet boots.",
	"“Follow the tracks from the spring. All of them seem to end at this table.”"],
	["Dr. Chen slips a mint under every plate. One goes missing before she sits down.",
	"Dr. Chen remembers a nurse who made a sick boy laugh so hard his loose tooth landed in her pocket.",
	"“My prescription for a long winter is a short walk to a friend’s kitchen.”"]
]
var guests := []
var days := []
var invited := -1
var selected := 0

func unlocked(s) -> bool:
	return s.celebrated and s.packing.book.dates.size()==3

func possible(i: int) -> bool:
	if i not in range(9) or i in guests: return false
	var start := guests.size()-guests.size()%3
	for table in TABLES:
		if i not in table: continue
		var fits := true
		for j in guests.size():
			if (guests[j] in table)!=(j>=start):
				fits = false
				break
		if fits: return true
	return false

func rides(s,p: int,f: int) -> bool:
	return invited>=0 and s.district.pledge<0 and p in range(3) and f in range(3) and invited==p*3+f

func task(s) -> String:
	return "Sunday    •    "+s.letters.WRITERS[invited]+" "+TASKS[guests.size()%3]

func deliver(s, notes: Array):
	if not rides(s,s.manifest[0],s.manifest[1]): return
	notes.append(task(s))
	guests.append(invited)
	days.append(s.day)
	invited = -1

func restore(s, data: Variant):
	if not unlocked(s) or not data is Array or data.size()!=3: return
	if not data[0] is Array or data[0].size()>9 or not data[2] is int: return
	if not s.integers(data[0],data[0].size(),0) or not s.integers(data[1],data[0].size(),1): return
	var trial = get_script().new()
	var last: int = maxi(s.packing.book.dates.back(),s.charter.dedication-1)
	for j in data[0].size():
		var i: int = data[0][j]
		var day: int = data[1][j]
		if day<=last or day>=s.day or not trial.possible(i) or not s.parcels.consistent(s,day,i): return
		trial.guests.append(i)
		last = day
	if data[2]!=-1 and not trial.possible(data[2]): return
	guests = trial.guests
	days = data[1].duplicate()
	invited = data[2]

func choose(ui,i: int):
	selected = i
	ui.open("sunday_guest")

func invite(ui):
	if invited!=-1 or not possible(selected) or ui.s.district.pledge>=0: return
	invited = selected
	ui.game.store_progress()
	ui.preview_route(invited)

func withdraw(ui):
	invited = -1
	ui.game.store_progress()
	ui.open("sundays")

func page(ui, cells: Array):
	var s = ui.s
	var n := guests.size()
	ui.heading("One more place    /    %d of 9"%n)
	if n==9:
		ui.copy("All nine came to lunch. Pick a name to read that Sunday’s page.")
	else:
		if invited>=0:
			ui.copy("Your guest waits for a matching paid train. Choose the invitation to withdraw it, or select a dated name to read that Sunday’s page.")
		else:
			ui.copy("Three Sundays, three guests each. Use every passenger row and freight column once per Sunday. Choose a guest with a task to invite them.")
		var next: String = ROLES[n%3] if invited<0 else s.letters.WRITERS[invited]+" invited"
		ui.label(ui.sheet,"Sunday %d    •    "%(1+n/3)+next,19,ui.GREEN,true)
	var grid := GridContainer.new()
	grid.columns = 4
	ui.sheet.add_child(grid)
	ui.label(grid,"FREIGHT  →",14,ui.RED)
	for town in s.TOWNS:
		ui.label(grid,town,17,ui.INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cells.clear()
	for p in 3:
		ui.label(grid,s.TOWNS[p],17,ui.INK,true)
		for f in 3:
			var i := p*3+f
			var j := guests.find(i)
			var title: String = s.letters.WRITERS[i]
			var tint = ui.INK
			if j>=0: title += "\nSunday %d"%(1+j/3)
			elif i==invited:
				title += "\nInvited"
				tint = ui.RED
			elif possible(i) and invited<0:
				title += "\n"+ROLES[n%3]
				tint = ui.GREEN
			else: title += "\nWaiting"
			var b = ui.button(grid,title,choose.bind(ui,i),tint)
			b.custom_minimum_size = Vector2(169,62)
			b.add_theme_font_size_override("font_size",15)
			if j>=0: b.add_theme_color_override("font_color",Color(ui.HONEY))
			elif tint==ui.INK: b.add_theme_color_override("font_color",Color("b4ccbe"))
			cells.append(b)
	if invited>=0 and s.district.pledge<0:
		ui.button(ui.sheet,"Preview train    •    "+s.letters.WRITERS[invited],ui.preview_route.bind(invited),ui.RED)
	if n==9: ui.button(ui.sheet,"The little chair    /    %d of 3"%s.packing.chair.keys.size(),ui.open.bind("joinery"),ui.RED)
	if n>=3:
		ui.button(ui.sheet,"The Extra Chair    /    Two-step",ui.open.bind("chair_music"))
	ui.button(ui.sheet,"The sandwich book    /    Esc",ui.open.bind("sandwich"),ui.INK)

func guest(ui):
	var s = ui.s
	var i := selected
	var j := guests.find(i)
	if j>=0:
		var start := j-j%3
		ui.heading("Sunday %d    /    One more place"%(start/3+1))
		for k in range(start,mini(start+3,guests.size())):
			var who: int = guests[k]
			ui.label(ui.sheet,"Day %d    •    "%days[k]+s.letters.WRITERS[who]+"    /    "+ROLES[k%3],18,ui.GREEN,true)
			ui.copy(SCENES[who][k%3])
		if start==6 and guests.size()==9:
			ui.copy("At dusk a child stands in the doorway with a cup in both hands. Inés takes out a pencil and measures the space between the chairs.")
	else:
		ui.heading(s.letters.WRITERS[i]+"    /    Sunday lunch")
		ui.copy("Passengers to "+s.TOWNS[i/3]+" and freight to "+s.TOWNS[i%3]+". The crew will make room for "+GIFTS[i]+".")
		if s.seats.choices[i]>=0:
			ui.label(ui.sheet,"From your first conversation",17,ui.GREEN,true)
			ui.copy(s.seats.outcome(i))
		if invited>=0 and invited!=i:
			ui.copy(s.letters.WRITERS[invited]+" is already invited. Open the red ticket to change the invitation.")
		elif invited>=0:
			ui.copy(task(s)+". The invitation waits for a matching paid train.")
			if s.district.pledge<0: ui.button(ui.sheet,"Preview train",ui.preview_route.bind(invited),ui.RED)
			ui.button(ui.sheet,"Withdraw invitation    /    "+s.letters.WRITERS[invited],withdraw.bind(ui))
		elif not possible(i):
			ui.copy("Save this guest for another Sunday. We still need three different passenger towns and three different freight towns.")
		elif s.district.pledge>=0:
			ui.copy("Finish the donation before inviting a guest.")
		else:
			ui.copy("First to arrive sets the table. Second tells a story. Third signs the book. Send any paid train with this pair of tickets.")
			ui.button(ui.sheet,"Invite and preview    •    "+ROLES[guests.size()%3],invite.bind(ui),ui.RED)
	ui.button(ui.sheet,"One more place    /    Esc",ui.open.bind("sundays"),ui.INK)
