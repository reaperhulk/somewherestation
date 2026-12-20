extends RefCounted

# Each bit chooses one fare. Walking the four edges of the square gives
# four starting points and two directions, each with its own melody.
const CALLS := [preload("res://audio/lila_call.wav"),preload("res://audio/ben_call.wav"),
	preload("res://audio/inez_call.wav"),preload("res://audio/will_call.wav")]
const VOICES := ["Peach stone","Tin pipe","Watch key","Bottle neck"]
const NOTES := [[0,1,2],[3,1],[2,3,4],[3,0]]
const VERSES := [
	"Lila whistles through a split peach stone. Two boys on the fence try it with their fingers.",
	"Ben folds a sliver of roof tin into a pipe. It whistles even when he draws breath.",
	"Inez taps time with her watch key. Her last note is so high the dog looks up at the swallows.",
	"Will blows across a green bottle. He takes a sip and the last note drops a step."
]
const ENDINGS := [
	"By harvest every child in the valley can whistle the four parts. The orchard men know exactly when school lets out.",
	"The first north wind plays Ben’s part on the roof. Three people get up to meet a train that isn’t there.",
	"Inez teaches the tune to the night watchman. The porter wakes a bar before the hour and puts out a paw.",
	"At supper four bottles stand in a row on the sill. Nobody dares drink the last inch of lemonade."
]
var order := []
var days := []
var hint := ""

func pending() -> int:
	return order[days.size()] if order.size()==4 and days.size()<4 else -1

func fits(i: int) -> bool:
	return i in range(4) and i not in order and (order.is_empty() or (i^int(order.back())) in [1,2])

func note(i: int) -> String:
	return "The last call    •    "+VOICES[i]

func restore(s, data: Variant):
	var book = s.juniper
	if book.torn.total()!=4 or not data is Array or data.size()!=2: return
	var plan = data[0]
	var dates = data[1]
	if not plan is Array or plan.size()>4 or not s.integers(plan,plan.size(),0): return
	if not dates is Array or dates.size()>4 or not s.integers(dates,dates.size(),1): return
	if dates and plan.size()!=4: return
	var last: int = book.torn.dates.max()
	for step in plan.size():
		var i: int = plan[step]
		if i>3 or plan.count(i)!=1 or (step and (i^plan[step-1]) not in [1,2]): return
		if step>=dates.size(): continue
		var day: int = dates[step]
		if day<=last or day>=s.day or not s.parcels.consistent(s,day,book.KEYS[i]): return
		for row in s.register.entries:
			if row.day==day and (row.get("train","")!="halt" or note(i) not in row.notes): return
		last = day
	order = plan.duplicate()
	days = dates.duplicate()

func deliver(s, i: int, notes: Array):
	if i<0 or i!=pending(): return
	days.append(s.day)
	notes.append(note(i))
	if days.size()==4: notes.append("Listen to the whole tune    •    6 → Juniper Halt")

func tune() -> AudioStreamPlaylist:
	var song := AudioStreamPlaylist.new()
	song.shuffle = false
	song.loop = false
	song.fade_time = 0.
	song.stream_count = order.size()
	for k in order.size(): song.set_list_stream(k,CALLS[order[k]])
	return song

func play(game):
	if order: game.play_effect(tune())

func edit(ui, i: int):
	if days: return
	hint = ""
	if i==-1:
		order.pop_back()
	elif fits(i):
		order.append(i)
		ui.game.play_effect(CALLS[i])
	else:
		hint = "That guest already has a part." if i in order else "Both towns changed. Stay in the same row or column."
	ui.open("calls")
	if not hint: ui.game.store_progress()

func ticket(ui):
	var s = ui.s
	var i := pending()
	if i<0 or not s.parcels.available(s): return
	var key: int = s.juniper.KEYS[i]
	ui.branch_jobs.choose(ui,{"key":key,"train":"halt","items":[s.juniper.work(i)],
		"change":s.manifest[0] not in [-1,key/3] or s.manifest[1] not in [-1,key%3],
		"sender":"The last call","note":"Take this train to Juniper Halt. A local trip leaves the tune as it is."})

