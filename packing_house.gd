extends RefCounted

# Inés saves enough from the bruised apples for three improvements.
const PAIRS := [1,3,4]
const TITLES := ["The long counter","A patch of shade","Three tin cups"]
const WORK := ["Build the lunch counter","Hang the striped awning","Bring the children and tin cups"]
const MUSIC := [
	"The harmonica comes in just ahead of the bass. The carpenters keep time with their hammers until the spout swings out.",
	"The flute carries the tune over the creek. Listen for the hammered strings answering from the other bank.",
	"The harmonica leaves a space for the flute. The children have already worked out where the cups belong."
]
const REQUESTS := [
	"Inés writes, “The pickers keep eating lunch on the upturned crates. Yesterday we shipped a perfectly good sandwich to Red Bluff. Could your freight crew spare a few boards?”",
	"“We have a counter now. At noon the planks get hot enough to toast bread. Is anyone coming our way who can sew a length of striped canvas?”",
	"“Every child in Cottonwood wants to try the first pressing. Send the children and a box of tin cups. I’ll put the small ones up front.”"
]
const STORIES := [
	"The freight crew saved the straightest boards for a counter. Someone carved a little sandwich into the end grain.",
	"The sewing circle cut a scalloped edge in the canvas. The pickers take turns sitting in the stripe of red light.",
	"Three cups went missing before the first pour. Inés found the children tapping them against the rail, playing the tune they heard on the way out."
]
var chair := preload("res://little_chair.gd").new()
var dates := []
var verses := 0
var book := preload("res://sandwich_book.gd").new()
var casks := preload("res://five_casks.gd").new()

func restore(s, data: Variant):
	if s.orchard.count()!=6 or not data is Array or data.size()>3 or not s.integers(data,data.size(),1): return
	var last: int = s.orchard.dates.max()
	for i in data.size():
		if data[i]<=last or data[i]>=s.day or not s.parcels.consistent(s,data[i],PAIRS[i]): return
		last = data[i]
	dates = data.duplicate()

func book_open() -> bool:
	return casks.dates.size()==3 and verses==3

func job() -> String:
	if chair.choice>=0: return "Little chair    •    "+chair.NAMES[chair.choice]
	if dates.size()<3: return WORK[dates.size()]
	if casks.dates.size()<3: return "Five casks    •    "+casks.TITLES[casks.dates.size()]
	return "Sunday lunch    •    "+book.TITLES[book.dates.size()]

func message() -> String:
	if chair.choice>=0: return chair.REQUESTS[chair.keys.size()]
	if dates.size()<3: return REQUESTS[dates.size()]
	if casks.dates.size()<3: return casks.NOTES[casks.dates.size()]
	var i: int = book.dates.size()
	return book.recipe(i)+"\n"+book.REPLIES[i]

func ready(s) -> bool:
	var key: int
	if chair.choice>=0: key = chair.choice
	elif dates.size()<3: key = PAIRS[dates.size()]
	elif casks.balanced(): key = casks.PAIRS[casks.dates.size()]
	elif book_open() and book.solved(): key = book.PAIRS[book.dates.size()]
	else: return false
	return s.orchard.count()==6 and s.done==7 and s.district.pledge<0 and s.album.selected<0 and s.manifest[0]*3+s.manifest[1]==key

func deliver(s, notes: Array):
	if not ready(s): return
	if chair.choice>=0:
		notes.append(job())
		chair.keys.append(chair.choice)
		chair.dates.append(s.day)
		chair.choice = -1
		return
	if book_open():
		notes.append(job())
		book.dates.append(s.day)
		book.picks = [0,0,0]
		book.focus = 0
		return
	if dates.size()==3:
		notes.append(job())
		casks.dates.append(s.day)
		casks.mask = 0
		return
	notes.append("Cider Flats    •    "+TITLES[dates.size()])
	dates.append(s.day)

func read(ui, i: int):
	ui.packing_index = i
	ui.open("packing_story")

func story(ui):
	var i: int = ui.packing_index
	var key: int = PAIRS[i]
	var flats = ui.game.flats
	var track: int = flats.score([key/3,key%3])
	var music = ui.game.porch_music
	ui.heading(TITLES[i]+"    /    Day %d"%dates[i])
	ui.copy(STORIES[i])
	ui.label(ui.sheet,"Inés’s songbook    •    "+flats.TITLES[track],19,ui.GREEN,true)
	ui.copy(MUSIC[i])
	ui.button(ui.sheet,"Hear "+flats.TITLES[track],listen.bind(ui.game,track),ui.RED).disabled = music.unavailable(ui.game)
	ui.button(ui.sheet,"Stop music",music.silence)
	ui.button(ui.sheet,"Visit the counter",ui.view.bind(ui.game.counter_view_flats))
	ui.button(ui.sheet,"Packing house",ui.open.bind("packing"),ui.INK)

func listen(game, track: int):
	game.porch_music.begin(game,load("res://audio/%s.ogg"%game.flats.TRACKS[track]))

func page(ui):
	var s = ui.s
	var n := dates.size()
	ui.heading("The packing house    /    %d of 3"%n)
	if n<3:
		var key: int = PAIRS[n]
		ui.copy(REQUESTS[n])
		ui.copy("Take passengers for %s and freight for %s via Cider Flats. The crew will help while the tender fills."%[s.TOWNS[key/3],s.TOWNS[key%3]])
		if s.district.pledge>=0 or s.album.selected>=0:
			ui.copy("Finish the donation or photograph first.")
		elif ready(s):
			ui.button(ui.sheet,"Via Cider Flats    •    "+TITLES[n],ui.game.run_east.bind(false,true),ui.RED)
		else:
			var plan := HBoxContainer.new()
			ui.sheet.add_child(plan)
			for row in ui.branch_jobs.ranked(s):
				if row.train=="flats":
					ui.button(plan,"Cider Flats ticket",ui.branch_jobs.choose.bind(ui,row),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
					break
			ui.button(plan,"Plan the train",ui.preview_route.bind(key)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in n:
		ui.button(ui.sheet,"Day %d    /    %s    •    Read and listen"%[dates[i],TITLES[i]],read.bind(ui,i))
	if n==3:
		var jobs := HBoxContainer.new()
		ui.sheet.add_child(jobs)
		ui.button(jobs,"Three tin cups    /    %d of 3"%verses,ui.play_cups,ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(jobs,"Five casks    /    %d of 3"%casks.dates.size(),ui.open.bind("casks")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if book_open():
		ui.button(ui.sheet,"The sandwich book    /    %d of 3"%book.dates.size(),ui.open.bind("sandwich"),ui.RED)
	var views := HBoxContainer.new()
	ui.sheet.add_child(views)
	if n: ui.button(views,"Visit the counter",ui.view.bind(ui.game.counter_view_flats)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 2:
		ui.button(views,["Wagon doors","Loading dock"][i],ui.view.bind(ui.game.packing_view.bind(i==1))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back to the east line",ui.open.bind("east"),ui.INK)
