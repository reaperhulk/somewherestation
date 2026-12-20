extends RefCounted

# One tree on each side of three rows. The through booking picks
# both center trees, with the schoolchildren's phrase first.
const TRAINS := [3,1,4,4,5,7]
const FRUIT := ["Winesap","Pippin","Russet","Maiden Blush","Hubbardston","Spitzenburg"]
const COLOR := ["c43221","acce46","d89538","ff8a57","cb6028","b42428"]
const VOICE := ["Flute","Hammered strings","Harmonica","Flute","Hammered strings","Harmonica"]
const NOTES := [
	"Tomás brings a Winesap to the corral and cuts it in two. His mare has learned the sound of the pocketknife. She comes running before he can put his half away.",
	"Edith prints a green apple on the front of the Gazette. The next morning a little girl comes to the press with a basket. She wants twelve copies.",
	"Mrs. Reed sets a russet on the piano. The children take turns playing its shape, up the round side and down the other. Nobody can agree where the stem goes.",
	"Inés marks the sunny side of a pale apple with a dab of flour. By recess every cheek in the schoolyard has the same little white spot.",
	"Ramón’s tin cups are still warm from the freight car. The pickers turn them upside down and tap out the rhythm of apples dropping into a sack.",
	"Mr. Bell can fit the whole name on a single breath. The children can fit it into four beats. He gives them his music stand and asks for a lesson."
]
var dates := [0,0,0,0,0,0]
var order := []

func count() -> int:
	return 6-dates.count(0)

func harvest_order() -> Array:
	var result := []
	for i in 6:
		if dates[i]: result.append(i)
	result.sort_custom(func(a,b): return dates[a]<dates[b] or (dates[a]==dates[b] and a<b))
	return result

func restore(s, data: Variant, tune: Variant):
	if s.stamps[1]!=3 or not s.integers(data,6,0) or data[2]!=data[3]: return
	var planted := maxi(3,absi(s.charter.dates[5]))
	for i in 6:
		var day: int = data[i]
		if day==0: continue
		if day<=planted or day>=s.day or data.count(day)!=(2 if i in [2,3] else 1): return
		if not s.parcels.consistent(s,day,TRAINS[i]): return
	dates = data.duplicate()
	order = harvest_order()
	if count()!=6 or not s.integers(tune,6,0): return
	for i in 6:
		if tune.count(i)!=1: return
	order = tune.duplicate()

func picking(s) -> Array:
	var ripe := []
	if s.stamps[1]!=3 or s.done!=7 or s.district.pledge>=0 or s.album.selected>=0: return ripe
	var pair: int = s.manifest[0]*3+s.manifest[1]
	for i in 6:
		if not dates[i] and TRAINS[i]==pair: ripe.append(i)
	return ripe

func deliver(s, notes: Array):
	var names := PackedStringArray()
	for i in picking(s):
		dates[i] = s.day
		order.append(i)
		names.append(FRUIT[i])
	if names.size():
		notes.append("Cottonwood orchard    •    "+ " and ".join(names)+"    /    %d of 6"%count())

# Assemble the stereo PCM only when the player asks to listen. The
# instrument tails are tapered at the boundaries so any pair can meet.
func score(solo := -1) -> AudioStreamWAV:
	return phrases([solo] if solo>=0 else order+[6])

func phrases(song: Array) -> AudioStreamWAV:
	var master: AudioStreamWAV = load("res://audio/orchard.wav")
	var wav := AudioStreamWAV.new()
	wav.format = master.format
	wav.stereo = master.stereo
	wav.mix_rate = master.mix_rate
	var source := master.data
	var size := source.size()/7
	var samples := PackedByteArray()
	for i in song: samples.append_array(source.slice(i*size,(i+1)*size))
	wav.data = samples
	return wav

func listen(game, solo := -1):
	if not order.is_empty() and (solo<0 or solo in order):
		game.porch_music.begin(game,score(solo))

func move_last(ui, i: int):
	if count()!=6 or i not in order: return
	order.erase(i)
	order.append(i)
	ui.open("orchard")
	ui.game.store_progress()

func reset_order(ui):
	order = harvest_order()
	ui.open("orchard")
	ui.game.store_progress()

func choose(ui, i: int):
	ui.tree_index = i
	ui.open("apple")

const WORK := ["Survey the creek","Set the east posts","Brace the two supports","Set the beams","Lay the ties","Run the rails to Cider Flats"]
const REPORT := [
	"“Inés says the packing house will take six kinds of apples. Give me one crate of each and I’ll get the line across the creek.”",
	"“We set the flags this morning. The schoolchildren stood on the bank and sighted down the line with one eye shut.”",
	"“The first posts are in. Ben kept count of the hammer blows until a woodpecker joined in.”",
	"“Two supports now, with timbers crossed between them. The children say it looks like a pair of chairs waiting for a table.”",
	"“We slid two beams out over the creek. A little gray lizard made the first crossing before we could get our boots on.”",
	"“Five ties down. Mrs. Reed brought her class to measure the gap between the rails on the old line. They checked our work twice.”",
	"“The first whistle at Cider Flats came back to us off the tank. For a moment we thought another train was coming.”"
]

# Use the same fare and side jobs as Town work. Only offer a train that
# adds a new variety without changing a booking or today's penciled plan.
func crew_train(ui) -> Dictionary:
	var s = ui.s
	if count()==6: return {}
	var reminder: int = s.reminder() if not (s.done&3) else -1
	var best := {}
	var most := 0
	for row in ui.branch_jobs.ranked(s):
		if row.train!="east" or row.change or (reminder>=0 and row.key!=reminder): continue
		var fruit := PackedStringArray()
		for i in 6:
			if not dates[i] and TRAINS[i]==row.key: fruit.append(FRUIT[i])
		if fruit.size()<=most: continue
		most = fruit.size()
		best = row
		best.title = "Bring "+" and ".join(fruit)
		best.items.append_array(WORK.slice(count(),count()+most))
	return best

