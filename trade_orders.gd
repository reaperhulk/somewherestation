extends RefCounted

# A different pair from either Mail booking. The third pair can bring
# the books for the reading room on the same train as its new sign.
const KEYS := [3,0,1]
const LOTS := [2,4,3]
const SIGNS := ["The Golden Horn","The Prize Loaf","The Midnight Press"]
const ORDERS := [
	"Ramón has the boy’s tracing pinned to his door. Send the pattern cutter with a sheet of brass. He’ll make a horn big enough to see from the train.",
	"Elena wants a carved loaf above the walk. The joiner will need a piece of cottonwood and the exact length of her prize ribbon.",
	"Edith wants a sign for the night readers. Bring the painter west with a sketch of the moon over Silver Bend. The painter can bring the first books too."
]
const LETTERS := [
	"The boy can find my shop before the conductor calls the stop. I left the thumbprint in the gold leaf.",
	"The first blue ribbon faded in a week. We painted this one with the blue from the kitchen tiles.",
	"The last shift can see my moon from the coach. I keep a kettle on until they come in."
]
var dates := [0,0,0]

func mask() -> int:
	return int(dates[0]>0)+2*int(dates[1]>0)+4*int(dates[2]>0)

func entry(i: int) -> String:
	return "Bluff Street    •    "+SIGNS[i]

func pending(s, opening := -1) -> int:
	if s.album.selected>=0 or s.district.pledge>=0: return -1
	var i := KEYS.find(s.manifest[0]*3+s.manifest[1])
	if i<0 or dates[i] or s.mailbag.dates[i].size()!=4: return -1
	return i if s.bluff_street.dates[LOTS[i]] or opening==LOTS[i] else -1

func deliver(s, notes: Array):
	var i := pending(s)
	if i<0: return
	dates[i] = s.day
	notes.append(entry(i))

func restore(s, data: Variant):
	if not s.integers(data,3,0): return
	for i in 3:
		var day: int = data[i]
		if not day: continue
		var opened: int = s.bluff_street.dates[LOTS[i]]
		var letters: Array = s.mailbag.dates[i]
		if not opened or day<opened or day>=s.day or data.count(day)!=1: return
		if letters.size()!=4 or day<=letters.back(): return
		for exchange in s.mailbag.dates:
			if day in exchange: return
		for row in s.register.entries:
			if row.day==day and (row.pair!=[KEYS[i]/3,KEYS[i]%3] or entry(i) not in row.notes): return
	dates = data.duplicate()

func reserve(ui, i: int):
	preload("res://planner.gd").reserve_plan(ui,KEYS[i],-1,false)
	ui.open("trade_order")

func fill(ui):
	ui.game.act(2)
	ui.open("trade_order")

func page(ui, i: int):
	var s = ui.s
	var lot: int = LOTS[i]
	var owner: String = s.bluff_street.OWNERS[lot]
	ui.heading(SIGNS[i])
	ui.label(ui.sheet,owner+"    /    "+s.bluff_street.SHOPS[lot],19,ui.GREEN,true)
	if dates[i]:
		ui.copy("Day %d    •    "%dates[i]+LETTERS[i])
		ui.button(ui.sheet,"Visit the sign",ui.view.bind(ui.game.trade_view.bind(i)),ui.RED)
		if mask()==7: ui.button(ui.sheet,"See all three signs",ui.view.bind(ui.game.trade_view))
	else:
		var key: int = KEYS[i]
		ui.copy(ORDERS[i])
		ui.label(ui.sheet,s.TOWNS[key/3]+" passengers    /    "+s.TOWNS[key%3]+" freight",17,ui.GREEN,true)
		if s.district.pledge>=0 or s.album.selected>=0: ui.copy("Finish the donation or photograph first.")
		elif s.manifest!=[key/3,key%3]:
			if s.done&3: ui.copy("Booking both fares replaces your current tickets.")
			ui.button(ui.sheet,"Book the sign train",reserve.bind(ui,i),ui.RED)
		elif s.done!=7: ui.button(ui.sheet,"Fill the tender",fill.bind(ui),ui.RED)
		else: ui.button(ui.sheet,"Run west    /    +$%d"%s.quote(),ui.game.run_west,ui.RED)
	ui.button(ui.sheet,"Back to the letters",ui.open.bind("canyon_letter"),ui.INK)