func page(ui, previous: String):
	var s = ui.s
	var book = s.juniper
	if previous!="calls": hint = ""
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("The last call    /    %d of 4 trips"%days.size())
	if ui.page=="call_book":
		for k in days.size():
			ui.copy("Day %d    •    %s"%[days[k],VERSES[order[k]]])
		ui.button(ui.sheet,"Back to the score    ·    Esc",ui.open.bind("calls"),ui.INK)
		return
	if not days:
		ui.copy("The porter knows four whistles. Set them in order for the last train home. Use every guest once. Change just one fare at a time.")
	else:
		var k := days.size()-1
		ui.copy("Day %d    •    %s"%[days[k],VERSES[order[k]]])
	Score.new(ui,self)
	var i := pending()
	if order.size()<4:
		ui.copy(hint if hint else "Passengers first, freight second. Pick part %d."%(order.size()+1))
		for a in 2:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for b in 2:
				var j := 2*a+b
				var label: String = book.GUESTS[j]+"    /    "+s.TOWNS[1+a]+" + "+s.TOWNS[1+b]
				ui.button(row,label,edit.bind(ui,j),ui.INK if j in order else ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif i>=0:
		ui.copy(book.GUESTS[i]+"    •    "+book.torn.route(s,i))
		if not days: ui.copy("The first trip sets the order for all four.")
		if s.parcels.available(s): ui.button(ui.sheet,"Preview train",ticket.bind(ui),ui.RED)
		else: ui.copy("Finish the donation or photograph first.")
	else:
		ui.copy(ENDINGS[order.back()])
		var visits := HBoxContainer.new()
		ui.sheet.add_child(visits)
		ui.button(visits,"Watch at Juniper",ui.view.bind(ui.game.concert_view),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(visits,"Visit "+book.NAMES[book.namesake()],ui.view.bind(ui.game.puppy_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if order:
		var actions := HBoxContainer.new()
		ui.sheet.add_child(actions)
		ui.button(actions,"Play the tune",play.bind(ui.game),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if days.size()>1: ui.button(actions,"Read the verses",ui.open.bind("call_book")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not days: ui.button(actions,"Undo last part",edit.bind(ui,-1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back to Juniper Halt    ·    Esc",ui.open.bind("halt"),ui.INK)

class Score extends Control:
	var calls
	var guests: Array
	var face: Font

	func _init(ui, chapter):
		calls = chapter
		guests = ui.s.juniper.GUESTS
		face = ui.title_font
		custom_minimum_size.y = 100
		mouse_filter = MOUSE_FILTER_IGNORE
		ui.sheet.add_child(self)

	func _draw():
		var width := size.x/4.
		for k in 4:
			var x := k*width
			var ink := Color("843d23") if k==calls.days.size() else Color("204e46")
			draw_rect(Rect2(x,0,width-3,99),Color("d2d8b2") if k<calls.days.size() else Color("efd3a1"))
			for line in 5: draw_line(Vector2(x+7,37+line*7),Vector2(x+width-10,37+line*7),Color("b79668"))
			if k>=calls.order.size():
				draw_string(face,Vector2(x,23),str(k+1),HORIZONTAL_ALIGNMENT_CENTER,width,18,ink)
				continue
			var i: int = calls.order[k]
			draw_string(face,Vector2(x,23),guests[i],HORIZONTAL_ALIGNMENT_CENTER,width,18,ink)
			var text: String = "Day %d"%calls.days[k] if k<calls.days.size() else VOICES[i]
			draw_string(get_theme_default_font(),Vector2(x,90),text,HORIZONTAL_ALIGNMENT_CENTER,width,16,ink)
			for j in NOTES[i].size():
				var p := Vector2(x+width*(j+1)/(NOTES[i].size()+1),65-7*NOTES[i][j])
				draw_circle(p,5,ink,true,-1,true)
				draw_line(p+Vector2(4,0),p+Vector2(4,-13),ink,2.,true)
