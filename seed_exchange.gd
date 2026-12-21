extends RefCounted

# A school garden and a clinic garden trade seed by rail.
const PAIRS := [5,7,5,7]
const JOBS := ["Send the seed tins","Bring the planting chart","Trade the first beans","Carry the harvest home"]
const NOTES := [
	"Mrs. Reed has a row of empty jam tins. Dr. Chen has a sunny wall at the clinic. Send the tins up the lift and bring the garden club to school.",
	"Dr. Chen has drawn the hours of sunshine on the clinic wall. Take the gardeners to the clinic and bring a copy of the chart to Cottonwood.",
	"The school’s first beans are dry. Send half up to the clinic in a paper twist. The children want to show the visitors how to save the other half.",
	"Both gardens are ready. Bring the children to the clinic to pick the last pods. The school needs the full tins back for winter."
]
const LETTERS := [
	"Silas spilled water on the paper labels. A nurse scratched the names into the lids with a hatpin.",
	"Luis pressed a yellow thumbprint on the chart. The pupils planted a sunflower there anyway.",
	"Silas held a sunflower up to the clinic ruler. On Fridays the towns compare their tallest stalks.",
	"Luis brought the tins back full. He slipped a seed into each coat pocket, too. Next spring the gardens will run down Main Street."
]
const SONGS := ["A Pocketful of Seeds","Sun on the Wall"]
const TRACKS := ["res://audio/flyer.ogg","res://audio/sun_wall.ogg"]
var dates := []
var reel := preload("res://seed_reel.gd").new()
# Positive days mark sunflower deliveries, negative days mark runner beans.
var lamps := []
const SHOPS := ["Freight office","General store","Copper Hotel"]
const REPLIES := [
	["The clerk marked the height on his doorframe. By Monday the flower had passed him.","The porter tied up the vines with string from a parcel. The beans went home in the same box."],
	["The grocer set a saucer on the scale. Each morning the finches leave a little less to weigh.","The grocer put a price on the pods. Luis changed the sign to read ‘One good story.’"],
	["A guest asked for the room with a sunrise. The desk clerk gave her the one above the flower.","The cook saved the first handful for supper. The next morning there was a recipe under every door."]
]
var parts := 15
var quartet

func score():
	if not quartet: quartet = preload("res://harvest.gd").new()
	return quartet

func depart(game):
	if dates.size()==4: score().play(game)
	# The manifest has cleared. Silver Bend still knows which car it stops.
	else: listen(game,1 if game.bend_stop.car==2 else 0)

func restore(s, data: Variant, arrangement: Variant = 15):
	if not s.celebrated or not data is Array or data.size()>4 or not s.integers(data,data.size(),1): return
	var last := 0
	for i in data.size():
		if data[i]<=last or data[i]>=s.day or not s.parcels.consistent(s,data[i],PAIRS[i]): return
		last = data[i]
	dates = data.duplicate()
	if dates.size()==4 and arrangement is int and arrangement>0 and arrangement<=15:
		parts = arrangement

func restore_lamps(s, data: Variant):
	if dates.size()!=4 or not data is Array or data.size()>3: return
	var last: int = dates.back()
	for day in data:
		if not day is int or day<=-s.day or day>=s.day or absi(day)<=last: return
		if not s.parcels.consistent(s,absi(day),5 if day>0 else 7): return
		last = absi(day)
	lamps = data.duplicate()

func lamp_job(key: int) -> String:
	return SHOPS[lamps.size()]+(" sunflowers" if key==5 else " runner beans")

func flyer_job(pair: Array) -> String:
	var key: int = pair[0]*3+pair[1]
	if dates.size()<4:
		return JOBS[dates.size()] if key==PAIRS[dates.size()] else "Two smooth stops +$8"
	if lamps.size()<3: return lamp_job(key)
	return "Harvest quartet"

func ready(s) -> bool:
	return s.celebrated and s.done==7 and s.album.selected<0 and s.district.pledge<0 and 1 in s.manifest and 2 in s.manifest

func deliver(s, notes: Array):
	var i := dates.size()
	if i==4 and lamps.size()<3 and ready(s):
		notes.append("Main Street    •    "+lamp_job(s.manifest[0]*3+s.manifest[1]))
		lamps.append(s.day if s.manifest[0]==1 else -s.day)
	elif i<4 and ready(s) and s.manifest[0]*3+s.manifest[1]==PAIRS[i]:
		dates.append(s.day)
		if i==3: notes.append("New quartet    •    Rattle of the Pods")
		notes.append("Seed exchange    •    "+JOBS[i]+"    /    %d of 4"%(i+1))

