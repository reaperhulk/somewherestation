extends RefCounted

# The harvest dance can be rearranged. This tune always follows the order
# in which the keeper received the fruit, even after the register rolls over.
var fruit := []
var days := []
var request := -1

const LETTERS := [
	"The fireman polished yours on his sleeve. His own half left a crimson crescent on the timetable.",
	"The engineer peeled the second apple in one long curl. It bounced all the way down the steps.",
	"The fireman rubbed the rough skin with his thumb. “Feels just like the grip on my shovel.”",
	"Two pink cheeks in a nest of straw. The crew turned theirs over to find the side that faced the creek.",
	"Ramón sent a tin plate with these. We could hear every slice land from the baggage car.",
	"By the time the engineer finished saying the name, the fireman had eaten his half."
]

func unlocked(s) -> bool:
	return s.celebrated and not s.register.pips.has(0)

func restore(s, data: Variant):
	fruit.clear()
	days.clear()
	request = -1
	if not unlocked(s) or not data is Array or data.size()!=3: return
	var picks = data[0]
	var dates = data[1]
	if not picks is Array or not dates is Array or picks.size()!=dates.size() or picks.size()>6: return
	var previous: int = s.register.pips.max()
	for j in picks.size():
		var i = picks[j]
		var day = dates[j]
		if not i is int or i not in range(6) or picks.count(i)!=1: return
		if not day is int or day<=previous or day>=s.day: return
		if not s.orchard.dates[i] or s.orchard.dates[i]>=day: return
		if not s.parcels.consistent(s,day,s.orchard.TRAINS[i]): return
		previous = day
	fruit = picks.duplicate()
	days = dates.duplicate()
	if data[2] is int and data[2] in range(6) and data[2] not in fruit and s.orchard.dates[data[2]]:
		request = data[2]

func matches(s, key: int) -> bool:
	return request>=0 and s.orchard.TRAINS[request]==key and s.district.pledge<0 and s.album.selected<0

func ready(s) -> bool:
	return s.done==7 and matches(s,s.manifest[0]*3+s.manifest[1])

func deliver(s, notes: Array):
	if not ready(s): return
	fruit.append(request)
	days.append(s.day)
	notes.append("Keeper’s basket    •    "+s.orchard.FRUIT[request]+"    /    "+LETTERS[request])
	request = -1

func ask(ui, i: int):
	if not unlocked(ui.s) or i in fruit or not ui.s.orchard.dates[i]: return
	request = -1 if request==i else i
	ui.open("basket")
	ui.game.store_progress()

func listen(game):
	if fruit.is_empty() or game.porch_music.unavailable(game): return
	var tune: AudioStreamWAV = game.service.orchard.phrases(fruit)
	var answer: AudioStreamWAV = load("res://audio/basket.wav")
	tune.data += answer.data
	game.porch_music.begin(game,tune)

func page(ui):
	var s = ui.s
	var trees = s.orchard
	ui.heading("Keeper’s basket    /    %d of 6"%fruit.size())
	if request>=0:
		var key: int = trees.TRAINS[request]
		ui.copy("Bring two %s apples. One for you, one to split in the cab. Ask for another variety to switch, or cancel below."%trees.FRUIT[request])
		if s.district.pledge>=0 or s.album.selected>=0:
			ui.copy("Finish the donation or photograph first. The crew will keep your request.")
		elif ready(s):
			ui.button(ui.sheet,"Run east    /    Bring "+trees.FRUIT[request],ui.game.run_east,ui.RED)
		else:
			ui.copy("Book both fares, fill the tender, then use Shift E to run east.")
			ui.button(ui.sheet,"Preview    /    "+s.TOWNS[key/3]+" passengers  ·  "+s.TOWNS[key%3]+" freight",ui.preview_route.bind(key),ui.RED)
	elif fruit.is_empty():
		ui.copy("“Ours will take years,” writes the fireman. “Inés says we can borrow from her trees.” Ask for a variety you’ve picked at Cottonwood.")
	else:
		ui.copy(LETTERS[fruit.back()])
		if fruit.size()<6: ui.copy("Choose another apple. Each delivery adds its phrase to your tune.")
		if fruit.size()==6: ui.copy("Inés has named a row for you. The children play the six trees in the order you tasted them.")
	for row in 3:
		var pair := HBoxContainer.new()
		ui.sheet.add_child(pair)
		for i in [2*row,2*row+1]:
			var slot := fruit.find(i)
			var title: String = trees.FRUIT[i]
			var callback := ask.bind(ui,i)
			if slot>=0:
				title = "%d    %s    ·    Day %d"%[slot+1,title,days[slot]]
				callback = read.bind(ui,i)
			elif not trees.dates[i]:
				title = "Pick "+title+" first"
				callback = ui.open.bind("orchard")
			else: title = ("Cancel " if i==request else "Ask for ")+title
			var button = ui.button(pair,title,callback,ui.RED if i==request else ui.GREEN)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not fruit.is_empty():
		var bar := HBoxContainer.new()
		ui.sheet.add_child(bar)
		ui.button(bar,"Play basket tune",listen.bind(ui.game)).disabled = ui.game.porch_music.unavailable(ui.game)
		ui.button(bar,"Stop music",ui.game.porch_music.silence)
		ui.button(bar,"Visit basket",ui.view.bind(ui.game.basket_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back to the seedlings",ui.open.bind("pips"),ui.INK)

func read(ui, i: int):
	ui.tree_index = i
	ui.open("basket_note")

func note(ui):
	var i: int = ui.tree_index
	var trees = ui.s.orchard
	ui.heading(trees.FRUIT[i]+"    /    Day %d"%days[fruit.find(i)])
	ui.copy(LETTERS[i])
	ui.button(ui.sheet,"Hear "+trees.VOICE[i].to_lower(),trees.listen.bind(ui.game,i)).disabled = ui.game.porch_music.unavailable(ui.game)
	ui.button(ui.sheet,"Visit the basket",ui.view.bind(ui.game.basket_view))
	ui.button(ui.sheet,"Back to the basket",ui.open.bind("basket"),ui.INK)