func read_field(ui, n: int):
	ui.field_index = n
	ui.open("field_note")

func field_note(ui):
	# Keep the construction diary in picking order even after the player
	# rearranges the harvest dance. A two-crate train earns both entries.
	var n: int = ui.field_index
	var i: int = harvest_order()[n-1]
	ui.heading("Marta’s field book    /    %d of %d"%[n,count()])
	ui.label(ui.sheet,"Day %d    •    %s    /    %s"%[dates[i],FRUIT[i],WORK[n-1]],18,ui.GREEN,true)
	ui.copy(REPORT[n])
	ui.button(ui.sheet,"Hear "+FRUIT[i]+"    /    "+VOICE[i],listen.bind(ui.game,i),ui.RED).disabled = ui.game.porch_music.unavailable(ui.game)
	var nav := HBoxContainer.new()
	ui.sheet.add_child(nav)
	if n>1: ui.button(nav,"Earlier entry",read_field.bind(ui,n-1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if n<count(): ui.button(nav,"Later entry",read_field.bind(ui,n+1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Cider Flats bridge",ui.open.bind("crossing"),ui.INK)

func crossing(ui):
	var n := count()
	ui.heading("Cider Flats    /    %d of 6"%n)
	ui.label(ui.sheet,"Marta’s field book    •    "+(WORK[n] if n<6 else "Line open"),19,ui.GREEN,true)
	ui.copy(REPORT[n])
	if n<6:
		ui.copy("Each new apple variety earns a day of bridge work. Pick all six to open the route to the packing house.")
		var offer := crew_train(ui)
		if offer:
			ui.button(ui.sheet,offer.title,ui.branch_jobs.choose.bind(ui,offer),ui.RED)
		elif ui.s.album.selected>=0 or ui.s.district.pledge>=0:
			ui.copy("Finish your photograph or donation first.")
		else:
			ui.copy("Today’s train can’t pick a new variety. Come back after the trip or change your plan in the songbook.")
	else:
		ui.button(ui.sheet,"Packing house    /    Inés",ui.open.bind("packing"))
		ui.button(ui.sheet,"Visit the water stop",ui.view.bind(ui.game.flats_view),ui.RED)
	var visits := HBoxContainer.new()
	ui.sheet.add_child(visits)
	ui.button(visits,"Visit the crossing",ui.view.bind(ui.game.works_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if n: ui.button(visits,"Read field notes",read_field.bind(ui,n)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Orchard songbook",ui.open.bind("orchard"),ui.INK)

func page(ui):
	var s = ui.s
	var music = ui.game.porch_music
	ui.heading("Six Trees by the Creek    /    %d of 6"%count())
	if count()==6:
		ui.copy("The children have a tune for the harvest dance. Choose a tree to move its phrase to the end, then play your arrangement or take it on the east line.")
	elif s.district.pledge>=0 or s.album.selected>=0:
		ui.copy("Finish the donation or photograph first. The apples will keep.")
	else:
		ui.copy("Pick a tree to plan its train. Fill the tender and run east with Shift E. Each tree adds a phrase to the tune. Both middle trees share a train.")
	var ready := picking(s)
	for row in 3:
		var pair := HBoxContainer.new()
		ui.sheet.add_child(pair)
		for i in [2*row,2*row+1]:
			var title: String = FRUIT[i]
			var action := choose.bind(ui,i)
			if dates[i]:
				title = "%d    %s    •    Day %d"%[order.find(i)+1,title,dates[i]]
			elif i in ready:
				title += "    /    Run east"
				action = ui.open.bind("east")
			else:
				title += "    /    Plan"
				action = ui.preview_route.bind(TRAINS[i])
			var b = ui.button(pair,title,action,ui.RED if i in ready else ui.GREEN)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not dates[i] and (s.district.pledge>=0 or s.album.selected>=0)
	if count():
		var sequence := PackedStringArray()
		for i in order: sequence.append(FRUIT[i])
		ui.copy("  ·  ".join(sequence))
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		var play = ui.button(row,"Play tune",listen.bind(ui.game),ui.RED)
		play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play.disabled = music.unavailable(ui.game)
		ui.button(row,"Stop music",music.silence)
		if count()==6: ui.button(row,"Harvest order",reset_order.bind(ui)).disabled = order==harvest_order()
	var visits := HBoxContainer.new()
	ui.sheet.add_child(visits)
	ui.button(visits,"Visit the orchard",ui.view.bind(ui.game.orchard_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(visits,"Cider Flats bridge",ui.open.bind("crossing"))
	if count()==6:
		var dance = ui.button(visits,"Harvest dance",ui.view.bind(ui.game.harvest_dance),ui.RED)
		dance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dance.disabled = music.unavailable(ui.game)
	ui.button(ui.sheet,"Back to the east line",ui.open.bind("east"),ui.INK)

func story(ui):
	var i: int = ui.tree_index
	ui.heading(FRUIT[i]+"    /    Day %d"%dates[i])
	ui.copy(NOTES[i])
	var player = ui.game.porch_music
	ui.button(ui.sheet,"Hear phrase %d    /    %s"%[order.find(i)+1,VOICE[i]],listen.bind(ui.game,i)).disabled = player.unavailable(ui.game)
	if count()==6:
		ui.button(ui.sheet,"Move to the end",move_last.bind(ui,i),ui.RED).disabled = order.back()==i
	ui.button(ui.sheet,"Visit this tree",ui.view.bind(ui.game.orchard_view.bind(i)))
	ui.button(ui.sheet,"Back to the orchard",ui.open.bind("orchard"),ui.INK)