func page(ui):
	var s = ui.s
	var i := dates.size()
	ui.heading("Orchard Flyer    /    %d of 4"%i)
	ui.copy("Silver Bend to Cottonwood    •    One day at the usual fares")
	if i<4:
		ui.copy(NOTES[i])
		var key: int = PAIRS[i]
		var riders = preload("res://garden_travelers.gd")
		ui.copy("%s passengers    •    %s freight\n%s brings a %s."%[s.TOWNS[key/3],s.TOWNS[key%3],riders.RIDERS[i],riders.KITS[i]])
		if s.album.selected>=0 or s.district.pledge>=0: ui.copy("Finish the photograph or donation first.")
		elif s.manifest!=[key/3,key%3]:
			ui.button(ui.sheet,"Plan    /    "+JOBS[i],ui.preview_route.bind(key))
		elif ready(s): ui.copy("Ready    /    "+JOBS[i])
	else:
		ui.button(ui.sheet,"Main Street flowers    /    %d of 3"%lamps.size(),ui.open.bind("lamp_gardens"))
		if lamps.size()<3: ui.copy("Plant the %s lamp. Cottonwood passengers bring sunflowers. Silver Bend passengers bring runner beans."%SHOPS[lamps.size()])
		ui.button(ui.sheet,"Silver Bend freight    /    Cottonwood passengers",ui.preview_route.bind(5))
		ui.button(ui.sheet,"Silver Bend passengers    /    Cottonwood freight",ui.preview_route.bind(7))
	if s.album.selected<0 and s.district.pledge<0 and 1 in s.manifest and 2 in s.manifest and not s.done&4:
		ui.button(ui.sheet,"Fill the tender",fill.bind(ui))
	var dispatch_label := "Run the Flyer    •    29½ seconds"
	if ready(s):
		var final_load: bool = i==3 and s.manifest==[2,1]
		var tune: String = "Rattle of the Pods" if i==4 or final_load else SONGS[s.manifest[0]-1]
		dispatch_label += "    +$%d    •    %s"%[s.quote(),tune]
	ui.button(ui.sheet,dispatch_label,ui.game.run_flyer,ui.RED).disabled = not ready(s)
	if i: ui.button(ui.sheet,"Seed exchange letters    /    %d"%i,ui.open.bind("garden_letters"))
	if i:
		var visits := HBoxContainer.new()
		ui.sheet.add_child(visits)
		for clinic in [true,false]:
			var title := "Clinic garden" if clinic else "School garden"
			ui.button(visits,title,ui.view.bind(visit.bind(ui.game,clinic))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if i==4:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,"Harvest quartet    /    Arrange",ui.open.bind("harvest")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(row,"Stop music",ui.game.porch_music.silence)
	else:
		songs(ui)
	ui.button(ui.sheet,"Railway map",ui.open.bind("atlas"),ui.INK)

func visit(game, clinic: bool):
	game.reset_view()
	var bench = game.bend_stop.bench if clinic else game.cottonwood.bench
	game.focus = bench.position+Vector3.UP*(.42+(.073 if clinic else .114)*dates.size())
	game.distance = 2.73+.32*dates.size()
	game.pitch = .39
	game.yaw = .21 if clinic else -.35

func songs(ui):
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var music = ui.game.porch_music
	for i in SONGS.size():
		var button = ui.button(row,SONGS[i],listen.bind(ui.game,i))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = music.unavailable(ui.game)
	ui.button(row,"Stop music",music.silence)

func listen(game, index: int):
	game.porch_music.begin(game,load(TRACKS[index]))

func fill(ui):
	ui.game.act(2)
	ui.open("flyer")

func letters(ui):
	ui.heading("From the two gardens")
	for i in dates.size():
		ui.copy("Day %d    /    %s\n%s"%[dates[i],JOBS[i],LETTERS[i]])
	ui.button(ui.sheet,"Back to the Flyer",ui.open.bind("flyer"),ui.INK)

func street_page(ui):
	ui.heading("Main Street flowers    /    %d of 3"%lamps.size())
	if lamps.size()<3:
		ui.copy("Luis writes, “Check your coat pockets. We have enough seed for the %s lamp. Which shall we plant?”"%SHOPS[lamps.size()])
		ui.button(ui.sheet,"Sunflowers    •    Cottonwood passengers",ui.preview_route.bind(5))
		ui.button(ui.sheet,"Runner beans    •    Silver Bend passengers",ui.preview_route.bind(7))
	else:
		ui.copy("All three lamps have gardens now. The harvest quartet still rides the Flyer.")
	for i in lamps.size():
		var bean: int = int(lamps[i]<0)
		ui.copy(REPLIES[i][bean])
		ui.button(ui.sheet,"Day %d    /    Visit the %s"%[absi(lamps[i]),SHOPS[i]],ui.view.bind(visit_lamp.bind(ui.game,i)))
	ui.button(ui.sheet,"Back to the Flyer",ui.open.bind("flyer"),ui.INK)

func visit_lamp(game, i: int):
	game.street_view()
	game.porch = i
	game.street.show_fair(false)
	game.street.greet(i,true)
	game.focus = Vector3(game.street_flowers.POSTS[i]+1.39,1.15,.04)
	game.distance = 3.79
	game.pitch = .12
	game.yaw = -.49
