extends RefCounted

# Each boxcar takes a length of tube to Ramón. The coach supplies the
# pattern. The day stamps are enough to reconstruct all six melodies.
const NAMES := ["Long pipe","Middle pipe","Short pipe"]
const NOTES := ["Low D","A","High D"]
const STORIES := [
	"Marta taps the low pipe with her pencil. The mare at the hitching rail takes one step toward the train.",
	"The schoolchildren count the taps between the two hills. On the third try the echo comes in on time.",
	"Mr. Bell sends a tuning fork wrapped in a sock. Ramón sends the sock back with a high note sewn into the heel."
]
var dates := [0,0,0]

func count() -> int:
	return 3-dates.count(0)

func tune() -> Array:
	var pipes := []
	for i in 3:
		if dates[i]: pipes.append(i)
	pipes.sort_custom(func(a,b): return dates[a]<dates[b])
	return pipes

func entry(i: int) -> String:
	return "Red Bluff chimes    •    "+NAMES[i]

func restore(s, raw: Variant):
	var opened: int = s.bluff_street.dates[2]
	if not opened or not s.integers(raw,3,0): return
	for i in 3:
		var day: int = raw[i]
		if not day: continue
		if day<=opened or day>=s.day or raw.count(day)!=1: return
		for row in s.register.entries:
			if row.day==day and (row.pair!=[i,0] or entry(i) not in row.notes): return
	dates = raw.duplicate()

func pending(s) -> int:
	if not s.bluff_street.dates[2] or s.bluff_street.dates[2]>=s.day or s.district.pledge>=0 or s.album.selected>=0: return -1
	var i: int = s.manifest[0]
	return i if not s.manifest[1] and not dates[i] else -1

func deliver(s, notes: Array):
	var i := pending(s)
	if i<0: return
	dates[i] = s.day
	notes.append(entry(i))

func recording() -> AudioStream:
	if count()<3: return null
	return load("res://audio/brass_%d%d%d.ogg"%tune())

func page(ui):
	var s = ui.s
	ui.heading("The dock chimes    /    %d of 3"%count())
	ui.copy("Ramón needs three lengths of brass. Book freight to Red Bluff and choose the passenger town for each note. Take a paid train west. The pipes ring in delivery order.")
	for i in 3:
		var title: String = NAMES[i]+"    •    "+s.TOWNS[i]+" passengers"
		if dates[i]:
			ui.button(ui.sheet,title+"    /    Day %d"%dates[i],read.bind(ui,i))
		elif s.done==7 and s.manifest==[i,0] and s.district.pledge<0 and s.album.selected<0:
			ui.button(ui.sheet,title+"    /    Run west",ui.open.bind("west"),ui.RED)
		else:
			ui.button(ui.sheet,title,ui.preview_route.bind(i*3),ui.RED).disabled = s.district.pledge>=0 or s.album.selected>=0
	if s.district.pledge>=0 or s.album.selected>=0:
		ui.copy("Finish the donation or photograph before booking a pipe.")
	if count():
		var names := PackedStringArray()
		for i in tune(): names.append(NOTES[i])
		ui.button(ui.sheet,"Visit the chimes    •    "+"  /  ".join(names),ui.view.bind(ui.game.bluff.ring.bind(ui.game)))
	if count()==3:
		var music = ui.game.porch_music
		var title := "Play Brass at Sundown    •    Guitar, flute & chimes"
		if ui.game.muted or not music.level: title = "Brass at Sundown    /    Enable sound and station music"
		elif music.unavailable(ui.game): title = "Brass at Sundown    /    Wait for the band"
		ui.button(ui.sheet,title,ui.view.bind(ui.game.bluff.ring.bind(ui.game,true)),ui.RED).disabled = music.unavailable(ui.game)
	ui.button(ui.sheet,"Bluff Street",ui.open.bind("bluff_book"),ui.INK)

func read(ui, i: int):
	ui.pipe_index = i
	ui.open("pipe_letter")

func letter(ui):
	var i: int = ui.pipe_index
	ui.heading(NAMES[i]+"    /    Day %d"%dates[i])
	ui.copy(STORIES[i])
	if count()==3:
		ui.copy("Three pipes on the rail. The porter can tell which town came first with his back to the train.")
	ui.button(ui.sheet,"The dock chimes",ui.open.bind("pipes"),ui.INK)
