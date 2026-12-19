extends RefCounted

# Positive dates took passengers to Cottonwood. Each second ticket
# reverses the first, returning a finished part on the other car.
const NAMES := ["The engine","The coach","The boxcar"]
const TUNES := ["High whistle","Low whistle","Roll call","Window seat","Good night","Home again"]
const OUT := [
	"Mrs. Reed’s pupils bring a drawing of No. 7 to Cottonwood. A coil of brass wire goes west. Ramón bends a chimney around his smallest pencil.",
	"Edith takes a seat by the window and counts the spokes all the way to Red Bluff. At the school a parcel of red paint waits for a very small engine.",
	"On the way to school the children measure the seats with a length of twine. Ramón gets a bundle of thin boards and a string with fourteen knots.",
	"The Ortega family ride west to choose the upholstery. A little roll of green cloth reaches Cottonwood with a note asking for curtains too.",
	"Inés brings a basket of apples to the school. At Red Bluff a packet of tiny hinges rattles so loudly the porter checks the wheels.",
	"Marta rides west with a drawing of the freight doors. The children open a box of paint at school and agree that the van must be red."
]
const BACK := [
	"Ramón rides back to his shop. His brass engine goes east. Mrs. Reed turns the key once and all the children answer the whistle.",
	"The pupils bring their painted engine home. Edith gets the wheel count by freight. She prints a correction before breakfast.",
	"Ramón goes west with the twine still wound round his wrist. His wooden coach goes east. One window has a pupil’s name under the sill.",
	"Mrs. Reed rides home with a spool on each finger. The finished curtains go west for the family to see. They send back a round of applause.",
	"Ramón takes the empty basket home. His little boxcar reaches school with one apple seed behind each door. Inés finds two pots.",
	"The pupils ride home with red cuffs. A parcel of doors reaches Marta, each with a painted handle smaller than the head of a pin."
]
var dates := []
var flips := 0
var requests := preload("res://school_requests.gd").new()

func count() -> int:
	return dates.size()/2

func pattern(i: int) -> int:
	return 2*i+(int(dates[2*i]<0)^((flips>>i)&1))

func wants(passenger: int) -> bool:
	return dates.size()<6 and (dates.size()%2==0 or (dates.back()>0)!=(passenger==1))

func ticket(s) -> String:
	var p: int = s.manifest[0]
	if s.district.pledge>=0 or not wants(p) or not preload("res://through_train.gd").eligible(s): return ""
	dates.append(s.day if p==1 else -s.day)
	if dates.size()%2: return NAMES[count()]+"    /    First ticket"
	return NAMES[count()-1]+"    /    "+TUNES[pattern(count()-1)]

func restore(s, raw: Variant, setting: Variant):
	if s.level<2 or s.stamps[1]<2 or not raw is Array or raw.size()>6: return
	var previous := maxi(3,absi(s.charter.dates[4]))
	var checked := []
	for d in raw:
		if not d is int or d<=-s.day or d>=s.day or absi(d)<=previous: return
		if d<0 and s.level<3: return
		if checked.size()%2 and (checked.back()>0)==(d>0): return
		previous = absi(d)
		if not s.parcels.consistent(s,previous,3 if d>0 else 1): return
		for entry in s.register.entries:
			if entry.day==previous and not entry.notes.any(func(note): return note.begins_with("Valley Limited")): return
		checked.append(d)
	dates = checked
	if count()==3 and setting is int and setting in range(8): flips = setting

func score() -> AudioStreamWAV:
	var source: AudioStreamWAV = load("res://audio/little_limited.wav")
	var stream := AudioStreamWAV.new()
	stream.mix_rate = source.mix_rate
	stream.format = source.format
	stream.stereo = source.stereo
	var pcm := source.data
	var replies := PackedByteArray()
	if requests.voices:
		var duets: AudioStreamWAV = load("res://audio/requests.wav")
		replies = duets.data
	var length := pcm.size()/6
	var selected := PackedByteArray()
	for i in count():
		var start := length*pattern(i)
		var take := replies if requests.voices&(1<<i) else pcm
		selected.append_array(take.slice(start,start+length))
	stream.data = selected
	return stream

func page(ui):
	ui.heading("The Little Limited")
	if count()==3:
		ui.copy("Six tickets and three little cars. The train circles the school platform once for every phrase. Turn a cylinder over to change its tune.")
	else:
		ui.copy("Build a clockwork train for Cottonwood. Take two paid trips on the Valley Limited for each car. Swap the passenger and freight towns on the second trip.")
	for i in 3:
		var status: String = TUNES[pattern(i)] if i<count() else ("One ticket" if 2*i<dates.size() else "Waiting")
		ui.button(ui.sheet,NAMES[i]+"    /    "+status,read_part.bind(ui,i)).disabled = i>count()
	if count()==3:
		ui.button(ui.sheet,"The request book    /    %d of 3"%requests.count(),ui.open.bind("school_book"))
	if count():
		ui.button(ui.sheet,"Wind the key    •    %d seconds"%(4*count()),ui.view.bind(ui.game.wind_box),ui.RED).disabled = ui.game.porch_music.unavailable(ui.game)
		if ui.game.muted or not ui.game.porch_music.level: ui.copy("Turn on sound and station music to wind the key.")
	ui.button(ui.sheet,"Valley Limited",ui.open.bind("limited"),ui.INK)

func read_part(ui, i: int):
	ui.box_part = i
	ui.open("clockwork")

func chapter(ui, i: int):
	ui.heading(NAMES[i])
	if 2*i<dates.size():
		var first: int = dates[2*i]
		var index := i*2+int(first<0)
		ui.copy("Day %d    •    "%absi(first)+OUT[index])
		if i<count():
			ui.copy("Day %d    •    "%absi(dates[2*i+1])+BACK[index])
			if count()==3:
				ui.button(ui.sheet,"Change to "+TUNES[pattern(i)^1],turn.bind(ui,i))
	if i==count():
		ui.copy("Open the planner, book both fares and fill the tender. Choose Run through on the Valley Limited timetable.")
		if wants(1): ui.button(ui.sheet,"Cottonwood passengers    /    Red Bluff freight",ui.preview_route.bind(3))
		if wants(0):
			if ui.s.level<3: ui.copy("Open the Copper Hotel to bring passengers to Red Bluff.")
			else: ui.button(ui.sheet,"Red Bluff passengers    /    Cottonwood freight",ui.preview_route.bind(1))
	ui.button(ui.sheet,"The Little Limited",ui.open.bind("little"),ui.INK)

func turn(ui, i: int):
	flips ^= 1<<i
	ui.open("little")
	ui.game.store_progress()
