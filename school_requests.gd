extends RefCounted

# Each freight destination brings one extra passenger to Cottonwood.
# The low three bits select the alternate engine, coach and boxcar pins.
const GUESTS := ["Julián","Rosa","Nell"]
const VOICES := ["Guitar","Flute","Mandolin"]
const PATTERNS := [5,2,7]
const CLUES := [
	"“A deep whistle, please. Then let me hear the teacher call the names. End with the train coming home.”",
	"“Start with the high whistle. Save me a seat by the window and say good night at the end.”",
	"“A low whistle, a place by the window, and home again before supper.”"
]
const LETTERS := [
	"Julián plays a bass note for every other tie. A boy crawls under the table looking for the second engine.",
	"Rosa puts down her flute to let the little coach go by. From the school steps a meadowlark fills in her missing bar.",
	"Nell holds a pick between two fingers and shows the pupils how to make one note last until the train gets home. Nobody hears the supper bell."
]
var days := [0,0,0]
var voices := 0

func count() -> int:
	return 3-days.count(0)

func matches(book, i: int) -> bool:
	if book.count()!=3: return false
	for part in 3:
		if book.pattern(part)%2!=((PATTERNS[i]>>part)&1): return false
	return true

func pending(s) -> int:
	if s.little.count()!=3 or s.district.pledge>=0 or not preload("res://cottonwood_line.gd").eligible(s): return -1
	var i: int = s.manifest[1]
	if s.manifest[0]!=1 or i not in range(3) or days[i] or not matches(s.little,i): return -1
	return i

func receipt(i: int) -> String:
	return "School platform    •    "+GUESTS[i]+"    /    "+VOICES[i]

func deliver(s, notes: Array):
	var i := pending(s)
	if i<0: return
	days[i] = s.day
	voices |= 1<<i
	notes.append(receipt(i))

func restore(s, raw: Variant, mask: Variant):
	if s.little.count()!=3 or not s.integers(raw,3,0): return
	var earned := 0
	for i in 3:
		var day: int = raw[i]
		if not day: continue
		if day<=absi(s.little.dates.back()) or day>=s.day or raw.count(day)!=1: return
		if not s.parcels.consistent(s,day,3+i): return
		for row in s.register.entries:
			if row.day==day and not receipt(i) in row.notes: return
		earned |= 1<<i
	days = raw.duplicate()
	voices = mask if mask is int and mask in range(8) and (mask&earned)==mask else earned

func page(ui):
	ui.heading("The request book")
	ui.copy("Three visitors have written to the school. Find their tunes and bring them to Cottonwood to play along." if count()<3 else "Mrs. Reed brings the three players together. Each visitor plays for one turn of the key. Choose who joins in below.")
	for i in 3:
		var state := ("Playing" if voices&(1<<i) else "Resting") if days[i] else "Request"
		ui.button(ui.sheet,GUESTS[i]+"    /    "+VOICES[i]+"    •    "+state,read_note.bind(ui,i))
	ui.button(ui.sheet,"Wind the key",ui.view.bind(ui.game.wind_box),ui.RED).disabled = ui.game.porch_music.unavailable(ui.game)
	ui.button(ui.sheet,"The Little Limited",ui.open.bind("little"),ui.INK)

func read_note(ui, i: int):
	ui.school_guest = i
	ui.open("school_note")

func note(ui, i: int):
	ui.heading(GUESTS[i]+"    /    "+VOICES[i])
	if days[i]:
		ui.copy("Day %d    •    "%days[i]+LETTERS[i])
		ui.button(ui.sheet,("Rest the " if voices&(1<<i) else "Bring back the ")+VOICES[i].to_lower(),toggle.bind(ui,i))
	else:
		ui.copy(CLUES[i])
		var book = ui.s.little
		for part in 3:
			ui.button(ui.sheet,book.NAMES[part]+"    /    "+book.TUNES[book.pattern(part)],flip.bind(ui,part))
		if matches(book,i):
			ui.copy("Tune ready. Book both fares, fill the tender and choose Shift E → Run east.")
			ui.button(ui.sheet,"Cottonwood passengers    /    "+ui.s.TOWNS[i]+" freight",ui.preview_route.bind(3+i),ui.RED)
		else: ui.copy("Choose a car to change its phrase. Match all three clues to reveal the booking.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"Hear the tune",preview.bind(ui)).disabled = ui.game.porch_music.unavailable(ui.game)
	ui.button(row,"The request book",ui.open.bind("school_book"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func preview(ui):
	ui.game.porch_music.begin(ui.game,ui.s.little.score())

func flip(ui, part: int):
	ui.s.little.flips ^= 1<<part
	ui.open("school_note")
	ui.sheet.get_children().filter(func(item): return item is Button)[part].grab_focus()
	ui.game.store_progress()

func toggle(ui, i: int):
	voices ^= 1<<i
	ui.open("school_book")
	ui.game.store_progress()
