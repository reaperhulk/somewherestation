extends RefCounted

# First, invite a neighbor to the opening. Then send something from
# the celebration to the third town, which couldn't be there.
const EVENTS := ["Schoolhouse","First water","Ferry launch"]
const GUESTS := ["Edith","Inés","Mr. Bell"]
const OFFERS := [
	["Inés    /    An apple for every desk","Mr. Bell    /    A song for the rafters"],
	["Mr. Bell    /    A band for the first water","Edith    /    A special orchard edition"],
	["Edith    /    A book of tickets","Inés    /    A basket for the crossing"]
]
const OPEN := [
	["Inés sets a red apple on each desk. The children save the seeds in an envelope marked “Schoolyard.”",
	"Mr. Bell sings up at the new beam. A small voice in the loft echoes him a third higher."],
	["Mr. Bell raises his baton. Water spills out of the pipe a beat early and the whole band has to hurry.",
	"Edith puts the first wet leaf between two sheets of newsprint. By supper every reader has a green palm."],
	["Edith punches ticket No. 1 for a jackrabbit. It crosses alone, asleep under the bench.",
	"Inés brings a basket of windfalls. The ferry boy lets an apple float ahead to see which way the current runs."]
]
const GIFTS := [["Apple seeds","Sheet music"],["A wet score","A leaf print"],["Ticket No. 2","A river apple"]]
const AFTER := [
	["Dr. Chen starts two seeds in medicine bottles. Each spring he sends the class a new measurement.",
	"Mrs. Reed’s pupils learn both parts. On the last note a third voice joins them from the orchard."],
	["Edith sets the damp score out to dry. The ink runs into a long blue river across the back of the paper.",
	"Ramón pins the leaf print to the mast. From the far bank it looks like a little green sail."],
	["Ben uses his ticket to bring a sapling across. The ferry boy punches a second hole for the tree.",
	"Edith cuts the apple in two and stamps a red sun on the front of every school reader."]
]
const ENDS := [
	"The school opens its doors on Sundays. The first lesson is how to draw a map with all three towns on it.",
	"Inés puts a cup beside the pipe. A traveler can stop for a drink without waking the house.",
	"The ferry waits for the evening train now. Three pennants on the landing tell the engineer where to look."
]
var guests := [-1,-1,-1]
var dates := [0,0,0,0,0,0]
var active := -1
var invite := -1
var atlas := preload("res://sunday_atlas.gd").new()

func title() -> String:
	return "Opening days    /    %d of 6"%(6-dates.count(0))

func choice(town: int) -> int:
	return int(guests[town]==(town+2)%3)

func reserve(loads: int, town: int, guest: int) -> bool:
	if active>=0 or town not in range(3) or guest not in range(3) or guest==town: return false
	if dates[town+3] or loads<=town: return false
	if dates[town] and (guest!=guests[town] or loads<=town+3): return false
	active = town
	invite = guest
	return true

func clear():
	active = -1
	invite = -1

func route() -> int:
	if active<0: return -1
	if dates[active]: return active*3+(3-active-invite)
	return invite*3+active

func task() -> String:
	if dates[active]: return GIFTS[active][choice(active)]
	return EVENTS[active]+" with "+GUESTS[invite]

func rides(s, p: int, f: int) -> bool:
	return active>=0 and s.district.pledge<0 and p in range(3) and f in range(3) and route()==p*3+f

func deliver(s) -> String:
	var text: String = "Opening days    /    "+task()+"    •    "+s.TOWNS[route()%3]
	guests[active] = invite
	dates[active+(3 if dates[active] else 0)] = s.day
	clear()
	return text

func pack() -> Array:
	return [guests,dates,active,invite]

func restore(s, data: Variant):
	if not data is Array or data.size()!=4: return
	if not data[0] is Array or data[0].size()!=3 or not data[1] is Array or data[1].size()!=6: return
	var seen := {}
	for town in 3:
		var guest = data[0][town]
		if not guest is int or guest not in range(-1,3) or guest==town: return
		for job in [town,town+3]:
			var day = data[1][job]
			if not day is int or day<0 or day>=s.day: return
			if job==town and (day>0)!=(guest>=0): return
			if not day: continue
			if day in seen or s.yard.loads<=job or guest<0: return
			if job>=3 and day<=data[1][town]: return
			var pair := [guest,town] if job<3 else [town,3-town-guest]
			for record in s.register.entries:
				if record.day==day and record.pair!=pair: return
			seen[day] = true
	guests = data[0].duplicate()
	dates = data[1].duplicate()
	if data[2] is int and data[3] is int: reserve(s.yard.loads,data[2],data[3])

