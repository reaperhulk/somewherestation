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
var dates := [0,0,0,0]

func count() -> int:
	return 4-dates.count(0)

func restore(s, data: Variant):
	if s.parcels.total()!=10 or not s.integers(data,4,0): return
	for i in 4:
		var date: int = data[i]
		if not date: continue
		if date<=s.parcels.ledger.back()[2] or date>=s.day or data.count(date)>1: return
		if not s.parcels.consistent(s,date,KEYS[i]): return
	dates = data.duplicate()

func booking(s) -> int:
	if s.parcels.total()!=10 or not s.parcels.available(s) or s.done!=7: return -1
	return KEYS.find(s.manifest[0]*3+s.manifest[1])

func dispatch(s, notes: Array):
	var i := booking(s)
	if i<0: return
	if dates[i]:
		notes.append("Juniper Halt    •    Return visit")
		return
	dates[i] = s.day
	notes.append("Juniper Halt    •    %s    /    %d of 4"%[WORK[i],count()])

func page(ui):
	var s = ui.s
	ui.heading("Juniper Halt    /    %d of 4"%count())
	if not s.parcels.available(s):
		ui.copy("Finish the donation or photograph before taking the long route.")
	elif count()==4:
		ui.copy(FINISH[dates.find(dates.max())]+" Choose any project to read its story or run another excursion.")
	else:
		ui.copy("Ten letters persuaded the railway to lay a platform on the far bend. Pick a project, book both fares and fill the tender. Come back here to take the long route.")
	if booking(s)>=0:
		ui.button(ui.sheet,"Run to Juniper    /    26½ seconds    •    +$%d"%s.quote(),ui.game.run_west.bind(true,true),ui.RED)
	for i in 4:
		var line: String = WORK[i]+"    /    "+("Day %d"%dates[i] if dates[i] else s.TOWNS[KEYS[i]/3]+" + "+s.TOWNS[KEYS[i]%3])
		ui.button(ui.sheet,line,read.bind(ui,i))
	ui.button(ui.sheet,"Visit the halt",ui.view.bind(ui.game.halt_view))
	ui.button(ui.sheet,"Back to the line",ui.open.bind("west"),ui.INK)

func read(ui, i: int):
	ui.halt_job = i
	ui.open("halt_note")

func note(ui):
	var s = ui.s
	var i: int = ui.halt_job
	ui.heading(WORK[i])
	ui.copy(STORIES[i] if dates[i] else INVITATIONS[i])
	var key: int = KEYS[i]
	ui.copy("%s passengers and %s freight. Use 6 → Juniper Halt after filling the tender. The local train skips this stop."%[s.TOWNS[key/3],s.TOWNS[key%3]])
	if booking(s)==i:
		ui.button(ui.sheet,"Run to Juniper    /    +$%d"%s.quote(),ui.game.run_west.bind(true,true),ui.RED)
	else:
		ui.button(ui.sheet,"Preview both fares",ui.preview_route.bind(key),ui.RED).disabled = not s.parcels.available(s)
	ui.button(ui.sheet,"Back to Juniper Halt",ui.open.bind("halt"),ui.INK)
