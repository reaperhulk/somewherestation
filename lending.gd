extends RefCounted

# One crate can be tagged at a time. A town can borrow a different
# object while the crew waits for its own to come home.
const ITEMS := ["Telescope","Beehive","Blue tub"]
const VISITS := [
	["Mrs. Reed sets the glass on two sacks of oats. The children find a mountain on the moon and name it after the mule.", "From the ferry landing, Ramón can read the clock across the river. He turns the glass around to see how far away home can get."],
	["Dr. Chen puts an empty hive in the courtyard. By noon a swarm has moved out of his chimney and into the new house.", "Elena sets the hive beside the prickly pear. The first bee comes back wearing yellow trousers."],
	["Edith floats a sheet of paper in the tub and swirls ink over it. The hills of Red Bluff rise out of the water.", "Ben fills the tub with windfalls. Mrs. Reed’s pupils try to sink an apple and discover how to make a pie instead."]
]
const RETURNS := [
	["Marta finds a chart tucked inside the tube. Just above the Sea of Tranquility, a small peak bears the name of Beans.", "Ramón has scratched a little clock on the lens cap. Both hands point home."],
	["A twist of white wax rides home with the empty box. Inés makes a taper for the doctor’s night calls.", "Elena sends a pot of cactus honey. Inés dips the end of a spoon in it and tastes the desert after rain."],
	["The tub comes back lined with marbled paper. Ramón cuts out a little island and pastes it on his map.", "Ben sends the tub home full of pies. The ferry boy charges a slice for the crossing."]
]
const LAST := [
	"The crew sets the glass on the platform. One by one, the towns light their lamps.",
	"The porter finds a last drop of honey on the latch. By morning a trail of ants has joined the three crates.",
	"The blue tub stays under the depot eaves. The first rain brings a whole flock of bathing quail."
]
var borrowers := [-1,-1,-1]
var returned := []
var owner := -1
var host := -1

func title() -> String:
	return "Lending shelf    /    %d of 3 home"%returned.size()

func available(runs: int, town: int, other: int) -> bool:
	if town not in range(3) or other not in range(3) or town==other or town in returned: return false
	if borrowers[town]<0: return runs>town
	return runs>town+3 and borrowers[town]==other

func reserve(runs: int, town: int, other: int) -> bool:
	if owner>=0 or not available(runs,town,other): return false
	owner = town
	host = other
	return true

func clear():
	owner = -1
	host = -1

func route() -> int:
	return owner*3+host if borrowers[owner]<0 else host*3+owner

func rides(s, p: int, f: int) -> bool:
	return owner>=0 and s.district.pledge<0 and p in range(3) and f in range(3) and route()==p*3+f

func task() -> String:
	return ("Lend " if borrowers[owner]<0 else "Return ")+ITEMS[owner].to_lower()

func deliver(s) -> String:
	var key := route()
	var note: String = "Lending shelf    /    "+task()+" to "+s.TOWNS[key%3]
	if borrowers[owner]<0: borrowers[owner] = host
	else: returned.append(owner)
	clear()
	return note

func pack() -> Array:
	return [borrowers,returned,owner,host]

func restore(runs: int, data: Variant):
	if not data is Array or data.size()!=4: return
	if not data[0] is Array or data[0].size()!=3 or not data[1] is Array or data[1].size()>3: return
	for town in 3:
		var other = data[0][town]
		if other is int and available(runs,town,other): borrowers[town] = other
	for town in data[1]:
		if town is int and town in range(3) and available(runs,town,borrowers[town]):
			returned.append(town)
	if data[2] is int and data[3] is int: reserve(runs,data[2],data[3])

func tag(ui, town: int, other: int):
	if town<0: clear()
	elif not reserve(ui.s.yard.short_runs,town,other): return
	ui.game.store_progress()
	ui.open("lending")

func page(ui):
	var s = ui.s
	var runs: int = s.yard.short_runs
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading(title())
	if owner>=0:
		var key := route()
		ui.copy("Tagged    /    "+task()+"    •    "+s.TOWNS[key/3]+" passengers and "+s.TOWNS[key%3]+" freight.")
		if s.district.pledge>=0: ui.copy("The crate will wait until the donation is finished or canceled.")
		var actions := HBoxContainer.new()
		ui.sheet.add_child(actions)
		var preview = ui.button(actions,"Preview train",ui.preview_route.bind(key),ui.RED)
		preview.disabled = s.district.pledge>=0
		preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(actions,"Remove tag",tag.bind(ui,-1,-1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif returned.size()<3:
		ui.copy("Tag one crate for a neighbor. The next matching paid train carries it. Bring it home by reversing the route after its second puzzle.")
	for town in mini(runs,3):
		var other: int = borrowers[town]
		var heading: String = ITEMS[town]+"    /    "+s.TOWNS[town]
		if other>=0: heading += "    •    "+("Home from " if town in returned else "At ")+s.TOWNS[other]
		ui.label(ui.sheet,heading,18,ui.GREEN,true)
		if other>=0:
			var choice := int(other==(town+2)%3)
			ui.copy((RETURNS if town in returned else VISITS)[town][choice])
			if town in returned: continue
			if runs<=town+3:
				ui.copy("Solve short siding %d to bring it home."%(town+4))
			elif owner<0:
				ui.button(ui.sheet,"Bring home the "+ITEMS[town].to_lower(),tag.bind(ui,town,other))
		elif owner<0:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for offset in [1,2]:
				var to: int = (town+offset)%3
				ui.button(row,"Lend to "+s.TOWNS[to],tag.bind(ui,town,to)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if runs<3: ui.copy("Solve short siding %d for the %s."%[runs+1,ITEMS[runs].to_lower()])
	if returned.size()==3: ui.copy(LAST[returned.back()])
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	if not returned.is_empty():
		ui.button(links,"See the miniatures",ui.view.bind(ui.game.loan_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(links,"Back to the "+("yard" if ui.lending_return=="yard" else "station notes")+"    /    Esc",ui.open.bind(ui.lending_return),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func story(ui, town: int):
	var other: int = borrowers[town]
	var choice := int(other==(town+2)%3)
	ui.heading(ITEMS[town]+"    /    Lending shelf")
	ui.label(ui.sheet,"On loan to "+ui.s.TOWNS[other],18,ui.GREEN,true)
	ui.copy(VISITS[town][choice])
	ui.label(ui.sheet,"Home in "+ui.s.TOWNS[town],18,ui.GREEN,true)
	ui.copy(RETURNS[town][choice])
	if returned.size()==3 and town==returned.back(): ui.copy(LAST[town])
	ui.button(ui.sheet,"Back to the miniatures    /    Esc",ui.close,ui.INK)