# Two bits for the visiting town and one for the gold return pin.
func pennants() -> int:
	var flags := 0
	for town in 3:
		flags |= (guests[town]+1+int(dates[town+3]>0)*4)<<(town*3)
	return flags

func choose(ui, town: int, guest: int):
	if town<0: clear()
	elif not reserve(ui.s.yard.loads,town,guest): return
	ui.game.store_progress()
	ui.open("openings")

func read(ui, town: int):
	ui.opening_town = town
	ui.open("openings")

func page(ui):
	var s = ui.s
	var town: int = ui.opening_town
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading(title())
	var tabs := HBoxContainer.new()
	ui.sheet.add_child(tabs)
	for i in 3:
		var tab = ui.button(tabs,s.TOWNS[i],read.bind(ui,i),ui.RED if town==i else ui.GREEN)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.sheet.add_child(preload("res://picnic_print.gd").new(town))
	ui.label(ui.sheet,EVENTS[town]+("    •    Day %d"%dates[town] if dates[town] else ""),18,ui.GREEN,true)
	if dates[town]:
		ui.copy(OPEN[town][choice(town)])
		var third: int = 3-town-guests[town]
		if dates[town+3]:
			ui.label(ui.sheet,s.TOWNS[third]+"    •    Day %d"%dates[town+3],17,ui.GREEN,true)
			ui.copy(AFTER[town][choice(town)])
			if not dates.has(0) and dates[town+3]==dates.max(): ui.copy(ENDS[town])
		elif s.yard.loads<=town+3:
			ui.copy("Solve long load %d to send a gift to %s."%[town+4,s.TOWNS[third]])
		elif active<0:
			ui.copy("One town missed the celebration. Send a keepsake on the next matching paid train.")
			ui.button(ui.sheet,GIFTS[town][choice(town)]+" for "+s.TOWNS[third],choose.bind(ui,town,guests[town]))
	elif s.yard.loads<=town:
		ui.copy("Solve long load %d in the switching yard to hold the opening."%(town+1))
	elif active<0:
		ui.copy("Choose a guest. You can change the invitation until their train leaves.")
		for i in 2:
			ui.button(ui.sheet,OFFERS[town][i],choose.bind(ui,town,(town+i+1)%3))
	if active>=0:
		var key := route()
		ui.copy(task()+"    /    "+s.TOWNS[key/3]+" passengers, "+s.TOWNS[key%3]+" freight.")
		if s.district.pledge>=0: ui.copy("The invitation waits until the donation is finished or canceled.")
		var actions := HBoxContainer.new()
		ui.sheet.add_child(actions)
		var preview = ui.button(actions,"Preview train",ui.preview_route.bind(key),ui.RED)
		preview.disabled = s.district.pledge>=0
		preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(actions,"Set aside",choose.bind(ui,-1,-1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if dates[town] and active<0:
		var off: bool = ui.game.porch_music.unavailable(ui.game)
		var song := "West Wall Polka    /    "+("Music off" if off else "Play %d of 6"%(6-dates.count(0)))
		ui.button(ui.sheet,song,ui.view.bind(ui.game.play_polka),ui.RED).disabled = off
	if not dates.has(0):
		ui.button(ui.sheet,atlas.title(),ui.open.bind("class_map"))
	var back := HBoxContainer.new()
	ui.sheet.add_child(back)
	var wall: bool = ui.guide.at_posters()
	if pennants():
		if not wall:
			ui.button(back,"West wall",ui.view.bind(ui.game.poster_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(back,"See the pennants",ui.view.bind(ui.game.toy_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var where: String = ui.opening_return
	var label := "Back to the yard" if where=="yard" else "Station notes"
	if where=="": label = "Back to the wall" if wall else "Back to the toy train"
	ui.button(back,label,ui.close if where=="" else ui.open.bind(where),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
